import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart';

/// Watches connectivity and fires when the device stops being "at home".
///
/// The listener is only active while the app process is alive; mobile OSes do
/// not allow a long-lived Dart stream subscription after the app is killed.
class WifiPresenceService {
  WifiPresenceService({
    Connectivity? connectivity,
    NetworkInfo? networkInfo,
    this.onLeaveHome,
    this.onReturnHome,
  }) : _connectivity = connectivity ?? Connectivity(),
       _networkInfo = networkInfo ?? NetworkInfo();

  final Connectivity _connectivity;
  final NetworkInfo _networkInfo;
  VoidCallback? onLeaveHome;
  VoidCallback? onReturnHome;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  String _homeSsid = '';
  bool _enabled = false;
  bool _wasAtHome = false;
  bool _unavailable = false;

  bool get isEnabled => _enabled;
  bool get wasAtHome => _wasAtHome;
  bool get isUnavailable => _unavailable;

  /// Android wraps SSIDs in quotes; strip them and other artefacts.
  static String normalizeSsid(String? value) {
    if (value == null) return '';
    var ssid = value.trim();
    if (ssid.length >= 2 && ssid.startsWith('"') && ssid.endsWith('"')) {
      ssid = ssid.substring(1, ssid.length - 1);
    }
    if (ssid.toLowerCase() == '<unknown ssid>') return '';
    return ssid.trim();
  }

  /// Read the current Wi-Fi SSID, or null when the platform cannot provide it.
  Future<String?> currentSsid() async {
    if (kIsWeb) return null;
    try {
      final value = await _networkInfo.getWifiName();
      final normalized = normalizeSsid(value);
      return normalized.isEmpty ? null : normalized;
    } catch (_) {
      return null;
    }
  }

  void configure({required bool enabled, required String homeSsid}) {
    _enabled = enabled;
    _homeSsid = normalizeSsid(homeSsid);
    _unavailable = enabled && kIsWeb;
    if (!_enabled || _homeSsid.isEmpty) {
      _wasAtHome = false;
    }
  }

  Future<void> start({bool checkInitial = true}) async {
    if (kIsWeb || !_enabled || _homeSsid.isEmpty) return;
    await stop();
    if (checkInitial) {
      final current = await currentSsid();
      _wasAtHome = current != null && current == _homeSsid;
    }
    _subscription = _connectivity.onConnectivityChanged.listen(_onChanged);
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> refresh() async {
    if (!_enabled || _homeSsid.isEmpty) return;
    final current = await currentSsid();
    if (current != null && current == _homeSsid) {
      _wasAtHome = true;
    }
  }

  /// Pure decision helper, kept separate so it can be unit tested.
  static bool shouldLeave({
    required bool wasAtHome,
    required List<ConnectivityResult> results,
    required String? ssid,
    required String homeSsid,
  }) {
    if (!wasAtHome || homeSsid.isEmpty) return false;
    final hasWifi = results.any((r) => r == ConnectivityResult.wifi);
    if (!hasWifi) return true;
    if (ssid == null || ssid.isEmpty) return false;
    return normalizeSsid(ssid) != homeSsid;
  }

  Future<void> _onChanged(List<ConnectivityResult> results) async {
    if (!_enabled || _homeSsid.isEmpty) return;

    final ssid = await currentSsid();
    if (shouldLeave(
      wasAtHome: _wasAtHome,
      results: results,
      ssid: ssid,
      homeSsid: _homeSsid,
    )) {
      _wasAtHome = false;
      onLeaveHome?.call();
      return;
    }

    if (ssid != null && normalizeSsid(ssid) == _homeSsid) {
      if (!_wasAtHome) onReturnHome?.call();
      _wasAtHome = true;
    }
  }

  Future<void> dispose() => stop();
}
