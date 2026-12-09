import 'package:flutter_test/flutter_test.dart';
import 'package:morning_brief/core/platform_capabilities.dart';
import 'package:morning_brief/models/app_release.dart';
import 'package:morning_brief/services/storage_service.dart';
import 'package:morning_brief/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlatformCapabilities caps(String label) => PlatformCapabilities(
  isWeb: label == 'Web',
  isMobile: label == 'Android' || label == 'iOS',
  isDesktop: label != 'Android' && label != 'iOS' && label != 'Web',
  supportsScheduledNotifications: label != 'Web',
  supportsSpeech: true,
  supportsHomeScreenWidget: label == 'Android' || label == 'iOS',
  supportsMiniWindow: label != 'Android' && label != 'iOS' && label != 'Web',
  supportsSystemLocation: true,
  supportsWifiSsid: label != 'iOS' && label != 'Web',
  supportsInAppInstall: label == 'Android',
);

AppRelease release() => AppRelease.fromJson(<String, dynamic>{
  'tag_name': 'v1.2.0',
  'name': 'v1.2.0',
  'body': '# Changes\n\n- Fixed rain advice',
  'html_url':
      'https://github.com/liudonghua123/morning-brief/releases/tag/v1.2.0',
  'published_at': '2026-12-09T00:00:00Z',
  'assets': <dynamic>[
    <String, dynamic>{
      'name': 'MorningBrief-v1.2.0-android.apk',
      'browser_download_url': 'https://example.com/android.apk',
      'size': 100,
    },
    <String, dynamic>{
      'name': 'MorningBrief-v1.2.0-macos.zip',
      'browser_download_url': 'https://example.com/macos.zip',
      'size': 200,
    },
    <String, dynamic>{
      'name': 'MorningBrief-v1.2.0-windows-x64.zip',
      'browser_download_url': 'https://example.com/windows.zip',
      'size': 300,
    },
    <String, dynamic>{
      'name': 'MorningBrief-v1.2.0-linux-x64.tar.gz',
      'browser_download_url': 'https://example.com/linux.tar.gz',
      'size': 400,
    },
    <String, dynamic>{
      'name': 'MorningBrief-v1.2.0-web.zip',
      'browser_download_url': 'https://example.com/web.zip',
      'size': 500,
    },
    <String, dynamic>{
      'name': 'MorningBrief-v1.2.0-ios-unsigned.zip',
      'browser_download_url': 'https://example.com/ios.zip',
      'size': 600,
    },
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Version comparison', () {
    test('handles equal and padded versions', () {
      expect(UpdateService.compareVersions('1.0.0', '1.0.0'), 0);
      expect(UpdateService.compareVersions('1.0', '1.0.0'), 0);
      expect(UpdateService.compareVersions('1.0.0+1', '1.0.0'), 0);
    });

    test('orders versions numerically', () {
      expect(UpdateService.compareVersions('1.2.0', '1.0.9'), 1);
      expect(UpdateService.compareVersions('1.0.9', '1.2.0'), -1);
      expect(UpdateService.compareVersions('2.0.0', '1.99.99'), 1);
    });
  });

  group('Release parsing', () {
    test('reads tag, body and assets', () {
      final r = release();
      expect(r.version, '1.2.0');
      expect(r.body, contains('# Changes'));
      expect(r.assets.length, 6);
    });

    test('checkpoints match by asset name and url', () {
      final asset = release().assets.first;
      final checkpoint = DownloadCheckpoint(
        assetName: asset.name,
        url: asset.url,
        path: '/tmp/a.apk',
        received: 42,
        total: 100,
      );
      expect(checkpoint.matches(asset), isTrue);
      expect(
        checkpoint.matches(
          ReleaseAsset(name: asset.name, url: 'https://other', size: 100),
        ),
        isFalse,
      );
    });
  });

  group('Asset selection', () {
    late StorageService storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      storage = await StorageService.create();
    });

    for (final entry in <MapEntry<String, String>>[
      const MapEntry<String, String>('Android', 'android.apk'),
      const MapEntry<String, String>('iOS', 'ios.zip'),
      const MapEntry<String, String>('macOS', 'macos.zip'),
      const MapEntry<String, String>('Windows', 'windows.zip'),
      const MapEntry<String, String>('Linux', 'linux.tar.gz'),
      const MapEntry<String, String>('Web', 'web.zip'),
    ]) {
      test('${entry.key} picks its installer', () {
        final service = UpdateService(
          storage,
          caps(entry.key),
          platformKey: entry.key,
        );
        expect(service.selectAsset(release())?.url, contains(entry.value));
      });
    }
  });
}
