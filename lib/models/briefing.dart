import 'package:flutter/foundation.dart';

import 'checklist_item.dart';
import 'schedule_item.dart';
import 'weather.dart';

/// Severity of an advice line, used to pick an icon and accent color.
enum AdviceLevel { info, caution, warning }

/// A single piece of derived advice, e.g. "bring an umbrella".
@immutable
class Advice {
  const Advice({required this.id, required this.level, this.value});

  /// Stable identifier, mapped to a localized string in the UI.
  final String id;
  final AdviceLevel level;

  /// Optional numeric payload, e.g. temperature or AQI value.
  final num? value;
}

/// A schedule occurrence resolved onto a specific day.
@immutable
class AgendaEntry {
  const AgendaEntry({required this.item, required this.start, this.end});

  final ScheduleItem item;
  final DateTime start;
  final DateTime? end;

  String get title => item.title;
  ScheduleCategory get category => item.category;
}

/// The fully composed morning briefing.
///
/// This is the single source of truth rendered by the home card, spoken by the
/// TTS engine, pushed into notifications and mirrored into the home screen
/// widget.
@immutable
class Briefing {
  const Briefing({
    required this.date,
    required this.greeting,
    required this.weather,
    required this.agenda,
    required this.checklist,
    required this.advice,
    this.uncheckedIds = const <String>{},
  });

  final DateTime date;

  /// Greeting key: `morning`, `afternoon`, `evening`, `night`.
  final String greeting;

  final Weather? weather;
  final List<AgendaEntry> agenda;

  /// Checklist items that apply today, after condition filtering.
  final List<ChecklistItem> checklist;

  /// Ids of checklist items already ticked off today.
  final Set<String> uncheckedIds;

  final List<Advice> advice;

  bool get hasAgenda => agenda.isNotEmpty;

  /// Items not yet ticked off.
  List<ChecklistItem> get pendingChecklist => checklist
      .where((i) => uncheckedIds.contains(i.id))
      .toList(growable: false);

  Briefing copyWith({
    List<ChecklistItem>? checklist,
    Set<String>? uncheckedIds,
    Weather? weather,
  }) {
    return Briefing(
      date: date,
      greeting: greeting,
      weather: weather ?? this.weather,
      agenda: agenda,
      checklist: checklist ?? this.checklist,
      advice: advice,
      uncheckedIds: uncheckedIds ?? this.uncheckedIds,
    );
  }
}
