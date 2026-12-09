import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants.dart';
import '../core/platform_capabilities.dart';

/// Why a notification could not be scheduled.
enum NotificationFailure {
  /// The platform has no scheduled-notification support (Web).
  unsupported,

  /// The user declined the permission.
  permissionDenied,

  /// Something else went wrong.
  error,
}

/// Result of a scheduling attempt.
class ScheduleResult {
  const ScheduleResult.ok(this.scheduledAt) : failure = null, detail = '';
  const ScheduleResult.failed(this.failure, [this.detail = ''])
    : scheduledAt = null;

  final DateTime? scheduledAt;
  final NotificationFailure? failure;
  final String detail;

  bool get isOk => failure == null;
}

/// A minimal, platform-agnostic description of a notification.
class NotificationPayload {
  const NotificationPayload({
    required this.id,
    required this.title,
    required this.body,
    this.payload,
  });

  final int id;
  final String title;
  final String body;
  final String? payload;
}

/// Cross-platform local notification service.
///
/// Six platforms behave quite differently:
///
/// * Android / iOS / macOS / Windows / Linux can schedule a notification for a
///   future instant and repeat it daily.
/// * Web can only show a notification immediately, and only after the user has
///   granted permission through a user gesture. Scheduling is impossible, so
///   the app falls back to an in-page timer handled by the scheduler service.
class NotificationService {
  NotificationService(this.capabilities);

  final PlatformCapabilities capabilities;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _tzReady = false;

  /// Invoked when the user taps a notification.
  void Function(String? payload)? onTap;

  /// Load the timezone database and pin `tz.local` to the device zone.
  ///
  /// Without [tz.setLocalLocation] the `timezone` package defaults to UTC, so
  /// a "daily 07:00" alarm would actually fire at 07:00 UTC — hours late on
  /// any non-UTC device. This was the root cause of briefings never showing
  /// in the morning.
  Future<void> _ensureLocalTimezone() async {
    if (_tzReady) return;
    tz_data.initializeTimeZones();

    tz.Location? location;
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      location = tz.getLocation(info.identifier);
    } catch (e) {
      debugPrint('failed to read device timezone: $e');
    }
    location ??= locationFromOffset(DateTime.now().timeZoneOffset);

    tz.setLocalLocation(location);
    _tzReady = true;
  }

  /// Build an IANA fixed-offset location from the current UTC offset.
  ///
  /// Note that `Etc/GMT-n` zones invert the sign: `Etc/GMT-8` is UTC+8.
  /// Exposed for tests.
  @visibleForTesting
  static tz.Location locationFromOffset(Duration offset) {
    final minutes = offset.inMinutes;
    final hours = ((minutes.abs() + 30) ~/ 60) * (minutes.isNegative ? -1 : 1);
    final name = hours == 0
        ? 'Etc/UTC'
        : (hours > 0 ? 'Etc/GMT-$hours' : 'Etc/GMT+${-hours}');
    try {
      return tz.getLocation(name);
    } catch (_) {
      return tz.UTC;
    }
  }

  /// Initialize platform channels and the timezone database.
  Future<void> initialize() async {
    if (_initialized) return;

    await _ensureLocalTimezone();

    final android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linux = LinuxInitializationSettings(defaultActionName: 'Open');
    const windows = WindowsInitializationSettings(
      appName: kAppName,
      appUserModelId: 'MorningBrief.MorningBrief.App',
      guid: '2f4a1f0c-5f2e-4b6a-9f0b-1c2d3e4f5a6b',
    );

    final settings = InitializationSettings(
      android: android,
      iOS: darwin,
      macOS: darwin,
      linux: linux,
      windows: windows,
      web: const WebInitializationSettings(),
    );

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onTap?.call(response.payload);
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('notification init failed: $e');
    }
  }

  /// Request notification permission where the platform requires it.
  ///
  /// Returns true when notifications may be shown.
  Future<bool> requestPermission() async {
    await initialize();
    if (capabilities.isWeb) {
      try {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        if (web == null) return false;
        return await web.requestNotificationsPermission() ?? false;
      } catch (e) {
        debugPrint('web notification permission failed: $e');
        return false;
      }
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return false;
        final granted = await android.requestNotificationsPermission() ?? false;
        // Exact alarms are needed for a briefing that lands on the minute.
        try {
          await android.requestExactAlarmsPermission();
        } catch (_) {
          // Optional: the app degrades to an inexact alarm.
        }
        return granted;
      case TargetPlatform.iOS:
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      case TargetPlatform.macOS:
        final macos = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        return await macos?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        return true;
    }
  }

  /// Whether the platform can currently show notifications.
  Future<bool> hasPermission() async {
    await initialize();
    if (capabilities.isWeb) {
      try {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        return web?.permissionStatus == WebNotificationPermission.granted;
      } catch (_) {
        return false;
      }
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? false;
    }
    return true;
  }

  NotificationDetails _details(
    String channelId,
    String channelName, {
    bool enableVibration = true,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelName,
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: enableVibration,
        styleInformation: const BigTextStyleInformation(''),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
      macOS: const DarwinNotificationDetails(presentAlert: true),
      linux: const LinuxNotificationDetails(
        urgency: LinuxNotificationUrgency.normal,
      ),
      windows: const WindowsNotificationDetails(),
    );
  }

  /// Show a notification right now.
  Future<void> show(
    NotificationPayload payload, {
    bool enableVibration = true,
  }) async {
    await initialize();
    if (!_initialized) return;
    await _ensureAndroidNotificationPermission();
    try {
      await _plugin.show(
        id: payload.id,
        title: payload.title,
        body: payload.body,
        notificationDetails: _details(
          NotificationIds.briefChannelId,
          kAppName,
          enableVibration: enableVibration,
        ),
        payload: payload.payload,
      );
    } catch (e) {
      debugPrint('notification show failed: $e');
    }
  }

  /// Ask for the Android 13+ POST_NOTIFICATIONS permission if it was missed.
  ///
  /// Without this, `show()` silently displays nothing and features like the
  /// test briefing appear broken even though the code ran.
  Future<void> _ensureAndroidNotificationPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return;
      final enabled = await android.areNotificationsEnabled() ?? false;
      if (!enabled) {
        await android.requestNotificationsPermission();
      }
    } catch (e) {
      debugPrint('android permission check failed: $e');
    }
  }

  /// Schedule with [AndroidScheduleMode.exactAllowWhileIdle], falling back to
  /// an inexact alarm when the OS denies exact-alarm access (Android 12+).
  Future<void> _zonedScheduleSafe({
    required int id,
    required String? title,
    required String? body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
    } catch (e) {
      debugPrint('exact schedule failed, retrying inexact: $e');
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
    }
  }

  /// Schedule a one-off notification at [when].
  Future<ScheduleResult> scheduleOnce({
    required NotificationPayload payload,
    required DateTime when,
    String channelId = NotificationIds.briefChannelId,
    String channelName = kAppName,
    bool enableVibration = true,
  }) async {
    if (!capabilities.supportsScheduledNotifications) {
      return const ScheduleResult.failed(NotificationFailure.unsupported);
    }
    await initialize();
    if (!_initialized) {
      return const ScheduleResult.failed(
        NotificationFailure.error,
        'not initialized',
      );
    }
    if (when.isBefore(DateTime.now())) {
      return const ScheduleResult.failed(
        NotificationFailure.error,
        'time in the past',
      );
    }

    try {
      await _zonedScheduleSafe(
        id: payload.id,
        title: payload.title,
        body: payload.body,
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: _details(
          channelId,
          channelName,
          enableVibration: enableVibration,
        ),
        payload: payload.payload,
      );
      return ScheduleResult.ok(when);
    } catch (e) {
      debugPrint('schedule once failed: $e');
      return ScheduleResult.failed(NotificationFailure.error, '$e');
    }
  }

  /// Schedule a notification that repeats every day at [hour]:[minute].
  Future<ScheduleResult> scheduleDaily({
    required NotificationPayload payload,
    required int hour,
    required int minute,
    String channelId = NotificationIds.briefChannelId,
    String channelName = kAppName,
    bool enableVibration = true,
  }) async {
    if (!capabilities.supportsScheduledNotifications) {
      return const ScheduleResult.failed(NotificationFailure.unsupported);
    }
    await initialize();
    if (!_initialized) {
      return const ScheduleResult.failed(
        NotificationFailure.error,
        'not initialized',
      );
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await _zonedScheduleSafe(
        id: payload.id,
        title: payload.title,
        body: payload.body,
        scheduledDate: scheduled,
        notificationDetails: _details(
          channelId,
          channelName,
          enableVibration: enableVibration,
        ),
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload.payload,
      );
      return ScheduleResult.ok(scheduled.toLocal());
    } catch (e) {
      debugPrint('schedule daily failed: $e');
      return ScheduleResult.failed(NotificationFailure.error, '$e');
    }
  }

  /// Schedule a notification that repeats on specific weekdays.
  ///
  /// Implemented as one repeating alarm per weekday, because the plugin's
  /// `matchDateTimeComponents` only supports a single day-of-week value.
  Future<ScheduleResult> scheduleWeekdays({
    required NotificationPayload payload,
    required int hour,
    required int minute,
    required List<int> weekdays,
    String channelId = NotificationIds.briefChannelId,
    String channelName = kAppName,
    bool enableVibration = true,
  }) async {
    if (!capabilities.supportsScheduledNotifications) {
      return const ScheduleResult.failed(NotificationFailure.unsupported);
    }
    if (weekdays.isEmpty) {
      return const ScheduleResult.failed(
        NotificationFailure.error,
        'no weekdays',
      );
    }
    await initialize();
    if (!_initialized) {
      return const ScheduleResult.failed(
        NotificationFailure.error,
        'not initialized',
      );
    }

    // Cancel any previously scheduled weekday slots for this payload id.
    for (var i = 0; i < 7; i++) {
      await cancel(payload.id + i);
    }

    DateTime? first;
    try {
      for (final weekday in weekdays) {
        final now = tz.TZDateTime.now(tz.local);
        var scheduled = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        // Advance to the next occurrence of this weekday.
        while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }

        await _zonedScheduleSafe(
          id: payload.id + weekday - 1,
          title: payload.title,
          body: payload.body,
          scheduledDate: scheduled,
          notificationDetails: _details(
            channelId,
            channelName,
            enableVibration: enableVibration,
          ),
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: payload.payload,
        );
        if (first == null || scheduled.toLocal().isBefore(first)) {
          first = scheduled.toLocal();
        }
      }
      return ScheduleResult.ok(first);
    } catch (e) {
      debugPrint('schedule weekdays failed: $e');
      return ScheduleResult.failed(NotificationFailure.error, '$e');
    }
  }

  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('cancel failed: $e');
    }
  }

  /// Cancel the briefing and every weekday slot derived from it.
  Future<void> cancelBriefing() async {
    for (var i = 0; i < 7; i++) {
      await cancel(NotificationIds.dailyBrief + i);
    }
  }

  Future<void> cancelLeaveReminder() async {
    for (var i = 0; i < 7; i++) {
      await cancel(NotificationIds.leaveHome + i);
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('cancelAll failed: $e');
    }
  }

  /// Pending notification ids, used by the settings screen as a sanity check.
  Future<List<int>> pendingIds() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.map((e) => e.id).toList(growable: false);
    } catch (_) {
      return const <int>[];
    }
  }

  /// Ask the user to grant exact-alarm access (opens the system settings).
  Future<bool> requestExactAlarmsPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestExactAlarmsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Whether exact alarms can currently be scheduled (Android 12+; always
  /// true on other scheduling platforms).
  Future<bool> canScheduleExact() async {
    if (!capabilities.supportsScheduledNotifications ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return capabilities.supportsScheduledNotifications;
    }
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// The device IANA timezone identifier, for the diagnostics panel.
  Future<String> deviceTimeZone() async {
    await _ensureLocalTimezone();
    return tz.local.name;
  }

  /// Schedule a one-off notification one minute from now.
  ///
  /// Diagnostic: verifies the whole alarm chain (exact alarm, timezone,
  /// notification permission) the way the daily briefing runs.
  Future<ScheduleResult> scheduleAlarmTest({
    required String title,
    required String body,
  }) {
    final when = DateTime.now().add(const Duration(minutes: 1));
    return scheduleOnce(
      payload: NotificationPayload(
        id: NotificationIds.testAlarm,
        title: title,
        body: body,
      ),
      when: when,
    );
  }

  /// Payload of the notification that launched the app, if any.
  Future<String?> launchPayload() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        return details?.notificationResponse?.payload;
      }
    } catch (_) {
      // Not supported on every platform.
    }
    return null;
  }
}
