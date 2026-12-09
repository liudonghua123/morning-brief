import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/constants.dart';
import '../core/platform_capabilities.dart';
import '../models/briefing.dart';
import '../models/weather.dart';

/// Pushes the current briefing into the platform home screen widget.
///
/// Only Android and iOS have a real home screen widget. On every other platform
/// the calls are no-ops and [isSupported] is false, so the UI can hide the
/// related settings.
class HomeWidgetService {
  HomeWidgetService(this.capabilities);

  final PlatformCapabilities capabilities;

  bool get isSupported => capabilities.supportsHomeScreenWidget;

  /// One-time setup: App Group on iOS, provider registration on Android.
  Future<void> initialize() async {
    if (!isSupported) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await HomeWidget.setAppGroupId(HomeWidgetConfig.appGroupId);
      }
    } catch (e) {
      debugPrint('home widget init failed: $e');
    }
  }

  /// Write the briefing into widget storage and ask the platform to redraw.
  Future<void> update({
    required Briefing briefing,
    required String title,
    required String body,
    required String tempLabel,
    required String kindLabel,
    required String agendaLine,
    required String checklistLine,
  }) async {
    if (!isSupported) return;
    try {
      await HomeWidget.saveWidgetData<String>('title', title);
      await HomeWidget.saveWidgetData<String>('body', body);
      await HomeWidget.saveWidgetData<String>('temp', tempLabel);
      await HomeWidget.saveWidgetData<String>('kind', kindLabel);
      await HomeWidget.saveWidgetData<String>('agenda', agendaLine);
      await HomeWidget.saveWidgetData<String>('checklist', checklistLine);
      await HomeWidget.saveWidgetData<String>(
        'updatedAt',
        briefing.date.toIso8601String(),
      );
      await HomeWidget.updateWidget(
        androidName: HomeWidgetConfig.androidName,
        iOSName: HomeWidgetConfig.iOSName,
      );
    } catch (e) {
      debugPrint('home widget update failed: $e');
    }
  }

  /// Ask the launcher to pin the widget, where supported (Android).
  Future<bool> requestPin() async {
    if (!isSupported) return false;
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      if (supported != true) return false;
      await HomeWidget.requestPinWidget(
        androidName: HomeWidgetConfig.androidName,
      );
      return true;
    } catch (e) {
      debugPrint('request pin failed: $e');
      return false;
    }
  }

  /// Stream of taps coming from the widget, used to navigate into the app.
  Stream<Uri?> get clicked {
    if (!isSupported) return const Stream<Uri?>.empty();
    try {
      return HomeWidget.widgetClicked;
    } catch (_) {
      return const Stream<Uri?>.empty();
    }
  }

  /// A one-line weather summary for the widget's compact layout.
  static String tempLabel(Weather? weather, String Function(double) fmt) {
    if (weather == null) return '--';
    return '${fmt(weather.temperature)}  ${fmt(weather.tempMin)}~${fmt(weather.tempMax)}';
  }
}
