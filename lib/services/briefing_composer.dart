import '../models/briefing.dart';
import '../models/checklist_item.dart';
import '../models/schedule_item.dart';
import '../models/weather.dart';
import 'advice_engine.dart';

/// Composes the daily briefing from weather, agenda and checklist state.
class BriefingComposer {
  const BriefingComposer({this.engine = const AdviceEngine()});

  final AdviceEngine engine;

  /// Resolve the agenda for [date], sorted by start time.
  List<AgendaEntry> agendaFor(List<ScheduleItem> items, DateTime date) {
    final entries = <AgendaEntry>[];
    for (final item in items) {
      final start = item.occurrenceOn(date);
      if (start == null) continue;
      final end = item.end == null
          ? null
          : start.add(Duration(minutes: item.durationMinutes ?? 0));
      entries.add(AgendaEntry(item: item, start: start, end: end));
    }
    entries.sort((a, b) => a.start.compareTo(b.start));
    return entries;
  }

  /// Build the briefing for [date].
  Briefing compose({
    required DateTime date,
    required Weather? weather,
    required List<ScheduleItem> schedules,
    required List<ChecklistItem> checklist,
    required Set<String> doneIds,
  }) {
    final agenda = agendaFor(schedules, date);
    final active = engine.activeChecklist(
      checklist,
      weather,
      agenda.length,
      now: date,
    );

    // Only surface the not-yet-done items in the briefing.
    final pending = active
        .where((i) => !doneIds.contains(i.id))
        .toList(growable: false);

    return Briefing(
      date: date,
      greeting: greetingFor(date),
      weather: weather,
      agenda: agenda,
      checklist: active,
      advice: engine.build(weather, now: date),
      uncheckedIds: pending.map((e) => e.id).toSet(),
    );
  }

  /// Greeting key based on the hour of day.
  static String greetingFor(DateTime date) {
    final h = date.hour;
    if (h >= 5 && h < 12) return 'morning';
    if (h >= 12 && h < 18) return 'afternoon';
    if (h >= 18 && h < 23) return 'evening';
    return 'night';
  }
}
