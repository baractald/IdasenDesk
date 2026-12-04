import CoreBluetooth
import Foundation
import Testing
@testable import IdasenDesk

@Suite("LINAK Protocol & Drive Safety Tests")
struct LinakProtocolTests {

    @Test("GATT UUIDs and command byte payloads match LINAK DPG1C specification")
    func testUUIDsAndCommands() {
        #expect(LinakUUID.controlService.uuidString.lowercased() == "99fa0001-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.controlCharacteristic.uuidString.lowercased() == "99fa0002-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.dpgService.uuidString.lowercased() == "99fa0010-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.dpgCharacteristic.uuidString.lowercased() == "99fa0011-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.positionService.uuidString.lowercased() == "99fa0020-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.positionCharacteristic.uuidString.lowercased() == "99fa0021-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.referenceInputService.uuidString.lowercased() == "99fa0030-338a-1024-8a49-009c0215f78a")
        #expect(LinakUUID.referenceInputCharacteristic.uuidString.lowercased() == "99fa0031-338a-1024-8a49-009c0215f78a")

        #expect([UInt8](LinakCommand.moveUp) == [0x47, 0x00])
        #expect([UInt8](LinakCommand.moveDown) == [0x46, 0x00])
        #expect([UInt8](LinakCommand.stop) == [0xFF, 0x00])
        #expect([UInt8](LinakCommand.wakeup) == [0xFE, 0x00])
        #expect([UInt8](LinakCommand.referenceStop) == [0x01, 0x80])
    }

    @Test("Reference height payload encodes little-endian UInt16 and clamps bounds")
    func testReferenceHeightEncoding() {
        // 4800 = 0x12C0 -> little-endian [0xC0, 0x12]
        #expect([UInt8](LinakCommand.referenceHeightPayload(rawHeight: 4800)) == [0xC0, 0x12])
        #expect([UInt8](LinakCommand.referenceHeightPayload(rawHeight: 0)) == [0x00, 0x00])
        // Clamped to maxRawHeight = 6500 (0x1964)
        #expect([UInt8](LinakCommand.referenceHeightPayload(rawHeight: 9999)) == [0x64, 0x19])
    }

    @Test("Position sample decodes little-endian rawHeight and signed rawSpeed including slices")
    func testPositionDecoding() {
        // rawHeight = 1100 (0x044C -> [0x4C, 0x04]), rawSpeed = +3200 (0x0C80 -> [0x80, 0x0C])
        let upData = Data([0x4C, 0x04, 0x80, 0x0C])
        let upSample = DeskPositionSample.decode(upData)
        #expect(upSample == DeskPositionSample(rawHeight: 1100, rawSpeed: 3200))
        #expect(upSample?.direction == .up)

        // rawHeight = 4800 (0x12C0 -> [0xC0, 0x12]), rawSpeed = -3200 (0xF380 -> [0x80, 0xF3])
        let downData = Data([0xC0, 0x12, 0x80, 0xF3])
        let downSample = DeskPositionSample.decode(downData)
        #expect(downSample == DeskPositionSample(rawHeight: 4800, rawSpeed: -3200))
        #expect(downSample?.direction == .down)

        // Idle speed = 0
        let idleData = Data([0x00, 0x00, 0x00, 0x00])
        let idleSample = DeskPositionSample.decode(idleData)
        #expect(idleSample == DeskPositionSample(rawHeight: 0, rawSpeed: 0))
        #expect(idleSample?.direction == .idle)

        // Slice with non-zero startIndex
        let padded = Data([0xAA, 0xBB, 0x4C, 0x04, 0x00, 0x00])
        let slice = padded.dropFirst(2)
        #expect(DeskPositionSample.decode(slice) == DeskPositionSample(rawHeight: 1100, rawSpeed: 0))

        // Short invalid data
        #expect(DeskPositionSample.decode(Data([0x01, 0x02, 0x03])) == nil)
    }

    @Test("Height conversions, calibration clamping, and inch formatting work accurately")
    func testHeightConversions() {
        #expect(LinakProtocol.rawToMm(0) == 620.0)
        #expect(LinakProtocol.rawToMm(1100) == 730.0)
        #expect(LinakProtocol.rawToCm(0) == 62.0)
        #expect(LinakProtocol.rawToCm(1100) == 73.0)
        #expect(LinakProtocol.rawToCm(4800) == 110.0)
        #expect(LinakProtocol.rawToCm(6500) == 127.0)

        #expect(LinakProtocol.cmToRaw(62.0) == 0)
        #expect(LinakProtocol.cmToRaw(73.0) == 1100)
        #expect(LinakProtocol.cmToRaw(110.0) == 4800)
        #expect(LinakProtocol.cmToRaw(127.0) == 6500)
        #expect(LinakProtocol.cmToRaw(50.0) == 0)
        #expect(LinakProtocol.cmToRaw(150.0) == 6500)

        // Calibration offset (+2.5 cm) and clamping (±10.0 cm)
        #expect(abs(LinakProtocol.rawToCm(1100, calibrationOffsetCm: 2.5) - 75.5) < 0.001)
        #expect(LinakProtocol.cmToRaw(75.5, calibrationOffsetCm: 2.5) == 1100)
        #expect(LinakProtocol.clampCalibration(18.0) == 10.0)
        #expect(LinakProtocol.clampCalibration(-25.0) == -10.0)

        // Inch round-trip
        let inches = LinakProtocol.cmToInches(127.0)
        #expect(abs(inches - 50.0) < 0.01)
        #expect(abs(LinakProtocol.inchesToCm(inches) - 127.0) < 0.001)
    }

    @Test("Arrival tolerance and BLE advertisement matching")
    func testToleranceAndAdvertisement() {
        #expect(LinakProtocol.isWithinArrivalTolerance(currentRaw: 4800, targetRaw: 4800))
        #expect(LinakProtocol.isWithinArrivalTolerance(currentRaw: 4780, targetRaw: 4800))
        #expect(LinakProtocol.isWithinArrivalTolerance(currentRaw: 4820, targetRaw: 4800))
        #expect(!LinakProtocol.isWithinArrivalTolerance(currentRaw: 4779, targetRaw: 4800))

        #expect(LinakProtocol.matchesDeskAdvertisement(name: "Desk 1234", serviceUUIDs: nil))
        #expect(LinakProtocol.matchesDeskAdvertisement(name: "IKEA IDASEN", serviceUUIDs: nil))
        #expect(LinakProtocol.matchesDeskAdvertisement(name: nil, serviceUUIDs: [LinakUUID.controlService]))
        #expect(!LinakProtocol.matchesDeskAdvertisement(name: "AirPods Pro", serviceUUIDs: [CBUUID(string: "180F")]))
    }

    @Test("TargetDriveMonitor detects arrival, crossing, height progress, obstruction stall, and paddle reversal")
    func testTargetDriveMonitor() {
        // Normal arrival
        var monitor = TargetDriveMonitor(targetRaw: 4800, startRaw: 1100, toleranceRaw: 20, stallThreshold: 3, startupGraceCycles: 2)
        #expect(monitor.evaluateTick(sample: DeskPositionSample(rawHeight: 1100, rawSpeed: 3000)) == .continueDriving)
        #expect(monitor.evaluateTick(sample: DeskPositionSample(rawHeight: 3500, rawSpeed: 3200)) == .continueDriving)
        #expect(monitor.evaluateTick(sample: DeskPositionSample(rawHeight: 4790, rawSpeed: 1000)) == .arrived)

        // Crossing / slight overshoot counts as arrived rather than opposite direction
        var overshootUp = TargetDriveMonitor(targetRaw: 4800, startRaw: 1100, toleranceRaw: 20)
        #expect(overshootUp.evaluateTick(sample: DeskPositionSample(rawHeight: 4700, rawSpeed: 2000)) == .continueDriving)
        #expect(overshootUp.evaluateTick(sample: DeskPositionSample(rawHeight: 4825, rawSpeed: -200)) == .arrived)

        var overshootDown = TargetDriveMonitor(targetRaw: 1100, startRaw: 4800, toleranceRaw: 20)
        #expect(overshootDown.evaluateTick(sample: DeskPositionSample(rawHeight: 1200, rawSpeed: -2000)) == .continueDriving)
        #expect(overshootDown.evaluateTick(sample: DeskPositionSample(rawHeight: 1075, rawSpeed: 200)) == .arrived)

        // Height progression with transient rawSpeed == 0 does NOT false-abort
        var heightProgressMonitor = TargetDriveMonitor(targetRaw: 4800, startRaw: 1100, toleranceRaw: 20, stallThreshold: 3, startupGraceCycles: 2)
        for step in stride(from: 1200, through: 2000, by: 100) {
            #expect(heightProgressMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: UInt16(step), rawSpeed: 0)) == .continueDriving)
        }
        #expect(heightProgressMonitor.hasObservedMotion == true)

        // Obstruction stall after motion begins (3 consecutive stationary zero-speed ticks outside tolerance)
        var stallMonitor = TargetDriveMonitor(targetRaw: 4800, startRaw: 1100, toleranceRaw: 20, stallThreshold: 3, startupGraceCycles: 2)
        #expect(stallMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 2200, rawSpeed: 2800)) == .continueDriving)
        #expect(stallMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 2200, rawSpeed: 0)) == .continueDriving)
        #expect(stallMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 2200, rawSpeed: 0)) == .continueDriving)
        #expect(stallMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 2200, rawSpeed: 0)) == .abortedObstructedOrInterrupted)

        // Startup stall when desk never begins moving
        var startupMonitor = TargetDriveMonitor(targetRaw: 4800, startRaw: 1100, toleranceRaw: 20, stallThreshold: 3, startupGraceCycles: 2)
        for _ in 0..<4 {
            #expect(startupMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 1100, rawSpeed: 0)) == .continueDriving)
        }
        #expect(startupMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 1100, rawSpeed: 0)) == .abortedObstructedOrInterrupted)

        // resetForFallback clears stall counters and updates lead tolerance
        startupMonitor.resetForFallback(startRaw: 1100, toleranceRaw: LinakConstants.commandFallbackArrivalLeadRaw)
        #expect(startupMonitor.startupZeroTicks == 0)
        #expect(startupMonitor.toleranceRaw == LinakConstants.commandFallbackArrivalLeadRaw)
        #expect(startupMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 1100, rawSpeed: 0)) == .continueDriving)

        // Opposite movement (anti-collision bounce / manual paddle down while targeting up)
        var reverseMonitor = TargetDriveMonitor(targetRaw: 4800, startRaw: 1100, toleranceRaw: 20, stallThreshold: 3, startupGraceCycles: 2)
        #expect(reverseMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 2000, rawSpeed: 3000)) == .continueDriving)
        #expect(reverseMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 1950, rawSpeed: -2000)) == .continueDriving)
        #expect(reverseMonitor.evaluateTick(sample: DeskPositionSample(rawHeight: 1850, rawSpeed: -2000)) == .abortedObstructedOrInterrupted)
    }

    @Test("DeskStore toggles sit/stand smartly and persists presets in UserDefaults")
    @MainActor
    func testDeskStoreSitStandAndPersistence() {
        let suiteName = "com.idasendesk.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = DeskStore(defaults: defaults, enableHardwareAndHotkeys: false)
        #expect(store.presets.count == 4)
        #expect(store.presets[0].heightCm == 73.0)
        #expect(store.presets[1].heightCm == 110.0)

        // Closer to sit (73) -> toggles to stand (110)
        #expect(store.nextSitStandTargetPreset(currentHeightCm: 78.0)?.id == 2)
        // Closer to stand (110) -> toggles to sit (73)
        #expect(store.nextSitStandTargetPreset(currentHeightCm: 105.0)?.id == 1)

        // Update preset and verify persistence in a fresh DeskStore instance
        store.updatePreset(id: 3, name: "绘图标高", heightCm: 92.5)
        store.calibrationOffsetCm = 1.5

        let reloaded = DeskStore(defaults: defaults, enableHardwareAndHotkeys: false)
        #expect(reloaded.presets.first(where: { $0.id == 3 })?.name == "绘图标高")
        #expect(reloaded.presets.first(where: { $0.id == 3 })?.heightCm == 92.5)
        #expect(reloaded.calibrationOffsetCm == 1.5)

        // Preset height bounds validation respects mechanical limits + calibration offset (63.5 ... 128.5)
        #expect(reloaded.validatePresetHeight(cm: 60.0) == .belowMinimum(minCm: 63.5))
        #expect(reloaded.validatePresetHeight(cm: 130.0) == .aboveMaximum(maxCm: 128.5))
        #expect(reloaded.validatePresetHeight(cm: 95.04) == .valid(95.0))
    }

    @Test("Default global hotkeys are built-in and language resolution follows system with English fallback")
    @MainActor
    func testDefaultHotkeysAndLocalization() {
        let suiteName = "com.idasendesk.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = DeskStore(defaults: defaults, enableHardwareAndHotkeys: false)
        #expect(store.hotkeyBinding(for: .preset1)?.displayString == "⌃⌥⌘↓")
        #expect(store.hotkeyBinding(for: .preset2)?.displayString == "⌃⌥⌘↑")
        #expect(store.hotkeyBinding(for: .toggleSitStand)?.displayString == "⌃⌥⌘D")
        #expect(store.hotkeyBinding(for: .stop)?.displayString == "⌃⌥⌘S")

        // Clearing a shortcut stays cleared across reloads
        store.setHotkeyBinding(nil, for: .stop)
        let reloaded = DeskStore(defaults: defaults, enableHardwareAndHotkeys: false)
        #expect(reloaded.hotkeyBinding(for: .stop) == nil)
        #expect(reloaded.hotkeyBinding(for: .toggleSitStand)?.displayString == "⌃⌥⌘D")

        // Reset restores all 4 built-in defaults
        reloaded.resetDefaultHotkeys()
        #expect(reloaded.hotkeyBinding(for: .stop)?.displayString == "⌃⌥⌘S")

        // Language resolution & fallback to English
        #expect(AppLanguage.system.resolve(preferredLanguages: ["sv-SE", "en-US"]) == .sv)
        #expect(AppLanguage.system.resolve(preferredLanguages: ["zh-Hant-TW", "en-US"]) == .zhHant)
        #expect(AppLanguage.system.resolve(preferredLanguages: ["zh-HK"]) == .zhHant)
        #expect(AppLanguage.system.resolve(preferredLanguages: ["zh-Hans-CN"]) == .zhHans)
        #expect(AppLanguage.system.resolve(preferredLanguages: ["en-GB"]) == .en)
        #expect(AppLanguage.system.resolve(preferredLanguages: ["ja-JP", "fr-FR"]) == .en)
        #expect(AppLanguage.sv.resolve(preferredLanguages: ["zh-Hans-CN"]) == .sv)
    }

    @MainActor
    @Test("Calibration and presets respect cm/inch unit switching and default preset names localize dynamically")
    func testUnitSyncAndPresetNameLocalization() {
        let suiteName = "work.oneman.IdasenDeskControl.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = DeskStore(defaults: defaults, enableHardwareAndHotkeys: false)

        // Switching language updates default preset names while preserving custom names
        store.appLanguage = .zhHans
        #expect(store.presets[0].name == "坐姿")
        #expect(store.presets[1].name == "站姿")
        #expect(store.presets[2].name == "预设 3")

        store.updatePreset(id: 3, name: "Coffee", heightCm: 88.0)
        store.appLanguage = .sv
        #expect(store.presets[0].name == "Sitta")
        #expect(store.presets[1].name == "Stå")
        #expect(store.presets[2].name == "Coffee")
        #expect(store.presets[3].name == "Förval 4")

        store.appLanguage = .en
        #expect(store.presets[0].name == "Sit")
        #expect(store.presets[1].name == "Stand")
        #expect(store.presets[2].name == "Coffee")
        #expect(store.presets[3].name == "Preset 4")

        // Calibration & preset validation follow heightUnit (cm vs inch)
        store.calibrationOffsetCm = 2.54
        store.heightUnit = .cm
        #expect(store.calibrationRangeDisplayText == "±10.0 cm")
        #expect(store.formatSignedOffset(cm: store.calibrationOffsetCm) == "+2.5 cm")

        store.heightUnit = .inch
        #expect(store.calibrationRangeDisplayText == "±3.9 in")
        #expect(store.formatSignedOffset(cm: store.calibrationOffsetCm) == "+1.0 in")

        // Reset calibration to 0 and check inch boundary rounding tolerance (62.0cm = 24.4in, 127.0cm = 50.0in)
        store.calibrationOffsetCm = 0.0
        if case .valid(let cm) = store.validatePresetDisplayHeight(24.4) {
            #expect(abs(cm - 62.0) < 0.05)
        } else {
            Issue.record("24.4 in should be accepted as valid minimum boundary")
        }
        if case .belowMinimum = store.validatePresetDisplayHeight(24.3) {
            // expected
        } else {
            Issue.record("24.3 in should trigger belowMinimum")
        }
        if case .valid(let cm) = store.validatePresetDisplayHeight(50.0) {
            #expect(abs(cm - 127.0) < 0.05)
        } else {
            Issue.record("50.0 in should be accepted as valid maximum boundary")
        }
        if case .aboveMaximum = store.validatePresetDisplayHeight(50.1) {
            // expected
        } else {
            Issue.record("50.1 in should trigger aboveMaximum")
        }
    }
}
