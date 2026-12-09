import 'package:flutter_test/flutter_test.dart';
import 'package:morning_brief/services/notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
  });

  group('NotificationService.locationFromOffset', () {
    test('maps positive offsets to inverted Etc zones', () {
      // Etc/GMT-8 is UTC+8.
      final loc = NotificationService.locationFromOffset(
        const Duration(hours: 8),
      );
      expect(loc.name, 'Etc/GMT-8');

      // 07:30 in UTC+8 is 23:30 UTC the previous day.
      final instant = tz.TZDateTime(loc, 2026, 12, 9, 7, 30);
      expect(instant.toUtc(), DateTime.utc(2026, 12, 8, 23, 30));
    });

    test('maps negative offsets correctly', () {
      final loc = NotificationService.locationFromOffset(
        const Duration(hours: -5),
      );
      expect(loc.name, 'Etc/GMT+5');

      // 07:30 in UTC-5 is 12:30 UTC.
      final instant = tz.TZDateTime(loc, 2026, 12, 9, 7, 30);
      expect(instant.toUtc(), DateTime.utc(2026, 12, 9, 12, 30));
    });

    test('maps zero offset to UTC', () {
      final loc = NotificationService.locationFromOffset(Duration.zero);
      expect(loc.name, 'Etc/UTC');
    });

    test('rounds sub-hour offsets to the nearest whole hour', () {
      // Nepal is +5:45; the Etc fallback only has whole hours, so the
      // rounding keeps the briefing within half an hour of the truth.
      final loc = NotificationService.locationFromOffset(
        const Duration(hours: 5, minutes: 45),
      );
      expect(loc.name, 'Etc/GMT-6');
    });
  });
}
