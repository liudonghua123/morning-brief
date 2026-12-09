import 'package:flutter/foundation.dart';

/// Runtime capability flags, resolved once at startup.
///
/// The app targets six platforms with very different capabilities, so every
/// feature that depends on a platform service consults these flags instead of
/// branching on `Platform.isXxx` inline.
@immutable
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.isWeb,
    required this.isMobile,
    required this.isDesktop,
    required this.supportsScheduledNotifications,
    required this.supportsSpeech,
    required this.supportsHomeScreenWidget,
    required this.supportsMiniWindow,
    required this.supportsSystemLocation,
    required this.supportsWifiSsid,
    required this.supportsInAppInstall,
  });

  /// Build the capability set for the current platform.
  factory PlatformCapabilities.current() {
    if (kIsWeb) {
      return const PlatformCapabilities(
        isWeb: true,
        isMobile: false,
        isDesktop: false,
        // Browsers cannot schedule future notifications; the app falls back to
        // an in-page timer that only fires while the tab is alive.
        supportsScheduledNotifications: false,
        supportsSpeech: true,
        supportsHomeScreenWidget: false,
        supportsMiniWindow: false,
        supportsSystemLocation: true,
        supportsWifiSsid: false,
        supportsInAppInstall: false,
      );
    }

    final isMobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final isDesktop = !isMobile;

    return PlatformCapabilities(
      isWeb: false,
      isMobile: isMobile,
      isDesktop: isDesktop,
      supportsScheduledNotifications: true,
      // Linux has no TTS implementation behind flutter_tts.
      supportsSpeech: defaultTargetPlatform != TargetPlatform.linux,
      supportsHomeScreenWidget: isMobile,
      supportsMiniWindow: isDesktop,
      supportsSystemLocation: true,
      // SSID lookup needs platform permissions; iOS additionally requires a
      // provisioning profile with the Access Wi-Fi information entitlement.
      supportsWifiSsid: defaultTargetPlatform != TargetPlatform.iOS,
      supportsInAppInstall: defaultTargetPlatform == TargetPlatform.android,
    );
  }

  final bool isWeb;
  final bool isMobile;
  final bool isDesktop;
  final bool supportsScheduledNotifications;
  final bool supportsSpeech;
  final bool supportsHomeScreenWidget;
  final bool supportsMiniWindow;
  final bool supportsSystemLocation;
  final bool supportsWifiSsid;
  final bool supportsInAppInstall;

  /// Human readable platform label, mostly for the about section.
  String get label {
    if (isWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }
}
