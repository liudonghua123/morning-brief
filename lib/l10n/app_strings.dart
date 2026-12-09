import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../models/app_settings.dart';
import '../models/briefing.dart';
import '../models/checklist_item.dart';
import '../models/schedule_item.dart';
import '../models/weather.dart';

/// Localized strings for the app.
///
/// A hand-written delegate keeps the build free of code generation while still
/// giving full plural and placeholder control.
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  static AppStrings of(BuildContext context) {
    return Localizations.of<AppStrings>(context, AppStrings) ??
        const AppStrings(Locale('en'));
  }

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  bool get isZh => locale.languageCode == 'zh';

  String _t(String key) =>
      _strings[locale.languageCode]?[key] ?? _strings['en']![key] ?? key;

  // --- app ---------------------------------------------------------------

  String get appName => _t('appName');
  String get appTagline => _t('appTagline');

  // --- navigation --------------------------------------------------------

  String get navToday => _t('navToday');
  String get navAgenda => _t('navAgenda');
  String get navChecklist => _t('navChecklist');
  String get navSettings => _t('navSettings');

  // --- today -------------------------------------------------------------

  String get todayTitle => _t('todayTitle');
  String get refresh => _t('refresh');
  String get refreshing => _t('refreshing');
  String get updatedAt => _t('updatedAt');
  String get staleData => _t('staleData');
  String get noWeather => _t('noWeather');
  String get loadFailed => _t('loadFailed');
  String get retry => _t('retry');
  String get speakNow => _t('speakNow');
  String get stopSpeaking => _t('stopSpeaking');
  String get briefingCard => _t('briefingCard');
  String get nextBrief => _t('nextBrief');
  String get briefingDisabled => _t('briefingDisabled');
  String get feelsLike => _t('feelsLike');
  String get humidity => _t('humidity');
  String get wind => _t('wind');
  String get uvIndex => _t('uvIndex');
  String get airQuality => _t('airQuality');
  String get sunrise => _t('sunrise');
  String get sunset => _t('sunset');
  String get precipitationChance => _t('precipitationChance');
  String get hourlyForecast => _t('hourlyForecast');
  String get weeklyForecast => _t('weeklyForecast');
  String get now => _t('now');
  String get offlineHint => _t('offlineHint');

  // --- greeting ----------------------------------------------------------

  String greeting(String key) => _t('greeting_$key');

  // --- agenda ------------------------------------------------------------

  String get agendaTitle => _t('agendaTitle');
  String get agendaEmpty => _t('agendaEmpty');
  String get agendaAdd => _t('agendaAdd');
  String get agendaEdit => _t('agendaEdit');
  String get agendaNew => _t('agendaNew');
  String get agendaDelete => _t('agendaDelete');
  String get agendaDeleteConfirm => _t('agendaDeleteConfirm');
  String get agendaTitleLabel => _t('agendaTitleLabel');
  String get agendaTitleHint => _t('agendaTitleHint');
  String get agendaNoteLabel => _t('agendaNoteLabel');
  String get agendaLocationLabel => _t('agendaLocationLabel');
  String get agendaStart => _t('agendaStart');
  String get agendaEnd => _t('agendaEnd');
  String get agendaNoEnd => _t('agendaNoEnd');
  String get agendaRepeat => _t('agendaRepeat');
  String get agendaCategory => _t('agendaCategory');
  String get agendaReminder => _t('agendaReminder');
  String get agendaNoReminder => _t('agendaNoReminder');
  String get agendaEnabled => _t('agendaEnabled');
  String get save => _t('save');
  String get cancel => _t('cancel');
  String get delete => _t('delete');
  String get close => _t('close');
  String get titleRequired => _t('titleRequired');
  String get endBeforeStart => _t('endBeforeStart');
  String get todayAgenda => _t('todayAgenda');
  String get upcomingAgenda => _t('upcomingAgenda');
  String get allDay => _t('allDay');
  String get noSchedulesYet => _t('noSchedulesYet');
  String get addFirstSchedule => _t('addFirstSchedule');

  String repeatLabel(RepeatRule rule) => _t('repeat_${rule.name}');
  String categoryLabel(ScheduleCategory c) => _t('category_${c.name}');
  String weekdayShort(int weekday) => _t('weekdayShort_$weekday');
  String reminderLabel(int minutes) => minutes == 0
      ? agendaNoReminder
      : _t('reminderMinutes').replaceAll('{m}', '$minutes');

  String schedulesCount(int n) =>
      isZh ? '$n 个日程' : (n == 1 ? '1 schedule' : '$n schedules');

  // --- checklist ---------------------------------------------------------

  String get checklistTitle => _t('checklistTitle');
  String get checklistSubtitle => _t('checklistSubtitle');
  String get checklistEmpty => _t('checklistEmpty');
  String get checklistAdd => _t('checklistAdd');
  String get checklistNew => _t('checklistNew');
  String get checklistEdit => _t('checklistEdit');
  String get checklistItemLabel => _t('checklistItemLabel');
  String get checklistNoteLabel => _t('checklistNoteLabel');
  String get checklistCondition => _t('checklistCondition');
  String get checklistBuiltIn => _t('checklistBuiltIn');
  String get checklistBuiltInHint => _t('checklistBuiltInHint');
  String get checklistReset => _t('checklistReset');
  String get checklistResetConfirm => _t('checklistResetConfirm');
  String get checklistAllDone => _t('checklistAllDone');
  String get checklistProgress => _t('checklistProgress');
  String get leaveHomeTitle => _t('leaveHomeTitle');
  String get leaveHomeBody => _t('leaveHomeBody');

  String conditionLabel(ChecklistCondition c) => _t('condition_${c.name}');
  String conditionHint(ChecklistCondition c) => _t('conditionHint_${c.name}');

  String checklistRemaining(int n) {
    if (isZh) return '还有 $n 项未确认';
    return n == 1 ? '1 item left' : '$n items left';
  }

  // --- weather -----------------------------------------------------------

  String weatherKind(WeatherKind kind) => _t('weather_${kind.name}');
  String aqiLevel(int level) => _t('aqi_$level');

  // --- advice ------------------------------------------------------------

  String advice(Advice a) {
    final text = _t(a.id);
    if (a.value == null) return text;
    return text.replaceAll('{v}', _formatValue(a));
  }

  String _formatValue(Advice a) {
    final v = a.value!;
    if (a.id.startsWith('adviceAir')) return '$v';
    return v.round().toString();
  }

  // --- settings ----------------------------------------------------------

  String get settingsTitle => _t('settingsTitle');
  String get settingsAppearance => _t('settingsAppearance');
  String get settingsTheme => _t('settingsTheme');
  String get settingsLanguage => _t('settingsLanguage');
  String get settingsNavPosition => _t('settingsNavPosition');
  String get settingsUnit => _t('settingsUnit');
  String get settingsBriefing => _t('settingsBriefing');
  String get settingsBriefEnabled => _t('settingsBriefEnabled');
  String get settingsBriefTime => _t('settingsBriefTime');
  String get settingsBriefDays => _t('settingsBriefDays');
  String get settingsLeave => _t('settingsLeave');
  String get settingsLeaveEnabled => _t('settingsLeaveEnabled');
  String get settingsLeaveDelay => _t('settingsLeaveDelay');
  String get settingsSpeech => _t('settingsSpeech');
  String get settingsSpeechEnabled => _t('settingsSpeechEnabled');
  String get settingsSpeechRate => _t('settingsSpeechRate');
  String get settingsSpeechPitch => _t('settingsSpeechPitch');
  String get settingsSpeechContent => _t('settingsSpeechContent');
  String get settingsIncludeSchedule => _t('settingsIncludeSchedule');
  String get settingsIncludeChecklist => _t('settingsIncludeChecklist');
  String get settingsIncludeAdvice => _t('settingsIncludeAdvice');
  String get settingsNotification => _t('settingsNotification');
  String get settingsNotificationEnabled => _t('settingsNotificationEnabled');
  String get settingsNotificationPermission =>
      _t('settingsNotificationPermission');
  String get settingsGrant => _t('settingsGrant');
  String get settingsLocation => _t('settingsLocation');
  String get settingsCity => _t('settingsCity');
  String get settingsUseCurrentLocation => _t('settingsUseCurrentLocation');
  String get settingsLocating => _t('settingsLocating');
  String get settingsSearchCity => _t('settingsSearchCity');
  String get settingsSearchHint => _t('settingsSearchHint');
  String get settingsNoResult => _t('settingsNoResult');
  String get settingsAbout => _t('settingsAbout');
  String get settingsPlatform => _t('settingsPlatform');
  String get settingsVersion => _t('settingsVersion');
  String get settingsWeatherSource => _t('settingsWeatherSource');
  String get settingsCapabilities => _t('settingsCapabilities');
  String get settingsTestBriefing => _t('settingsTestBriefing');
  String get settingsOpenSystemSettings => _t('settingsOpenSystemSettings');
  String get settingsMiniWindow => _t('settingsMiniWindow');
  String get settingsMiniWindowHint => _t('settingsMiniWindowHint');
  String get settingsAddWidget => _t('settingsAddWidget');
  String get settingsWidgetHint => _t('settingsWidgetHint');
  String get settingsUpdates => _t('settingsUpdates');
  String get settingsAutoCheck => _t('settingsAutoCheck');
  String get settingsCheckNow => _t('settingsCheckNow');
  String get settingsChecking => _t('settingsChecking');
  String get settingsUpdateAvailable => _t('settingsUpdateAvailable');
  String get settingsUpToDate => _t('settingsUpToDate');
  String get settingsNoRelease => _t('settingsNoRelease');
  String get settingsReleaseNotes => _t('settingsReleaseNotes');
  String get settingsDownload => _t('settingsDownload');
  String get settingsDownloading => _t('settingsDownloading');
  String get settingsPaused => _t('settingsPaused');
  String get settingsDownloaded => _t('settingsDownloaded');
  String get settingsOpenInstall => _t('settingsOpenInstall');
  String get settingsCancelDownload => _t('settingsCancelDownload');
  String get settingsResumeDownload => _t('settingsResumeDownload');
  String get settingsDownloadFailed => _t('settingsDownloadFailed');
  String get settingsUpdateCheckFailed => _t('settingsUpdateCheckFailed');
  String get settingsNoAsset => _t('settingsNoAsset');
  String get settingsHomeWifi => _t('settingsHomeWifi');
  String get settingsHomeWifiHint => _t('settingsHomeWifiHint');
  String get settingsCaptureWifi => _t('settingsCaptureWifi');
  String get settingsHomeWifiSet => _t('settingsHomeWifiSet');
  String get settingsHomeWifiMissing => _t('settingsHomeWifiMissing');
  String get settingsWifiUnavailable => _t('settingsWifiUnavailable');
  String get settingsVibration => _t('settingsVibration');
  String get settingsTtsEngine => _t('settingsTtsEngine');
  String get ttsSystemDefault => _t('ttsSystemDefault');
  String get settingsDiagnostics => _t('settingsDiagnostics');
  String get diagHint => _t('diagHint');
  String get diagNotifications => _t('diagNotifications');
  String get diagExact => _t('diagExact');
  String get diagBattery => _t('diagBattery');
  String get diagTimeZone => _t('diagTimeZone');
  String get diagPending => _t('diagPending');
  String get diagGranted => _t('diagGranted');
  String get diagDenied => _t('diagDenied');
  String get diagOn => _t('diagOn');
  String get diagOff => _t('diagOff');
  String get diagRequestBattery => _t('diagRequestBattery');
  String get diagRequestExact => _t('diagRequestExact');
  String get diagAlarmTest => _t('diagAlarmTest');
  String get alarmTestTitle => _t('alarmTestTitle');
  String get alarmTestBody => _t('alarmTestBody');
  String get diagAlarmTestScheduled => _t('diagAlarmTestScheduled');
  String get diagAlarmTestFailed => _t('diagAlarmTestFailed');
  String get settingsWifiForegroundHint => _t('settingsWifiForegroundHint');
  String get updateBanner => _t('updateBanner');
  String get updateView => _t('updateView');
  String get updateReleasePage => _t('updateReleasePage');
  String get leaveWifiTitle => _t('leaveWifiTitle');
  String get leaveWifiBody => _t('leaveWifiBody');
  String get permissionGranted => _t('permissionGranted');
  String get permissionDenied => _t('permissionDenied');
  String get locationDenied => _t('locationDenied');
  String get locationServiceOff => _t('locationServiceOff');
  String get locationUnavailable => _t('locationUnavailable');
  String get locationUpdated => _t('locationUpdated');
  String get notificationScheduled => _t('notificationScheduled');
  String get notificationUnsupported => _t('notificationUnsupported');

  String themeLabel(ThemeMode mode) => _t('theme_${mode.name}');
  String localeLabel(AppLocale l) => _t('locale_${l.name}');
  String navPositionLabel(NavPosition p) => _t('navpos_${p.name}');
  String tempUnitLabel(TempUnit u) => _t('unit_${u.name}');

  String minutesLabel(int m) => isZh ? '$m 分钟' : '$m min';

  String leaveModeLabel(LeaveMode mode) => _t('leaveMode_${mode.name}');

  String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String updateBannerText(String version) =>
      updateBanner.replaceAll('{v}', version);

  String capabilityLabel(String key, bool on) =>
      '${_t('cap_$key')}: ${on ? _t('capOn') : _t('capOff')}';

  // --- speech text -------------------------------------------------------

  /// Full spoken script for the briefing.
  String speechScript(
    Briefing b, {
    required bool includeSchedule,
    required bool includeChecklist,
    required bool includeAdvice,
    required TempUnit unit,
  }) {
    final parts = <String>[];
    parts.add('${greeting(b.greeting)}。');

    final w = b.weather;
    if (w != null) {
      final now = formatTemp(w.temperature, unit);
      final range =
          '${formatTemp(w.tempMin, unit)} ${_t('speechTo')} ${formatTemp(w.tempMax, unit)}';
      parts.add(
        _t('speechWeather')
            .replaceAll('{city}', w.locationName)
            .replaceAll('{kind}', weatherKind(w.kind))
            .replaceAll('{now}', now)
            .replaceAll('{range}', range),
      );
      if (w.willPrecipitateWithin(12)) {
        parts.add(_t('speechRain'));
      }
    }

    if (includeAdvice && b.advice.isNotEmpty) {
      parts.add(b.advice.map(advice).join(_t('speechJoin')));
    }

    if (includeSchedule) {
      if (b.agenda.isEmpty) {
        parts.add(_t('speechNoSchedule'));
      } else {
        final list = b.agenda
            .take(5)
            .map((e) => '${_clock(e.start)} ${e.title}')
            .join(_t('speechJoin'));
        parts.add(
          _t('speechSchedule')
              .replaceAll('{n}', '${b.agenda.length}')
              .replaceAll('{list}', list),
        );
      }
    }

    if (includeChecklist && b.pendingChecklist.isNotEmpty) {
      final list = b.pendingChecklist
          .take(6)
          .map((e) => e.title)
          .join(_t('speechJoin'));
      parts.add(
        _t('speechChecklist')
            .replaceAll('{n}', '${b.pendingChecklist.length}')
            .replaceAll('{list}', list),
      );
    }

    return parts.join(' ');
  }

  /// Short notification body, kept to two lines.
  String notificationBody(Briefing b, TempUnit unit) {
    final w = b.weather;
    final segments = <String>[];
    if (w != null) {
      segments.add(
        '${weatherKind(w.kind)} ${formatTemp(w.temperature, unit)}'
        ' (${formatTemp(w.tempMin, unit)}~${formatTemp(w.tempMax, unit)})',
      );
    }
    if (b.agenda.isNotEmpty) {
      segments.add(schedulesCount(b.agenda.length));
    }
    if (b.pendingChecklist.isNotEmpty) {
      segments.add(checklistRemaining(b.pendingChecklist.length));
    }
    return segments.join(' · ');
  }

  /// Notification title.
  String notificationTitle(Briefing b) =>
      '${greeting(b.greeting)}, ${_dateLabel(b.date)}';

  // --- formatting --------------------------------------------------------

  String formatTemp(double celsius, TempUnit unit) {
    if (unit == TempUnit.fahrenheit) {
      return '${(celsius * 9 / 5 + 32).round()}°F';
    }
    return '${celsius.round()}°C';
  }

  String formatTempShort(double celsius, TempUnit unit) {
    if (unit == TempUnit.fahrenheit) {
      return '${(celsius * 9 / 5 + 32).round()}°';
    }
    return '${celsius.round()}°';
  }

  String _clock(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String clock(DateTime t) => _clock(t);

  String _dateLabel(DateTime d) {
    if (isZh) return '${d.month}月${d.day}日 ${weekdayShort(d.weekday)}';
    return '${d.month}/${d.day} ${weekdayShort(d.weekday)}';
  }

  String dateLabel(DateTime d) => _dateLabel(d);

  String relativeDay(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return _t('today');
    if (diff == 1) return _t('tomorrow');
    return _dateLabel(d);
  }

  String get today => _t('today');
  String get tomorrow => _t('tomorrow');
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture<AppStrings>(AppStrings(locale));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}

const Map<String, Map<String, String>> _strings = <String, Map<String, String>>{
  'en': _en,
  'zh': _zh,
};

const Map<String, String> _en = <String, String>{
  'appName': 'Morning Brief',
  'appTagline':
      'Weather, agenda and leaving-home checklist in one morning call',
  'navToday': 'Today',
  'navAgenda': 'Agenda',
  'navChecklist': 'Checklist',
  'navSettings': 'Settings',
  'todayTitle': 'Today',
  'refresh': 'Refresh',
  'refreshing': 'Refreshing',
  'updatedAt': 'Updated {t}',
  'staleData': 'Showing cached data',
  'noWeather': 'No weather data yet',
  'loadFailed': 'Could not load weather',
  'retry': 'Retry',
  'speakNow': 'Read aloud',
  'stopSpeaking': 'Stop',
  'briefingCard': 'Morning briefing',
  'nextBrief': 'Next briefing {t}',
  'briefingDisabled': 'Daily briefing is off',
  'feelsLike': 'Feels like',
  'humidity': 'Humidity',
  'wind': 'Wind',
  'uvIndex': 'UV index',
  'airQuality': 'Air quality',
  'sunrise': 'Sunrise',
  'sunset': 'Sunset',
  'precipitationChance': 'Rain chance',
  'hourlyForecast': 'Next hours',
  'weeklyForecast': 'This week',
  'now': 'Now',
  'offlineHint': 'Offline, using cached forecast',
  'greeting_morning': 'Good morning',
  'greeting_afternoon': 'Good afternoon',
  'greeting_evening': 'Good evening',
  'greeting_night': 'Hello',
  'agendaTitle': 'Agenda',
  'agendaEmpty': 'Nothing scheduled today',
  'agendaAdd': 'Add schedule',
  'agendaEdit': 'Edit schedule',
  'agendaNew': 'New schedule',
  'agendaDelete': 'Delete schedule',
  'agendaDeleteConfirm': 'Delete this schedule?',
  'agendaTitleLabel': 'Title',
  'agendaTitleHint': 'Team standup',
  'agendaNoteLabel': 'Note',
  'agendaLocationLabel': 'Location',
  'agendaStart': 'Start',
  'agendaEnd': 'End',
  'agendaNoEnd': 'No end time',
  'agendaRepeat': 'Repeat',
  'agendaCategory': 'Category',
  'agendaReminder': 'Reminder',
  'agendaNoReminder': 'No reminder',
  'agendaEnabled': 'Enabled',
  'save': 'Save',
  'cancel': 'Cancel',
  'delete': 'Delete',
  'close': 'Close',
  'titleRequired': 'Please enter a title',
  'endBeforeStart': 'End time must be after start time',
  'todayAgenda': 'Today',
  'upcomingAgenda': 'Upcoming',
  'allDay': 'All day',
  'noSchedulesYet': 'No schedules yet',
  'addFirstSchedule': 'Add your first schedule to include it in the briefing',
  'repeat_once': 'Once',
  'repeat_daily': 'Every day',
  'repeat_weekdays': 'Weekdays',
  'repeat_weekends': 'Weekends',
  'repeat_custom': 'Custom days',
  'category_work': 'Work',
  'category_meeting': 'Meeting',
  'category_study': 'Study',
  'category_health': 'Health',
  'category_personal': 'Personal',
  'category_travel': 'Travel',
  'category_other': 'Other',
  'weekdayShort_1': 'Mon',
  'weekdayShort_2': 'Tue',
  'weekdayShort_3': 'Wed',
  'weekdayShort_4': 'Thu',
  'weekdayShort_5': 'Fri',
  'weekdayShort_6': 'Sat',
  'weekdayShort_7': 'Sun',
  'reminderMinutes': '{m} min before',
  'checklistTitle': 'Leaving home',
  'checklistSubtitle': 'Checklist shown in your morning briefing',
  'checklistEmpty': 'Nothing to check today',
  'checklistAdd': 'Add item',
  'checklistNew': 'New item',
  'checklistEdit': 'Edit item',
  'checklistItemLabel': 'Item',
  'checklistNoteLabel': 'Hint',
  'checklistCondition': 'Show when',
  'checklistBuiltIn': 'Built-in',
  'checklistBuiltInHint': 'Built-in items can be disabled but not deleted',
  'checklistReset': 'Restore defaults',
  'checklistResetConfirm':
      'Restore the default checklist? Custom items will be removed.',
  'checklistAllDone': 'All set, have a good day',
  'checklistProgress': '{done}/{total}',
  'leaveHomeTitle': 'Time to head out',
  'leaveHomeBody': '{n} items still unchecked',
  'condition_always': 'Always',
  'condition_precipitation': 'Rain or snow expected',
  'condition_cold': 'Feels cold (≤5°C)',
  'condition_hot': 'Feels hot (≥30°C)',
  'condition_windy': 'Windy (≥25 km/h)',
  'condition_poorAir': 'Poor air quality',
  'condition_highUv': 'High UV index',
  'condition_hasSchedule': 'Has schedules today',
  'condition_weekend': 'Weekends only',
  'conditionHint_always': 'Shown every day',
  'conditionHint_precipitation':
      'Shown when rain or snow is likely in the next 12 hours',
  'conditionHint_cold': 'Shown when the apparent temperature is 5°C or lower',
  'conditionHint_hot': 'Shown when the apparent temperature is 30°C or higher',
  'conditionHint_windy': 'Shown when wind reaches 25 km/h',
  'conditionHint_poorAir': 'Shown when US AQI is above 150',
  'conditionHint_highUv': 'Shown when the UV index reaches 6',
  'conditionHint_hasSchedule': 'Shown when you have at least one schedule',
  'conditionHint_weekend': 'Shown on Saturday and Sunday',
  'weather_clear': 'Clear',
  'weather_partlyCloudy': 'Partly cloudy',
  'weather_overcast': 'Overcast',
  'weather_fog': 'Fog',
  'weather_drizzle': 'Drizzle',
  'weather_rain': 'Rain',
  'weather_heavyRain': 'Heavy rain',
  'weather_snow': 'Snow',
  'weather_heavySnow': 'Heavy snow',
  'weather_thunderstorm': 'Thunderstorm',
  'weather_unknown': 'Unknown',
  'aqi_0': 'Good',
  'aqi_1': 'Moderate',
  'aqi_2': 'Unhealthy for sensitive groups',
  'aqi_3': 'Unhealthy',
  'aqi_4': 'Very unhealthy',
  'aqi_5': 'Hazardous',
  'adviceRain': 'Rain is likely today, take an umbrella.',
  'adviceSnow': 'Snow is likely today, wear non-slip shoes.',
  'adviceFreezing': 'Feels like {v}°, dress in layers and cover your ears.',
  'adviceCold': 'Feels like {v}°, wear a warm coat.',
  'adviceHot': 'Feels like {v}°, stay hydrated and avoid the midday sun.',
  'adviceWarm': 'Feels like {v}°, light clothing is enough.',
  'adviceSwing': 'Temperature swings {v}° today, layer up.',
  'adviceGale': 'Strong wind up to {v} km/h, secure loose items.',
  'adviceWindy': 'Breezy today, up to {v} km/h.',
  'adviceAirBad':
      'Air quality is very poor (AQI {v}), wear a mask and limit outdoor time.',
  'adviceAirPoor': 'Air quality is poor (AQI {v}), wear a mask.',
  'adviceAirModerate': 'Air quality is moderate (AQI {v}).',
  'adviceUvHigh': 'UV index {v}, apply sunscreen and wear sunglasses.',
  'adviceUv': 'UV index {v}, sunscreen recommended.',
  'adviceFog': 'Fog outside, allow extra travel time.',
  'adviceThunder': 'Thunderstorms expected, avoid open areas.',
  'adviceWeekend': 'No weather alerts, enjoy your weekend.',
  'adviceGoodDay': 'No weather alerts, have a good day.',
  'settingsTitle': 'Settings',
  'settingsAppearance': 'Appearance',
  'settingsTheme': 'Theme',
  'settingsLanguage': 'Language',
  'settingsNavPosition': 'Navigation position',
  'settingsUnit': 'Temperature unit',
  'settingsBriefing': 'Morning briefing',
  'settingsBriefEnabled': 'Daily briefing',
  'settingsBriefTime': 'Briefing time',
  'settingsBriefDays': 'Briefing days',
  'settingsLeave': 'Leaving-home reminder',
  'settingsLeaveEnabled': 'Leaving-home reminder',
  'settingsLeaveDelay': 'Remind after briefing',
  'settingsSpeech': 'Speech',
  'settingsSpeechEnabled': 'Read briefing aloud',
  'settingsSpeechRate': 'Speed',
  'settingsSpeechPitch': 'Pitch',
  'settingsSpeechContent': 'Speech content',
  'settingsIncludeSchedule': 'Include agenda',
  'settingsIncludeChecklist': 'Include checklist',
  'settingsIncludeAdvice': 'Include advice',
  'settingsNotification': 'Notifications',
  'settingsNotificationEnabled': 'Push notification',
  'settingsNotificationPermission': 'Notification permission',
  'settingsGrant': 'Grant',
  'settingsLocation': 'Location',
  'settingsCity': 'City',
  'settingsUseCurrentLocation': 'Use current location',
  'settingsLocating': 'Locating',
  'settingsSearchCity': 'Search city',
  'settingsSearchHint': 'City name',
  'settingsNoResult': 'No matching city',
  'settingsAbout': 'About',
  'settingsPlatform': 'Platform',
  'settingsVersion': 'Version',
  'settingsWeatherSource': 'Weather data',
  'settingsCapabilities': 'Platform capabilities',
  'settingsTestBriefing': 'Send a test briefing',
  'settingsOpenSystemSettings': 'Open system settings',
  'settingsMiniWindow': 'Mini window',
  'settingsMiniWindowHint':
      'Keep a compact briefing card on top of other windows',
  'settingsAddWidget': 'Home screen widget',
  'settingsWidgetHint':
      'Long press your home screen to add the Morning Brief widget',
  'settingsUpdates': 'Updates',
  'settingsAutoCheck': 'Check on startup',
  'settingsCheckNow': 'Check for updates',
  'settingsChecking': 'Checking...',
  'settingsUpdateAvailable': 'Update available',
  'settingsUpToDate': 'You are up to date',
  'settingsNoRelease': 'No release information yet',
  'settingsReleaseNotes': 'Release notes',
  'settingsDownload': 'Download update',
  'settingsDownloading': 'Downloading',
  'settingsPaused': 'Paused',
  'settingsDownloaded': 'Download complete',
  'settingsOpenInstall': 'Open / install',
  'settingsCancelDownload': 'Cancel',
  'settingsResumeDownload': 'Resume',
  'settingsDownloadFailed': 'Download failed',
  'settingsUpdateCheckFailed': 'Could not check for updates',
  'settingsNoAsset': 'No installer for this platform',
  'settingsHomeWifi': 'Home Wi-Fi',
  'settingsHomeWifiHint': 'Reminder fires when this network disconnects',
  'settingsCaptureWifi': 'Use current network',
  'settingsHomeWifiSet': 'Home Wi-Fi saved',
  'settingsHomeWifiMissing': 'Set a home Wi-Fi first',
  'settingsWifiUnavailable': 'Wi-Fi name is not available on this platform',
  'updateBanner': 'Update {v} available',
  'updateView': 'View',
  'updateReleasePage': 'Open release page',
  'leaveWifiTitle': 'You left home',
  'leaveWifiBody':
      'Disconnected from home Wi-Fi. Check your leaving-home list.',
  'leaveMode_afterBrief': 'After the briefing',
  'leaveMode_wifiDisconnect': 'Leaving home Wi-Fi',
  'settingsVibration': 'Vibrate on reminder',
  'settingsTtsEngine': 'Speech engine',
  'ttsSystemDefault': 'System default',
  'settingsDiagnostics': 'Notification diagnostics',
  'diagHint': 'Briefings are delivered by the system like an alarm and work when the app is closed. If the 1-minute test does not arrive, grant each item below.',
  'diagNotifications': 'Notification permission',
  'diagExact': 'Exact alarms',
  'diagBattery': 'Battery optimization exempt',
  'diagTimeZone': 'Device timezone',
  'diagPending': 'Pending notifications',
  'diagGranted': 'Granted',
  'diagDenied': 'Not granted',
  'diagOn': 'Yes',
  'diagOff': 'No',
  'diagRequestBattery': 'Exempt from battery optimization',
  'diagRequestExact': 'Allow exact alarms',
  'diagAlarmTest': 'Test alarm in 1 minute',
  'alarmTestTitle': 'Morning Brief',
  'alarmTestBody': 'Alarm test — scheduled one minute ago.',
  'diagAlarmTestScheduled':
      'Test scheduled; a notification should arrive in about a minute',
  'diagAlarmTestFailed': 'Could not schedule the test',
  'settingsWifiForegroundHint': 'Runs a foreground service so the reminder works even when the app is closed',
  'permissionGranted': 'Permission granted',
  'permissionDenied': 'Permission denied',
  'locationDenied': 'Location permission denied',
  'locationServiceOff': 'Location services are off',
  'locationUnavailable': 'Could not get your location',
  'locationUpdated': 'Location updated',
  'notificationScheduled': 'Briefing scheduled',
  'notificationUnsupported': 'This platform cannot schedule notifications, the briefing runs while the app is open',
  'theme_system': 'System',
  'theme_light': 'Light',
  'theme_dark': 'Dark',
  'locale_system': 'System',
  'locale_english': 'English',
  'locale_chinese': '简体中文',
  'navpos_bottom': 'Bottom',
  'navpos_left': 'Left',
  'navpos_top': 'Top',
  'unit_celsius': 'Celsius',
  'unit_fahrenheit': 'Fahrenheit',
  'cap_scheduledNotifications': 'Scheduled notifications',
  'cap_speech': 'Speech',
  'cap_homeWidget': 'Home screen widget',
  'cap_miniWindow': 'Mini window',
  'cap_wifiSsid': 'Home Wi-Fi detection',
  'capOn': 'available',
  'capOff': 'unavailable',
  'speechTo': 'to',
  'speechJoin': ', ',
  'speechWeather': '{city} is {kind}, {now}, range {range}.',
  'speechRain': 'Rain is expected later.',
  'speechNoSchedule': 'No schedules today.',
  'speechSchedule': 'You have {n} schedules: {list}.',
  'speechChecklist': 'Before you leave, {n} items to check: {list}.',
  'today': 'Today',
  'tomorrow': 'Tomorrow',
};

const Map<String, String> _zh = <String, String>{
  'appName': '晨间播报',
  'appTagline': '天气、日程与离家清单，一次播报说完',
  'navToday': '今日',
  'navAgenda': '日程',
  'navChecklist': '离家清单',
  'navSettings': '设置',
  'todayTitle': '今日',
  'refresh': '刷新',
  'refreshing': '刷新中',
  'updatedAt': '更新于 {t}',
  'staleData': '当前显示缓存数据',
  'noWeather': '暂无天气数据',
  'loadFailed': '天气获取失败',
  'retry': '重试',
  'speakNow': '朗读播报',
  'stopSpeaking': '停止',
  'briefingCard': '晨间播报',
  'nextBrief': '下次播报 {t}',
  'briefingDisabled': '每日播报已关闭',
  'feelsLike': '体感',
  'humidity': '湿度',
  'wind': '风速',
  'uvIndex': '紫外线',
  'airQuality': '空气质量',
  'sunrise': '日出',
  'sunset': '日落',
  'precipitationChance': '降水概率',
  'hourlyForecast': '未来几小时',
  'weeklyForecast': '本周',
  'now': '现在',
  'offlineHint': '离线，使用缓存预报',
  'greeting_morning': '早上好',
  'greeting_afternoon': '下午好',
  'greeting_evening': '晚上好',
  'greeting_night': '你好',
  'agendaTitle': '日程',
  'agendaEmpty': '今天没有安排',
  'agendaAdd': '添加日程',
  'agendaEdit': '编辑日程',
  'agendaNew': '新建日程',
  'agendaDelete': '删除日程',
  'agendaDeleteConfirm': '确定删除这个日程吗？',
  'agendaTitleLabel': '标题',
  'agendaTitleHint': '团队站会',
  'agendaNoteLabel': '备注',
  'agendaLocationLabel': '地点',
  'agendaStart': '开始',
  'agendaEnd': '结束',
  'agendaNoEnd': '不设结束时间',
  'agendaRepeat': '重复',
  'agendaCategory': '分类',
  'agendaReminder': '提醒',
  'agendaNoReminder': '不提醒',
  'agendaEnabled': '启用',
  'save': '保存',
  'cancel': '取消',
  'delete': '删除',
  'close': '关闭',
  'titleRequired': '请输入标题',
  'endBeforeStart': '结束时间必须晚于开始时间',
  'todayAgenda': '今天',
  'upcomingAgenda': '即将到来',
  'allDay': '全天',
  'noSchedulesYet': '还没有日程',
  'addFirstSchedule': '添加第一个日程，它会出现在晨间播报里',
  'repeat_once': '仅一次',
  'repeat_daily': '每天',
  'repeat_weekdays': '工作日',
  'repeat_weekends': '周末',
  'repeat_custom': '自定义',
  'category_work': '工作',
  'category_meeting': '会议',
  'category_study': '学习',
  'category_health': '健康',
  'category_personal': '个人',
  'category_travel': '出行',
  'category_other': '其他',
  'weekdayShort_1': '周一',
  'weekdayShort_2': '周二',
  'weekdayShort_3': '周三',
  'weekdayShort_4': '周四',
  'weekdayShort_5': '周五',
  'weekdayShort_6': '周六',
  'weekdayShort_7': '周日',
  'reminderMinutes': '提前 {m} 分钟',
  'checklistTitle': '离家清单',
  'checklistSubtitle': '会出现在晨间播报里的检查项',
  'checklistEmpty': '今天没有需要检查的',
  'checklistAdd': '添加检查项',
  'checklistNew': '新建检查项',
  'checklistEdit': '编辑检查项',
  'checklistItemLabel': '检查项',
  'checklistNoteLabel': '提示',
  'checklistCondition': '出现条件',
  'checklistBuiltIn': '内置',
  'checklistBuiltInHint': '内置项可以停用，但不能删除',
  'checklistReset': '恢复默认',
  'checklistResetConfirm': '恢复默认清单？自定义项会被移除。',
  'checklistAllDone': '全部就绪，祝你顺利',
  'checklistProgress': '{done}/{total}',
  'leaveHomeTitle': '该出门了',
  'leaveHomeBody': '还有 {n} 项没确认',
  'condition_always': '总是出现',
  'condition_precipitation': '有雨雪',
  'condition_cold': '体感偏冷（≤5°C）',
  'condition_hot': '体感偏热（≥30°C）',
  'condition_windy': '大风（≥25 km/h）',
  'condition_poorAir': '空气质量差',
  'condition_highUv': '紫外线强',
  'condition_hasSchedule': '当天有日程',
  'condition_weekend': '仅周末',
  'conditionHint_always': '每天都会出现',
  'conditionHint_precipitation': '未来 12 小时有雨或雪时出现',
  'conditionHint_cold': '体感温度不高于 5°C 时出现',
  'conditionHint_hot': '体感温度不低于 30°C 时出现',
  'conditionHint_windy': '风速达到 25 km/h 时出现',
  'conditionHint_poorAir': '美国 AQI 超过 150 时出现',
  'conditionHint_highUv': '紫外线指数达到 6 时出现',
  'conditionHint_hasSchedule': '当天至少有一个日程时出现',
  'conditionHint_weekend': '周六和周日出现',
  'weather_clear': '晴',
  'weather_partlyCloudy': '多云',
  'weather_overcast': '阴',
  'weather_fog': '雾',
  'weather_drizzle': '毛毛雨',
  'weather_rain': '小雨',
  'weather_heavyRain': '大雨',
  'weather_snow': '小雪',
  'weather_heavySnow': '大雪',
  'weather_thunderstorm': '雷暴',
  'weather_unknown': '未知',
  'aqi_0': '优',
  'aqi_1': '良',
  'aqi_2': '敏感人群不健康',
  'aqi_3': '不健康',
  'aqi_4': '非常不健康',
  'aqi_5': '危险',
  'adviceRain': '今天可能有雨，记得带伞。',
  'adviceSnow': '今天可能有雪，穿防滑的鞋。',
  'adviceFreezing': '体感 {v}°，注意分层保暖，护住耳朵。',
  'adviceCold': '体感 {v}°，出门穿厚外套。',
  'adviceHot': '体感 {v}°，注意补水，避开正午暴晒。',
  'adviceWarm': '体感 {v}°，穿轻薄衣物即可。',
  'adviceSwing': '今天温差 {v}°，建议叠穿。',
  'adviceGale': '阵风可达 {v} km/h，收好易被吹走的物品。',
  'adviceWindy': '今天风较大，可达 {v} km/h。',
  'adviceAirBad': '空气质量很差（AQI {v}），戴口罩并减少户外活动。',
  'adviceAirPoor': '空气质量较差（AQI {v}），建议戴口罩。',
  'adviceAirModerate': '空气质量一般（AQI {v}）。',
  'adviceUvHigh': '紫外线指数 {v}，涂防晒并戴墨镜。',
  'adviceUv': '紫外线指数 {v}，建议涂防晒。',
  'adviceFog': '有雾，预留更多通勤时间。',
  'adviceThunder': '可能有雷暴，避免在空旷处停留。',
  'adviceWeekend': '没有天气预警，周末愉快。',
  'adviceGoodDay': '没有天气预警，祝你顺利。',
  'settingsTitle': '设置',
  'settingsAppearance': '外观',
  'settingsTheme': '主题',
  'settingsLanguage': '语言',
  'settingsNavPosition': '导航栏位置',
  'settingsUnit': '温度单位',
  'settingsBriefing': '晨间播报',
  'settingsBriefEnabled': '每日播报',
  'settingsBriefTime': '播报时间',
  'settingsBriefDays': '播报日',
  'settingsLeave': '离家提醒',
  'settingsLeaveEnabled': '离家提醒',
  'settingsLeaveDelay': '播报后多久提醒',
  'settingsSpeech': '语音',
  'settingsSpeechEnabled': '朗读播报内容',
  'settingsSpeechRate': '语速',
  'settingsSpeechPitch': '音调',
  'settingsSpeechContent': '朗读内容',
  'settingsIncludeSchedule': '包含日程',
  'settingsIncludeChecklist': '包含离家清单',
  'settingsIncludeAdvice': '包含注意事项',
  'settingsNotification': '通知',
  'settingsNotificationEnabled': '推送通知',
  'settingsNotificationPermission': '通知权限',
  'settingsGrant': '授权',
  'settingsLocation': '位置',
  'settingsCity': '城市',
  'settingsUseCurrentLocation': '使用当前位置',
  'settingsLocating': '定位中',
  'settingsSearchCity': '搜索城市',
  'settingsSearchHint': '城市名称',
  'settingsNoResult': '没有匹配的城市',
  'settingsAbout': '关于',
  'settingsPlatform': '平台',
  'settingsVersion': '版本',
  'settingsWeatherSource': '天气数据',
  'settingsCapabilities': '平台能力',
  'settingsTestBriefing': '发送测试播报',
  'settingsOpenSystemSettings': '打开系统设置',
  'settingsMiniWindow': '迷你窗口',
  'settingsMiniWindowHint': '把精简播报卡片固定在其他窗口之上',
  'settingsAddWidget': '桌面小组件',
  'settingsWidgetHint': '长按桌面空白处，添加「晨间播报」小组件',
  'settingsUpdates': '更新',
  'settingsAutoCheck': '启动时检测',
  'settingsCheckNow': '检测更新',
  'settingsChecking': '检测中…',
  'settingsUpdateAvailable': '发现新版本',
  'settingsUpToDate': '已是最新版本',
  'settingsNoRelease': '暂无版本信息',
  'settingsReleaseNotes': '更新日志',
  'settingsDownload': '下载更新',
  'settingsDownloading': '下载中',
  'settingsPaused': '已暂停',
  'settingsDownloaded': '下载完成',
  'settingsOpenInstall': '打开 / 安装',
  'settingsCancelDownload': '取消',
  'settingsResumeDownload': '继续下载',
  'settingsDownloadFailed': '下载失败',
  'settingsUpdateCheckFailed': '检查更新失败',
  'settingsNoAsset': '当前平台没有对应安装包',
  'settingsHomeWifi': '家里 WiFi',
  'settingsHomeWifiHint': '断开该网络时触发离家提醒',
  'settingsCaptureWifi': '使用当前网络',
  'settingsHomeWifiSet': '已保存家里 WiFi',
  'settingsHomeWifiMissing': '请先设置家里 WiFi',
  'settingsWifiUnavailable': '当前平台无法读取 WiFi 名称',
  'updateBanner': '有新版本 {v}',
  'updateView': '查看',
  'updateReleasePage': '打开发布页',
  'leaveWifiTitle': '你已离家',
  'leaveWifiBody': '已断开家里 WiFi，请检查离家清单。',
  'leaveMode_afterBrief': '播报后提醒',
  'leaveMode_wifiDisconnect': '断开家里 WiFi 时提醒',
  'settingsVibration': '提醒时震动',
  'settingsTtsEngine': '语音引擎',
  'ttsSystemDefault': '系统默认',
  'settingsDiagnostics': '通知诊断',
  'diagHint': '播报由系统像闹钟一样触发，应用关闭也能收到。若 1 分钟测试未送达，请逐项授权下方内容。',
  'diagNotifications': '通知权限',
  'diagExact': '精确闹钟',
  'diagBattery': '电池优化白名单',
  'diagTimeZone': '设备时区',
  'diagPending': '待触发提醒数',
  'diagGranted': '已授权',
  'diagDenied': '未授权',
  'diagOn': '是',
  'diagOff': '否',
  'diagRequestBattery': '申请电池优化白名单',
  'diagRequestExact': '允许精确闹钟',
  'diagAlarmTest': '1 分钟后测试闹钟',
  'alarmTestTitle': '晨间播报',
  'alarmTestBody': '闹钟测试 — 一分钟前设定。',
  'diagAlarmTestScheduled': '已设定，约 1 分钟后应收到通知',
  'diagAlarmTestFailed': '设定失败',
  'settingsWifiForegroundHint': '通过前台服务常驻后台，应用被关闭也能提醒',
  'permissionGranted': '权限已授予',
  'permissionDenied': '权限被拒绝',
  'locationDenied': '定位权限被拒绝',
  'locationServiceOff': '定位服务未开启',
  'locationUnavailable': '无法获取当前位置',
  'locationUpdated': '位置已更新',
  'notificationScheduled': '播报已排程',
  'notificationUnsupported': '当前平台不支持定时通知，播报仅在应用打开时运行',
  'theme_system': '跟随系统',
  'theme_light': '浅色',
  'theme_dark': '深色',
  'locale_system': '跟随系统',
  'locale_english': 'English',
  'locale_chinese': '简体中文',
  'navpos_bottom': '底部',
  'navpos_left': '左侧',
  'navpos_top': '顶部',
  'unit_celsius': '摄氏度',
  'unit_fahrenheit': '华氏度',
  'cap_scheduledNotifications': '定时通知',
  'cap_speech': '语音朗读',
  'cap_homeWidget': '桌面小组件',
  'cap_miniWindow': '迷你窗口',
  'cap_wifiSsid': '家里 WiFi 检测',
  'capOn': '可用',
  'capOff': '不可用',
  'speechTo': '至',
  'speechJoin': '，',
  'speechWeather': '{city}{kind}，现在 {now}，全天 {range}。',
  'speechRain': '稍后可能有雨。',
  'speechNoSchedule': '今天没有日程。',
  'speechSchedule': '今天有 {n} 个日程：{list}。',
  'speechChecklist': '出门前还有 {n} 项要确认：{list}。',
  'today': '今天',
  'tomorrow': '明天',
};
