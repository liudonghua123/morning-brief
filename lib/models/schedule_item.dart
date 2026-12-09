import 'package:flutter/foundation.dart';

/// How often a schedule repeats.
enum RepeatRule {
  /// Only on its start date.
  once,

  /// Every day.
  daily,

  /// Monday to Friday.
  weekdays,

  /// Saturday and Sunday.
  weekends,

  /// A custom set of weekdays, see [ScheduleItem.weekdays].
  custom,
}

/// Schedule category, used for icons and color accents.
enum ScheduleCategory { work, meeting, study, health, personal, travel, other }

/// One entry in the user's agenda.
///
/// Schedules are stored locally and never leave the device. A schedule may be
/// a single point in time or a time range, and may repeat.
@immutable
class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.title,
    required this.start,
    this.end,
    this.note = '',
    this.category = ScheduleCategory.other,
    this.repeat = RepeatRule.once,
    this.weekdays = const <int>[],
    this.remindMinutesBefore = 0,
    this.enabled = true,
    this.location = '',
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime? end;
  final String note;
  final ScheduleCategory category;
  final RepeatRule repeat;

  /// Days of week for [RepeatRule.custom], using `DateTime.monday`..`sunday`.
  final List<int> weekdays;

  /// Lead time for an individual reminder. `0` disables the reminder.
  final int remindMinutesBefore;

  final bool enabled;
  final String location;

  /// Minutes from midnight of the start time.
  int get startMinuteOfDay => start.hour * 60 + start.minute;

  /// Duration in minutes when an end time is present.
  int? get durationMinutes => end?.difference(start).inMinutes;

  ScheduleItem copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    bool clearEnd = false,
    String? note,
    ScheduleCategory? category,
    RepeatRule? repeat,
    List<int>? weekdays,
    int? remindMinutesBefore,
    bool? enabled,
    String? location,
  }) {
    return ScheduleItem(
      id: id,
      title: title ?? this.title,
      start: start ?? this.start,
      end: clearEnd ? null : (end ?? this.end),
      note: note ?? this.note,
      category: category ?? this.category,
      repeat: repeat ?? this.repeat,
      weekdays: weekdays ?? this.weekdays,
      remindMinutesBefore: remindMinutesBefore ?? this.remindMinutesBefore,
      enabled: enabled ?? this.enabled,
      location: location ?? this.location,
    );
  }

  /// True when this schedule occurs on [date] (ignoring time of day).
  bool occursOn(DateTime date) {
    if (!enabled) return false;
    final day = DateTime(date.year, date.month, date.day);
    final startDay = DateTime(start.year, start.month, start.day);
    if (day.isBefore(startDay)) return false;

    switch (repeat) {
      case RepeatRule.once:
        return day == startDay;
      case RepeatRule.daily:
        return true;
      case RepeatRule.weekdays:
        return date.weekday >= DateTime.monday &&
            date.weekday <= DateTime.friday;
      case RepeatRule.weekends:
        return date.weekday == DateTime.saturday ||
            date.weekday == DateTime.sunday;
      case RepeatRule.custom:
        return weekdays.contains(date.weekday);
    }
  }

  /// The concrete occurrence of this schedule on [date], if any.
  DateTime? occurrenceOn(DateTime date) {
    if (!occursOn(date)) return null;
    return DateTime(date.year, date.month, date.day, start.hour, start.minute);
  }

  /// The next occurrence strictly after [from], or null when never again.
  DateTime? nextOccurrence(DateTime from) {
    if (!enabled) return null;
    for (var i = 0; i < 366; i++) {
      final day = DateTime(
        from.year,
        from.month,
        from.day,
      ).add(Duration(days: i));
      final occ = occurrenceOn(day);
      if (occ != null && occ.isAfter(from)) return occ;
    }
    return null;
  }

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      id: json['id'] as String,
      title: json['title'] as String,
      start: DateTime.parse(json['start'] as String),
      end: json['end'] == null ? null : DateTime.parse(json['end'] as String),
      note: json['note'] as String? ?? '',
      category: ScheduleCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => ScheduleCategory.other,
      ),
      repeat: RepeatRule.values.firstWhere(
        (e) => e.name == json['repeat'],
        orElse: () => RepeatRule.once,
      ),
      weekdays: (json['weekdays'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => (e as num).toInt())
          .toList(growable: false),
      remindMinutesBefore: (json['remindMinutesBefore'] as num?)?.toInt() ?? 0,
      enabled: json['enabled'] as bool? ?? true,
      location: json['location'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'start': start.toIso8601String(),
    'end': end?.toIso8601String(),
    'note': note,
    'category': category.name,
    'repeat': repeat.name,
    'weekdays': weekdays,
    'remindMinutesBefore': remindMinutesBefore,
    'enabled': enabled,
    'location': location,
  };
}
