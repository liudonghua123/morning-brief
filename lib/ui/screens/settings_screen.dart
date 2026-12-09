import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../l10n/app_strings.dart';
import '../../models/app_settings.dart';
import '../../services/update_service.dart';
import '../../state/app_state.dart';
import '../widgets/animated_background.dart';
import '../widgets/update_notes_dialog.dart';

/// Settings screen: appearance, briefing schedule, speech, location, about.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, Object>? _diagnostics;
  List<String> _speechEngines = const <String>[];
  String _defaultSpeechEngine = '';

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (_isAndroid) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadDiagnostics());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSpeechEngines());
  }

  Future<void> _loadDiagnostics() async {
    final diag = await context.read<AppState>().notificationDiagnostics();
    if (!mounted) return;
    setState(() => _diagnostics = diag);
  }

  Future<void> _loadSpeechEngines() async {
    final state = context.read<AppState>();
    final engines = await state.speechEngines();
    final defaultEngine = await state.defaultSpeechEngine();
    if (!mounted) return;
    setState(() {
      _speechEngines = engines;
      _defaultSpeechEngine = defaultEngine;
    });
  }

  Future<void> _runAlarmTest() async {
    final state = context.read<AppState>();
    final s = AppStrings.of(context);
    final ok = await state.runAlarmTest();
    await _loadDiagnostics();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? s.diagAlarmTestScheduled : s.diagAlarmTestFailed),
      ),
    );
  }

  Future<void> _requestBatteryExemption() async {
    await context.read<AppState>().requestBatteryExemption();
    await _loadDiagnostics();
  }

  Future<void> _requestExactAlarms() async {
    await context.read<AppState>().requestExactAlarmsPermission();
    await _loadDiagnostics();
  }

  String _diagValue(AppStrings s, String key, bool value) {
    if (key == 'timeZone') return _diagnostics?['timeZone']?.toString() ?? '—';
    if (key == 'pendingCount') {
      return _diagnostics?['pendingCount']?.toString() ?? '—';
    }
    if (value) return s.diagGranted;
    return s.diagDenied;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final settings = state.settings;
    final caps = state.capabilities;

    return AnimatedBackground(
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(s.settingsTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
            children: <Widget>[
              // --- appearance ---
              _Group(
                title: s.settingsAppearance,
                children: <Widget>[
                  _ChoiceRow<ThemeMode>(
                    label: s.settingsTheme,
                    icon: Icons.palette_outlined,
                    values: ThemeMode.values,
                    selected: settings.themeMode,
                    labelOf: s.themeLabel,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(themeMode: value),
                    ),
                  ),
                  const Divider(height: 1),
                  _ChoiceRow<AppLocale>(
                    label: s.settingsLanguage,
                    icon: Icons.translate_rounded,
                    values: AppLocale.values,
                    selected: settings.locale,
                    labelOf: s.localeLabel,
                    onChanged: (value) =>
                        state.updateSettings(settings.copyWith(locale: value)),
                  ),
                  const Divider(height: 1),
                  _ChoiceRow<NavPosition>(
                    label: s.settingsNavPosition,
                    icon: Icons.dock_rounded,
                    values: NavPosition.values,
                    selected: settings.navPosition,
                    labelOf: s.navPositionLabel,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(navPosition: value),
                    ),
                  ),
                  const Divider(height: 1),
                  _ChoiceRow<TempUnit>(
                    label: s.settingsUnit,
                    icon: Icons.thermostat_outlined,
                    values: TempUnit.values,
                    selected: settings.tempUnit,
                    labelOf: s.tempUnitLabel,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(tempUnit: value),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- briefing ---
              _Group(
                title: s.settingsBriefing,
                children: <Widget>[
                  SwitchListTile(
                    value: settings.briefEnabled,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(briefEnabled: value),
                    ),
                    secondary: const Icon(Icons.campaign_outlined),
                    title: Text(s.settingsBriefEnabled),
                    subtitle:
                        settings.briefEnabled && state.nextBriefTime != null
                        ? Text(
                            s.nextBrief.replaceAll(
                              '{t}',
                              s.clock(state.nextBriefTime!),
                            ),
                          )
                        : null,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: settings.briefEnabled,
                    leading: const Icon(Icons.schedule_rounded),
                    title: Text(s.settingsBriefTime),
                    trailing: Text(
                      '${settings.briefHour.toString().padLeft(2, '0')}:'
                      '${settings.briefMinute.toString().padLeft(2, '0')}',
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: settings.briefEnabled ? _pickBriefTime : null,
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 22,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 16),
                        Text(
                          s.settingsBriefDays,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List<Widget>.generate(7, (i) {
                        final weekday = i + 1;
                        final selected = settings.briefDays.contains(weekday);
                        return FilterChip(
                          label: Text(s.weekdayShort(weekday)),
                          selected: selected,
                          onSelected: settings.briefEnabled
                              ? (value) {
                                  final next = List<int>.from(
                                    settings.briefDays,
                                  );
                                  if (value) {
                                    next.add(weekday);
                                  } else {
                                    next.remove(weekday);
                                  }
                                  next.sort();
                                  state.updateSettings(
                                    settings.copyWith(briefDays: next),
                                  );
                                }
                              : null,
                        );
                      }),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- leaving home ---
              _Group(
                title: s.settingsLeave,
                children: <Widget>[
                  SwitchListTile(
                    value: settings.leaveReminderEnabled,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(leaveReminderEnabled: value),
                    ),
                    secondary: const Icon(Icons.door_front_door_outlined),
                    title: Text(s.settingsLeaveEnabled),
                  ),
                  const Divider(height: 1),
                  _ChoiceRow<LeaveMode>(
                    label: s.settingsLeave,
                    icon: Icons.exit_to_app_rounded,
                    values: LeaveMode.values,
                    selected: settings.leaveMode,
                    labelOf: s.leaveModeLabel,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(leaveMode: value),
                    ),
                  ),
                  if (settings.leaveMode == LeaveMode.afterBrief) ...<Widget>[
                    const Divider(height: 1),
                    ListTile(
                      enabled: settings.leaveReminderEnabled,
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(s.settingsLeaveDelay),
                      trailing: Text(
                        s.minutesLabel(settings.leaveMinutesAfterBrief),
                        style: theme.textTheme.titleMedium,
                      ),
                      onTap: settings.leaveReminderEnabled
                          ? _pickLeaveDelay
                          : null,
                    ),
                  ],
                  if (settings.leaveMode ==
                      LeaveMode.wifiDisconnect) ...<Widget>[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.wifi_rounded),
                      title: Text(s.settingsHomeWifi),
                      subtitle: Text(
                        settings.homeWifiSsid.isEmpty
                            ? s.settingsHomeWifiHint
                            : settings.homeWifiSsid,
                      ),
                      trailing: caps.supportsWifiSsid
                          ? TextButton(
                              onPressed: _captureHomeWifi,
                              child: Text(s.settingsCaptureWifi),
                            )
                          : null,
                      onTap: caps.supportsWifiSsid ? _editHomeWifi : null,
                    ),
                    if (!caps.supportsWifiSsid)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Text(
                          s.settingsWifiUnavailable,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (_isAndroid)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Text(
                          s.settingsWifiForegroundHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.send_rounded),
                    title: Text(s.settingsTestBriefing),
                    onTap: () async {
                      await state.deliverBriefing(speak: false);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.notificationScheduled)),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- speech ---
              _Group(
                title: s.settingsSpeech,
                children: <Widget>[
                  SwitchListTile(
                    value: settings.speechEnabled,
                    onChanged: caps.supportsSpeech
                        ? (value) => state.updateSettings(
                            settings.copyWith(speechEnabled: value),
                          )
                        : null,
                    secondary: const Icon(Icons.record_voice_over_outlined),
                    title: Text(s.settingsSpeechEnabled),
                    subtitle: caps.supportsSpeech
                        ? null
                        : Text(s.capabilityLabel('speech', false)),
                  ),
                  if (caps.supportsSpeech) ...<Widget>[
                    const Divider(height: 1),
                    _SliderRow(
                      label: s.settingsSpeechRate,
                      icon: Icons.speed_rounded,
                      value: settings.speechRate,
                      min: 0.2,
                      max: 1.0,
                      onChanged: (value) => state.updateSettings(
                        settings.copyWith(speechRate: value),
                      ),
                    ),
                    const Divider(height: 1),
                    _SliderRow(
                      label: s.settingsSpeechPitch,
                      icon: Icons.graphic_eq_rounded,
                      value: settings.speechPitch,
                      min: 0.5,
                      max: 2.0,
                      onChanged: (value) => state.updateSettings(
                        settings.copyWith(speechPitch: value),
                      ),
                    ),
                    if (_speechEngines.isNotEmpty) ...<Widget>[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.speaker_rounded,
                              size: 22,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: settings.ttsEngine,
                                decoration: InputDecoration(
                                  labelText: s.settingsTtsEngine,
                                  border: const UnderlineInputBorder(),
                                ),
                                items: <DropdownMenuItem<String>>[
                                  DropdownMenuItem<String>(
                                    value: '',
                                    child: Text(
                                      _defaultSpeechEngine.isEmpty
                                          ? s.ttsSystemDefault
                                          : '${s.ttsSystemDefault} ($_defaultSpeechEngine)',
                                    ),
                                  ),
                                  for (final engine in _speechEngines)
                                    if (engine != _defaultSpeechEngine ||
                                        settings.ttsEngine == engine)
                                      DropdownMenuItem<String>(
                                        value: engine,
                                        child: Text(engine),
                                      ),
                                ],
                                onChanged: (value) => state.updateSettings(
                                  settings.copyWith(ttsEngine: value ?? ''),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Divider(height: 1),
                    _SectionCaption(text: s.settingsSpeechContent),
                    CheckboxListTile(
                      value: settings.includeScheduleInSpeech,
                      onChanged: (value) => state.updateSettings(
                        settings.copyWith(
                          includeScheduleInSpeech: value ?? true,
                        ),
                      ),
                      title: Text(s.settingsIncludeSchedule),
                      secondary: const Icon(Icons.event_note_rounded),
                    ),
                    CheckboxListTile(
                      value: settings.includeChecklistInSpeech,
                      onChanged: (value) => state.updateSettings(
                        settings.copyWith(
                          includeChecklistInSpeech: value ?? true,
                        ),
                      ),
                      title: Text(s.settingsIncludeChecklist),
                      secondary: const Icon(Icons.checklist_rounded),
                    ),
                    CheckboxListTile(
                      value: settings.includeAdviceInSpeech,
                      onChanged: (value) => state.updateSettings(
                        settings.copyWith(includeAdviceInSpeech: value ?? true),
                      ),
                      title: Text(s.settingsIncludeAdvice),
                      secondary: const Icon(Icons.tips_and_updates_outlined),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 20),

              // --- notifications ---
              _Group(
                title: s.settingsNotification,
                children: <Widget>[
                  SwitchListTile(
                    value: settings.notificationEnabled,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(notificationEnabled: value),
                    ),
                    secondary: const Icon(Icons.notifications_outlined),
                    title: Text(s.settingsNotificationEnabled),
                    subtitle: caps.supportsScheduledNotifications
                        ? null
                        : Text(s.notificationUnsupported),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: settings.vibrationEnabled,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(vibrationEnabled: value),
                    ),
                    secondary: const Icon(Icons.vibration_rounded),
                    title: Text(s.settingsVibration),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
                    title: Text(s.settingsNotificationPermission),
                    trailing: TextButton(
                      onPressed: () async {
                        final granted = await state
                            .requestNotificationPermission();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              granted
                                  ? s.permissionGranted
                                  : s.permissionDenied,
                            ),
                          ),
                        );
                      },
                      child: Text(s.settingsGrant),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- notification diagnostics (Android) ---
              if (_isAndroid)
                _Group(
                  title: s.settingsDiagnostics,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        s.diagHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(s.diagNotifications),
                      trailing: Text(
                        _diagValue(
                          s,
                          'notificationsEnabled',
                          _diagnostics?['notificationsEnabled'] as bool? ??
                              false,
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(s.diagExact),
                      trailing: Text(
                        _diagValue(
                          s,
                          'exactAllowed',
                          _diagnostics?['exactAllowed'] as bool? ?? false,
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(s.diagBattery),
                      trailing: Text(
                        _diagValue(
                          s,
                          'batteryExempt',
                          _diagnostics?['batteryExempt'] as bool? ?? false,
                        ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(s.diagTimeZone),
                      trailing: Text(
                        _diagValue(s, 'timeZone', false),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    ListTile(
                      dense: true,
                      title: Text(s.diagPending),
                      trailing: Text(
                        _diagValue(s, 'pendingCount', false),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.battery_saver_rounded),
                      title: Text(s.diagRequestBattery),
                      onTap: _requestBatteryExemption,
                    ),
                    ListTile(
                      leading: const Icon(Icons.alarm_on_rounded),
                      title: Text(s.diagRequestExact),
                      onTap: _requestExactAlarms,
                    ),
                    ListTile(
                      leading: const Icon(Icons.timer_rounded),
                      title: Text(s.diagAlarmTest),
                      onTap: _runAlarmTest,
                    ),
                  ],
                ),

              if (_isAndroid) const SizedBox(height: 20),

              // --- location ---
              _Group(
                title: s.settingsLocation,
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.location_city_rounded),
                    title: Text(s.settingsCity),
                    subtitle: Text(settings.cityName),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _openCitySearch,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.my_location_rounded),
                    title: Text(s.settingsUseCurrentLocation),
                    subtitle: state.busy ? Text(s.settingsLocating) : null,
                    trailing: state.busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onTap: state.busy ? null : _useCurrentLocation,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- platform extras ---
              if (caps.supportsMiniWindow || caps.supportsHomeScreenWidget)
                _Group(
                  title: s.settingsCapabilities,
                  children: <Widget>[
                    if (caps.supportsMiniWindow)
                      SwitchListTile(
                        value: state.miniWindow.isMini,
                        onChanged: state.miniWindow.setMini,
                        secondary: const Icon(
                          Icons.picture_in_picture_outlined,
                        ),
                        title: Text(s.settingsMiniWindow),
                        subtitle: Text(s.settingsMiniWindowHint),
                      ),
                    if (caps.supportsHomeScreenWidget) ...<Widget>[
                      if (caps.supportsMiniWindow) const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.widgets_outlined),
                        title: Text(s.settingsAddWidget),
                        subtitle: Text(s.settingsWidgetHint),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          await state.pinHomeWidget();
                        },
                      ),
                    ],
                  ],
                ),

              if (caps.supportsMiniWindow || caps.supportsHomeScreenWidget)
                const SizedBox(height: 20),

              const SizedBox(height: 20),

              // --- updates ---
              _Group(
                title: s.settingsUpdates,
                children: <Widget>[
                  SwitchListTile(
                    value: settings.autoCheckUpdates,
                    onChanged: (value) => state.updateSettings(
                      settings.copyWith(autoCheckUpdates: value),
                    ),
                    secondary: const Icon(Icons.system_update_alt_outlined),
                    title: Text(s.settingsAutoCheck),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.update_rounded),
                    title: Text(s.settingsCheckNow),
                    subtitle: Text(_updateSummary(state, s)),
                    trailing: state.updateStatus == UpdateStatus.checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: state.updateStatus == UpdateStatus.checking
                        ? null
                        : _checkForUpdates,
                  ),
                  if (state.latestRelease != null) ...<Widget>[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: Text(s.settingsReleaseNotes),
                      subtitle: Text(state.latestRelease!.version),
                      onTap: () =>
                          UpdateNotesDialog.show(context, state.latestRelease!),
                    ),
                  ],
                  if (state.updateStatus == UpdateStatus.available ||
                      state.updateStatus == UpdateStatus.downloaded ||
                      state.updateStatus == UpdateStatus.paused ||
                      state.updateStatus ==
                          UpdateStatus.downloading) ...<Widget>[
                    const Divider(height: 1),
                    _updateActionTile(context, state, s),
                  ],
                  if (state.updateStatus == UpdateStatus.downloading)
                    LinearProgressIndicator(
                      value: state.updateTotal > 0
                          ? (state.updateReceived / state.updateTotal).clamp(
                              0.0,
                              1.0,
                            )
                          : null,
                      minHeight: 4,
                    ),
                  if (state.updateStatus == UpdateStatus.paused ||
                      state.updateStatus == UpdateStatus.downloaded)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Text(
                        '${s.formatBytes(state.updateReceived)} / '
                        '${s.formatBytes(state.updateTotal)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  if (state.updateError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Text(
                        state.updateError == 'noAssetForPlatform'
                            ? s.settingsNoAsset
                            : '${s.settingsUpdateCheckFailed}: '
                                  '${state.updateError}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.open_in_new_rounded),
                    title: Text(s.updateReleasePage),
                    onTap: state.openReleaseNotes,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- about ---
              _Group(
                title: s.settingsAbout,
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: Text(s.settingsVersion),
                    trailing: Text(kAppVersion),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.devices_rounded),
                    title: Text(s.settingsPlatform),
                    trailing: Text(caps.label),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_outlined),
                    title: Text(s.settingsWeatherSource),
                    trailing: const Text('Open-Meteo'),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (final entry in <MapEntry<String, bool>>[
                          MapEntry(
                            'scheduledNotifications',
                            caps.supportsScheduledNotifications,
                          ),
                          MapEntry('speech', caps.supportsSpeech),
                          MapEntry('homeWidget', caps.supportsHomeScreenWidget),
                          MapEntry('miniWindow', caps.supportsMiniWindow),
                          MapEntry('wifiSsid', caps.supportsWifiSsid),
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  entry.value
                                      ? Icons.check_circle_rounded
                                      : Icons.remove_circle_outline_rounded,
                                  size: 16,
                                  color: entry.value
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  s.capabilityLabel(entry.key, entry.value),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _updateSummary(AppState state, AppStrings s) {
    switch (state.updateStatus) {
      case UpdateStatus.idle:
        return s.settingsNoRelease;
      case UpdateStatus.checking:
        return s.settingsChecking;
      case UpdateStatus.available:
        return '${s.settingsUpdateAvailable} ${state.latestRelease?.version ?? ''}'
            .trim();
      case UpdateStatus.upToDate:
        return s.settingsUpToDate;
      case UpdateStatus.downloading:
        return '${s.settingsDownloading} ${s.formatBytes(state.updateReceived)}';
      case UpdateStatus.paused:
        return s.settingsPaused;
      case UpdateStatus.downloaded:
        return s.settingsDownloaded;
      case UpdateStatus.error:
        return s.settingsUpdateCheckFailed;
    }
  }

  Widget _updateActionTile(BuildContext context, AppState state, AppStrings s) {
    switch (state.updateStatus) {
      case UpdateStatus.downloading:
        return ListTile(
          leading: const Icon(Icons.stop_circle_outlined),
          title: Text(s.settingsCancelDownload),
          onTap: state.cancelUpdateDownload,
        );
      case UpdateStatus.paused:
        return ListTile(
          leading: const Icon(Icons.play_arrow_rounded),
          title: Text(s.settingsResumeDownload),
          subtitle: Text(s.settingsPaused),
          onTap: () => state.startUpdateDownload(),
        );
      case UpdateStatus.downloaded:
        return ListTile(
          leading: const Icon(Icons.install_mobile_outlined),
          title: Text(s.settingsOpenInstall),
          onTap: state.openUpdate,
        );
      default:
        return ListTile(
          leading: const Icon(Icons.download_rounded),
          title: Text(s.settingsDownload),
          subtitle: Text(state.latestRelease?.version ?? ''),
          onTap: () => state.startUpdateDownload(),
        );
    }
  }

  Future<void> _checkForUpdates() async {
    final state = context.read<AppState>();
    await state.checkForUpdates();
    if (!mounted) return;
    final release = state.latestRelease;
    if (release != null) {
      await UpdateNotesDialog.show(context, release);
    }
  }

  Future<void> _captureHomeWifi() async {
    final state = context.read<AppState>();
    final s = AppStrings.of(context);
    final ok = await state.captureHomeWifi();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? s.settingsHomeWifiSet : s.settingsWifiUnavailable),
      ),
    );
  }

  Future<void> _editHomeWifi() async {
    final state = context.read<AppState>();
    final s = AppStrings.of(context);
    final controller = TextEditingController(text: state.settings.homeWifiSsid);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.settingsHomeWifi),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: s.settingsHomeWifi,
            hintText: s.settingsHomeWifiHint,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (value == null) return;
    await state.setHomeWifiSsid(value);
  }

  Future<void> _pickBriefTime() async {
    final state = context.read<AppState>();
    final settings = state.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.briefHour,
        minute: settings.briefMinute,
      ),
    );
    if (picked == null) return;
    await state.updateSettings(
      settings.copyWith(briefHour: picked.hour, briefMinute: picked.minute),
    );
  }

  Future<void> _pickLeaveDelay() async {
    final state = context.read<AppState>();
    final settings = state.settings;
    final options = <int>[10, 15, 20, 30, 45, 60, 90];
    final picked = await showDialog<int>(
      context: context,
      builder: (context) {
        final s = AppStrings.of(context);
        return SimpleDialog(
          title: Text(s.settingsLeaveDelay),
          children: options
              .map(
                (minutes) => SimpleDialogOption(
                  onPressed: () => Navigator.of(context).pop(minutes),
                  child: Text(s.minutesLabel(minutes)),
                ),
              )
              .toList(),
        );
      },
    );
    if (picked == null) return;
    await state.updateSettings(
      settings.copyWith(leaveMinutesAfterBrief: picked),
    );
  }

  Future<void> _useCurrentLocation() async {
    final state = context.read<AppState>();
    final s = AppStrings.of(context);
    final ok = await state.useCurrentLocation();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? s.locationUpdated : s.locationDenied)),
    );
  }

  Future<void> _openCitySearch() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CitySearchScreen()));
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Card(child: Column(children: children)),
      ],
    );
  }
}

class _SectionCaption extends StatelessWidget {
  const _SectionCaption({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.icon,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 22, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 16),
              Text(label, style: theme.textTheme.bodyLarge),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: values.map((value) {
              return ChoiceChip(
                label: Text(labelOf(value)),
                selected: value == selected,
                onSelected: (_) => onChanged(value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.icon,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 22, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: theme.textTheme.bodyLarge),
                Slider(
                  value: value.clamp(min, max),
                  min: min,
                  max: max,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              value.toStringAsFixed(2),
              textAlign: TextAlign.end,
              style: theme.textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// City search, backed by the Open-Meteo geocoding API.
class CitySearchScreen extends StatefulWidget {
  const CitySearchScreen({super.key});

  @override
  State<CitySearchScreen> createState() => _CitySearchScreenState();
}

class _CitySearchScreenState extends State<CitySearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<CityResult> _results = const <CityResult>[];
  bool _loading = false;
  Timer? _debounce;
  String _error = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() => _results = const <CityResult>[]);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), _search);
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final results = await context.read<AppState>().searchCity(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsSearchCity)),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: _onChanged,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: s.settingsSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _error.isNotEmpty
                ? Center(
                    child: Text(
                      _error,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  )
                : _results.isEmpty
                ? Center(
                    child: Text(
                      s.settingsNoResult,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final city = _results[index];
                      return ListTile(
                        leading: const Icon(Icons.place_outlined),
                        title: Text(city.name),
                        subtitle: Text(
                          city.displayName,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        onTap: () async {
                          await context.read<AppState>().setCity(city);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
