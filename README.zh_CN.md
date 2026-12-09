# 晨间播报 Morning Brief

> 一个跨平台 Flutter 应用：每天早上定时把「今天天气 + 日程安排 + 离家注意事项」合成一次播报，准时推送并朗读。

[![Deploy Web to GitHub Pages](https://github.com/liudonghua123/morning-brief/actions/workflows/gh-pages.yml/badge.svg)](https://github.com/liudonghua123/morning-brief/actions/workflows/gh-pages.yml)
[![Release](https://github.com/liudonghua123/morning-brief/actions/workflows/release.yml/badge.svg)](https://github.com/liudonghua123/morning-brief/actions/workflows/release.yml)

[English](./README.md) | 简体中文

## 功能

- **每日晨间播报** — 把天气、日程、离家清单合成一张播报卡片，在你设定的时间和星期自动送达。
- **天气** — 实时天气、逐小时与 7 天预报，含体感温度、湿度、风速、紫外线、空气质量、日出日落。数据来自 [Open-Meteo](https://open-meteo.com)：免费、无需 API Key、无需注册账号。
- **日程** — 应用内管理日程，支持重复规则（仅一次 / 每天 / 工作日 / 周末 / 自定义星期）、分类、地点、备注与单独提醒。
- **离家清单** — 检查项可设置触发条件。「雨伞」只在下雨或下雪时出现，「口罩」只在空气质量差时出现，「厚外套」只在体感偏冷时出现。
- **智能建议** — 雨雪、极端温度、大温差、大风、空气质量、紫外线、雾、雷暴都会被转成具体可执行的提醒。
- **语音朗读** — 整段播报可朗读，语速与音调可调，可选择朗读哪些板块。
- **通知** — 播报定时本地通知，另有独立的「离家提醒」在播报后一段时间触发。
- **桌面小组件** — Android AppWidget 与 iOS WidgetKit 扩展，无需打开应用即可查看播报。
- **桌面迷你窗口** — 在 macOS / Windows / Linux 上，小组件体验以常驻置顶的精简窗口呈现。
- **外观** — 浅色 / 深色 / 跟随系统主题，中英文切换，温度单位切换，导航栏位置可配置（底部 / 左侧 / 顶部）。
- **应用内更新** — 启动或手动检测 GitHub Release，用 HTTP Range 断点续传下载，Markdown 渲染更新日志。
- **家里 WiFi 离家提醒** — 可把定时离家提醒改为「断开家里 WiFi 时提醒」；Android 上由前台服务常驻监听，应用被关闭也有效。
- **通知诊断** — 设置页一键查看通知权限、精确闹钟、电池优化白名单、设备时区与待触发提醒，并提供 1 分钟测试闹钟与震动开关（默认开启）。
- **语音引擎选择** — 保留系统默认，或选择设备上已安装的第三方 TTS 引擎（Android）。

## 平台支持

| 能力 | Android | iOS | macOS | Windows | Linux | Web |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| 天气、日程、清单 | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| 定时通知 | ✔ | ✔ | ✔ | ✔ | ✔ | — |
| 语音朗读 | ✔ | ✔ | ✔ | ✔ | — | ✔ |
| 桌面小组件 | ✔ | ✔ | — | — | — | — |
| 迷你窗口 | — | — | ✔ | ✔ | ✔ | — |
| 当前位置 | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| 应用内更新安装 / 打开 | ✔ | — | ✔ | ✔ | ✔ | — |
| 家里 WiFi 离家提醒 | ✔ | ⚠ | ✔ | ✔ | ✔ | — |

**Web 限制。** 浏览器无法预约未来的通知，且通知权限必须由用户手势触发。因此应用降级为页面内定时器：只有标签页存活时播报才会触发。语音朗读走浏览器自带的语音合成。

**Linux 限制。** `flutter_tts` 没有 Linux 实现，因此该平台禁用语音，播报仅通过通知送达。

**更新说明。** Android 下载后直接打开 APK 安装；桌面端下载对应压缩包并交给系统打开；iOS 与 Web 无法从下载文件安装，改为打开发布页。GitHub 未认证 API 每小时限 60 次请求。

**家里 WiFi 说明。** Android 的检测由前台服务完成（状态栏会有一条低优先级常驻通知），应用进程被杀或重启后依然生效；读取 SSID 需要定位权限（点击「使用当前网络」时申请）。iOS 需要 `com.apple.developer.networking.wifi-info` entitlement 及对应的签名配置，否则该设置不可用，仍可使用定时提醒。

**播报可靠性。** 每日播报由系统闹钟机制触发，应用关闭也能像闹钟一样响 —— 前提是已授予通知权限与精确闹钟权限。部分厂商 ROM（小米/华为等）还需加入电池优化白名单；设置页的「通知诊断」面板逐项引导，并提供 1 分钟测试闹钟验证整条链路。

## 截图

以下截图来自 Web 构建，分辨率 1440 × 1000，天气数据为 Open-Meteo 实时返回。

| 今日 · 浅色 | 今日 · 深色 |
| :--- | :--- |
| ![今日播报页（浅色）](docs/screenshots/today-desktop.png) | ![今日播报页（深色）](docs/screenshots/today-dark.png) |

| 日程 | 离家清单 |
| :--- | :--- |
| ![日程页](docs/screenshots/agenda-desktop.png) | ![离家清单页](docs/screenshots/checklist-desktop.png) |

设置页包含主题、语言、导航栏位置、播报时间、离家提醒与语音选项：

![设置页](docs/screenshots/settings-dark.png)

## 在线体验与 CI/CD

- **Web 在线版：** <https://liudonghua123.github.io/morning-brief/> — 每次推送到 `main` 后自动构建并部署。
- **Release：** <https://github.com/liudonghua123/morning-brief/releases> — 每次推送 `v*` tag 后自动创建并上传安装包。

`.github/workflows/gh-pages.yml` 使用正确的 base href 构建 Web 包并发布到 `gh-pages` 分支。`.github/workflows/release.yml` 并行构建 Android、Web、Linux、Windows、macOS 与 iOS（Flutter 3.50.0），再把所有产物上传到 GitHub Release。iOS 产物未签名（仓库不存放签名凭据），需在本地签名后才能安装到设备。

## 架构

```
lib/
├── main.dart                    应用入口、本地化与主题装配
├── core/
│   ├── constants.dart           通知 ID、存储键、小组件 ID
│   ├── platform_capabilities.dart  各平台能力开关
│   └── theme.dart               配色方案、组件主题、强调色
├── l10n/
│   └── app_strings.dart         手写的中英文本地化委托
├── models/                      不可变数据模型，支持 JSON 往返
│   ├── app_settings.dart
│   ├── briefing.dart
│   ├── checklist_item.dart
│   ├── schedule_item.dart
│   └── weather.dart
├── services/                    IO 与平台集成
│   ├── advice_engine.dart       天气 → 建议 + 清单条件过滤
│   ├── briefing_composer.dart   组装每日播报
│   ├── home_widget_service.dart Android/iOS 桌面小组件
│   ├── location_service.dart    设备定位
│   ├── mini_window_service.dart 桌面置顶窗口
│   ├── notification_service.dart 六端本地通知
│   ├── speech_service.dart      文字转语音
│   ├── storage_service.dart     SharedPreferences 持久化
│   └── weather_service.dart     Open-Meteo 预报 / 地理编码 / 空气质量
├── state/
│   └── app_state.dart           单一 ChangeNotifier 承载全局状态
└── ui/
    ├── home_shell.dart          导航外壳（底部 / 左侧 / 顶部）
    ├── screens/                 今日、日程、清单、设置
    └── widgets/                 动态背景、天气图标、迷你卡片
```

### 设计取舍

- **单一 `ChangeNotifier`。** 数据量小且每个页面都需要同一份播报，单一数据源比分散多个 provider 更简单。
- **纯函数建议引擎。** `AdviceEngine` 与 `BriefingComposer` 不做任何 IO，既容易测试，也保证通知、语音、卡片三处内容完全一致。
- **能力开关而非平台判断。** `PlatformCapabilities` 在启动时解析一次，UI 与服务只读开关，不再散落 `Platform.isXxx`。
- **零代码生成。** 本地化用手写委托，工作流里不需要 `build_runner`。
- **零密钥。** Open-Meteo 不需要凭据，应用无需任何密钥管理。

## 开始使用

### 环境要求

- Flutter 3.50 及以上（Dart 3.14+）
- Android：Android SDK、JDK 17
- iOS / macOS：Xcode
- Linux：GTK 3、X11、Xi 开发库
  ```bash
  sudo apt-get install libgtk-3-dev libx11-dev libxi-dev
  ```

### 运行

```bash
flutter pub get
flutter run -d <device>
```

### 构建

```bash
flutter build apk --release
flutter build ios --release
flutter build macos --release
flutter build windows --release
flutter build linux --release
flutter build web --release
```

### 测试与分析

```bash
flutter analyze
flutter test
```

## 平台接入说明

**iOS 小组件扩展。** `ios/MorningBriefWidget/` 包含 WidgetKit 扩展源码，`Runner.xcodeproj` 已注册 `MorningBriefWidget` 扩展 target、将其嵌入主应用，并为两个 target 配置 App Group `group.com.morningbrief.app`。真机运行前，请用 Xcode 打开 `ios/Runner.xcworkspace`，为 `Runner` 和 `MorningBriefWidget` 两个 target 开启 **App Groups** 能力（entitlements 中已填好 group ID）。小组件从主屏幕小组件选择器添加，点击后通过 `morningbrief://brief` 跳转回应用。

**Android 小组件。** 已完整接好：Provider、布局、清单条目都在 `android/app/src/main` 下。在桌面长按添加小组件即可看到「Morning Brief」。App 模块按 SDK 37 编译并开启 core library desugaring，这是 `flutter_local_notifications` 23.x 的要求。

**Gradle 分发源。** `android/gradle/wrapper/gradle-wrapper.properties` 使用腾讯云镜像，因为部分网络无法访问 `services.gradle.org`。如需官方源，请把 `distributionUrl` 改回去。

**通知权限。** Android 13+ 需要 `POST_NOTIFICATIONS`，应用会在设置页申请。Android 12+ 准点送达需要精确闹钟权限，被拒绝时应用会降级为非精确闹钟。

## 隐私

所有日程与清单数据只保存在本机 `SharedPreferences`。唯一的网络请求是发往 Open-Meteo（预报、地理编码、空气质量），只携带你选择的城市坐标。定位仅在你主动点击「使用当前位置」时读取，且只会作为经纬度出现在天气请求中。

## 贡献

1. Fork 仓库并创建特性分支。
2. 保持 `flutter analyze` 无告警、`flutter test` 全绿。
3. 遵循既有分层：模型不可变、服务负责 IO、Widget 只做展示。
4. 提交 Pull Request，说明改动内容与已测试的平台。

## 许可证

[MIT](./LICENSE)
