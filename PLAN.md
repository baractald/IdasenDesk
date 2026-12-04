# IdasenDesk — macOS IKEA IDÅSEN 蓝牙升降桌控制应用调研与实施计划（v1）

> 整理日期：2026-12-04  
> 项目路径：`./IdasenDesk`  
> 参考应用：Desk Remote Control（KAAsoft）/ `zcuric/idasen-macos`

---

## 一、已确认需求与开发环境

| 项目 | 确认内容 |
| :--- | :--- |
| **目标硬件** | IKEA IDÅSEN 电动升降桌（LINAK DPG1C 蓝牙控制器），手边已有实体桌可用于真机联调 |
| **功能定位** | v1 精简实用版：常驻菜单栏、实时高度显示、预设一键升降、长按微调/急停、全局快捷键、休眠唤醒自动重连、Mock 模拟模式 |
| **本地编译环境** | macOS（`arm64`）、**Apple Swift 6.4.2** Command Line Tools（未安装 `Xcode.app`） |
| **构建与打包策略** | 纯 **Swift Package Manager + SwiftUI (`MenuBarExtra`) + CoreBluetooth + Carbon**，`swift build -c release` 后通过脚本组装 `IdasenDesk.app`（含 `Info.plist` 与 ad-hoc `codesign`），零重型外部依赖 |

---

## 二、核心技术调研结论

### 1. IKEA IDÅSEN（LINAK）BLE GATT 协议规格

* **设备广播识别**：
  * 设备本地名称通常以 `Desk` 开头（如 `Desk 1234`）。
  * 可扫描 `99fa0001-338a-1024-8a49-009c0215f78a` / `99fa0010-338a-1024-8a49-009c0215f78a` 服务，同时保留按名称前缀兜底过滤，防止部分固件未在广播包中携带完整 Service UUID。
* **Base UUID**：`99faXXXX-338a-1024-8a49-009c0215f78a`

| 功能 | Service UUID | Characteristic UUID | 属性 | 协议载荷与说明 |
| :--- | :--- | :--- | :--- | :--- |
| **基础动作控制** | `99fa0001-338a-1024-8a49-009c0215f78a` | `99fa0002-338a-1024-8a49-009c0215f78a` | Write | 2 字节小端指令：`UP = [0x47, 0x00]`、`DOWN = [0x46, 0x00]`、`STOP = [0xFF, 0x00]`、`WAKEUP = [0xFE, 0x00]` |
| **DPG 配置** | `99fa0010-338a-1024-8a49-009c0215f78a` | `99fa0011-338a-1024-8a49-009c0215f78a` | Read / Write | 控制器记忆与配置通道 |
| **实时高度 / 速度** | `99fa0020-338a-1024-8a49-009c0215f78a` | `99fa0021-338a-1024-8a49-009c0215f78a` | Read / Notify | 4 字节小端：`[0..1]` 为 `rawHeight: UInt16`，`[2..3]` 为 `rawSpeed: Int16`（停止时为 `0`，上升为正，下降为负） |
| **目标高度驱动** | `99fa0030-338a-1024-8a49-009c0215f78a` | `99fa0031-338a-1024-8a49-009c0215f78a` | Write | 写入 2 字节小端目标 `rawHeight: UInt16` 驱动至绝对高度；停止写入 `[0x01, 0x80]` |

#### 高度换算公式
* IDÅSEN 机械最低基准高度为 **`620 mm`（`62.0 cm`）**，原始步进单位为 **`0.1 mm`**（行程范围约 `rawHeight = 0 ~ 6500`，对应 `62.0 cm ~ 127.0 cm`）：
  $$\text{height\_mm} = 620 + \frac{\text{rawHeight}}{10}, \qquad \text{height\_cm} = 62.0 + \frac{\text{rawHeight}}{100.0}$$
* 反向换算写入目标值：
  $$\text{rawHeight} = \text{clamp}\big(\text{round}((\text{targetCm} - 62.0) \times 100),\; 0,\; 6500\big)$$
* 支持在设置中配置用户校准偏移量（`calibrationOffsetCm`，范围 `±10.0 cm`），以适配桌面厚度或个人卷尺基准差异。

---

### 2. 工程上必须处理的 3 个关键问题

1. **蓝牙配对（Bonding）与断线自动重连**
   * 初次使用需物理长按桌下控制器蓝牙小键约 2–3 秒至蓝灯闪烁。
   * macOS `CoreBluetooth` 在读取/订阅或写入受保护的特征值时会自动拉起系统配对确认框并持久化加密绑定密钥。
   * 配对成功后将 `peripheral.identifier.uuidString` 存入 `UserDefaults`；后续启动或 Mac 从休眠唤醒（监听 `NSWorkspace.didWakeNotification`）时，优先调用 `centralManager.retrievePeripherals(withIdentifiers:)` 直接静默重连，失败再回退扫描。
2. **LINAK 运动看门狗（Watchdog）与防撞/人工干预中止**
   * 桌腿固件单次运动指令大约仅维持 1 秒左右即自动停机，因此自动移动到目标高度不能只写一次 `99fa0031`：
     1. 先向 `99fa0002` 发送 `WAKEUP [0xFE, 0x00]`；
     2. 每隔 **`250–350 ms`** 向 `99fa0031` 持续发送目标高度（2 字节小端 `UInt16`）；
     3. 实时监听 `99fa0021` 通知：
        * 当 `abs(currentRaw - targetRaw) <= 20`（即 `±2 mm`）时，向 `99fa0002` 发送 `STOP [0xFF, 0x00]` 及 `99fa0031` 停止码 `[0x01, 0x80]` 结束移动；
        * **遇阻/手动拨片安全中止**：若连续 `3–4` 个周期速度 `rawSpeed == 0` 且仍未进入到达误差带（说明触发了防夹遇阻或用户碰到了桌下物理拨片），必须立刻终止下发循环并释放控制，避免死循环强推。
3. **全局快捷键方案（免辅助功能权限）**
   * 采用 macOS 原生 **Carbon `RegisterEventHotKey`** API（通过 `Carbon.HIToolbox`）：
     * **无需向用户索要敏感的「辅助功能（Accessibility）」权限**；
     * 在任意全屏或后台 App 场景下均可瞬时响应；
     * 搭配自定义 SwiftUI 快捷键录制控件（`NSEvent.addLocalMonitorForEvents` 捕获组合键 `keyCode` + Carbon modifier flags）。

---

### 3. 对标「Desk Remote Control」的 v1 功能清单

1. **纯菜单栏应用（无 Dock 图标）**
   * `Info.plist` 设置 `LSUIElement = true` 与 `NSBluetoothAlwaysUsageDescription`。
   * 状态栏直接显示图标 + 实时高度（如 `73.5 cm`，支持设置中切换仅显示图标 / `cm` / `inch`），移动中动态刷新。
2. **主控 Popover 面板**
   * 当前高度大字读数（等宽数字 `monospacedDigit`）、状态指示（已连接 / 移动中 / 未连接 / Mock 模式）及可视化高度标尺；
   * **4 个自定义高度预设**（默认自带「坐姿 73.0 cm」「站姿 110.0 cm」，支持一键将当前桌面高度保存为预设、修改名称与数值）；
   * 按住 `▲` / `▼` 连续微调（松手即停）；移动过程中一键 **「停止」** 急停。
3. **全局快捷键（支持自由录制、修改与清除）**
   * 预设 1（坐姿）
   * 预设 2（站姿）
   * 预设 3 / 预设 4
   * **坐 / 站一键智能切换（Toggle）**（当前更靠近坐姿则升往站姿，更靠近站姿则降回坐姿）
   * **紧急停止（Stop）**
4. **设置与测试能力**
   * 设备扫描、选择与一键重新配对引导；
   * 高度基准校准偏移（`±10.0 cm`）、单位切换（`cm` / `inch`）、开机自启（`SMAppService.mainApp`）；
   * **Mock 模拟模式开关**：无需连接实体桌即可模拟平滑升降动画、实时高度变化与全局快捷键调试。

---

## 三、建议工程目录结构

```text
IdasenDesk/
├── PLAN.md                          # 本文档
├── AGENTS.md                        # 新对话自动加载的项目上下文
├── Package.swift                    # SwiftPM 清单（macOS 14+，CoreBluetooth + Carbon + ServiceManagement）
├── Resources/
│   └── Info.plist                   # LSUIElement、NSBluetoothAlwaysUsageDescription、Bundle 标识
├── scripts/
│   └── build-app.sh                 # release 编译、组装 IdasenDesk.app 并执行 ad-hoc codesign
├── Sources/
│   └── IdasenDesk/
│       ├── App/
│       │   └── IdasenDeskApp.swift  # MenuBarExtra 入口、状态栏展示、NSWorkspace 唤醒重连
│       ├── Bluetooth/
│       │   ├── LinakProtocol.swift      # UUID 常量、指令字节、高度/速度编解码与防夹判定
│       │   ├── DeskController.swift     # 控制协议抽象（连接状态、高度、移动、微调、急停）
│       │   ├── CoreBluetoothDesk.swift  # 真实桌腿 BLE 扫描、Bonding 重连、250ms 闭环驱动
│       │   └── MockDeskController.swift # 模拟桌腿（供无实体桌 UI/快捷键测试）
│       ├── Hotkeys/
│       │   ├── GlobalHotkeyManager.swift # Carbon RegisterEventHotKey 注册/注销/分发
│       │   └── ShortcutRecorderView.swift # 快捷键录制按钮与按键显示格式化
│       ├── Models/
│       │   ├── DeskPreset.swift         # 预设模型与默认配置
│       │   └── DeskStore.swift          # @Observable 状态仓库、UserDefaults 持久化、Toggle 逻辑
│       └── Views/
│           ├── MenuBarPopoverView.swift # 紧凑型菜单栏遥控面板
│           └── SettingsView.swift       # 设备连接、预设编辑、快捷键配置、校准与开机自启
└── Tests/
    └── IdasenDeskTests/
        └── LinakProtocolTests.swift     # 字节编解码、高度换算、校准、到位与遇阻中止单测
```

---

## 四、分阶段实施与验收路线

### Phase 1：工程骨架与协议核心
* 创建 `Package.swift`（`platforms: [.macOS(.v14)]`）、`Resources/Info.plist`、`scripts/build-app.sh`。
* 实现 `LinakProtocol.swift` 并编写 `LinakProtocolTests.swift`，验证所有 GATT UUID、字节序、高度正反换算、边界钳位与遇阻检测。

### Phase 2：蓝牙控制器与 Mock 引擎
* 定义 `DeskController` 协议及状态模型。
* 实现 `MockDeskController.swift`（定时步进模拟真实升降速度与急停）。
* 实现 `CoreBluetoothDesk.swift`：状态机、设备发现、重连、`99fa0021` Notify 订阅、`99fa0002` / `99fa0031` 看门狗闭环控制与遇阻安全中止。

### Phase 3：状态存储与全局快捷键
* 实现 `DeskStore.swift`（4 组预设、智能坐/站切换、校准偏移、`cm`/`inch` 格式化、`SMAppService` 开机自启）。
* 实现 `GlobalHotkeyManager.swift` 与 `ShortcutRecorderView.swift`（Carbon 热键生命周期管理，避免录制新快捷键时误触发旧热键）。

### Phase 4：SwiftUI 菜单栏界面
* 实现 `IdasenDeskApp.swift`（`MenuBarExtra` 实时显示高度）、`MenuBarPopoverView.swift`、`SettingsView.swift`。

### Phase 5：打包与双模实测验收
1. **单元测试**：运行 `swift test` 全部通过。
2. **构建打包**：运行 `swift build -c release` 与 `./scripts/build-app.sh`，用 `codesign --verify --verbose dist/IdasenDesk.app` 校验。
3. **Mock 模式联调**：打开 `IdasenDesk.app` 验证蓝牙/UI/热键录制、跨应用触发升降与急停。
4. **实体 IKEA IDÅSEN 实测**：
   * 长按桌下蓝牙按键 2–3 秒至蓝灯闪烁，在设置页扫描并配对连接；
   * 验证实时高度与物理控制器读数一致（可通过校准偏移微调对齐）；
   * 测试全局快捷键一键升至站姿、一键回坐姿、途中紧急停止、长按微调；
   * 测试用手轻压阻挡桌面或触发物理拨片时，App 自动中止指令下发；
   * 测试 Mac 休眠唤醒及重启 App 后的自动重连。
