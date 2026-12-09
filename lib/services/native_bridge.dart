import 'dart:async';

import 'package:flutter/services.dart';

/// Bridge to Android-only native helpers.
///
/// Carries two capabilities that have no cross-platform plugin:
/// the battery-optimization whitelist, and the home-Wi-Fi foreground
/// monitoring service that keeps the departure reminder alive after the
/// app process is killed.
class NativeBridge {
  static const MethodChannel _channel = MethodChannel('morning_brief/native');

  bool _failed = false;

  /// Whether the app is exempt from battery optimizations (Android).
  Future<bool> isIgnoringBatteryOptimizations() async {
    if (_failed) return true;
    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          true;
    } on MissingPluginException {
      _failed = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Show the system dialog asking to exempt the app from battery
  /// optimizations. Returns true when the request was sent.
  Future<bool> requestIgnoreBatteryOptimizations() async {
    try {
      return await _channel.invokeMethod<bool>(
            'requestIgnoreBatteryOptimizations',
          ) ??
          false;
    } on MissingPluginException {
      _failed = true;
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Start the foreground home-Wi-Fi monitor (Android).
  Future<void> startWifiMonitor({
    required String homeSsid,
    required bool vibrate,
  }) async {
    if (homeSsid.isEmpty) return;
    try {
      await _channel.invokeMethod('startWifiMonitor', <String, dynamic>{
        'homeSsid': homeSsid,
        'vibrate': vibrate,
      });
    } on MissingPluginException {
      _failed = true;
    } catch (e) {
      assert(() {
        // ignore: avoid_print
        print('startWifiMonitor failed: $e');
        return true;
      }());
    }
  }

  /// Stop the foreground home-Wi-Fi monitor (Android).
  Future<void> stopWifiMonitor() async {
    try {
      await _channel.invokeMethod('stopWifiMonitor');
    } on MissingPluginException {
      _failed = true;
    } catch (_) {
      // Ignore: the service may simply not be running.
    }
  }
}
