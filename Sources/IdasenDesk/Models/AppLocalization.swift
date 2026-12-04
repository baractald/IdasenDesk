import Foundation

/// 已解析的实际显示语言（支持英语、瑞典语、简体中文、繁体中文）。
enum ResolvedLanguage: String, CaseIterable, Codable, Sendable {
    case en
    case sv
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
}

/// 应用语言设置项（默认跟随系统，不支持的系统语言自动回落至英语）。
enum AppLanguage: String, CaseIterable, Codable, Identifiable, Sendable {
    case system
    case en
    case sv
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"

    var id: String { rawValue }

    func resolve(preferredLanguages: [String] = Locale.preferredLanguages) -> ResolvedLanguage {
        switch self {
        case .en: return .en
        case .sv: return .sv
        case .zhHans: return .zhHans
        case .zhHant: return .zhHant
        case .system:
            for code in preferredLanguages {
                let normalized = code.lowercased()
                if normalized.hasPrefix("zh-hant")
                    || normalized.hasPrefix("zh-tw")
                    || normalized.hasPrefix("zh-hk")
                    || normalized.hasPrefix("zh-mo") {
                    return .zhHant
                }
                if normalized.hasPrefix("zh-hans")
                    || normalized.hasPrefix("zh-cn")
                    || normalized.hasPrefix("zh-sg")
                    || normalized == "zh" {
                    return .zhHans
                }
                if normalized.hasPrefix("sv") {
                    return .sv
                }
                if normalized.hasPrefix("en") {
                    return .en
                }
            }
            return .en
        }
    }

    func optionTitle(in l10n: L10n) -> String {
        switch self {
        case .system: return l10n.languageSystem
        case .en: return "English"
        case .sv: return "Svenska"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        }
    }
}

/// 应用内全量即时多语言文案表（切换语言后无需重启，SwiftUI 立即刷新）。
struct L10n: Sendable {
    let language: ResolvedLanguage

    private func t(en: String, sv: String, hans: String, hant: String) -> String {
        switch language {
        case .en: return en
        case .sv: return sv
        case .zhHans: return hans
        case .zhHant: return hant
        }
    }

    // MARK: - Window & Tabs

    var settingsWindowTitle: String {
        t(en: "IdasenDesk Settings", sv: "IdasenDesk Inställningar", hans: "IdasenDesk 设置", hant: "IdasenDesk 設定")
    }
    var tabGeneral: String {
        t(en: "General", sv: "Allmänt", hans: "通用", hant: "一般")
    }
    var tabDevice: String {
        t(en: "Device", sv: "Enhet", hans: "设备", hant: "裝置")
    }
    var tabPresets: String {
        t(en: "Presets", sv: "Förval", hans: "预设", hant: "預設")
    }
    var tabShortcuts: String {
        t(en: "Shortcuts", sv: "Kortkommandon", hans: "快捷键", hant: "快捷鍵")
    }
    var tabAbout: String {
        t(en: "About", sv: "Om", hans: "关于", hant: "關於")
    }

    // MARK: - Connection & Movement States

    func bluetoothUnavailableReason(_ reason: BluetoothUnavailableReason) -> String {
        switch reason {
        case .poweredOff:
            return t(en: "Bluetooth is turned off", sv: "Bluetooth är avstängt", hans: "蓝牙已关闭", hant: "藍牙已關閉")
        case .unauthorized:
            return t(en: "Bluetooth permission not granted", sv: "Bluetooth-behörighet saknas", hans: "未授予蓝牙权限", hant: "未授予藍牙權限")
        case .unsupported:
            return t(en: "Bluetooth LE is not supported", sv: "Bluetooth LE stöds inte", hans: "设备不支持低功耗蓝牙", hant: "裝置不支援低功耗藍牙")
        case .resetting:
            return t(en: "Bluetooth is resetting", sv: "Bluetooth återställs", hans: "蓝牙正在重置", hant: "藍牙正在重設")
        case .unknown:
            return t(en: "Unknown Bluetooth state", sv: "Okänd Bluetooth-status", hans: "未知状态", hant: "未知狀態")
        }
    }

    func connectionDisplayText(_ state: DeskConnectionState) -> String {
        switch state {
        case .bluetoothUnavailable(let reason):
            return t(
                en: "Bluetooth unavailable: \(bluetoothUnavailableReason(reason))",
                sv: "Bluetooth ej tillgängligt: \(bluetoothUnavailableReason(reason))",
                hans: "蓝牙不可用：\(bluetoothUnavailableReason(reason))",
                hant: "藍牙不可用：\(bluetoothUnavailableReason(reason))"
            )
        case .disconnected:
            return t(en: "Not Connected", sv: "Ej ansluten", hans: "未连接", hant: "未連線")
        case .scanning:
            return t(en: "Scanning…", sv: "Söker…", hans: "正在扫描设备…", hant: "正在掃描裝置…")
        case .connecting(let name):
            return t(en: "Connecting to \(name)…", sv: "Ansluter till \(name)…", hans: "正在连接 \(name)…", hant: "正在連線至 \(name)…")
        case .connected(let name):
            return t(en: "Connected to \(name)", sv: "Ansluten till \(name)", hans: "已连接 \(name)", hant: "已連線 \(name)")
        }
    }

    func safetyAbortReason(_ reason: SafetyAbortReason) -> String {
        switch reason {
        case .obstructedOrManualIntervention:
            return t(
                en: "Obstruction or manual paddle touch detected. Stopped safely.",
                sv: "Hinder eller manuell knapptryckning upptäcktes. Stoppad.",
                hans: "检测到遇阻或人工拨片介入，已自动停止",
                hant: "偵測到阻擋或手動撥片介入，已自動停止"
            )
        case .timeout:
            return t(
                en: "Movement timed out. Stopped safely.",
                sv: "Rörelsen tog för lång tid. Stoppad.",
                hans: "升降超时，已安全停止",
                hant: "升降逾時，已安全停止"
            )
        }
    }

    // MARK: - Popover Header & Controls

    var headerSearchingTitle: String {
        t(en: "Searching for Desk", sv: "Söker efter skrivbord", hans: "正在搜索升降桌", hant: "正在搜尋升降桌")
    }
    var headerBluetoothUnavailableTitle: String {
        t(en: "Bluetooth Unavailable", sv: "Bluetooth ej tillgängligt", hans: "蓝牙不可用", hant: "藍牙不可用")
    }
    var subtitleMockConnected: String {
        t(en: "Mock controller active", sv: "Simulerad styrenhet aktiv", hans: "模拟控制器已连接", hant: "模擬控制器已連線")
    }
    var subtitleBleConnected: String {
        t(en: "Bluetooth LE connected", sv: "Bluetooth LE ansluten", hans: "蓝牙低功耗已连接", hant: "低功耗藍牙已連線")
    }
    var subtitleConnecting: String {
        t(en: "Establishing secure link…", sv: "Upprättar säker anslutning…", hans: "正在建立安全连接…", hant: "正在建立安全連線…")
    }
    var subtitleScanning: String {
        t(en: "Looking for IKEA IDÅSEN…", sv: "Letar efter IKEA IDÅSEN…", hans: "正在寻找 IKEA IDÅSEN…", hant: "正在尋找 IKEA IDÅSEN…")
    }
    var subtitleOpenSettingsToPair: String {
        t(en: "Open Settings to scan & pair", sv: "Öppna Inställningar för att para", hans: "点击设置扫描配对", hant: "點擊設定掃描配對")
    }
    var subtitleDisconnected: String {
        t(en: "Desk disconnected", sv: "Skrivbord frånkopplat", hans: "设备未连接", hant: "裝置未連線")
    }
    var openSettingsHelp: String {
        t(en: "Open Settings", sv: "Öppna Inställningar", hans: "打开设置", hant: "開啟設定")
    }

    var pillReady: String {
        t(en: "Ready", sv: "Redo", hans: "已就绪", hant: "已就緒")
    }
    var pillDisconnected: String {
        t(en: "Offline", sv: "Frånkopplad", hans: "未连接", hant: "未連線")
    }
    func pillMovingTo(_ heightText: String) -> String {
        t(en: "To \(heightText)", sv: "Till \(heightText)", hans: "前往 \(heightText)", hant: "前往 \(heightText)")
    }
    var pillMovingUp: String {
        t(en: "Moving Up", sv: "Höjer", hans: "上升中", hant: "上升中")
    }
    var pillMovingDown: String {
        t(en: "Moving Down", sv: "Sänker", hans: "下降中", hant: "下降中")
    }
    var pillSafetyStop: String {
        t(en: "Safety Stop", sv: "Säkerhetsstopp", hans: "安全中止", hant: "安全中止")
    }

    var sectionHeightPresets: String {
        t(en: "Height Presets", sv: "Höjdförval", hans: "高度预设", hant: "高度預設")
    }
    var rightClickToSaveHint: String {
        t(en: "Right-click to save", sv: "Högerklicka för att spara", hans: "右键保存当前高度", hant: "右鍵儲存目前高度")
    }
    func saveCurrentHeightToPreset(_ name: String) -> String {
        t(
            en: "Save current height to \"\(name)\"",
            sv: "Spara nuvarande höjd till ”\(name)”",
            hans: "将当前高度保存到「\(name)」",
            hant: "將目前高度儲存至「\(name)」"
        )
    }

    var buttonUp: String {
        t(en: "Up", sv: "Upp", hans: "上升", hant: "上升")
    }
    var buttonDown: String {
        t(en: "Down", sv: "Ner", hans: "下降", hant: "下降")
    }
    var buttonStop: String {
        t(en: "Stop", sv: "Stopp", hans: "停止", hant: "停止")
    }
    var sitStandDefaultTitle: String {
        t(en: "Smart Sit / Stand Toggle", sv: "Växla Sitta / Stå", hans: "坐 / 站智能切换", hant: "坐 / 站智慧切換")
    }
    func switchToPreset(_ name: String, heightText: String) -> String {
        t(
            en: "Switch to \(name) · \(heightText)",
            sv: "Byt till \(name) · \(heightText)",
            hans: "切换到「\(name)」· \(heightText)",
            hant: "切換至「\(name)」· \(heightText)"
        )
    }

    var buttonScanNearby: String {
        t(en: "Scan for Desks…", sv: "Sök skrivbord…", hans: "扫描附近升降桌…", hant: "掃描附近升降桌…")
    }
    var buttonReconnect: String {
        t(en: "Reconnect", sv: "Återanslut", hans: "重新连接", hant: "重新連線")
    }
    var buttonQuit: String {
        t(en: "Quit", sv: "Avsluta", hans: "退出", hant: "結束")
    }

    // MARK: - Default Preset Names & Actions

    static func allDefaultPresetNames(forId id: Int) -> Set<String> {
        var names = Set(ResolvedLanguage.allCases.map { L10n(language: $0).defaultPresetName(id: id) })
        // 兼容历史命名
        if id == 1 { names.insert("Sitt") }
        if id == 3 { names.insert("Läge 3") }
        if id == 4 { names.insert("Läge 4") }
        return names
    }

    static func isDefaultPresetName(_ name: String, forId id: Int) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || allDefaultPresetNames(forId: id).contains(trimmed)
    }

    func defaultPresetName(id: Int) -> String {
        switch id {
        case 1: return t(en: "Sit", sv: "Sitta", hans: "坐姿", hant: "坐姿")
        case 2: return t(en: "Stand", sv: "Stå", hans: "站姿", hant: "站姿")
        case 3: return t(en: "Preset 3", sv: "Förval 3", hans: "预设 3", hant: "預設 3")
        case 4: return t(en: "Preset 4", sv: "Förval 4", hans: "预设 4", hant: "預設 4")
        default: return t(en: "Preset \(id)", sv: "Förval \(id)", hans: "预设 \(id)", hant: "預設 \(id)")
        }
    }

    func hotkeyActionTitle(_ action: HotkeyAction) -> String {
        switch action {
        case .preset1: return t(en: "Preset 1 (Sit)", sv: "Förval 1 (Sitta)", hans: "预设 1（坐姿）", hant: "預設 1（坐姿）")
        case .preset2: return t(en: "Preset 2 (Stand)", sv: "Förval 2 (Stå)", hans: "预设 2（站姿）", hant: "預設 2（站姿）")
        case .preset3: return t(en: "Preset 3", sv: "Förval 3", hans: "预设 3", hant: "預設 3")
        case .preset4: return t(en: "Preset 4", sv: "Förval 4", hans: "预设 4", hant: "預設 4")
        case .toggleSitStand: return t(en: "Smart Sit / Stand Toggle", sv: "Växla Sitta / Stå", hans: "坐 / 站智能切换", hant: "坐 / 站智慧切換")
        case .stop: return t(en: "Emergency Stop", sv: "Nödstopp", hans: "紧急停止", hant: "緊急停止")
        }
    }

    func heightUnitName(_ unit: HeightUnit) -> String {
        switch unit {
        case .cm: return t(en: "Centimeters (cm)", sv: "Centimeter (cm)", hans: "厘米 (cm)", hant: "公分 (cm)")
        case .inch: return t(en: "Inches (in)", sv: "Tum (in)", hans: "英寸 (in)", hant: "英吋 (in)")
        }
    }

    func menuBarModeName(_ mode: MenuBarDisplayMode) -> String {
        switch mode {
        case .iconAndHeight: return t(en: "Icon + Live Height", sv: "Ikon + aktuell höjd", hans: "图标 + 实时高度", hant: "圖示 + 即時高度")
        case .iconOnly: return t(en: "Icon Only", sv: "Endast ikon", hans: "仅显示图标", hant: "僅顯示圖示")
        }
    }

    // MARK: - General Settings

    var sectionDisplay: String {
        t(en: "Display", sv: "Visning", hans: "显示", hant: "顯示")
    }
    var labelLanguage: String {
        t(en: "Language", sv: "Språk", hans: "语言", hant: "語言")
    }
    var languageSystem: String {
        t(en: "Follow System", sv: "Följ systemet", hans: "跟随系统", hant: "跟隨系統")
    }
    var labelHeightUnit: String {
        t(en: "Height Unit", sv: "Höjdenhet", hans: "高度单位", hant: "高度單位")
    }
    var labelMenuBarDisplay: String {
        t(en: "Menu Bar", sv: "Menyrad", hans: "菜单栏显示", hant: "選單列顯示")
    }
    func sectionCalibration(rangeText: String) -> String {
        t(
            en: "Desktop Thickness Calibration (\(rangeText))",
            sv: "Höjdkalibrering (\(rangeText))",
            hans: "桌面厚度校准（\(rangeText)）",
            hant: "桌面厚度校準（\(rangeText)）"
        )
    }
    var labelCalibrationOffset: String {
        t(en: "Calibration Offset", sv: "Kalibreringsjustering", hans: "校准偏移量", hant: "校準偏移量")
    }
    func currentDisplayedHeight(_ heightText: String) -> String {
        t(
            en: "Displayed height: \(heightText)",
            sv: "Visad höjd: \(heightText)",
            hans: "当前显示高度：\(heightText)",
            hant: "目前顯示高度：\(heightText)"
        )
    }
    var calibrationConnectHint: String {
        t(
            en: "Connect your desk to match displayed height with a tape measure.",
            sv: "Anslut skrivbordet för att stämma av höjden med måttband.",
            hans: "连接设备后可实时比对桌面卷尺实测高度。",
            hant: "連線裝置後可即時比對桌面捲尺實測高度。"
        )
    }
    var buttonResetZero: String {
        t(en: "Reset to 0", sv: "Återställ till 0", hans: "重置为 0", hant: "重設為 0")
    }
    var sectionSystem: String {
        t(en: "System", sv: "System", hans: "系统", hant: "系統")
    }
    var toggleLaunchAtLogin: String {
        t(en: "Launch at Login", sv: "Starta vid inloggning", hans: "登录时自动启动", hant: "登入時自動啟動")
    }
    func launchAtLoginErrorText(_ detail: String) -> String {
        t(
            en: "Could not update Launch at Login (launch from .app bundle): \(detail)",
            sv: "Kunde inte uppdatera autostart (kör från .app-paketet): \(detail)",
            hans: "无法更新开机自启（请从 .app Bundle 运行）：\(detail)",
            hant: "無法更新開機自啟（請從 .app 套件執行）：\(detail)"
        )
    }

    // MARK: - Device Settings

    var sectionDebugMode: String {
        t(en: "Simulation", sv: "Simulering", hans: "调试模式", hant: "除錯模式")
    }
    var toggleMockModeTitle: String {
        t(en: "Mock Mode", sv: "Simuleringsläge", hans: "Mock 模拟模式", hant: "Mock 模擬模式")
    }
    var toggleMockModeSubtitle: String {
        t(
            en: "Test controls and global shortcuts without a physical desk",
            sv: "Testa kontroller och kortkommandon utan fysiskt skrivbord",
            hans: "无需连接实体升降桌即可测试面板与全局快捷键",
            hant: "無需連線實體升降桌即可測試面板與全域快捷鍵"
        )
    }
    var sectionConnection: String {
        t(en: "Connection", sv: "Anslutning", hans: "设备连接", hant: "裝置連線")
    }
    var labelStatus: String {
        t(en: "Status", sv: "Status", hans: "连接状态", hant: "連線狀態")
    }
    var labelSavedDevice: String {
        t(en: "Paired Desk", sv: "Parat skrivbord", hans: "已绑定设备", hant: "已綁定裝置")
    }
    var buttonStopScan: String {
        t(en: "Stop Scanning", sv: "Stoppa sökning", hans: "停止扫描", hant: "停止掃描")
    }
    var buttonStartScan: String {
        t(en: "Scan for Desks", sv: "Sök skrivbord", hans: "扫描升降桌", hant: "掃描升降桌")
    }
    var buttonDisconnect: String {
        t(en: "Disconnect", sv: "Koppla från", hans: "断开连接", hant: "中斷連線")
    }
    var buttonReconnectSaved: String {
        t(en: "Reconnect", sv: "Återanslut", hans: "重连设备", hant: "重新連線")
    }
    var buttonForgetDevice: String {
        t(en: "Forget Desk", sv: "Glöm enhet", hans: "清除配对记录", hant: "清除配對記錄")
    }
    var sectionNearbyDevices: String {
        t(en: "Nearby Devices", sv: "Enheter i närheten", hans: "附近的设备", hant: "附近的裝置")
    }
    var emptyScanningText: String {
        t(en: "Searching for nearby IKEA IDÅSEN desks…", sv: "Söker efter IKEA IDÅSEN i närheten…", hans: "正在搜索附近的 IKEA IDÅSEN 控制器…", hant: "正在搜尋附近的 IKEA IDÅSEN 控制器…")
    }
    var emptyIdleScanText: String {
        t(en: "Click \"Scan for Desks\" above to find your desk.", sv: "Klicka på ”Sök skrivbord” ovan för att hitta skrivbordet.", hans: "点击上方「扫描升降桌」搜索附近设备。", hant: "點擊上方「掃描升降桌」搜尋附近裝置。")
    }
    func signalStrengthText(_ rssi: Int) -> String {
        t(en: "Signal \(rssi) dBm", sv: "Signal \(rssi) dBm", hans: "信号强度 \(rssi) dBm", hant: "訊號強度 \(rssi) dBm")
    }
    var badgeConnected: String {
        t(en: "Connected", sv: "Ansluten", hans: "已连接", hant: "已連線")
    }
    var buttonConnect: String {
        t(en: "Connect", sv: "Anslut", hans: "连接", hant: "連線")
    }
    var devicePairingFooter: String {
        t(
            en: "First-time pairing: hold the small Bluetooth button on the under-desk control box for 2–3 seconds until the LED blinks blue, then scan and click Connect.",
            sv: "Första parkoppling: håll in Bluetooth-knappen på styrenheten under bordet i 2–3 sekunder tills lampan blinkar blått, sök och klicka sedan på Anslut.",
            hans: "首次配对：长按桌下控制盒侧面的蓝牙按键 2–3 秒至蓝灯闪烁，\n点击上方「扫描升降桌」并连接，在系统弹窗中确认配对即可。",
            hant: "首次配對：長按桌下控制盒側面的藍牙按鍵 2–3 秒至藍燈閃爍，\n點擊上方「掃描升降桌」並連線，在系統彈窗中確認配對即可。"
        )
    }

    // MARK: - Presets Settings

    var sectionPresetsHeader: String {
        t(en: "Height Presets (4 Slots)", sv: "Höjdförval (4 platser)", hans: "高度预设（共 4 组）", hant: "高度預設（共 4 組）")
    }
    func presetsFooter(minText: String, maxText: String, unitSymbol: String) -> String {
        t(
            en: "Valid range: \(minText) – \(maxText) \(unitSymbol) (mechanical desk limits).\nPresets #1 and #2 power Smart Sit/Stand Toggle; you can also right-click any preset tile in the menu bar popover to save the current height.",
            sv: "Giltigt intervall: \(minText) – \(maxText) \(unitSymbol) (skrivbordets mekaniska gränser).\nFörval #1 och #2 används för Sitta/Stå-växling. Du kan även högerklicka på ett förval i menyraden för att spara aktuell höjd.",
            hans: "可设置范围：\(minText) – \(maxText) \(unitSymbol)（受升降桌机械行程限制）。\n预设 #1 与 #2 用于「坐 / 站智能切换」；也可在菜单栏面板中右键预设卡片快速保存当前高度。",
            hant: "可設定範圍：\(minText) – \(maxText) \(unitSymbol)（受升降桌機械行程限制）。\n預設 #1 與 #2 用於「坐 / 站智慧切換」；也可在選單列面板中右鍵預設卡片快速儲存目前高度。"
        )
    }
    var buttonResetDefaultPresets: String {
        t(en: "Reset Default Presets", sv: "Återställ standardförval", hans: "恢复默认预设高度", hant: "恢復預設高度")
    }
    var placeholderPresetName: String {
        t(en: "Name", sv: "Namn", hans: "名称", hant: "名稱")
    }
    var placeholderHeight: String {
        t(en: "Height", sv: "Höjd", hans: "高度", hant: "高度")
    }
    var buttonSetCurrent: String {
        t(en: "Use Current", sv: "Använd nu", hans: "设为当前", hant: "設為目前")
    }
    func warningInvalidNumber(minText: String, maxText: String, unitSymbol: String) -> String {
        t(
            en: "Enter a valid number (\(minText) – \(maxText) \(unitSymbol))",
            sv: "Ange ett giltigt tal (\(minText) – \(maxText) \(unitSymbol))",
            hans: "请输入有效数字（\(minText) – \(maxText) \(unitSymbol)）",
            hant: "請輸入有效數字（\(minText) – \(maxText) \(unitSymbol)）"
        )
    }
    func warningBelowMin(_ minText: String, unitSymbol: String) -> String {
        t(
            en: "Below minimum desk limit (\(minText) \(unitSymbol)). Clamped to \(minText) \(unitSymbol).",
            sv: "Under skrivbordets lägsta gräns (\(minText) \(unitSymbol)). Begränsad till \(minText) \(unitSymbol).",
            hans: "低于升降桌最低极限 \(minText) \(unitSymbol)，已限制为最低高度",
            hant: "低於升降桌最低極限 \(minText) \(unitSymbol)，已限制為最低高度"
        )
    }
    func warningAboveMax(_ maxText: String, unitSymbol: String) -> String {
        t(
            en: "Above maximum desk limit (\(maxText) \(unitSymbol)). Clamped to \(maxText) \(unitSymbol).",
            sv: "Över skrivbordets högsta gräns (\(maxText) \(unitSymbol)). Begränsad till \(maxText) \(unitSymbol).",
            hans: "超过升降桌最高极限 \(maxText) \(unitSymbol)，已限制为最高高度",
            hant: "超過升降桌最高極限 \(maxText) \(unitSymbol)，已限制為最高高度"
        )
    }

    // MARK: - Shortcuts Settings

    var sectionGlobalShortcuts: String {
        t(en: "Global Shortcuts", sv: "Globala kortkommandon", hans: "全局快捷键", hant: "全域快捷鍵")
    }
    var shortcutsFooter: String {
        t(
            en: "Click a shortcut button and press your key combination (Esc cancels, Delete clears).\nUses native macOS hotkey registration — no Accessibility permission required.",
            sv: "Klicka på en knapp och tryck din tangentkombination (Esc avbryter, Backsteg rensar).\nAnvänder macOS inbyggda kortkommandon utan behov av hjälpmedelsbehörighet.",
            hans: "点击录制按钮后按下组合键（按 Esc 取消、按 Delete 清除）。\n使用 macOS 原生系统热键接口，无需授予「辅助功能」权限。",
            hant: "點擊錄製按鈕後按下組合鍵（按 Esc 取消、按 Delete 清除）。\n使用 macOS 原生系統熱鍵介面，無需授予「輔助使用」權限。"
        )
    }
    var buttonResetDefaultShortcuts: String {
        t(en: "Reset Default Shortcuts", sv: "Återställ standardkortkommandon", hans: "恢复默认快捷键", hant: "恢復預設快捷鍵")
    }
    var recorderPressKeys: String {
        t(en: "Press keys…", sv: "Tryck tangenter…", hans: "按下快捷键…", hant: "按下快捷鍵…")
    }
    var recorderClickToRecord: String {
        t(en: "Record", sv: "Spela in", hans: "点击录制", hant: "點擊錄製")
    }
    var recorderClearHelp: String {
        t(en: "Clear shortcut", sv: "Rensa kortkommando", hans: "清除快捷键", hant: "清除快捷鍵")
    }

    // MARK: - About Settings

    func versionLabel(_ version: String) -> String {
        t(en: "Version \(version)", sv: "Version \(version)", hans: "版本 \(version)", hant: "版本 \(version)")
    }
    var sectionProjectInfo: String {
        t(en: "Project", sv: "Projekt", hans: "项目信息", hant: "專案資訊")
    }
    var labelHomepage: String {
        t(en: "Homepage", sv: "Hemsida", hans: "产品主页", hant: "產品主頁")
    }
    var labelLicense: String {
        t(en: "License", sv: "Licens", hans: "开源协议", hant: "開源授權")
    }
    var sectionSupport: String {
        t(en: "Support", sv: "Stöd", hans: "支持与赞助", hant: "支持與贊助")
    }
    var sponsorTitle: String {
        t(en: "Enjoying IdasenDesk?", sv: "Gillar du IdasenDesk?", hans: "喜欢 IdasenDesk？", hant: "喜歡 IdasenDesk？")
    }
    var sponsorSubtitle: String {
        t(
            en: "If it makes your workday smoother, consider buying the author a coffee",
            sv: "Om den gör din arbetsdag smidigare får du gärna bjuda på en kaffe",
            hans: "如果它提升了你的日常办公体验，欢迎请作者喝杯咖啡",
            hant: "如果它提升了你的日常辦公體驗，歡迎請作者喝杯咖啡"
        )
    }
}
