/// Core constants shared across the app.
library;

/// Application display name.
const String kAppName = 'Morning Brief';

/// Application version shown in the about dialog.
const String kAppVersion = '1.1.2';

/// Repository used by the in-app updater.
const String kGitHubOwner = 'liudonghua123';
const String kGitHubRepo = 'morning-brief';
const String kGitHubReleasesApi =
    'https://api.github.com/repos/$kGitHubOwner/$kGitHubRepo/releases/latest';

/// Notification channel identifiers.
class NotificationIds {
  NotificationIds._();

  /// Daily morning briefing notification id.
  static const int dailyBrief = 1001;

  /// Leaving-home reminder notification id.
  static const int leaveHome = 1002;

  /// One-shot alarm test notification id.
  static const int testAlarm = 1003;

  /// Per-schedule reminder base id. Each schedule adds its own offset.
  static const int scheduleBase = 2000;

  /// Android channel for the morning briefing.
  static const String briefChannelId = 'morning_brief';

  /// Android channel for leaving-home reminders.
  static const String leaveChannelId = 'leave_home';

  /// Android channel for individual schedule reminders.
  static const String scheduleChannelId = 'schedule_reminder';
}

/// Shared storage keys used with `SharedPreferences`.
class StorageKeys {
  StorageKeys._();

  static const String settings = 'mb.settings.v1';
  static const String schedules = 'mb.schedules.v1';
  static const String checklist = 'mb.checklist.v1';
  static const String weatherCache = 'mb.weather.v1';
  static const String lastBriefDate = 'mb.last_brief_date.v1';
  static const String checklistDoneDate = 'mb.checklist_done.v1';
  static const String updateCheckpoint = 'mb.update_checkpoint.v1';
  static const String lastUpdateCheck = 'mb.last_update_check.v1';
}

/// Home screen widget identifiers.
class HomeWidgetConfig {
  HomeWidgetConfig._();

  /// iOS App Group used to share data with the WidgetKit extension.
  static const String appGroupId = 'group.com.morningbrief.app';

  /// Android widget provider class name.
  static const String androidName = 'MorningBriefWidgetProvider';

  /// iOS widget kind.
  static const String iOSName = 'MorningBriefWidget';
}
