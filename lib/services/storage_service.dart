import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/app_release.dart';
import '../models/app_settings.dart';
import '../models/checklist_item.dart';
import '../models/schedule_item.dart';
import '../models/weather.dart';

/// Thin persistence layer over `SharedPreferences`.
///
/// Everything is stored as JSON strings. The data set is small (a handful of
/// schedules and checklist items), so a document store is simpler and more
/// portable across the six target platforms than a database.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // --- settings -----------------------------------------------------------

  AppSettings loadSettings() {
    final raw = _prefs.getString(StorageKeys.settings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(StorageKeys.settings, jsonEncode(settings.toJson()));
  }

  // --- schedules ----------------------------------------------------------

  List<ScheduleItem> loadSchedules() {
    final raw = _prefs.getString(StorageKeys.schedules);
    if (raw == null || raw.isEmpty) return const <ScheduleItem>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (e) => ScheduleItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false);
    } catch (_) {
      return const <ScheduleItem>[];
    }
  }

  Future<void> saveSchedules(List<ScheduleItem> items) async {
    await _prefs.setString(
      StorageKeys.schedules,
      jsonEncode(items.map((e) => e.toJson()).toList(growable: false)),
    );
  }

  // --- checklist ----------------------------------------------------------

  List<ChecklistItem> loadChecklist() {
    final raw = _prefs.getString(StorageKeys.checklist);
    if (raw == null || raw.isEmpty) return ChecklistItem.defaults();
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final items = list
          .map(
            (e) => ChecklistItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      if (items.isEmpty) return ChecklistItem.defaults();
      return items;
    } catch (_) {
      return ChecklistItem.defaults();
    }
  }

  Future<void> saveChecklist(List<ChecklistItem> items) async {
    await _prefs.setString(
      StorageKeys.checklist,
      jsonEncode(items.map((e) => e.toJson()).toList(growable: false)),
    );
  }

  // --- weather cache ------------------------------------------------------

  Weather? loadWeather() {
    final raw = _prefs.getString(StorageKeys.weatherCache);
    if (raw == null || raw.isEmpty) return null;
    try {
      return Weather.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveWeather(Weather weather) async {
    await _prefs.setString(
      StorageKeys.weatherCache,
      jsonEncode(weather.toJson()),
    );
  }

  // --- daily state --------------------------------------------------------

  /// `yyyy-MM-dd` of the last day a briefing was delivered.
  String? loadLastBriefDate() => _prefs.getString(StorageKeys.lastBriefDate);

  Future<void> saveLastBriefDate(String date) async {
    await _prefs.setString(StorageKeys.lastBriefDate, date);
  }

  /// Ids of checklist items ticked off, keyed by date.
  Map<String, Set<String>> loadChecklistDone() {
    final raw = _prefs.getString(StorageKeys.checklistDoneDate);
    if (raw == null || raw.isEmpty) return <String, Set<String>>{};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map(
        (key, value) => MapEntry(
          key,
          (value as List<dynamic>).map((e) => e as String).toSet(),
        ),
      );
    } catch (_) {
      return <String, Set<String>>{};
    }
  }

  Future<void> saveChecklistDone(Map<String, Set<String>> done) async {
    // Keep only the last 14 days to stop the blob growing forever.
    final keys = done.keys.toList()..sort();
    final kept = keys.length > 14 ? keys.sublist(keys.length - 14) : keys;
    final trimmed = <String, List<String>>{
      for (final k in kept) k: done[k]!.toList(growable: false),
    };
    await _prefs.setString(StorageKeys.checklistDoneDate, jsonEncode(trimmed));
  }

  // --- updater -----------------------------------------------------------

  DownloadCheckpoint? loadUpdateCheckpoint() {
    final raw = _prefs.getString(StorageKeys.updateCheckpoint);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DownloadCheckpoint.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUpdateCheckpoint(DownloadCheckpoint? checkpoint) async {
    if (checkpoint == null) {
      await _prefs.remove(StorageKeys.updateCheckpoint);
      return;
    }
    await _prefs.setString(
      StorageKeys.updateCheckpoint,
      jsonEncode(checkpoint.toJson()),
    );
  }

  DateTime? loadLastUpdateCheck() {
    final raw = _prefs.getString(StorageKeys.lastUpdateCheck);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> saveLastUpdateCheck(DateTime time) async {
    await _prefs.setString(StorageKeys.lastUpdateCheck, time.toIso8601String());
  }
}
