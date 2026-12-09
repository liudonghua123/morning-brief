import '../models/briefing.dart';
import '../models/checklist_item.dart';
import '../models/weather.dart';

/// Derives actionable advice and filters the leaving-home checklist.
///
/// This is pure logic with no I/O, which keeps it trivially unit-testable and
/// guarantees that the notification, the speech and the on-screen card all
/// agree with each other.
class AdviceEngine {
  const AdviceEngine();

  /// Build the advice list for today's weather.
  List<Advice> build(Weather? weather, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final advice = <Advice>[];
    if (weather == null) return advice;

    // Precipitation.
    if (weather.willPrecipitateWithin(12)) {
      final snowy =
          weather.kind == WeatherKind.snow ||
          weather.kind == WeatherKind.heavySnow ||
          weather.hourly.any(
            (h) =>
                h.kind == WeatherKind.snow || h.kind == WeatherKind.heavySnow,
          );
      advice.add(
        Advice(
          id: snowy ? 'adviceSnow' : 'adviceRain',
          level: AdviceLevel.caution,
        ),
      );
    }

    // Temperature extremes, based on apparent temperature.
    final feels = weather.apparentTemperature;
    if (feels <= -10) {
      advice.add(
        Advice(id: 'adviceFreezing', level: AdviceLevel.warning, value: feels),
      );
    } else if (feels <= 5) {
      advice.add(
        Advice(id: 'adviceCold', level: AdviceLevel.caution, value: feels),
      );
    } else if (feels >= 35) {
      advice.add(
        Advice(id: 'adviceHot', level: AdviceLevel.warning, value: feels),
      );
    } else if (feels >= 30) {
      advice.add(
        Advice(id: 'adviceWarm', level: AdviceLevel.caution, value: feels),
      );
    }

    // Large diurnal swing: easy to get caught out in the evening.
    final swing = weather.tempMax - weather.tempMin;
    if (swing >= 10) {
      advice.add(
        Advice(id: 'adviceSwing', level: AdviceLevel.info, value: swing),
      );
    }

    // Wind.
    final wind = weather.today?.windSpeedMax ?? weather.windSpeed;
    if (wind >= 38) {
      advice.add(
        Advice(id: 'adviceGale', level: AdviceLevel.warning, value: wind),
      );
    } else if (wind >= 25) {
      advice.add(
        Advice(id: 'adviceWindy', level: AdviceLevel.caution, value: wind),
      );
    }

    // Air quality.
    final air = weather.airQuality;
    if (air != null) {
      if (air.usAqi > 200) {
        advice.add(
          Advice(
            id: 'adviceAirBad',
            level: AdviceLevel.warning,
            value: air.usAqi,
          ),
        );
      } else if (air.usAqi > 150) {
        advice.add(
          Advice(
            id: 'adviceAirPoor',
            level: AdviceLevel.caution,
            value: air.usAqi,
          ),
        );
      } else if (air.usAqi > 100) {
        advice.add(
          Advice(
            id: 'adviceAirModerate',
            level: AdviceLevel.info,
            value: air.usAqi,
          ),
        );
      }
    }

    // UV.
    final uv = weather.today?.uvIndexMax ?? 0;
    if (uv >= 8) {
      advice.add(
        Advice(id: 'adviceUvHigh', level: AdviceLevel.warning, value: uv),
      );
    } else if (uv >= 6) {
      advice.add(Advice(id: 'adviceUv', level: AdviceLevel.caution, value: uv));
    }

    // Fog reduces visibility on the commute.
    if (weather.kind == WeatherKind.fog) {
      advice.add(const Advice(id: 'adviceFog', level: AdviceLevel.caution));
    }

    // Thunderstorm.
    if (weather.kind == WeatherKind.thunderstorm) {
      advice.add(const Advice(id: 'adviceThunder', level: AdviceLevel.warning));
    }

    // Weekend hint, only when there is nothing else to say.
    if (advice.isEmpty) {
      final isWeekend =
          today.weekday == DateTime.saturday ||
          today.weekday == DateTime.sunday;
      advice.add(
        Advice(
          id: isWeekend ? 'adviceWeekend' : 'adviceGoodDay',
          level: AdviceLevel.info,
        ),
      );
    }

    return advice;
  }

  /// Decide whether a checklist condition holds for today.
  bool conditionMatches(
    ChecklistCondition condition,
    Weather? weather,
    int scheduleCount, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    switch (condition) {
      case ChecklistCondition.always:
        return true;
      case ChecklistCondition.precipitation:
        return weather?.willPrecipitateWithin(12) ?? false;
      case ChecklistCondition.cold:
        return (weather?.apparentTemperature ?? 20) <= 5;
      case ChecklistCondition.hot:
        return (weather?.apparentTemperature ?? 20) >= 30;
      case ChecklistCondition.windy:
        final wind = weather?.today?.windSpeedMax ?? weather?.windSpeed ?? 0;
        return wind >= 25;
      case ChecklistCondition.poorAir:
        return (weather?.airQuality?.usAqi ?? 0) > 150;
      case ChecklistCondition.highUv:
        return (weather?.today?.uvIndexMax ?? 0) >= 6;
      case ChecklistCondition.hasSchedule:
        return scheduleCount > 0;
      case ChecklistCondition.weekend:
        return today.weekday == DateTime.saturday ||
            today.weekday == DateTime.sunday;
    }
  }

  /// Filter the checklist down to the items that matter today.
  List<ChecklistItem> activeChecklist(
    List<ChecklistItem> all,
    Weather? weather,
    int scheduleCount, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final result = all
        .where((item) => item.enabled)
        .where(
          (item) => conditionMatches(
            item.condition,
            weather,
            scheduleCount,
            now: today,
          ),
        )
        .toList();
    result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return result;
  }
}
