import 'package:flutter_test/flutter_test.dart';
import 'package:morning_brief/models/schedule_item.dart';

void main() {
  group('ScheduleItem.occursOn', () {
    final monday = DateTime(2026, 12, 7); // a Monday
    final saturday = DateTime(2026, 12, 12);

    test('once only matches its own day', () {
      final item = ScheduleItem(
        id: 'a',
        title: 'Dentist',
        start: DateTime(2026, 12, 7, 10, 0),
      );
      expect(item.occursOn(monday), isTrue);
      expect(item.occursOn(monday.add(const Duration(days: 1))), isFalse);
    });

    test('daily matches any later day but not earlier ones', () {
      final item = ScheduleItem(
        id: 'b',
        title: 'Stretch',
        start: DateTime(2026, 12, 7, 7, 0),
        repeat: RepeatRule.daily,
      );
      expect(item.occursOn(monday), isTrue);
      expect(item.occursOn(monday.add(const Duration(days: 30))), isTrue);
      expect(item.occursOn(monday.subtract(const Duration(days: 1))), isFalse);
    });

    test('weekdays excludes the weekend', () {
      final item = ScheduleItem(
        id: 'c',
        title: 'Standup',
        start: DateTime(2026, 12, 7, 9, 30),
        repeat: RepeatRule.weekdays,
      );
      expect(item.occursOn(monday), isTrue);
      expect(item.occursOn(saturday), isFalse);
    });

    test('weekends only matches Saturday and Sunday', () {
      final item = ScheduleItem(
        id: 'd',
        title: 'Market',
        start: DateTime(2026, 12, 12, 9, 0),
        repeat: RepeatRule.weekends,
      );
      expect(item.occursOn(saturday), isTrue);
      expect(item.occursOn(monday), isFalse);
    });

    test('custom weekdays honour the selection', () {
      final item = ScheduleItem(
        id: 'e',
        title: 'Gym',
        start: DateTime(2026, 12, 7, 18, 0),
        repeat: RepeatRule.custom,
        weekdays: const <int>[DateTime.monday, DateTime.wednesday],
      );
      expect(item.occursOn(monday), isTrue);
      expect(item.occursOn(monday.add(const Duration(days: 1))), isFalse);
      expect(item.occursOn(monday.add(const Duration(days: 2))), isTrue);
    });

    test('disabled schedules never occur', () {
      final item = ScheduleItem(
        id: 'f',
        title: 'Paused',
        start: DateTime(2026, 12, 7, 9, 0),
        repeat: RepeatRule.daily,
        enabled: false,
      );
      expect(item.occursOn(monday), isFalse);
    });
  });

  group('ScheduleItem.nextOccurrence', () {
    test('returns the next future occurrence', () {
      final item = ScheduleItem(
        id: 'g',
        title: 'Standup',
        start: DateTime(2026, 12, 7, 9, 30),
        repeat: RepeatRule.daily,
      );
      final next = item.nextOccurrence(DateTime(2026, 12, 8, 12, 0));
      expect(next, DateTime(2026, 12, 9, 9, 30));
    });

    test('skips to the right weekday', () {
      final item = ScheduleItem(
        id: 'h',
        title: 'Weekly review',
        start: DateTime(2026, 12, 7, 16, 0),
        repeat: RepeatRule.custom,
        weekdays: const <int>[DateTime.friday],
      );
      // 2026-12-07 is a Monday, so the next Friday is the 11th.
      final next = item.nextOccurrence(DateTime(2026, 12, 7, 17, 0));
      expect(next, DateTime(2026, 12, 11, 16, 0));
    });

    test('returns null for a past one-off', () {
      final item = ScheduleItem(
        id: 'i',
        title: 'Past event',
        start: DateTime(2020, 1, 1, 10, 0),
      );
      expect(item.nextOccurrence(DateTime(2026, 12, 8)), isNull);
    });
  });

  test('round-trips through JSON', () {
    final item = ScheduleItem(
      id: 'j',
      title: 'Flight',
      start: DateTime(2026, 12, 20, 8, 15),
      end: DateTime(2026, 12, 20, 10, 45),
      note: 'Gate B12',
      location: 'Airport',
      category: ScheduleCategory.travel,
      repeat: RepeatRule.custom,
      weekdays: const <int>[DateTime.sunday],
      remindMinutesBefore: 60,
    );
    final restored = ScheduleItem.fromJson(item.toJson());
    expect(restored.id, item.id);
    expect(restored.title, item.title);
    expect(restored.start, item.start);
    expect(restored.end, item.end);
    expect(restored.category, ScheduleCategory.travel);
    expect(restored.repeat, RepeatRule.custom);
    expect(restored.weekdays, const <int>[DateTime.sunday]);
    expect(restored.remindMinutesBefore, 60);
    expect(restored.durationMinutes, 150);
  });
}
