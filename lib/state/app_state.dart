import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/platform_capabilities.dart';
import '../l10n/app_strings.dart';
import '../models/app_release.dart';
import '../models/app_settings.dart';
import '../models/briefing.dart';
import '../models/checklist_item.dart';
import '../models/schedule_item.dart';
import '../models/weather.dart';
import '../services/briefing_composer.dart';
import '../services/home_widget_service.dart';
import '../services/location_service.dart';
import '../services/mini_window_service.dart';
import '../services/native_bridge.dart';
import '../services/notification_service.dart';
import '../services/speech_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import '../services/weather_service.dart';
import '../services/wifi_presence_service.dart';

/// Load state of the weather fetch.
enum WeatherStatus { idle, loading, ready, error }

/// Central application state.
///
/// A single `ChangeNotifier` keeps the model simple: the data set is small and
/// every screen needs a consistent view of the same briefing.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState({
    required this.storage,
    required this.capabilities,
    WeatherService? weatherService,
    LocationService? locationService,
    NotificationService? notificationService,
    SpeechService? speechService,
    HomeWidgetService? homeWidgetService,
    MiniWindowService? miniWindowService,
    BriefingComposer? composer,
    UpdateService? updateService,
    WifiPresenceService? wifiPresenceService,
  }) : _weatherService = weatherService ?? WeatherService(),
       _locationService = locationService ?? LocationService(),
       _notificationService =
           notificationService ?? NotificationService(capabilities),
       _speechService = speechService ?? SpeechService(capabilities),
       _homeWidgetService =
           homeWidgetService ?? HomeWidgetService(capabilities),
       _miniWindowService =
           miniWindowService ?? MiniWindowService(capabilities),
       _composer = composer ?? const BriefingComposer(),
       _updateService = updateService ?? UpdateService(storage, capabilities),
       _wifiPresenceService = wifiPresenceService ?? WifiPresenceService(),
       _settings = storage.loadSettings(),
       _schedules = storage.loadSchedules(),
       _checklist = storage.loadChecklist(),
       _weather = storage.loadWeather(),
       _checklistDone = storage.loadChecklistDone() {
    _updateService.onChanged = notifyListeners;
  }

  final StorageService storage;
  final PlatformCapabilities capabilities;

  final WeatherService _weatherService;
  final LocationService _locationService;
  final NotificationService _notificationService;
  final SpeechService _speechService;
  final HomeWidgetService _homeWidgetService;
  final MiniWindowService _miniWindowService;
  final BriefingComposer _composer;
  final UpdateService _updateService;
  final WifiPresenceService _wifiPresenceService;
  final NativeBridge _nativeBridge = NativeBridge();

  AppSettings _settings;
  List<ScheduleItem> _schedules;
  List<ChecklistItem> _checklist;
  Weather? _weather;
  Map<String, Set<String>> _checklistDone;

  WeatherStatus _weatherStatus = WeatherStatus.idle;
  String _weatherError = '';
  bool _offline = false;
  bool _busy = false;
  Timer? _tickTimer;
  DateTime? _lastBriefDelivered;

  /// Requested navigation tab, set when a notification is tapped.
  int _requestedTab = 0;

  // --- getters -----------------------------------------------------------

  AppSettings get settings => _settings;
  List<ScheduleItem> get schedules => List.unmodifiable(_schedules);
  List<ChecklistItem> get checklist => List.unmodifiable(_checklist);
  Weather? get weather => _weather;
  WeatherStatus get weatherStatus => _weatherStatus;
  String get weatherError => _weatherError;
  bool get offline => _offline;
  bool get busy => _busy;
  SpeechService get speech => _speechService;
  MiniWindowService get miniWindow => _miniWindowService;
  NotificationService get notifications => _notificationService;
  UpdateService get updates => _updateService;
  WifiPresenceService get wifiPresence => _wifiPresenceService;
  AppRelease? get latestRelease => _updateService.latest;
  UpdateStatus get updateStatus => _updateService.status;
  String get updateError => _updateService.error;
  bool get updateAvailable => _updateService.hasUpdate;
  int get updateReceived => _updateService.received;
  int get updateTotal => _updateService.total;
  int get requestedTab => _requestedTab;

  /// Today as a date-only value, used as the briefing key.
  DateTime get today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Set<String> get doneToday =>
      _checklistDone[dateKey(today)] ?? const <String>{};

  /// The composed briefing for today.
  Briefing get briefing => _composer.compose(
    date: DateTime.now(),
    weather: _weather,
    schedules: _schedules,
    checklist: _checklist,
    doneIds: doneToday,
  );

  /// Agenda for today, sorted.
  List<AgendaEntry> get todayAgenda =>
      _composer.agendaFor(_schedules, DateTime.now());

  /// Agenda for the next seven days, grouped by date.
  Map<DateTime, List<AgendaEntry>> get upcomingAgenda {
    final result = <DateTime, List<AgendaEntry>>{};
    for (var i = 0; i < 7; i++) {
      final day = today.add(Duration(days: i));
      final entries = _composer.agendaFor(_schedules, day);
      if (entries.isNotEmpty) result[day] = entries;
    }
    return result;
  }

  /// Next scheduled briefing instant.
  DateTime? get nextBriefTime => _settings.nextBriefTime(DateTime.now());

  DateTime? get lastBriefDelivered => _lastBriefDelivered;

  /// Language code actually in use.
  String get languageCode {
    switch (_settings.locale) {
      case AppLocale.english:
        return 'en';
      case AppLocale.chinese:
        return 'zh';
      case AppLocale.system:
        final code =
            WidgetsBinding.instance.platformDispatcher.locale.languageCode;
        return code == 'zh' ? 'zh' : 'en';
    }
  }

  Locale get locale => Locale(languageCode);

  AppStrings get strings => AppStrings(locale);

  // --- lifecycle ---------------------------------------------------------

  /// Wire up services and load initial data.
  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);
    await _notificationService.initialize();
    await _homeWidgetService.initialize();
    _miniWindowService.initialize();
    _updateService.initialize();
    _configureWifiPresence();

    _notificationService.onTap = (payload) {
      if (payload == 'brief' || payload == 'leave') {
        _requestedTab = 0;
        notifyListeners();
      }
    };

    await _speechService.configure(
      languageCode: SpeechService.languageTagFor(languageCode),
      rate: _settings.speechRate,
      pitch: _settings.speechPitch,
      engine: _settings.ttsEngine,
    );

    // Refresh weather when the cache is missing or stale.
    if (_weather == null || _weather!.isStale()) {
      await refreshWeather();
    } else {
      _weatherStatus = WeatherStatus.ready;
      _rebuildDerived();
    }

    await _syncNotifications();
    _startTicker();
    if (_settings.autoCheckUpdates) {
      unawaited(checkForUpdates(silent: true));
    }
    notifyListeners();
  }

  void _configureWifiPresence() {
    final wifiEnabled =
        _settings.leaveReminderEnabled &&
        _settings.leaveMode == LeaveMode.wifiDisconnect &&
        _settings.homeWifiSsid.isNotEmpty;
    _wifiPresenceService.onLeaveHome = _onWifiLeave;
    _wifiPresenceService.onReturnHome = notifyListeners;
    _wifiPresenceService.configure(
      enabled: wifiEnabled,
      homeSsid: _settings.homeWifiSsid,
    );
    unawaited(_wifiPresenceService.start());
    _syncWifiMonitor();
  }

  /// Keep the Android foreground monitor in sync with the settings.
  ///
  /// The service survives process death, so the departure reminder keeps
  /// working even when the app itself is killed.
  void _syncWifiMonitor() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      if (_settings.leaveReminderEnabled &&
          _settings.leaveMode == LeaveMode.wifiDisconnect &&
          _settings.homeWifiSsid.isNotEmpty) {
        unawaited(
          _nativeBridge.startWifiMonitor(
            homeSsid: _settings.homeWifiSsid,
            vibrate: _settings.vibrationEnabled,
          ),
        );
      } else {
        unawaited(_nativeBridge.stopWifiMonitor());
      }
    }
  }

  Future<void> _onWifiLeave() async {
    if (!_settings.leaveReminderEnabled ||
        _settings.leaveMode != LeaveMode.wifiDisconnect) {
      return;
    }
    await sendLeaveReminder();
  }

  void _startTicker() {
    _tickTimer?.cancel();
    // Platforms with native scheduling rely on the OS alarm; a one-minute
    // in-app tick would duplicate the briefing. The tick is the Web fallback
    // only, where local notifications cannot be scheduled.
    if (capabilities.supportsScheduledNotifications) return;
    _tickTimer = Timer.periodic(const Duration(minutes: 1), (_) => _onTick());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Re-check presence: while the app was suspended Android may not have
    // delivered connectivity events, and the SSID may have changed.
    unawaited(_wifiPresenceService.refresh());
    // Re-sync in case the timezone or permissions changed while suspended.
    unawaited(_syncNotifications());
  }

  Future<void> _onTick() async {
    if (!_settings.briefEnabled) return;
    final now = DateTime.now();
    if (!_settings.briefDays.contains(now.weekday)) return;
    if (now.hour != _settings.briefHour ||
        now.minute != _settings.briefMinute) {
      return;
    }
    final key = dateKey(now);
    if (storage.loadLastBriefDate() == key) return;

    await deliverBriefing(speak: _settings.speechEnabled);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tickTimer?.cancel();
    _speechService.dispose();
    _miniWindowService.dispose();
    _weatherService.dispose();
    _updateService.dispose();
    unawaited(_wifiPresenceService.dispose());
    super.dispose();
  }

  // --- weather -----------------------------------------------------------

  /// Fetch fresh weather for the configured location.
  Future<void> refreshWeather({bool force = true}) async {
    if (_weatherStatus == WeatherStatus.loading) return;
    _weatherStatus = WeatherStatus.loading;
    notifyListeners();

    try {
      final fresh = await _weatherService.fetchForecast(
        latitude: _settings.latitude,
        longitude: _settings.longitude,
        locationName: _settings.cityName,
      );
      _weather = fresh;
      _weatherStatus = WeatherStatus.ready;
      _weatherError = '';
      _offline = false;
      await storage.saveWeather(fresh);
    } on WeatherException catch (e) {
      _weatherStatus = _weather == null
          ? WeatherStatus.error
          : WeatherStatus.ready;
      _weatherError = e.message;
      _offline = _weather != null;
    } catch (e) {
      _weatherStatus = _weather == null
          ? WeatherStatus.error
          : WeatherStatus.ready;
      _weatherError = '$e';
      _offline = _weather != null;
    }

    _rebuildDerived();
    notifyListeners();
  }

  // --- settings ----------------------------------------------------------

  Future<void> updateSettings(AppSettings next) async {
    final previous = _settings;
    _settings = next;
    await storage.saveSettings(next);

    if (previous.locale != next.locale ||
        previous.speechRate != next.speechRate ||
        previous.speechPitch != next.speechPitch ||
        previous.ttsEngine != next.ttsEngine) {
      await _speechService.configure(
        languageCode: SpeechService.languageTagFor(languageCode),
        rate: next.speechRate,
        pitch: next.speechPitch,
        engine: next.ttsEngine,
      );
    }

    if (previous.latitude != next.latitude ||
        previous.longitude != next.longitude ||
        previous.cityName != next.cityName) {
      await refreshWeather();
    }

    if (previous.briefEnabled != next.briefEnabled ||
        previous.briefHour != next.briefHour ||
        previous.briefMinute != next.briefMinute ||
        previous.briefDays != next.briefDays ||
        previous.leaveReminderEnabled != next.leaveReminderEnabled ||
        previous.leaveMode != next.leaveMode ||
        previous.leaveMinutesAfterBrief != next.leaveMinutesAfterBrief ||
        previous.notificationEnabled != next.notificationEnabled ||
        previous.vibrationEnabled != next.vibrationEnabled) {
      await _syncNotifications();
    }

    if (previous.leaveReminderEnabled != next.leaveReminderEnabled ||
        previous.leaveMode != next.leaveMode ||
        previous.homeWifiSsid != next.homeWifiSsid) {
      _configureWifiPresence();
    }

    _rebuildDerived();
    notifyListeners();
  }

  /// Look up the device position and use it as the weather location.
  Future<bool> useCurrentLocation() async {
    _busy = true;
    notifyListeners();
    try {
      final result = await _locationService.current();
      await updateSettings(
        _settings.copyWith(
          latitude: result.latitude,
          longitude: result.longitude,
          cityName: _settings.cityName,
          useCurrentLocation: true,
        ),
      );
      return true;
    } on LocationException {
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Switch to a city chosen from search results.
  Future<void> setCity(CityResult city) async {
    await updateSettings(
      _settings.copyWith(
        cityName: city.name,
        latitude: city.latitude,
        longitude: city.longitude,
        useCurrentLocation: false,
      ),
    );
  }

  Future<List<CityResult>> searchCity(String query) =>
      _weatherService.searchCity(query, language: languageCode);

  // --- schedules ---------------------------------------------------------

  Future<void> saveSchedule(ScheduleItem item) async {
    final index = _schedules.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      _schedules = List<ScheduleItem>.from(_schedules)..[index] = item;
    } else {
      _schedules = <ScheduleItem>[..._schedules, item];
    }
    await storage.saveSchedules(_schedules);
    _rebuildDerived();
    notifyListeners();
  }

  Future<void> deleteSchedule(String id) async {
    _schedules = _schedules.where((e) => e.id != id).toList(growable: false);
    await storage.saveSchedules(_schedules);
    await _notificationService.cancel(
      NotificationIds.scheduleBase + id.hashCode.abs() % 100000,
    );
    _rebuildDerived();
    notifyListeners();
  }

  Future<void> toggleSchedule(String id, bool enabled) async {
    final index = _schedules.indexWhere((e) => e.id == id);
    if (index < 0) return;
    await saveSchedule(_schedules[index].copyWith(enabled: enabled));
  }

  // --- checklist ---------------------------------------------------------

  Future<void> saveChecklistItem(ChecklistItem item) async {
    final index = _checklist.indexWhere((e) => e.id == item.id);
    if (index >= 0) {
      _checklist = List<ChecklistItem>.from(_checklist)..[index] = item;
    } else {
      _checklist = <ChecklistItem>[
        ..._checklist,
        item.copyWith(sortOrder: _checklist.length),
      ];
    }
    await storage.saveChecklist(_checklist);
    _rebuildDerived();
    notifyListeners();
  }

  Future<void> deleteChecklistItem(String id) async {
    _checklist = _checklist.where((e) => e.id != id).toList(growable: false);
    await storage.saveChecklist(_checklist);
    _rebuildDerived();
    notifyListeners();
  }

  Future<void> resetChecklist() async {
    _checklist = ChecklistItem.defaults();
    await storage.saveChecklist(_checklist);
    _rebuildDerived();
    notifyListeners();
  }

  /// Tick or untick a checklist item for today.
  Future<void> toggleChecklistDone(String id) async {
    final key = dateKey(today);
    final current = Set<String>.from(_checklistDone[key] ?? const <String>{});
    if (current.contains(id)) {
      current.remove(id);
    } else {
      current.add(id);
    }
    _checklistDone = <String, Set<String>>{..._checklistDone, key: current};
    await storage.saveChecklistDone(_checklistDone);
    _rebuildDerived();
    notifyListeners();
  }

  // --- briefing delivery -------------------------------------------------

  /// Deliver the briefing now: notification, speech and widget refresh.
  Future<void> deliverBriefing({bool speak = true}) async {
    final b = briefing;
    final s = strings;

    if (_settings.notificationEnabled) {
      await _notificationService.show(
        NotificationPayload(
          id: NotificationIds.dailyBrief,
          title: s.notificationTitle(b),
          body: s.notificationBody(b, _settings.tempUnit),
          payload: 'brief',
        ),
        enableVibration: _settings.vibrationEnabled,
      );
    }

    if (speak && _settings.speechEnabled) {
      await _speechService.speak(
        s.speechScript(
          b,
          includeSchedule: _settings.includeScheduleInSpeech,
          includeChecklist: _settings.includeChecklistInSpeech,
          includeAdvice: _settings.includeAdviceInSpeech,
          unit: _settings.tempUnit,
        ),
      );
    }

    await storage.saveLastBriefDate(dateKey(DateTime.now()));
    _lastBriefDelivered = DateTime.now();
    _rebuildDerived();
    notifyListeners();
  }

  /// Read the briefing aloud on demand.
  Future<void> speakBriefing() async {
    final b = briefing;
    await _speechService.speak(
      strings.speechScript(
        b,
        includeSchedule: _settings.includeScheduleInSpeech,
        includeChecklist: _settings.includeChecklistInSpeech,
        includeAdvice: _settings.includeAdviceInSpeech,
        unit: _settings.tempUnit,
      ),
    );
  }

  Future<void> stopSpeaking() => _speechService.stop();

  /// Installed TTS engines (Android only; empty elsewhere).
  Future<List<String>> speechEngines() => _speechService.getEngines();

  /// The engine the system uses by default (Android only).
  Future<String> defaultSpeechEngine() => _speechService.getDefaultEngine();

  /// Fire the leaving-home reminder immediately, for testing.
  Future<void> sendLeaveReminder() async {
    final b = briefing;
    final pending = b.pendingChecklist;
    await _notificationService.show(
      NotificationPayload(
        id: NotificationIds.leaveHome,
        title: strings.leaveHomeTitle,
        body: strings.checklistRemaining(pending.length),
        payload: 'leave',
      ),
      enableVibration: _settings.vibrationEnabled,
    );
  }

  // --- notifications -----------------------------------------------------

  /// Re-sync every scheduled notification with the current settings.
  Future<void> _syncNotifications() async {
    final s = strings;

    if (!_settings.briefEnabled || !_settings.notificationEnabled) {
      await _notificationService.cancelBriefing();
      await _notificationService.cancelLeaveReminder();
      return;
    }

    if (!capabilities.supportsScheduledNotifications) {
      // Web: nothing to schedule, the in-app ticker handles delivery.
      return;
    }

    final b = briefing;
    final briefPayload = NotificationPayload(
      id: NotificationIds.dailyBrief,
      title: s.notificationTitle(b),
      body: s.notificationBody(b, _settings.tempUnit),
      payload: 'brief',
    );

    if (_settings.briefDays.length == 7) {
      await _notificationService.scheduleDaily(
        payload: briefPayload,
        hour: _settings.briefHour,
        minute: _settings.briefMinute,
        enableVibration: _settings.vibrationEnabled,
      );
    } else {
      await _notificationService.scheduleWeekdays(
        payload: briefPayload,
        hour: _settings.briefHour,
        minute: _settings.briefMinute,
        weekdays: _settings.briefDays,
        enableVibration: _settings.vibrationEnabled,
      );
    }

    if (_settings.leaveReminderEnabled &&
        _settings.leaveMode == LeaveMode.afterBrief) {
      final total =
          _settings.briefMinuteOfDay + _settings.leaveMinutesAfterBrief;
      final leaveHour = (total ~/ 60) % 24;
      final leaveMinute = total % 60;
      final leavePayload = NotificationPayload(
        id: NotificationIds.leaveHome,
        title: s.leaveHomeTitle,
        body: s.checklistRemaining(b.pendingChecklist.length),
        payload: 'leave',
      );
      if (_settings.briefDays.length == 7) {
        await _notificationService.scheduleDaily(
          payload: leavePayload,
          hour: leaveHour,
          minute: leaveMinute,
          channelId: NotificationIds.leaveChannelId,
          channelName: s.leaveHomeTitle,
          enableVibration: _settings.vibrationEnabled,
        );
      } else {
        await _notificationService.scheduleWeekdays(
          payload: leavePayload,
          hour: leaveHour,
          minute: leaveMinute,
          weekdays: _settings.briefDays,
          channelId: NotificationIds.leaveChannelId,
          channelName: s.leaveHomeTitle,
          enableVibration: _settings.vibrationEnabled,
        );
      }
    } else {
      await _notificationService.cancelLeaveReminder();
    }
  }

  /// Ask for notification permission, then reschedule.
  Future<bool> requestNotificationPermission() async {
    final granted = await _notificationService.requestPermission();
    if (granted) await _syncNotifications();
    notifyListeners();
    return granted;
  }

  // --- notification diagnostics -------------------------------------------

  /// Snapshot of everything that affects alarm delivery on this device.
  ///
  /// Used by the settings screen so the user can see exactly why a briefing
  /// may not fire instead of guessing.
  Future<Map<String, Object>> notificationDiagnostics() async {
    final results = await Future.wait(<Future<dynamic>>[
      _notificationService.hasPermission(),
      _notificationService.canScheduleExact(),
      _notificationService.deviceTimeZone(),
      _nativeBridge.isIgnoringBatteryOptimizations(),
      _notificationService.pendingIds(),
    ]);
    return <String, Object>{
      'notificationsEnabled': results[0] as bool,
      'exactAllowed': results[1] as bool,
      'timeZone': results[2] as String,
      'batteryExempt': results[3] as bool,
      'pendingCount': (results[4] as List<int>).length,
    };
  }

  /// Open the system dialog to exempt the app from battery optimizations.
  Future<bool> requestBatteryExemption() =>
      _nativeBridge.requestIgnoreBatteryOptimizations();

  /// Ask for exact-alarm access (opens the system alarm settings).
  Future<bool> requestExactAlarmsPermission() =>
      _notificationService.requestExactAlarmsPermission();

  /// Schedule a one-shot notification one minute from now, exercising the
  /// same alarm path as the daily briefing. Returns false on failure.
  Future<bool> runAlarmTest() async {
    final s = strings;
    final result = await _notificationService.scheduleAlarmTest(
      title: s.alarmTestTitle,
      body: s.alarmTestBody,
    );
    notifyListeners();
    return result.isOk;
  }

  // --- updates -----------------------------------------------------------

  /// Query GitHub for the latest release. [silent] skips user-facing errors.
  Future<void> checkForUpdates({bool silent = false}) async {
    await _updateService.checkLatest();
    if (silent && _updateService.status == UpdateStatus.error) {
      // Keep the error in state so Settings can show it, but stay quiet.
      return;
    }
    notifyListeners();
  }

  Future<void> startUpdateDownload() async {
    await _updateService.download();
    notifyListeners();
  }

  void cancelUpdateDownload() {
    _updateService.cancelDownload();
    notifyListeners();
  }

  Future<void> resetUpdateDownload() async {
    await _updateService.resetDownload();
    notifyListeners();
  }

  Future<void> openUpdate() async {
    await _updateService.openDownloaded();
  }

  Future<void> openReleaseNotes() async {
    await _updateService.openReleasePage();
  }

  // --- home Wi-Fi --------------------------------------------------------

  /// Read the current SSID and store it as the home network.
  Future<bool> captureHomeWifi() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _locationService.requestPermission();
    }
    final ssid = await _wifiPresenceService.currentSsid();
    if (ssid == null || ssid.isEmpty) return false;
    await updateSettings(
      _settings.copyWith(
        homeWifiSsid: ssid,
        leaveMode: LeaveMode.wifiDisconnect,
      ),
    );
    return true;
  }

  Future<void> setHomeWifiSsid(String ssid) async {
    await updateSettings(_settings.copyWith(homeWifiSsid: ssid.trim()));
  }

  // --- derived state -----------------------------------------------------

  void _rebuildDerived() {
    final b = briefing;
    final s = strings;
    _homeWidgetService.update(
      briefing: b,
      title: s.notificationTitle(b),
      body: s.notificationBody(b, _settings.tempUnit),
      tempLabel: HomeWidgetService.tempLabel(
        _weather,
        (c) => s.formatTempShort(c, _settings.tempUnit),
      ),
      kindLabel: _weather == null ? '' : s.weatherKind(_weather!.kind),
      agendaLine: b.agenda.isEmpty
          ? s.agendaEmpty
          : b.agenda
                .take(3)
                .map((e) => '${s.clock(e.start)} ${e.title}')
                .join('\n'),
      checklistLine: b.pendingChecklist.isEmpty
          ? s.checklistAllDone
          : b.pendingChecklist.take(4).map((e) => e.title).join('\n'),
    );
  }

  /// Ask the launcher to pin the home screen widget (Android only).
  Future<bool> pinHomeWidget() => _homeWidgetService.requestPin();

  /// Whether the platform exposes a home screen widget.
  bool get supportsHomeWidget => _homeWidgetService.isSupported;

  /// Consume a pending navigation request.
  void clearRequestedTab() {
    _requestedTab = 0;
  }
}
