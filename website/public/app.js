(() => {
  const MIN_CM = 62.0;
  const MAX_CM = 127.0;
  const SIT_CM = 73.0;
  const STAND_CM = 110.0;
  const SPEED_CM_PER_SEC = 18.0;
  const THEME_STORAGE_KEY = "color-scheme";
  const LANG_STORAGE_KEY = "idasen-lang";

  const I18N = {
    en: {
      htmlLang: "en",
      pageTitle: "IdasenDesk · Native macOS Menu Bar Remote for IKEA IDÅSEN",
      pageDescription:
        "A lightweight native macOS menu bar controller for IKEA IDÅSEN standing desks with instant presets, zero-permission global shortcuts, and obstruction safety.",
      skipLink: "Skip to main content",
      brandHomeAria: "IdasenDesk home",
      navPrimaryAria: "Primary",
      navPreview: "Preview",
      navShortcuts: "Shortcuts",
      navSafety: "Safety",
      navInstall: "Install",
      navSupport: "Support",
      languageLabel: "Language",
      themeLabel: "Appearance",
      themeSystemDark: "System (Dark)",
      themeSystemLight: "System (Light)",
      themeLight: "Light",
      themeDark: "Dark",
      heroTitle: "Your IDÅSEN desk, right in the menu bar.",
      heroLead:
        "Native macOS Bluetooth control with instant presets, zero-permission global hotkeys, and everyday obstruction safety.",
      downloadCta: "Download for macOS",
      heroMeta: "Version 1.0.4 · macOS 14+ Apple Silicon · Apple Notarized · GPL-3.0",
      stageAria: "Interactive IdasenDesk macOS menu bar and desk simulator",
      mbFinder: "Finder",
      mbFile: "File",
      mbEdit: "Edit",
      mbView: "View",
      mbClock: "Thu 10:24",
      canvasLabel: "Interactive elevation preview",
      unitAria: "Height unit",
      unitInch: "inch",
      deskSvgAria: "Animated IKEA IDÅSEN standing desk elevation diagram",
      popoverAria: "Menu bar control panel simulator",
      presetsAria: "Desk height presets",
      presetSit: "Sit",
      presetStand: "Stand",
      preset3: "Preset 3",
      preset4: "Preset 4",
      btnUp: "▲ Up",
      btnStop: "Stop",
      btnDown: "▼ Down",
      stateMovingUp: "Moving up",
      stateMovingDown: "Moving down",
      stateGoingTo: (val) => `Going to ${val}`,
      stateReady: "Ready",
      statusMoving: "Adjusting desk height",
      statusConnected: "Bluetooth connected",
      toggleToStand: (val) => `Switch to Stand · ${val}`,
      toggleToSit: (val) => `Switch to Sit · ${val}`,
      shortcutsHeading: "Global shortcuts without Accessibility permissions",
      shortcutsBody1:
        "Most macOS hotkey utilities ask for broad Accessibility access that can observe every keystroke on your Mac. IdasenDesk uses native macOS hotkey registration, responding instantaneously from full-screen apps without requesting Accessibility permissions.",
      shortcutsBody2:
        "All four shortcuts work right out of the box and can be customized or cleared anytime in Settings. Click any row on the right to drive the interactive preview above.",
      scStandTitle: "Move to Stand preset",
      scStandNote: "Raises desk to your standing height",
      scSitTitle: "Move to Sit preset",
      scSitNote: "Lowers desk back to seated height",
      scToggleTitle: "Smart Sit / Stand toggle",
      scToggleNote: "Automatically moves toward the farther posture",
      scStopTitle: "Emergency stop",
      scStopNote: "Immediately halts active movement",
      safetyHeading: "Designed for everyday desk safety",
      safetyLead:
        "Built specifically for IKEA IDÅSEN motorized desks so automated height changes feel calm, accurate, and always under your control.",
      safety1Title: "Stops on resistance",
      safety1Body:
        "Automatically halts movement if the desk encounters an obstacle or someone touches the physical under-desk paddle.",
      safety2Title: "Smooth target arrival",
      safety2Body:
        "Continuously tracks live desk elevation while moving and stops cleanly right at your saved preset height.",
      safety3Title: "Wakes up with your Mac",
      safety3Body:
        "Reconnects silently in the background after macOS sleep or restart, with no manual re-pairing needed.",
      safety4Title: "Calibrated to your desktop",
      safety4Body:
        "Adjust height offset within ±10.0 cm to match your tabletop thickness, and switch freely between cm and inches.",
      installHeading: "Install and pair in three steps",
      step1Title: "Download and drag to Applications",
      step1Body:
        "Open the Apple-notarized IdasenDesk disk image, drag IdasenDesk.app into Applications, and launch it. Offline Gatekeeper tickets are stapled into both the DMG and app bundle.",
      step2Title: "Enter Bluetooth pairing mode",
      step2Body:
        "Press and hold the small Bluetooth button on the side of your under-desk control box for 2 to 3 seconds until the indicator LED begins blinking blue.",
      step3Title: "Scan, pair, and set your presets",
      step3Body:
        "Open Settings from the menu bar, scan for your desk, and confirm the macOS Bluetooth pairing prompt. Your desk reconnects automatically on future logins and wake events.",
      supportHeading: "Open source, built independently by oneman.work",
      supportBody:
        "IdasenDesk is free software released under GNU GPL v3.0 with no accounts, analytics, or subscriptions. If it makes your daily sit-stand rhythm smoother, consider buying the author a coffee.",
      sponsorCta: "Buy Me a Coffee",
      footerByPrefix: "IdasenDesk by",
      footerDownload: "Download v1.0.4",
      footerSponsor: "Sponsor"
    },
    sv: {
      htmlLang: "sv",
      pageTitle: "IdasenDesk · Menyradskontroll för IKEA IDÅSEN på macOS",
      pageDescription:
        "En lättviktig och nativ macOS-menyradskontroll för IKEA IDÅSEN höj- och sänkbara skrivbord med snabbval, globala kortkommandon utan hjälpmedelsbehörighet och klämskydd.",
      skipLink: "Hoppa till huvudinnehåll",
      brandHomeAria: "IdasenDesk startsida",
      navPrimaryAria: "Huvudnavigering",
      navPreview: "Förhandsvisning",
      navShortcuts: "Kortkommandon",
      navSafety: "Säkerhet",
      navInstall: "Installation",
      navSupport: "Stöd",
      languageLabel: "Språk",
      themeLabel: "Utseende",
      themeSystemDark: "System (Mörkt)",
      themeSystemLight: "System (Ljust)",
      themeLight: "Ljust",
      themeDark: "Mörkt",
      heroTitle: "Ditt IDÅSEN-skrivbord, direkt i menyraden.",
      heroLead:
        "Nativ Bluetooth-styrning för macOS med snabba höjdval, globala kortkommandon utan hjälpmedelsbehörighet och tryggt hinderstopp.",
      downloadCta: "Ladda ner för macOS",
      heroMeta: "Version 1.0.4 · macOS 14+ Apple Silicon · Apple-notariserad · GPL-3.0",
      stageAria: "Interaktiv simulator för IdasenDesk i macOS-menyraden",
      mbFinder: "Finder",
      mbFile: "Arkiv",
      mbEdit: "Redigera",
      mbView: "Innehåll",
      mbClock: "Tor 10:24",
      canvasLabel: "Interaktiv höjdförhandsvisning",
      unitAria: "Höjdenhet",
      unitInch: "tum",
      deskSvgAria: "Animerad höjdskiss av IKEA IDÅSEN skrivbord",
      popoverAria: "Simulator för kontrollpanel i menyraden",
      presetsAria: "Sparade höjdlägen",
      presetSit: "Sitt",
      presetStand: "Stå",
      preset3: "Läge 3",
      preset4: "Läge 4",
      btnUp: "▲ Upp",
      btnStop: "Stoppa",
      btnDown: "▼ Ner",
      stateMovingUp: "Höjer",
      stateMovingDown: "Sänker",
      stateGoingTo: (val) => `Går till ${val}`,
      stateReady: "Redo",
      statusMoving: "Justerar skrivbordshöjd",
      statusConnected: "Bluetooth ansluten",
      toggleToStand: (val) => `Växla till Stå · ${val}`,
      toggleToSit: (val) => `Växla till Sitt · ${val}`,
      shortcutsHeading: "Globala kortkommandon utan hjälpmedelsbehörighet",
      shortcutsBody1:
        "De flesta genvägsappar för macOS kräver bred Hjälpmedel-åtkomst som kan läsa alla tangenttryckningar. IdasenDesk använder macOS inbyggda registrering av globala kortkommandon och svarar direkt även i helskärmsläge, helt utan hjälpmedelsbehörighet.",
      shortcutsBody2:
        "Alla fyra kortkommandon fungerar direkt efter installation och kan ändras eller rensas i Inställningar. Klicka på en rad till höger för att testa i förhandsvisningen ovan.",
      scStandTitle: "Gå till Stå-läge",
      scStandNote: "Höjer bordet till din stående arbetshöjd",
      scSitTitle: "Gå till Sitt-läge",
      scSitNote: "Sänker bordet tillbaka till sitthöjd",
      scToggleTitle: "Smart Sitt / Stå-växling",
      scToggleNote: "Flyttar automatiskt mot den andra positionen",
      scStopTitle: "Nödstopp",
      scStopNote: "Avbryter pågående rörelse omedelbart",
      safetyHeading: "Byggd för trygg vardagsanvändning",
      safetyLead:
        "Skapad specifikt för IKEA IDÅSEN så att automatiska höjdjusteringar alltid känns mjuka, exakta och under din fulla kontroll.",
      safety1Title: "Stannar vid motstånd",
      safety1Body:
        "Stoppar omedelbart om skrivbordet stöter på ett hinder eller om någon använder den fysiska knappen under bordsskivan.",
      safety2Title: "Exakt och mjuk ankomst",
      safety2Body:
        "Följer skrivbordets faktiska höjd i realtid under rörelse och stannar prydligt på ditt sparade höjdval.",
      safety3Title: "Vaknar med din Mac",
      safety3Body:
        "Återansluter tyst i bakgrunden efter viloläge eller omstart utan att du behöver parkoppla igen.",
      safety4Title: "Kalibrerad efter din bordsskiva",
      safety4Body:
        "Justera höjdoffset inom ±10,0 cm efter bordsskivans tjocklek och växla fritt mellan cm och tum.",
      installHeading: "Installera och parkoppla i tre steg",
      step1Title: "Ladda ner och dra till Program",
      step1Body:
        "Öppna den Apple-notariserade DMG-avbilden, dra IdasenDesk.app till Program och starta appen. Offline-biljetter för Gatekeeper är inbakade i både DMG-filen och appen.",
      step2Title: "Aktivera Bluetooth-parkoppling",
      step2Body:
        "Håll in den lilla Bluetooth-knappen på sidan av kontrollboxen under skrivbordet i 2 till 3 sekunder tills indikatorlampan blinkar blått.",
      step3Title: "Skanna, parkoppla och spara lägen",
      step3Body:
        "Öppna Inställningar från menyraden, sök efter ditt bord och bekräfta macOS Bluetooth-parkoppling. Därefter ansluts skrivbordet automatiskt.",
      supportHeading: "Öppen källkod, oberoende byggd av oneman.work",
      supportBody:
        "IdasenDesk är fri programvara under GNU GPL v3.0 utan konton, spårning eller prenumerationer. Om appen gör din arbetsdag skönare får du gärna bjuda på en kaffe.",
      sponsorCta: "Bjud på en kaffe",
      footerByPrefix: "IdasenDesk av",
      footerDownload: "Ladda ner v1.0.4",
      footerSponsor: "Sponsra"
    },
    "zh-Hans": {
      htmlLang: "zh-Hans",
      pageTitle: "IdasenDesk · 宜家 IDÅSEN 升降桌 macOS 原生菜单栏遥控器",
      pageDescription:
        "专为宜家 IKEA IDÅSEN 电动升降桌打造的 macOS 原生菜单栏控制应用，支持预设高度、免辅助功能权限的全局快捷键与遇阻安全停机。",
      skipLink: "跳至主要内容",
      brandHomeAria: "IdasenDesk 首页",
      navPrimaryAria: "主导航",
      navPreview: "交互预览",
      navShortcuts: "快捷键",
      navSafety: "安全保护",
      navInstall: "安装步骤",
      navSupport: "支持作者",
      languageLabel: "界面语言",
      themeLabel: "外观主题",
      themeSystemDark: "跟随系统（深色）",
      themeSystemLight: "跟随系统（浅色）",
      themeLight: "浅色",
      themeDark: "深色",
      heroTitle: "菜单栏里，一键掌控你的 IDÅSEN 升降桌。",
      heroLead:
        "原生 macOS 蓝牙控制，出厂内置全局快捷键且无需辅助功能权限，内置遇阻与手动拨片安全停机保护。",
      downloadCta: "下载 macOS 版",
      heroMeta: "版本 1.0.4 · macOS 14+ Apple Silicon · Apple 公证 · GPL-3.0",
      stageAria: "IdasenDesk macOS 菜单栏与升降桌交互模拟器",
      mbFinder: "访达",
      mbFile: "文件",
      mbEdit: "编辑",
      mbView: "显示",
      mbClock: "周四 10:24",
      canvasLabel: "交互式高度预览",
      unitAria: "高度单位",
      unitInch: "英寸",
      deskSvgAria: "宜家 IDÅSEN 电动升降桌动态高度示意图",
      popoverAria: "菜单栏控制面板模拟器",
      presetsAria: "桌面预设高度",
      presetSit: "坐姿",
      presetStand: "站姿",
      preset3: "预设 3",
      preset4: "预设 4",
      btnUp: "▲ 上升",
      btnStop: "停止",
      btnDown: "▼ 下降",
      stateMovingUp: "正在上升",
      stateMovingDown: "正在下降",
      stateGoingTo: (val) => `正在前往 ${val}`,
      stateReady: "就绪",
      statusMoving: "正在调整桌面高度",
      statusConnected: "蓝牙已连接",
      toggleToStand: (val) => `一键切换至 站姿 · ${val}`,
      toggleToSit: (val) => `一键切换至 坐姿 · ${val}`,
      shortcutsHeading: "无需“辅助功能”权限的全局快捷键",
      shortcutsBody1:
        "许多 macOS 快捷键工具会要求授予宽泛的“辅助功能”权限。IdasenDesk 采用 macOS 原生系统级热键注册机制，无需任何辅助功能授权，即使在全屏应用中也能即时响应。",
      shortcutsBody2:
        "全部四组常用快捷键出厂默认开启，也可随时在设置中重新录制或清除。点击右侧任意一行即可驱动上方升降桌预览。",
      scStandTitle: "前往站姿预设",
      scStandNote: "将桌面升至你的站姿办公高度",
      scSitTitle: "前往坐姿预设",
      scSitNote: "将桌面降回日常坐姿高度",
      scToggleTitle: "智能坐/站一键切换",
      scToggleNote: "自动识别当前高度并切换至另一姿势",
      scStopTitle: "紧急停止",
      scStopNote: "立即中止当前桌面升降",
      safetyHeading: "为日常升降安全而设计",
      safetyLead:
        "专为宜家 IDÅSEN 电动升降桌打造，让每次自动调节都平稳、精准，且始终处于你的掌控之中。",
      safety1Title: "遇阻与手动拨片即停",
      safety1Body:
        "当桌面碰到障碍物或有人拨动桌下实体拨片时，应用会自动检测并立即停止驱动。",
      safety2Title: "精准平稳到达目标高度",
      safety2Body:
        "升降过程中持续追踪实时高度，抵达预设位置时干净利落地停住。",
      safety3Title: "随 Mac 唤醒自动重连",
      safety3Body:
        "电脑从睡眠唤醒或重启登录后在后台静默重连，无需反复手动配对。",
      safety4Title: "贴合你的桌板厚度",
      safety4Body:
        "支持 ±10.0 cm 高度偏移校准以匹配实际桌板，并可随时在厘米与英寸之间切换。",
      installHeading: "三步完成安装与配对",
      step1Title: "下载并拖入“应用程序”",
      step1Body:
        "打开经 Apple 公证的 IdasenDesk 磁盘映像，将 IdasenDesk.app 拖入“应用程序”文件夹并启动。DMG 与应用包均已装订离线公证票据。",
      step2Title: "让升降桌进入蓝牙配对模式",
      step2Body:
        "按住桌下控制盒侧面的蓝牙小按键 2 至 3 秒，直到指示灯开始蓝灯闪烁。",
      step3Title: "扫描、配对并设置你的高度",
      step3Body:
        "点击菜单栏图标右上角齿轮进入设置，扫描并连接你的升降桌，确认系统配对提示后，今后每次开机与唤醒都会自动重连。",
      supportHeading: "完全开源，由 oneman.work 独立打造",
      supportBody:
        "IdasenDesk 基于 GNU GPL v3.0 协议开源，无账号体系、无统计追踪、无订阅收费。如果它让你的每日坐站切换更顺手，欢迎请作者喝杯咖啡。",
      sponsorCta: "请作者喝杯咖啡",
      footerByPrefix: "IdasenDesk 出品：",
      footerDownload: "下载 v1.0.4",
      footerSponsor: "赞助支持"
    },
    "zh-Hant": {
      htmlLang: "zh-Hant",
      pageTitle: "IdasenDesk · IKEA IDÅSEN 升降桌 macOS 原生選單列遙控器",
      pageDescription:
        "專為 IKEA IDÅSEN 電動升降桌打造的 macOS 原生選單列控制應用，支援預設高度、免輔助使用權限的全域快捷鍵與遇阻安全停機。",
      skipLink: "跳至主要內容",
      brandHomeAria: "IdasenDesk 首頁",
      navPrimaryAria: "主導覽",
      navPreview: "互動預覽",
      navShortcuts: "快捷鍵",
      navSafety: "安全保護",
      navInstall: "安裝步驟",
      navSupport: "支持作者",
      languageLabel: "介面語言",
      themeLabel: "外觀主題",
      themeSystemDark: "跟隨系統（深色）",
      themeSystemLight: "跟隨系統（淺色）",
      themeLight: "淺色",
      themeDark: "深色",
      heroTitle: "選單列裡，一鍵掌控你的 IDÅSEN 升降桌。",
      heroLead:
        "原生 macOS 藍牙控制，出廠內建全域快捷鍵且無需輔助使用權限，內建遇阻與手動撥片安全停機保護。",
      downloadCta: "下載 macOS 版",
      heroMeta: "版本 1.0.4 · macOS 14+ Apple Silicon · Apple 公證 · GPL-3.0",
      stageAria: "IdasenDesk macOS 選單列與升降桌互動模擬器",
      mbFinder: "Finder",
      mbFile: "檔案",
      mbEdit: "編輯",
      mbView: "顯示方式",
      mbClock: "週四 10:24",
      canvasLabel: "互動式高度預覽",
      unitAria: "高度單位",
      unitInch: "英吋",
      deskSvgAria: "IKEA IDÅSEN 電動升降桌動態高度示意圖",
      popoverAria: "選單列控制面板模擬器",
      presetsAria: "桌面預設高度",
      presetSit: "坐姿",
      presetStand: "站姿",
      preset3: "預設 3",
      preset4: "預設 4",
      btnUp: "▲ 上升",
      btnStop: "停止",
      btnDown: "▼ 下降",
      stateMovingUp: "正在上升",
      stateMovingDown: "正在下降",
      stateGoingTo: (val) => `正在前往 ${val}`,
      stateReady: "就緒",
      statusMoving: "正在調整桌面高度",
      statusConnected: "藍牙已連線",
      toggleToStand: (val) => `一鍵切換至 站姿 · ${val}`,
      toggleToSit: (val) => `一鍵切換至 坐姿 · ${val}`,
      shortcutsHeading: "無需「輔助使用」權限的全域快捷鍵",
      shortcutsBody1:
        "許多 macOS 快捷鍵工具會要求授予廣泛的「輔助使用」權限。IdasenDesk 採用 macOS 原生系統級熱鍵註冊機制，無需任何輔助使用授權，即使在全螢幕應用中也能即時回應。",
      shortcutsBody2:
        "全部四組常用快捷鍵出廠預設啟用，也可隨時在設定中重新錄製或清除。點擊右側任一列即可驅動上方升降桌預覽。",
      scStandTitle: "前往站姿預設",
      scStandNote: "將桌面升至你的站姿辦公高度",
      scSitTitle: "前往坐姿預設",
      scSitNote: "將桌面降回日常坐姿高度",
      scToggleTitle: "智慧坐／站一鍵切換",
      scToggleNote: "自動偵測目前高度並切換至另一姿勢",
      scStopTitle: "緊急停止",
      scStopNote: "立即中止目前的桌面升降",
      safetyHeading: "為日常升降安全而設計",
      safetyLead:
        "專為 IKEA IDÅSEN 電動升降桌打造，讓每次自動調節都平穩、精準，且始終處於你的掌控之中。",
      safety1Title: "遇阻與手動撥片即停",
      safety1Body:
        "當桌面碰到障礙物或有人撥動桌下實體撥片時，應用會自動偵測並立即停止驅動。",
      safety2Title: "精準平穩抵達目標高度",
      safety2Body:
        "升降過程中持續追蹤即時高度，抵達預設位置時俐落停住。",
      safety3Title: "隨 Mac 喚醒自動重連",
      safety3Body:
        "電腦從睡眠喚醒或重新登入後在背景靜默重連，無需反覆手動配對。",
      safety4Title: "貼合你的桌板厚度",
      safety4Body:
        "支援 ±10.0 cm 高度偏移校準以符合實際桌板厚度，並可隨時在公分與英吋之間切換。",
      installHeading: "三步驟完成安裝與配對",
      step1Title: "下載並拖入「應用程式」",
      step1Body:
        "開啟經 Apple 公證的 IdasenDesk 磁碟映像檔，將 IdasenDesk.app 拖入「應用程式」資料夾並啟動。DMG 與應用程式套件皆已裝訂離線公證票據。",
      step2Title: "讓升降桌進入藍牙配對模式",
      step2Body:
        "按住桌下控制盒側面的藍牙小按鍵 2 至 3 秒，直到指示燈開始閃爍藍燈。",
      step3Title: "掃描、配對並設定你的高度",
      step3Body:
        "點擊選單列圖示右上角齒輪進入設定，掃描並連線你的升降桌，確認系統配對提示後，今後每次開機與喚醒都會自動重連。",
      supportHeading: "完全開源，由 oneman.work 獨立打造",
      supportBody:
        "IdasenDesk 採用 GNU GPL v3.0 授權開源，無帳號體系、無統計追蹤、無訂閱收費。如果它讓你的每日坐站切換更順手，歡迎請作者喝杯咖啡。",
      sponsorCta: "請作者喝杯咖啡",
      footerByPrefix: "IdasenDesk 出品：",
      footerDownload: "下載 v1.0.4",
      footerSponsor: "贊助支持"
    }
  };

  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const darkMql = window.matchMedia("(prefers-color-scheme: dark)");

  const metaColorScheme = document.querySelector('meta[name="color-scheme"]');
  const metaDescription = document.querySelector('meta[name="description"]');
  const langSelect = document.getElementById("lang-select");
  const themeSelect = document.getElementById("theme-select");
  const themeOptSystem = document.getElementById("theme-opt-system");

  const header = document.getElementById("site-header");
  const menubarText = document.getElementById("menubar-height-text");
  const heightValueEl = document.getElementById("sim-height-value");
  const heightUnitEl = document.getElementById("sim-height-unit");
  const moveStateEl = document.getElementById("sim-move-state");
  const statusTextEl = document.getElementById("sim-status-text");
  const gaugeFill = document.getElementById("sim-gauge-fill");
  const gaugeThumb = document.getElementById("sim-gauge-thumb");
  const deskMovingGroup = document.getElementById("svg-desk-moving");
  const innerLeft = document.getElementById("svg-inner-left");
  const innerRight = document.getElementById("svg-inner-right");
  const scaleMaxEl = document.getElementById("svg-scale-max");
  const scaleMinEl = document.getElementById("svg-scale-min");
  const stopBtn = document.getElementById("sim-stop");
  const upBtn = document.getElementById("sim-up");
  const downBtn = document.getElementById("sim-down");
  const toggleBtn = document.getElementById("sim-toggle");
  const toggleLabel = document.getElementById("sim-toggle-label");
  const presetButtons = Array.from(document.querySelectorAll(".preset-tile"));
  const shortcutRows = Array.from(document.querySelectorAll(".shortcut-row"));
  const unitInputs = Array.from(document.querySelectorAll('input[name="unit"]'));

  let currentCm = SIT_CM;
  let targetCm = null;
  let jogDir = 0; // -1 down, 0 idle, +1 up
  let unit = "cm";
  let rafId = null;
  let lastFrameTime = 0;
  let currentLang = "en";

  function safeStorageGet(key) {
    try {
      return localStorage.getItem(key);
    } catch {
      return null;
    }
  }

  function safeStorageSet(key, val) {
    try {
      localStorage.setItem(key, val);
    } catch {
      // Ignore storage failures in private browsing
    }
  }

  function safeStorageRemove(key) {
    try {
      localStorage.removeItem(key);
    } catch {
      // Ignore storage failures
    }
  }

  function detectBrowserLanguage() {
    const langs =
      Array.isArray(navigator.languages) && navigator.languages.length > 0
        ? navigator.languages
        : [navigator.language || "en"];

    for (const raw of langs) {
      const lower = String(raw || "").toLowerCase();
      if (lower.startsWith("sv")) return "sv";
      if (lower.startsWith("zh")) {
        if (
          lower.includes("hant") ||
          lower.includes("-tw") ||
          lower.includes("_tw") ||
          lower.includes("-hk") ||
          lower.includes("_hk") ||
          lower.includes("-mo") ||
          lower.includes("_mo")
        ) {
          return "zh-Hant";
        }
        return "zh-Hans";
      }
      if (lower.startsWith("en")) return "en";
    }
    return "en";
  }

  function resolveInitialLanguage() {
    const saved = safeStorageGet(LANG_STORAGE_KEY);
    if (saved && Object.prototype.hasOwnProperty.call(I18N, saved)) {
      return saved;
    }
    return detectBrowserLanguage();
  }

  function dict() {
    return I18N[currentLang] || I18N.en;
  }

  function readStoredTheme() {
    const val = safeStorageGet(THEME_STORAGE_KEY);
    return val === "light" || val === "dark" ? val : "system";
  }

  function updateSystemThemeLabel() {
    if (!themeOptSystem) return;
    const t = dict();
    themeOptSystem.textContent = darkMql.matches ? t.themeSystemDark : t.themeSystemLight;
  }

  function applyTheme(mode, persist) {
    const normalized = mode === "light" || mode === "dark" ? mode : "system";
    if (metaColorScheme) {
      metaColorScheme.content = normalized === "system" ? "light dark" : normalized;
    }
    if (themeSelect && themeSelect.value !== normalized) {
      themeSelect.value = normalized;
    }
    if (persist) {
      if (normalized === "system") {
        safeStorageRemove(THEME_STORAGE_KEY);
      } else {
        safeStorageSet(THEME_STORAGE_KEY, normalized);
      }
    }
    updateSystemThemeLabel();
  }

  function applyLanguage(lang, persist) {
    currentLang = Object.prototype.hasOwnProperty.call(I18N, lang) ? lang : "en";
    const t = dict();

    document.documentElement.lang = t.htmlLang;
    document.title = t.pageTitle;
    if (metaDescription) {
      metaDescription.setAttribute("content", t.pageDescription);
    }

    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const key = el.getAttribute("data-i18n");
      if (key && typeof t[key] === "string") {
        el.textContent = t[key];
      }
    });

    document.querySelectorAll("[data-i18n-aria]").forEach((el) => {
      const key = el.getAttribute("data-i18n-aria");
      if (key && typeof t[key] === "string") {
        el.setAttribute("aria-label", t[key]);
      }
    });

    if (langSelect && langSelect.value !== currentLang) {
      langSelect.value = currentLang;
    }
    if (persist) {
      safeStorageSet(LANG_STORAGE_KEY, currentLang);
    }

    updateSystemThemeLabel();
    render();
  }

  function formatNumber(cm) {
    return unit === "inch" ? (cm / 2.54).toFixed(1) : cm.toFixed(1);
  }

  function formatFull(cm) {
    const suffix = unit === "inch" ? "in" : "cm";
    return `${formatNumber(cm)} ${suffix}`;
  }

  function updateHeaderScroll() {
    if (!header) return;
    header.classList.toggle("is-scrolled", window.scrollY > 12);
  }

  function render() {
    const t = dict();
    const ratio = Math.min(Math.max((currentCm - MIN_CM) / (MAX_CM - MIN_CM), 0), 1);

    // SVG desk tabletop Y range: 154 (lowest 62cm) up to 54 (highest 127cm)
    const deskY = 154 - ratio * 100;
    if (deskMovingGroup) {
      deskMovingGroup.setAttribute("transform", `translate(0, ${deskY.toFixed(1)})`);
    }
    const innerTop = deskY + 90;
    const innerHeight = Math.max(10, 276 - innerTop);
    if (innerLeft) {
      innerLeft.setAttribute("y", innerTop.toFixed(1));
      innerLeft.setAttribute("height", innerHeight.toFixed(1));
    }
    if (innerRight) {
      innerRight.setAttribute("y", innerTop.toFixed(1));
      innerRight.setAttribute("height", innerHeight.toFixed(1));
    }

    const numText = formatNumber(currentCm);
    const suffix = unit === "inch" ? "in" : "cm";

    if (heightValueEl) heightValueEl.textContent = numText;
    if (heightUnitEl) heightUnitEl.textContent = suffix;
    if (menubarText) menubarText.textContent = `${numText} ${suffix}`;
    if (scaleMaxEl) scaleMaxEl.textContent = unit === "inch" ? "50.0 in" : "127 cm";
    if (scaleMinEl) scaleMinEl.textContent = unit === "inch" ? "24.4 in" : "62 cm";

    const pct = `${(ratio * 100).toFixed(1)}%`;
    if (gaugeFill) gaugeFill.style.width = pct;
    if (gaugeThumb) gaugeThumb.style.left = pct;

    const moving = targetCm !== null || jogDir !== 0;
    if (stopBtn) stopBtn.classList.toggle("is-moving", moving);

    if (moveStateEl) {
      if (jogDir > 0) {
        moveStateEl.textContent = t.stateMovingUp;
      } else if (jogDir < 0) {
        moveStateEl.textContent = t.stateMovingDown;
      } else if (targetCm !== null) {
        moveStateEl.textContent = t.stateGoingTo(formatFull(targetCm));
      } else {
        moveStateEl.textContent = t.stateReady;
      }
    }

    if (statusTextEl) {
      statusTextEl.textContent = moving ? t.statusMoving : t.statusConnected;
    }

    presetButtons.forEach((btn) => {
      const presetVal = parseFloat(btn.dataset.preset || "0");
      const valSpan = btn.querySelector(".preset-val");
      if (valSpan) {
        valSpan.textContent = formatFull(presetVal);
      }
      btn.classList.toggle("is-active", Math.abs(currentCm - presetVal) <= 0.35);
    });

    if (toggleLabel) {
      const closerToSit = Math.abs(currentCm - SIT_CM) <= Math.abs(currentCm - STAND_CM);
      toggleLabel.textContent = closerToSit
        ? t.toggleToStand(formatFull(STAND_CM))
        : t.toggleToSit(formatFull(SIT_CM));
    }
  }

  function stopMotion() {
    targetCm = null;
    jogDir = 0;
    if (rafId !== null) {
      cancelAnimationFrame(rafId);
      rafId = null;
    }
    render();
  }

  function stepAnimation(now) {
    if (!lastFrameTime) lastFrameTime = now;
    const dt = Math.min((now - lastFrameTime) / 1000, 0.06);
    lastFrameTime = now;

    if (jogDir !== 0) {
      currentCm = Math.min(Math.max(currentCm + jogDir * SPEED_CM_PER_SEC * dt, MIN_CM), MAX_CM);
      if ((jogDir > 0 && currentCm >= MAX_CM) || (jogDir < 0 && currentCm <= MIN_CM)) {
        stopMotion();
        return;
      }
      render();
      rafId = requestAnimationFrame(stepAnimation);
      return;
    }

    if (targetCm !== null) {
      const delta = targetCm - currentCm;
      const step = SPEED_CM_PER_SEC * dt;
      if (Math.abs(delta) <= step) {
        currentCm = targetCm;
        stopMotion();
        return;
      }
      currentCm += Math.sign(delta) * step;
      render();
      rafId = requestAnimationFrame(stepAnimation);
      return;
    }

    rafId = null;
  }

  function moveTo(cm) {
    const clamped = Math.min(Math.max(cm, MIN_CM), MAX_CM);
    jogDir = 0;
    if (reducedMotion.matches) {
      currentCm = clamped;
      stopMotion();
      return;
    }
    targetCm = clamped;
    lastFrameTime = 0;
    if (rafId === null) {
      rafId = requestAnimationFrame(stepAnimation);
    }
    render();
  }

  function startJog(dir) {
    targetCm = null;
    jogDir = dir;
    lastFrameTime = 0;
    if (rafId === null) {
      rafId = requestAnimationFrame(stepAnimation);
    }
    render();
  }

  function toggleSitStand() {
    const closerToSit = Math.abs(currentCm - SIT_CM) <= Math.abs(currentCm - STAND_CM);
    moveTo(closerToSit ? STAND_CM : SIT_CM);
  }

  if (themeSelect) {
    themeSelect.addEventListener("change", () => {
      applyTheme(themeSelect.value, true);
    });
  }

  if (langSelect) {
    langSelect.addEventListener("change", () => {
      applyLanguage(langSelect.value, true);
    });
  }

  darkMql.addEventListener("change", () => {
    updateSystemThemeLabel();
  });

  window.addEventListener("storage", (e) => {
    if (e.key === THEME_STORAGE_KEY) {
      applyTheme(readStoredTheme(), false);
    } else if (e.key === LANG_STORAGE_KEY) {
      applyLanguage(resolveInitialLanguage(), false);
    }
  });

  presetButtons.forEach((btn) => {
    btn.addEventListener("click", () => {
      const cm = parseFloat(btn.dataset.preset || "73");
      moveTo(cm);
    });
  });

  if (stopBtn) {
    stopBtn.addEventListener("click", stopMotion);
  }

  if (toggleBtn) {
    toggleBtn.addEventListener("click", toggleSitStand);
  }

  function bindJogButton(btn, dir) {
    if (!btn) return;
    btn.addEventListener("pointerdown", (e) => {
      e.preventDefault();
      startJog(dir);
    });
    const endJog = () => {
      if (jogDir === dir) stopMotion();
    };
    btn.addEventListener("pointerup", endJog);
    btn.addEventListener("pointerleave", endJog);
    btn.addEventListener("pointercancel", endJog);
    btn.addEventListener("keydown", (e) => {
      if (e.key === " " || e.key === "Enter") {
        e.preventDefault();
        moveTo(currentCm + dir * 4.0);
      }
    });
  }

  bindJogButton(upBtn, 1);
  bindJogButton(downBtn, -1);

  unitInputs.forEach((input) => {
    input.addEventListener("change", () => {
      if (input.checked) {
        unit = input.value;
        render();
      }
    });
  });

  shortcutRows.forEach((row) => {
    row.addEventListener("click", () => {
      const action = row.dataset.simAction;
      if (action === "stand") moveTo(STAND_CM);
      else if (action === "sit") moveTo(SIT_CM);
      else if (action === "toggle") toggleSitStand();
      else if (action === "stop") stopMotion();
      document.getElementById("preview")?.scrollIntoView({
        behavior: reducedMotion.matches ? "auto" : "smooth",
        block: "center"
      });
    });
  });

  window.addEventListener("scroll", updateHeaderScroll, { passive: true });
  updateHeaderScroll();
  applyLanguage(resolveInitialLanguage(), false);
  applyTheme(readStoredTheme(), false);
})();
