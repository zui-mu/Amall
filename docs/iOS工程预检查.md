# iOS 工程与依赖只读预检查

**日期** 2026-12-17　**环境** Windows（无 Xcode / CocoaPods）　**状态** 配置检查完成，实际构建与运行待 Mac + Xcode 验证。

## 1. 现有工程检查

| 项目 | 检查结果 |
|---|---|
| 工程目录 | `client/ios/`（`Runner`、`Runner.xcodeproj`、`Runner.xcworkspace`、`RunnerTests`、`Flutter/` 均存在） |
| Bundle Identifier | `com.amall.amall`（RunnerTests 为 `com.amall.amall.RunnerTests`） |
| 显示名称 | `CFBundleDisplayName = 拾光优选`；`CFBundleName = amall` |
| 最低系统 | `IPHONEOS_DEPLOYMENT_TARGET = 15.0` |
| Swift 版本 | `SWIFT_VERSION = 5.0` |
| 依赖管理 | Flutter 3.50.3 生成工程使用 Swift Package Manager 集成（存在 `Flutter/ephemeral/Packages`，无 `Podfile`/`Podfile.lock`；插件 `flutter_secure_storage_darwin` 自带 `Package.swift`，iOS 最低 13.0，满足 15.0 目标） |
| 可用工具 | 本机无 `xcodebuild`、`pod`、`xcrun`（Windows 环境），无法执行编译、签名和模拟器运行 |

## 2. Windows 上完成的兼容性调整

- 在 `client/ios/Runner/Info.plist` 增加：
  ```xml
  <key>NSAppTransportSecurity</key>
  <dict>
      <key>NSAllowsLocalNetworking</key>
      <true/>
  </dict>
  ```
  用途：允许 iOS 模拟器访问本机开发后端 `http://localhost:8080` 的本地 HTTP，不开放全局任意 HTTP。
- 未修改 `ios/` 其他工程文件、未改依赖、未删除任何文件。

## 3. 依赖兼容性

- `dio 5.11.1`、`get 4.7.3`、`material_ui 1.14.0` 为 Dart/Flutter 包，随当前 Flutter 3.50.3 的 iOS 构建。
- `flutter_secure_storage 11.2.0` 的 Apple 实现 `flutter_secure_storage_darwin 0.4.3` 支持 iOS 13+，工程目标 iOS 15.0 满足；会话令牌可由 Keychain 持久化。
- 现有业务代码未使用仅 Android/Web 的 API；`SessionStore` 已抽象平台存储。

## 4. 待 Mac/Xcode 实际验证事项

- 在 Mac 安装 Xcode（满足 Flutter 3.50.3 要求版本）及 iOS Simulator；首次打开工程解析 Swift Package 依赖。
- 确认 Signing & Capabilities（开发团队/模拟器无需真机签名；真机需开发者证书）。
- `flutter build ios --simulator --debug --dart-define=AMALL_SERVER_BASE_URL=http://localhost:8080`（或模拟器直接 `flutter run -d <simulator>`）。
- 实际验证启动、首页、登录、我的、登录持久化与退出，并在真机/模拟器截图归档；未验证前本步骤保持“待验证”，不标记 iOS 运行通过。
