import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

/// Where the primary navigation lives.
enum NavPosition {
  /// Bottom navigation bar (default on mobile).
  bottom,

  /// Left navigation rail (default on wide desktop windows).
  left,

  /// Top tab strip.
  top,
}

/// Language selection.
enum AppLocale {
  /// Follow the system locale.
  system,

  /// English.
  english,

  /// Simplified Chinese.
  chinese,
}

/// Temperature unit.
enum TempUnit { celsius, fahrenheit }

/// What triggers the leaving-home reminder.
enum LeaveMode {
  /// A scheduled notification a while after the morning briefing.
  afterBrief,

  /// Fire when the device stops being connected to the home Wi-Fi.
  wifiDisconnect,
}

/// User preferences, persisted as a single JSON blob.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.locale = AppLocale.system,
    this.navPosition = NavPosition.bottom,
    this.tempUnit = TempUnit.celsius,
    this.briefEnabled = true,
    this.briefHour = 7,
    this.briefMinute = 30,
    this.briefDays = const <int>[
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    ],
    this.speechEnabled = true,
    this.speechRate = 0.5,
    this.speechPitch = 1.0,
    this.notificationEnabled = true,
    this.vibrationEnabled = true,
    this.ttsEngine = '',
    this.leaveReminderEnabled = true,
    this.leaveMode = LeaveMode.afterBrief,
    this.leaveMinutesAfterBrief = 30,
    this.homeWifiSsid = '',
    this.cityName = 'Beijing',
    this.latitude = 39.9075,
    this.longitude = 116.39723,
    this.useCurrentLocation = false,
    this.includeScheduleInSpeech = true,
    this.includeChecklistInSpeech = true,
    this.includeAdviceInSpeech = true,
    this.autoCheckUpdates = true,
    this.onboardingDone = false,
  });

  final ThemeMode themeMode;
  final AppLocale locale;
  final NavPosition navPosition;
  final TempUnit tempUnit;

  /// Morning briefing.
  final bool briefEnabled;
  final int briefHour;
  final int briefMinute;

  /// Days of week the briefing runs on, using `DateTime.monday`..`sunday`.
  final List<int> briefDays;

  /// Speech.
  final bool speechEnabled;
  final double speechRate;
  final double speechPitch;

  /// Notifications.
  final bool notificationEnabled;

  /// Whether reminder notifications vibrate.
  final bool vibrationEnabled;

  /// Preferred TTS engine package name, '' for the system default.
  final String ttsEngine;

  /// Leaving-home reminder.
  final bool leaveReminderEnabled;
  final LeaveMode leaveMode;
  final int leaveMinutesAfterBrief;

  /// SSID of the home network, used by [LeaveMode.wifiDisconnect].
  final String homeWifiSsid;

  /// Location.
  final String cityName;
  final double latitude;
  final double longitude;
  final bool useCurrentLocation;

  /// Speech content switches.
  final bool includeScheduleInSpeech;
  final bool includeChecklistInSpeech;
  final bool includeAdviceInSpeech;

  /// Check GitHub releases once when the app starts.
  final bool autoCheckUpdates;

  final bool onboardingDone;

  /// Time of day of the briefing as minutes from midnight.
  int get briefMinuteOfDay => briefHour * 60 + briefMinute;

  /// Absolute time of the leaving-home reminder.
  int get leaveMinuteOfDay {
    final total = briefMinuteOfDay + leaveMinutesAfterBrief;
    return total % (24 * 60);
  }

  /// The next briefing instant after [from], or null when disabled.
  DateTime? nextBriefTime(DateTime from) {
    if (!briefEnabled || briefDays.isEmpty) return null;
    for (var i = 0; i < 8; i++) {
      final day = DateTime(
        from.year,
        from.month,
        from.day,
      ).add(Duration(days: i));
      if (!briefDays.contains(day.weekday)) continue;
      final candidate = DateTime(
        day.year,
        day.month,
        day.day,
        briefHour,
        briefMinute,
      );
      if (candidate.isAfter(from)) return candidate;
    }
    return null;
  }

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppLocale? locale,
    NavPosition? navPosition,
    TempUnit? tempUnit,
    bool? briefEnabled,
    int? briefHour,
    int? briefMinute,
    List<int>? briefDays,
    bool? speechEnabled,
    double? speechRate,
    double? speechPitch,
    bool? notificationEnabled,
    bool? vibrationEnabled,
    String? ttsEngine,
    bool? leaveReminderEnabled,
    LeaveMode? leaveMode,
    int? leaveMinutesAfterBrief,
    String? homeWifiSsid,
    String? cityName,
    double? latitude,
    double? longitude,
    bool? useCurrentLocation,
    bool? includeScheduleInSpeech,
    bool? includeChecklistInSpeech,
    bool? includeAdviceInSpeech,
    bool? autoCheckUpdates,
    bool? onboardingDone,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      navPosition: navPosition ?? this.navPosition,
      tempUnit: tempUnit ?? this.tempUnit,
      briefEnabled: briefEnabled ?? this.briefEnabled,
      briefHour: briefHour ?? this.briefHour,
      briefMinute: briefMinute ?? this.briefMinute,
      briefDays: briefDays ?? this.briefDays,
      speechEnabled: speechEnabled ?? this.speechEnabled,
      speechRate: speechRate ?? this.speechRate,
      speechPitch: speechPitch ?? this.speechPitch,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      ttsEngine: ttsEngine ?? this.ttsEngine,
      leaveReminderEnabled: leaveReminderEnabled ?? this.leaveReminderEnabled,
      leaveMode: leaveMode ?? this.leaveMode,
      leaveMinutesAfterBrief:
          leaveMinutesAfterBrief ?? this.leaveMinutesAfterBrief,
      homeWifiSsid: homeWifiSsid ?? this.homeWifiSsid,
      cityName: cityName ?? this.cityName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      useCurrentLocation: useCurrentLocation ?? this.useCurrentLocation,
      includeScheduleInSpeech:
          includeScheduleInSpeech ?? this.includeScheduleInSpeech,
      includeChecklistInSpeech:
          includeChecklistInSpeech ?? this.includeChecklistInSpeech,
      includeAdviceInSpeech:
          includeAdviceInSpeech ?? this.includeAdviceInSpeech,
      autoCheckUpdates: autoCheckUpdates ?? this.autoCheckUpdates,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      locale: AppLocale.values.firstWhere(
        (e) => e.name == json['locale'],
        orElse: () => AppLocale.system,
      ),
      navPosition: NavPosition.values.firstWhere(
        (e) => e.name == json['navPosition'],
        orElse: () => NavPosition.bottom,
      ),
      tempUnit: TempUnit.values.firstWhere(
        (e) => e.name == json['tempUnit'],
        orElse: () => TempUnit.celsius,
      ),
      briefEnabled: json['briefEnabled'] as bool? ?? true,
      briefHour: (json['briefHour'] as num?)?.toInt() ?? 7,
      briefMinute: (json['briefMinute'] as num?)?.toInt() ?? 30,
      briefDays:
          (json['briefDays'] as List<dynamic>? ??
                  const <dynamic>[1, 2, 3, 4, 5, 6, 7])
              .map((e) => (e as num).toInt())
              .toList(growable: false),
      speechEnabled: json['speechEnabled'] as bool? ?? true,
      speechRate: (json['speechRate'] as num?)?.toDouble() ?? 0.5,
      speechPitch: (json['speechPitch'] as num?)?.toDouble() ?? 1.0,
      notificationEnabled: json['notificationEnabled'] as bool? ?? true,
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
      ttsEngine: json['ttsEngine'] as String? ?? '',
      leaveReminderEnabled: json['leaveReminderEnabled'] as bool? ?? true,
      leaveMode: LeaveMode.values.firstWhere(
        (e) => e.name == json['leaveMode'],
        orElse: () => LeaveMode.afterBrief,
      ),
      leaveMinutesAfterBrief:
          (json['leaveMinutesAfterBrief'] as num?)?.toInt() ?? 30,
      homeWifiSsid: json['homeWifiSsid'] as String? ?? '',
      cityName: json['cityName'] as String? ?? 'Beijing',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 39.9075,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 116.39723,
      useCurrentLocation: json['useCurrentLocation'] as bool? ?? false,
      includeScheduleInSpeech: json['includeScheduleInSpeech'] as bool? ?? true,
      includeChecklistInSpeech:
          json['includeChecklistInSpeech'] as bool? ?? true,
      includeAdviceInSpeech: json['includeAdviceInSpeech'] as bool? ?? true,
      autoCheckUpdates: json['autoCheckUpdates'] as bool? ?? true,
      onboardingDone: json['onboardingDone'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'themeMode': themeMode.name,
    'locale': locale.name,
    'navPosition': navPosition.name,
    'tempUnit': tempUnit.name,
    'briefEnabled': briefEnabled,
    'briefHour': briefHour,
    'briefMinute': briefMinute,
    'briefDays': briefDays,
    'speechEnabled': speechEnabled,
    'speechRate': speechRate,
    'speechPitch': speechPitch,
    'notificationEnabled': notificationEnabled,
    'vibrationEnabled': vibrationEnabled,
    'ttsEngine': ttsEngine,
    'leaveReminderEnabled': leaveReminderEnabled,
    'leaveMode': leaveMode.name,
    'leaveMinutesAfterBrief': leaveMinutesAfterBrief,
    'homeWifiSsid': homeWifiSsid,
    'cityName': cityName,
    'latitude': latitude,
    'longitude': longitude,
    'useCurrentLocation': useCurrentLocation,
    'includeScheduleInSpeech': includeScheduleInSpeech,
    'includeChecklistInSpeech': includeChecklistInSpeech,
    'includeAdviceInSpeech': includeAdviceInSpeech,
    'autoCheckUpdates': autoCheckUpdates,
    'onboardingDone': onboardingDone,
  };
}

/// A city search result.
@immutable
class CityResult {
  const CityResult({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.admin1 = '',
    this.country = '',
    this.countryCode = '',
  });

  final String name;
  final double latitude;
  final double longitude;
  final String admin1;
  final String country;
  final String countryCode;

  /// "Beijing, China" style display string.
  String get displayName {
    final parts = <String>[
      name,
      if (admin1.isNotEmpty && admin1 != name) admin1,
      if (country.isNotEmpty) country,
    ];
    return parts.join(', ');
  }
}
