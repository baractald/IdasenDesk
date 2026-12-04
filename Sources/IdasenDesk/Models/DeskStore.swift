import AppKit
import Foundation
import Observation
import ServiceManagement

/// 应用主状态仓库：管理预设、校准、单位、持久化、蓝牙/Mock 切换与 Carbon 全局热键。
@MainActor
@Observable
final class DeskStore {
    private enum Keys {
        static let savedDeviceUUID = "idasen.savedDeviceUUID"
        static let savedDeviceName = "idasen.savedDeviceName"
        static let presets = "idasen.presets"
        static let calibrationOffsetCm = "idasen.calibrationOffsetCm"
        static let heightUnit = "idasen.heightUnit"
        static let menuBarDisplayMode = "idasen.menuBarDisplayMode"
        static let appLanguage = "idasen.appLanguage"
        static let isMockMode = "idasen.isMockMode"
        static let hotkeyBindings = "idasen.hotkeyBindings"
        static let didSeedDefaultHotkeys = "idasen.didSeedDefaultHotkeys.v1"
    }

    // MARK: - Persisted Settings

    var savedDeviceUUID: UUID? {
        didSet {
            defaults.set(savedDeviceUUID?.uuidString, forKey: Keys.savedDeviceUUID)
        }
    }

    var savedDeviceName: String? {
        didSet {
            defaults.set(savedDeviceName, forKey: Keys.savedDeviceName)
        }
    }

    var presets: [DeskPreset] {
        didSet {
            saveJSON(presets, forKey: Keys.presets)
        }
    }

    var calibrationOffsetCm: Double {
        didSet {
            let clamped = LinakProtocol.clampCalibration(calibrationOffsetCm)
            if clamped != calibrationOffsetCm {
                calibrationOffsetCm = clamped
                return
            }
            defaults.set(calibrationOffsetCm, forKey: Keys.calibrationOffsetCm)
        }
    }

    var heightUnit: HeightUnit {
        didSet {
            defaults.set(heightUnit.rawValue, forKey: Keys.heightUnit)
        }
    }

    var menuBarDisplayMode: MenuBarDisplayMode {
        didSet {
            defaults.set(menuBarDisplayMode.rawValue, forKey: Keys.menuBarDisplayMode)
        }
    }

    var appLanguage: AppLanguage {
        didSet {
            defaults.set(appLanguage.rawValue, forKey: Keys.appLanguage)
            syncLocalizedDefaultPresetNames(for: appLanguage.resolve())
        }
    }

    var resolvedLanguage: ResolvedLanguage {
        appLanguage.resolve()
    }

    var l10n: L10n {
        L10n(language: resolvedLanguage)
    }

    var isMockMode: Bool {
        didSet {
            guard oldValue != isMockMode else { return }
            defaults.set(isMockMode, forKey: Keys.isMockMode)
            if enableHardwareAndHotkeys {
                switchController()
            }
        }
    }

    var hotkeyBindings: [HotkeyAction: HotkeyBinding] {
        didSet {
            let rawDict = Dictionary(uniqueKeysWithValues: hotkeyBindings.map { ($0.key.rawValue, $0.value) })
            saveJSON(rawDict, forKey: Keys.hotkeyBindings)
            hotkeyManager?.syncBindings(hotkeyBindings)
        }
    }

    // MARK: - Live Controller Mirrors

    private(set) var connectionState: DeskConnectionState = .disconnected
    private(set) var movementState: DeskMovementState = .idle
    private(set) var currentRawHeight: UInt16?
    private(set) var currentRawSpeed: Int16 = 0
    private(set) var discoveredDesks: [DiscoveredDesk] = []
    private(set) var connectedDeviceID: UUID?
    private(set) var connectedDeviceName: String?

    var launchAtLoginEnabled: Bool = false
    var launchAtLoginError: String?

    private let defaults: UserDefaults
    private let enableHardwareAndHotkeys: Bool
    private var activeController: (any DeskController)?
    private var hotkeyManager: GlobalHotkeyManager?
    private var wakeObserver: NSObjectProtocol?

    init(defaults: UserDefaults = .standard, enableHardwareAndHotkeys: Bool = true) {
        self.defaults = defaults
        self.enableHardwareAndHotkeys = enableHardwareAndHotkeys

        if let uuidString = defaults.string(forKey: Keys.savedDeviceUUID) {
            self.savedDeviceUUID = UUID(uuidString: uuidString)
        } else {
            self.savedDeviceUUID = nil
        }
        self.savedDeviceName = defaults.string(forKey: Keys.savedDeviceName)

        let loadedLanguage: AppLanguage
        if let langRaw = defaults.string(forKey: Keys.appLanguage),
           let lang = AppLanguage(rawValue: langRaw) {
            loadedLanguage = lang
        } else {
            loadedLanguage = .system
        }
        self.appLanguage = loadedLanguage

        let initialL10n = L10n(language: loadedLanguage.resolve())

        if var loadedPresets = Self.loadJSON([DeskPreset].self, from: defaults, key: Keys.presets),
           loadedPresets.count == 4 {
            for index in loadedPresets.indices {
                if L10n.isDefaultPresetName(loadedPresets[index].name, forId: loadedPresets[index].id) {
                    loadedPresets[index].name = initialL10n.defaultPresetName(id: loadedPresets[index].id)
                }
            }
            self.presets = loadedPresets
        } else {
            self.presets = DeskPreset.defaults(for: initialL10n)
        }

        let storedOffset = defaults.object(forKey: Keys.calibrationOffsetCm) as? Double ?? 0.0
        self.calibrationOffsetCm = LinakProtocol.clampCalibration(storedOffset)

        if let unitRaw = defaults.string(forKey: Keys.heightUnit),
           let unit = HeightUnit(rawValue: unitRaw) {
            self.heightUnit = unit
        } else {
            self.heightUnit = .cm
        }

        if let modeRaw = defaults.string(forKey: Keys.menuBarDisplayMode),
           let mode = MenuBarDisplayMode(rawValue: modeRaw) {
            self.menuBarDisplayMode = mode
        } else {
            self.menuBarDisplayMode = .iconAndHeight
        }

        self.isMockMode = defaults.bool(forKey: Keys.isMockMode)

        let hasStoredHotkeys = defaults.data(forKey: Keys.hotkeyBindings) != nil
        var loadedBindings: [HotkeyAction: HotkeyBinding] = [:]
        if let rawDict = Self.loadJSON([String: HotkeyBinding].self, from: defaults, key: Keys.hotkeyBindings) {
            for (k, v) in rawDict {
                if let action = HotkeyAction(rawValue: k) {
                    loadedBindings[action] = v
                }
            }
        }

        // 首次启动或从未写入出厂默认热键时，自动补齐内置快捷键（不覆盖用户已自定义项）
        if !hasStoredHotkeys || !defaults.bool(forKey: Keys.didSeedDefaultHotkeys) {
            for (action, defaultBinding) in HotkeyBinding.defaultBindings {
                guard loadedBindings[action] == nil else { continue }
                let conflictsWithExisting = loadedBindings.values.contains {
                    $0.keyCode == defaultBinding.keyCode && $0.carbonModifiers == defaultBinding.carbonModifiers
                }
                if !conflictsWithExisting {
                    loadedBindings[action] = defaultBinding
                }
            }
            defaults.set(true, forKey: Keys.didSeedDefaultHotkeys)
            let rawDict = Dictionary(uniqueKeysWithValues: loadedBindings.map { ($0.key.rawValue, $0.value) })
            if let data = try? JSONEncoder().encode(rawDict) {
                defaults.set(data, forKey: Keys.hotkeyBindings)
            }
        }
        self.hotkeyBindings = loadedBindings

        guard enableHardwareAndHotkeys else { return }

        self.launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
        setupHotkeys()
        setupWakeNotification()
        switchController()
    }

    // MARK: - Computed Display Helpers

    var currentHeightCm: Double? {
        guard let raw = currentRawHeight else { return nil }
        return LinakProtocol.rawToCm(raw, calibrationOffsetCm: calibrationOffsetCm)
    }

    var formattedCurrentHeight: String {
        guard let cm = currentHeightCm else { return "--" }
        return formatHeight(cm: cm)
    }

    var menuBarTitle: String {
        guard menuBarDisplayMode == .iconAndHeight else { return "" }
        guard let cm = currentHeightCm else {
            return connectionState.isConnected ? "--" : ""
        }
        return formatHeight(cm: cm)
    }

    var menuBarSymbolName: String {
        if case .bluetoothUnavailable = connectionState {
            return "exclamationmark.triangle"
        }
        switch movementState {
        case .movingToTarget, .joggingUp, .joggingDown:
            return "arrow.up.arrow.down.circle.fill"
        case .abortedSafety:
            return "exclamationmark.octagon.fill"
        case .idle:
            return connectionState.isConnected ? "table.furniture.fill" : "table.furniture"
        }
    }

    var minDisplayHeightCm: Double {
        LinakProtocol.rawToCm(LinakConstants.minRawHeight, calibrationOffsetCm: calibrationOffsetCm)
    }

    var maxDisplayHeightCm: Double {
        LinakProtocol.rawToCm(LinakConstants.maxRawHeight, calibrationOffsetCm: calibrationOffsetCm)
    }

    func formatHeight(cm: Double) -> String {
        switch heightUnit {
        case .cm:
            return String(format: "%.1f cm", cm)
        case .inch:
            return String(format: "%.1f in", LinakProtocol.cmToInches(cm))
        }
    }

    func formatHeightValueOnly(cm: Double) -> String {
        switch heightUnit {
        case .cm:
            return String(format: "%.1f", cm)
        case .inch:
            return String(format: "%.1f", LinakProtocol.cmToInches(cm))
        }
    }

    func displayValue(fromCm cm: Double) -> Double {
        switch heightUnit {
        case .cm: return cm
        case .inch: return LinakProtocol.cmToInches(cm)
        }
    }

    func cmValue(fromDisplay value: Double) -> Double {
        switch heightUnit {
        case .cm: return value
        case .inch: return LinakProtocol.inchesToCm(value)
        }
    }

    func formatSignedOffset(cm: Double) -> String {
        let displayed = displayValue(fromCm: cm)
        let normalized = abs(displayed) < 0.05 ? 0.0 : displayed
        return String(format: "%+.1f %@", normalized, heightUnit.symbol)
    }

    var calibrationRangeDisplayText: String {
        switch heightUnit {
        case .cm:
            return String(format: "±%.1f cm", LinakConstants.calibrationOffsetRange.upperBound)
        case .inch:
            let maxIn = (LinakProtocol.cmToInches(LinakConstants.calibrationOffsetRange.upperBound) * 10.0).rounded(.down) / 10.0
            return String(format: "±%.1f in", maxIn)
        }
    }

    var calibrationDisplayRange: ClosedRange<Double> {
        switch heightUnit {
        case .cm:
            return LinakConstants.calibrationOffsetRange
        case .inch:
            let maxIn = (LinakProtocol.cmToInches(LinakConstants.calibrationOffsetRange.upperBound) * 10.0).rounded(.down) / 10.0
            return -maxIn...maxIn
        }
    }

    var presetStepDisplayValue: Double {
        heightUnit == .cm ? 0.5 : 0.2
    }

    /// 校验用户在当前显示单位下输入的预设高度（兼容英寸模式一位小数边界舍入）。
    func validatePresetDisplayHeight(_ displayVal: Double) -> PresetHeightValidation {
        let minDisplayRounded = (displayValue(fromCm: minDisplayHeightCm) * 10.0).rounded() / 10.0
        let maxDisplayRounded = (displayValue(fromCm: maxDisplayHeightCm) * 10.0).rounded() / 10.0

        if displayVal < minDisplayRounded - 0.0001 {
            return .belowMinimum(minCm: minDisplayHeightCm)
        }
        if displayVal > maxDisplayRounded + 0.0001 {
            return .aboveMaximum(maxCm: maxDisplayHeightCm)
        }
        let convertedCm = cmValue(fromDisplay: displayVal)
        let clampedCm = min(max(convertedCm, minDisplayHeightCm), maxDisplayHeightCm)
        let roundedCm = (clampedCm * 10.0).rounded() / 10.0
        return .valid(min(max(roundedCm, minDisplayHeightCm), maxDisplayHeightCm))
    }

    private func syncLocalizedDefaultPresetNames(for language: ResolvedLanguage) {
        let targetL10n = L10n(language: language)
        var updated = presets
        var changed = false
        for index in updated.indices {
            if L10n.isDefaultPresetName(updated[index].name, forId: updated[index].id) {
                let localizedName = targetL10n.defaultPresetName(id: updated[index].id)
                if updated[index].name != localizedName {
                    updated[index].name = localizedName
                    changed = true
                }
            }
        }
        if changed {
            presets = updated
        }
    }

    func hotkeyBinding(for action: HotkeyAction) -> HotkeyBinding? {
        hotkeyBindings[action]
    }

    func setHotkeyBinding(_ binding: HotkeyBinding?, for action: HotkeyAction) {
        if let binding {
            // 若其他动作已使用同一快捷键，则自动解除冲突绑定
            for (existingAction, existingBinding) in hotkeyBindings where existingAction != action {
                if existingBinding.keyCode == binding.keyCode
                    && existingBinding.carbonModifiers == binding.carbonModifiers {
                    hotkeyBindings.removeValue(forKey: existingAction)
                }
            }
            hotkeyBindings[action] = binding
        } else {
            hotkeyBindings.removeValue(forKey: action)
        }
    }

    func setHotkeyRecordingActive(_ active: Bool) {
        if active {
            hotkeyManager?.suspend()
        } else {
            hotkeyManager?.resume()
        }
    }

    func resetDefaultHotkeys() {
        hotkeyBindings = HotkeyBinding.defaultBindings
    }

    func resetDefaultPresets() {
        presets = DeskPreset.defaults(for: l10n)
    }

    // MARK: - Desk Actions

    func startScanning() {
        activeController?.startScanning()
    }

    func stopScanning() {
        activeController?.stopScanning()
    }

    func connect(to deviceID: UUID) {
        activeController?.connect(to: deviceID)
    }

    func reconnectSavedDevice() {
        if let uuid = savedDeviceUUID {
            activeController?.reconnectSavedDevice(uuid: uuid)
        } else {
            startScanning()
        }
    }

    func disconnect() {
        activeController?.disconnect()
    }

    func forgetSavedDevice() {
        disconnect()
        savedDeviceUUID = nil
        savedDeviceName = nil
    }

    func moveToPreset(_ preset: DeskPreset) {
        let targetRaw = LinakProtocol.cmToRaw(preset.heightCm, calibrationOffsetCm: calibrationOffsetCm)
        activeController?.moveTo(rawHeight: targetRaw)
    }

    func moveToPreset(id: Int) {
        guard let preset = presets.first(where: { $0.id == id }) else { return }
        moveToPreset(preset)
    }

    func moveToHeight(cm: Double) {
        let targetRaw = LinakProtocol.cmToRaw(cm, calibrationOffsetCm: calibrationOffsetCm)
        activeController?.moveTo(rawHeight: targetRaw)
    }

    /// 计算「坐/站智能切换」目标预设：当前更靠近坐姿则升往站姿，反之降回坐姿。
    func nextSitStandTargetPreset(currentHeightCm: Double?) -> DeskPreset? {
        guard let sit = presets.first(where: { $0.id == 1 }),
              let stand = presets.first(where: { $0.id == 2 })
        else { return nil }

        guard let currentHeightCm else { return sit }
        let distToSit = abs(currentHeightCm - sit.heightCm)
        let distToStand = abs(currentHeightCm - stand.heightCm)
        return distToSit <= distToStand ? stand : sit
    }

    func toggleSitStand() {
        guard let target = nextSitStandTargetPreset(currentHeightCm: currentHeightCm) else { return }
        moveToPreset(target)
    }

    func saveCurrentHeightToPreset(id: Int) {
        guard let currentCm = currentHeightCm,
              let index = presets.firstIndex(where: { $0.id == id })
        else { return }
        presets[index].heightCm = (currentCm * 10.0).rounded() / 10.0
    }

    enum PresetHeightValidation: Equatable, Sendable {
        case valid(Double)
        case belowMinimum(minCm: Double)
        case aboveMaximum(maxCm: Double)
    }

    func validatePresetHeight(cm: Double) -> PresetHeightValidation {
        let minCm = (minDisplayHeightCm * 10.0).rounded() / 10.0
        let maxCm = (maxDisplayHeightCm * 10.0).rounded() / 10.0
        if cm < minCm - 0.001 {
            return .belowMinimum(minCm: minCm)
        }
        if cm > maxCm + 0.001 {
            return .aboveMaximum(maxCm: maxCm)
        }
        let rounded = (cm * 10.0).rounded() / 10.0
        return .valid(min(max(rounded, minCm), maxCm))
    }

    func updatePreset(id: Int, name: String, heightCm: Double) {
        guard let index = presets.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        presets[index].name = trimmed.isEmpty ? presets[index].name : trimmed
        let clampedCm = min(max(heightCm, minDisplayHeightCm), maxDisplayHeightCm)
        presets[index].heightCm = (clampedCm * 10.0).rounded() / 10.0
    }

    func startJogging(up: Bool) {
        activeController?.startJogging(up: up)
    }

    func stop() {
        activeController?.stop()
    }

    func handleSystemWake() {
        activeController?.handleSystemWake()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
            launchAtLoginError = l10n.launchAtLoginErrorText(error.localizedDescription)
        }
    }

    // MARK: - Private Setup

    private func setupHotkeys() {
        let manager = GlobalHotkeyManager()
        manager.onTrigger = { [weak self] action in
            self?.handleHotkeyAction(action)
        }
        manager.syncBindings(hotkeyBindings)
        hotkeyManager = manager
    }

    private func handleHotkeyAction(_ action: HotkeyAction) {
        switch action {
        case .preset1: moveToPreset(id: 1)
        case .preset2: moveToPreset(id: 2)
        case .preset3: moveToPreset(id: 3)
        case .preset4: moveToPreset(id: 4)
        case .toggleSitStand: toggleSitStand()
        case .stop: stop()
        }
    }

    private func setupWakeNotification() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handleSystemWake()
            }
        }
    }

    private func switchController() {
        activeController?.onStateChange = nil
        activeController?.stop()

        let controller: any DeskController = isMockMode
            ? MockDeskController()
            : CoreBluetoothDesk()

        controller.onStateChange = { [weak self] in
            self?.syncFromController()
        }
        activeController = controller
        syncFromController()

        if !isMockMode, let uuid = savedDeviceUUID {
            controller.reconnectSavedDevice(uuid: uuid)
        }
    }

    private func syncFromController() {
        guard let controller = activeController else { return }
        connectionState = controller.connectionState
        movementState = controller.movementState
        currentRawHeight = controller.currentRawHeight
        currentRawSpeed = controller.currentRawSpeed
        discoveredDesks = controller.discoveredDesks
        connectedDeviceID = controller.connectedDeviceID
        connectedDeviceName = controller.connectedDeviceName

        if !isMockMode, case .connected = controller.connectionState, let id = controller.connectedDeviceID {
            savedDeviceUUID = id
            if let name = controller.connectedDeviceName {
                savedDeviceName = name
            }
        }
    }

    // MARK: - JSON Persistence Helpers

    private func saveJSON<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func loadJSON<T: Decodable>(_ type: T.Type, from defaults: UserDefaults, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
