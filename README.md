# Morning Brief

> A cross-platform Flutter app that delivers a single morning briefing: today's weather, your agenda, and a leaving-home checklist — on schedule, spoken aloud.

[![Deploy Web to GitHub Pages](https://github.com/liudonghua123/morning-brief/actions/workflows/gh-pages.yml/badge.svg)](https://github.com/liudonghua123/morning-brief/actions/workflows/gh-pages.yml)
[![Release](https://github.com/liudonghua123/morning-brief/actions/workflows/release.yml/badge.svg)](https://github.com/liudonghua123/morning-brief/actions/workflows/release.yml)

[简体中文](./README.zh_CN.md) | English

## Features

- **Daily morning briefing** — one composed card combining weather, agenda and checklist, delivered at a time you choose on the days you choose.
- **Weather** — current conditions, hourly and 7-day forecast, apparent temperature, humidity, wind, UV index, air quality, sunrise and sunset. Powered by [Open-Meteo](https://open-meteo.com): free, no API key, no account.
- **Agenda** — manage schedules in-app with repeat rules (once / daily / weekdays / weekends / custom days), categories, locations, notes and per-item reminders.
- **Leaving-home checklist** — items can be conditional. "Umbrella" only appears when rain or snow is expected, "Mask" only when air quality is poor, "Warm coat" only when it feels cold.
- **Derived advice** — rain, snow, temperature extremes, large diurnal swing, wind, air quality, UV, fog and thunderstorms are turned into concrete suggestions.
- **Speech** — the whole briefing is read aloud with configurable speed and pitch; you choose which sections are spoken.
- **Notifications** — scheduled local notifications for the briefing, plus a separate leaving-home reminder a configurable time later.
- **Home screen widget** — Android AppWidget and iOS WidgetKit extension show the briefing without opening the app.
- **Desktop mini window** — on macOS, Windows and Linux the widget experience becomes a compact always-on-top window.
- **Appearance** — light / dark / system theme, English and Simplified Chinese, temperature unit, and a configurable navigation position (bottom / left / top).
- **Self-updater** — checks GitHub releases on startup or on demand, resumes interrupted downloads with HTTP Range requests, and renders the release notes as Markdown.
- **Home Wi-Fi departure** — optionally replace the timed leaving-home reminder with a trigger that fires when the device leaves your configured home network. On Android a foreground service keeps watching even when the app is closed.
- **Notification diagnostics** — a settings panel shows notification permission, exact-alarm access, battery-optimization exemption, device timezone and pending alarms, plus a 1-minute alarm test and a vibration toggle (on by default).
- **TTS engine selection** — keep the system speech engine or pick any installed third-party engine (Android).

## Platform support

| Capability | Android | iOS | macOS | Windows | Linux | Web |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| Weather, agenda, checklist | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| Scheduled notifications | ✔ | ✔ | ✔ | ✔ | ✔ | — |
| Speech (TTS) | ✔ | ✔ | ✔ | ✔ | — | ✔ |
| Home screen widget | ✔ | ✔ | — | — | — | — |
| Mini window | — | — | ✔ | ✔ | ✔ | — |
| Current location | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| In-app update install / open | ✔ | — | ✔ | ✔ | ✔ | — |
| Home Wi-Fi departure trigger | ✔ | ⚠ | ✔ | ✔ | ✔ | — |

**Web limitations.** Browsers cannot schedule future notifications, and permission must be granted through a user gesture. The app therefore falls back to an in-page timer: the briefing fires while the tab is alive. Speech works through the browser's speech synthesis.

**Linux limitations.** `flutter_tts` has no Linux implementation, so speech is disabled there; the briefing is delivered through notifications only.

**Updater notes.** Android downloads and opens the APK directly. Desktop platforms download the matching archive and hand it to the OS; iOS and Web cannot install from a downloaded file, so they open the release page instead. Unauthenticated GitHub API calls are rate limited to 60 per hour.

**Home Wi-Fi notes.** On Android the departure check runs in a foreground service (a persistent low-priority notification is shown), so it keeps working after the app process is killed and restarts on boot. Android needs location permission to read the SSID (requested when you tap "Use current network"). iOS needs the `com.apple.developer.networking.wifi-info` entitlement plus an approved provisioning profile; without it the setting is hidden and the timed reminder remains available.

**Briefing reliability.** The daily briefing is delivered by the OS alarm scheduler, so it fires like a clock app even when the app is closed — provided notification permission and exact-alarm access are granted. Some vendor ROMs (Xiaomi/Huawei and others) additionally require the battery-optimization exemption; the diagnostics panel in Settings walks through each item and offers a 1-minute test alarm to verify the whole chain.

## Screenshots

Captured from the Web build at 1440 × 1000 with live Open-Meteo data.

| Today — light theme | Today — dark theme |
| :--- | :--- |
| ![Today screen, light theme](docs/screenshots/today-desktop.png) | ![Today screen, dark theme](docs/screenshots/today-dark.png) |

| Agenda | Leaving-home checklist |
| :--- | :--- |
| ![Agenda screen](docs/screenshots/agenda-desktop.png) | ![Leaving-home checklist screen](docs/screenshots/checklist-desktop.png) |

Settings — theme, language, navigation position, briefing time, reminder and speech options:

![Settings screen](docs/screenshots/settings-dark.png)

## Live demo and CI/CD

- **Web demo:** <https://liudonghua123.github.io/morning-brief/> — built and deployed from every push to `main`.
- **Releases:** <https://github.com/liudonghua123/morning-brief/releases> — created on every `v*` tag push.

`.github/workflows/gh-pages.yml` builds the Web bundle with the correct base href and publishes it to the `gh-pages` branch. `.github/workflows/release.yml` builds Android, Web, Linux, Windows, macOS and iOS in parallel (Flutter 3.50.0), then attaches all artifacts to the GitHub Release. The iOS archive is unsigned because no signing credentials are stored in the repository; sign it locally to install on a device.

## Architecture

```
lib/
├── main.dart                    App entry, localization and theme wiring
├── core/
│   ├── constants.dart           Notification ids, storage keys, widget ids
│   ├── platform_capabilities.dart  Per-platform feature flags
│   └── theme.dart               Color scheme, component themes, accents
├── l10n/
│   └── app_strings.dart         Hand-written EN/ZH localization delegate
├── models/                      Immutable data models with JSON round-trip
│   ├── app_settings.dart
│   ├── briefing.dart
│   ├── checklist_item.dart
│   ├── schedule_item.dart
│   └── weather.dart
├── services/                    I/O and platform integration
│   ├── advice_engine.dart       Weather → advice + checklist filtering
│   ├── briefing_composer.dart   Assembles the daily briefing
│   ├── home_widget_service.dart Android/iOS home screen widget
│   ├── location_service.dart    Device position
│   ├── mini_window_service.dart Desktop always-on-top window
│   ├── notification_service.dart Six-platform local notifications
│   ├── speech_service.dart      Text-to-speech
│   ├── storage_service.dart     SharedPreferences persistence
│   └── weather_service.dart     Open-Meteo forecast, geocoding, air quality
├── state/
│   └── app_state.dart           Single ChangeNotifier holding app state
└── ui/
    ├── home_shell.dart          Navigation chrome (bottom / left / top)
    ├── screens/                 Today, agenda, checklist, settings
    └── widgets/                 Animated background, weather icons, mini card
```

### Design decisions

- **One `ChangeNotifier`.** The data set is small and every screen needs the same briefing, so a single source of truth is simpler than scattering state across providers.
- **Pure advice engine.** `AdviceEngine` and `BriefingComposer` have no I/O, which makes them trivially testable and guarantees that the notification, the speech and the on-screen card always agree.
- **Capability flags over platform checks.** `PlatformCapabilities` is resolved once at startup; UI and services consult flags instead of branching on `Platform.isXxx`.
- **No code generation.** Localization is a hand-written delegate, so there is no `build_runner` step in the workflow.
- **No API keys.** Open-Meteo needs no credentials, so the app ships without secret management.

## Getting started

### Requirements

- Flutter 3.50 or later (Dart 3.14+)
- For Android: Android SDK, JDK 17
- For iOS/macOS: Xcode
- For Linux: GTK 3, X11 and Xi development files
  ```bash
  sudo apt-get install libgtk-3-dev libx11-dev libxi-dev
  ```

### Run

```bash
flutter pub get
flutter run -d <device>
```

### Build

```bash
flutter build apk --release
flutter build ios --release
flutter build macos --release
flutter build windows --release
flutter build linux --release
flutter build web --release
```

### Test and analyze

```bash
flutter analyze
flutter test
```

## Platform setup notes

**iOS widget extension.** `ios/MorningBriefWidget/` contains the WidgetKit extension source, and `Runner.xcodeproj` already registers the `MorningBriefWidget` app-extension target, embeds it in the app, and assigns the `group.com.morningbrief.app` App Group to both targets. Before running on a real device, open `ios/Runner.xcworkspace` in Xcode and enable the **App Groups** capability for both the `Runner` and `MorningBriefWidget` targets (the group ID is prefilled in the entitlements files). The widget is added from the Home Screen widget picker; tapping it deep-links to `morningbrief://brief`.

**Android widget.** Fully wired: provider, layout and manifest entries are in `android/app/src/main`. It appears in the launcher's widget picker as "Morning Brief". The app module compiles against SDK 37 and enables core library desugaring, both required by `flutter_local_notifications` 23.x.

**Gradle distribution.** `android/gradle/wrapper/gradle-wrapper.properties` uses a Tencent Cloud mirror because `services.gradle.org` is unreachable on some networks. Change `distributionUrl` back to the official URL if you prefer the upstream source.

**Notification permissions.** Android 13+ requires `POST_NOTIFICATIONS`; the app requests it from Settings. Android 12+ requires exact-alarm permission for on-the-minute delivery; the app degrades to an inexact alarm if denied.

## Privacy

All schedules and checklist items stay on the device, stored in `SharedPreferences`. The only network requests go to Open-Meteo (forecast, geocoding, air quality) with your chosen coordinates. Location is read only when you explicitly tap "Use current location", and it is never sent anywhere except as latitude/longitude in the weather request.

## Contributing

1. Fork the repository and create a feature branch.
2. Keep `flutter analyze` clean and `flutter test` green.
3. Follow the existing structure: models are immutable, services own I/O, widgets stay presentational.
4. Open a pull request describing the change and the platforms you tested.

## License

[MIT](./LICENSE)
