# AGENTS.md — IdasenDesk 项目说明

本项目旨在用原生 Swift / SwiftUI 为 macOS 开发一款针对 **IKEA IDÅSEN 电动升降桌（LINAK DPG1C 蓝牙控制器）** 的轻量菜单栏遥控应用，支持全局快捷键，参考 **Desk Remote Control**。

详细调研结论、GATT 协议字节规格、目录结构与分阶段验证计划请先阅读 [PLAN.md](./PLAN.md)。

## 关键前提与环境约束
1. **无 `Xcode.app`**：本机仅安装了 **Apple Swift 6.4.2 Command Line Tools**（`xcodebuild` 不可用）。必须使用 **Swift Package Manager (`Package.swift`)** 构建（`swift build -c release` / `swift test`），并通过打包脚本组装标准的 `.app` Bundle（含 `Info.plist` 与 ad-hoc `codesign`）。
2. **系统目标**：`macOS 14+`（`MenuBarExtra`、`@Observable`、`CoreBluetooth`、`Carbon`、`ServiceManagement`）。
3. **全局快捷键**：使用 **Carbon `RegisterEventHotKey`** 实现，不要使用依赖「辅助功能（Accessibility）」权限的 `CGEventTap` 全局监听方案。
4. **蓝牙安全规则**：
   - `Info.plist` 必须包含 `NSBluetoothAlwaysUsageDescription` 与 `LSUIElement = true`。
   - 驱动目标高度必须包含 LINAK 看门狗保活循环（每 `250–350 ms` 写一次 `99fa0031`）以及**遇阻/人工拨片介入自动中止逻辑**（连续采样速度为 `0` 且未到达目标时立即停发指令）。
5. **实机与 Mock**：手边有实体 IKEA IDÅSEN 升降桌可供真机联调，同时需保留 `MockDeskController` 方便快速测试 UI 与热键逻辑。

## 下一步启动方式
新对话开启后，直接按 [PLAN.md](./PLAN.md) 第四节的 **Phase 1 → Phase 5** 顺序开始实现与验证即可。
