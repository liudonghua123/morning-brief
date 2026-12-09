import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morning_brief/services/wifi_presence_service.dart';

void main() {
  group('SSID normalization', () {
    test('strips platform quotes and unknown markers', () {
      expect(WifiPresenceService.normalizeSsid('"HomeWiFi"'), 'HomeWiFi');
      expect(WifiPresenceService.normalizeSsid('<unknown ssid>'), '');
      expect(WifiPresenceService.normalizeSsid('  Office  '), 'Office');
      expect(WifiPresenceService.normalizeSsid(null), '');
    });
  });

  group('Departure decision', () {
    test('does not fire unless we were at home', () {
      expect(
        WifiPresenceService.shouldLeave(
          wasAtHome: false,
          results: const <ConnectivityResult>[ConnectivityResult.mobile],
          ssid: null,
          homeSsid: 'Home',
        ),
        isFalse,
      );
    });

    test('fires when leaving Wi-Fi entirely', () {
      expect(
        WifiPresenceService.shouldLeave(
          wasAtHome: true,
          results: const <ConnectivityResult>[ConnectivityResult.mobile],
          ssid: null,
          homeSsid: 'Home',
        ),
        isTrue,
      );
    });

    test('fires on a different Wi-Fi network', () {
      expect(
        WifiPresenceService.shouldLeave(
          wasAtHome: true,
          results: const <ConnectivityResult>[ConnectivityResult.wifi],
          ssid: '"Office"',
          homeSsid: 'Home',
        ),
        isTrue,
      );
    });

    test('stays quiet when the SSID is unknown or still home', () {
      expect(
        WifiPresenceService.shouldLeave(
          wasAtHome: true,
          results: const <ConnectivityResult>[ConnectivityResult.wifi],
          ssid: null,
          homeSsid: 'Home',
        ),
        isFalse,
      );
      expect(
        WifiPresenceService.shouldLeave(
          wasAtHome: true,
          results: const <ConnectivityResult>[ConnectivityResult.wifi],
          ssid: 'Home',
          homeSsid: 'Home',
        ),
        isFalse,
      );
    });
  });
}
