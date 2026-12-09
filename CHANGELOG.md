# Changelog

Notable changes to Morning Brief. Latest first.
Release notes for each version are extracted from this file and published to
GitHub Releases, and are rendered in the in-app update dialog.

## v1.1.2

### 修复

- **Android 晨间播报 / 离家提醒 / 测试播报不触发**：进一步排查通知链路。
  - 新增「通知诊断」面板（设置 → 通知）：一键查看通知权限、精确闹钟权限、
    电池优化白名单、设备时区与待触发通知数量，并提供「1 分钟后测试」按钮，
    用于验证系统闹钟链路是否正常。
  - 提供电池优化白名单申请入口；国产 ROM（小米/华为等）会拦截闹钟，
    加入白名单后定时播报与闹钟一样可靠，应用被杀也能触发。

### 新增

- **WiFi 离家提醒支持常驻后台**：Android 前台服务监听网络变化并轮询 SSID，
  应用被杀或重启后依然有效，断开家里 WiFi 即提醒（状态栏会显示常驻通知）。
- **震动开关**（默认开启）：可在通知设置中关闭提醒震动。
- **TTS 引擎选择**：可保留系统默认，或选择设备上已安装的第三方引擎
  （如 Google TTS 等），设置 → 语音中切换。

### 其他

- Release 更新日志改为由 `CHANGELOG.md` 生成，内容为真实变更而非构建模板。

### Fixes

- Android briefing / leaving-home reminder / test briefing: added a
  notification diagnostics panel and a 1-minute scheduled test to verify the
  alarm path; added a battery-optimization whitelist entry point.
- Added a foreground service on Android so the home-Wi-Fi departure reminder
  works even when the app process is killed.
- Added a vibration toggle (default on) and TTS engine selection
  (system default or any installed third-party engine).

## v1.1.1

### 修复

- 定时播报时区错误：`tz.local` 未初始化为设备时区（默认 UTC），导致每日闹钟
  晚若干小时触发。现通过设备 IANA 时区初始化，读取失败时按 UTC 偏移回退。
- 精确闹钟权限被拒时自动降级为非精确闹钟，调度不再静默失败。
- 测试播报前自动请求 Android 13+ 通知权限。
- 应用回到前台时刷新 WiFi 在家状态并重同步通知。

### Fixes

- Timezone fix: pin `tz.local` to the device zone (was UTC by default).
- Fall back to inexact alarms when exact-alarm access is denied.
- Request the Android 13+ notification permission before showing.
- Refresh Wi-Fi presence and resync notifications on app resume.

## v1.1.0

### 新增

- 应用内自更新：启动或手动检测 GitHub Release，Markdown 渲染更新日志，
  断点续传下载（HTTP Range + 检查点持久化），下载后按平台打开安装。
- 断开家里 WiFi 触发离家提醒（SSID 一键记录），与原「播报后提醒」可切换。

### Added

- Self-updater with GitHub Release check, Markdown notes, resumable downloads
  and platform-aware install handling.
- Home Wi-Fi departure trigger for the leaving-home reminder.

## v1.0.0

### 首个版本

- 每日晨间播报：天气 + 日程 + 离家清单，定时通知与语音朗读。
- 六平台支持：Android / iOS / macOS / Windows / Linux / Web。
- 桌面小组件（Android）、迷你窗口（桌面端）、双语界面与主题切换。

### Initial release

- Daily morning briefing: weather + agenda + leaving-home checklist with
  scheduled notification and speech, across six platforms.
