import 'package:flutter_test/flutter_test.dart';
import 'package:morning_brief/models/briefing.dart';
import 'package:morning_brief/models/checklist_item.dart';
import 'package:morning_brief/models/schedule_item.dart';
import 'package:morning_brief/models/weather.dart';
import 'package:morning_brief/services/advice_engine.dart';
import 'package:morning_brief/services/briefing_composer.dart';

Weather buildWeather({
  double temperature = 18,
  double apparent = 18,
  int weatherCode = 0,
  double windSpeed = 8,
  int usAqi = 40,
  double uv = 3,
  double tempMax = 21,
  double tempMin = 14,
  List<HourlyForecast> hourly = const <HourlyForecast>[],
}) {
  final now = DateTime.now();
  return Weather(
    locationName: 'Test City',
    latitude: 0,
    longitude: 0,
    fetchedAt: now,
    temperature: temperature,
    apparentTemperature: apparent,
    humidity: 55,
    windSpeed: windSpeed,
    precipitation: 0,
    weatherCode: weatherCode,
    isDay: true,
    hourly: hourly,
    daily: <DailyForecast>[
      DailyForecast(
        date: DateTime(now.year, now.month, now.day),
        weatherCode: weatherCode,
        kind: WeatherCodes.kindOf(weatherCode),
        tempMax: tempMax,
        tempMin: tempMin,
        precipitationProbabilityMax: 10,
        sunrise: DateTime(now.year, now.month, now.day, 7),
        sunset: DateTime(now.year, now.month, now.day, 17),
        uvIndexMax: uv,
        windSpeedMax: windSpeed,
      ),
    ],
    airQuality: AirQuality(usAqi: usAqi, pm25: 10, pm10: 20),
  );
}

void main() {
  const engine = AdviceEngine();

  group('AdviceEngine.build', () {
    test('falls back to a positive line when nothing is wrong', () {
      final advice = engine.build(buildWeather());
      expect(advice, hasLength(1));
      expect(advice.first.id, 'adviceGoodDay');
    });

    test('flags rain when the next hours are wet', () {
      final now = DateTime.now();
      final weather = buildWeather(
        weatherCode: 61,
        hourly: <HourlyForecast>[
          HourlyForecast(
            time: now.add(const Duration(hours: 2)),
            temperature: 15,
            precipitationProbability: 80,
            weatherCode: 61,
            kind: WeatherKind.rain,
          ),
        ],
      );
      final ids = engine.build(weather).map((e) => e.id).toSet();
      expect(ids, contains('adviceRain'));
    });

    test('flags snow separately from rain', () {
      final now = DateTime.now();
      final weather = buildWeather(
        weatherCode: 71,
        hourly: <HourlyForecast>[
          HourlyForecast(
            time: now.add(const Duration(hours: 1)),
            temperature: -2,
            precipitationProbability: 90,
            weatherCode: 71,
            kind: WeatherKind.snow,
          ),
        ],
      );
      final ids = engine.build(weather).map((e) => e.id).toSet();
      expect(ids, contains('adviceSnow'));
    });

    test('cold and hot thresholds', () {
      expect(
        engine.build(buildWeather(apparent: 2)).map((e) => e.id),
        contains('adviceCold'),
      );
      expect(
        engine.build(buildWeather(apparent: -15)).map((e) => e.id),
        contains('adviceFreezing'),
      );
      expect(
        engine.build(buildWeather(apparent: 33)).map((e) => e.id),
        contains('adviceWarm'),
      );
      expect(
        engine.build(buildWeather(apparent: 38)).map((e) => e.id),
        contains('adviceHot'),
      );
    });

    test('large temperature swing is reported', () {
      final advice = engine.build(buildWeather(tempMax: 26, tempMin: 10));
      expect(advice.map((e) => e.id), contains('adviceSwing'));
    });

    test('air quality escalates with the AQI', () {
      expect(
        engine.build(buildWeather(usAqi: 120)).map((e) => e.id),
        contains('adviceAirModerate'),
      );
      expect(
        engine.build(buildWeather(usAqi: 170)).map((e) => e.id),
        contains('adviceAirPoor'),
      );
      expect(
        engine.build(buildWeather(usAqi: 260)).map((e) => e.id),
        contains('adviceAirBad'),
      );
    });

    test('wind and UV thresholds', () {
      expect(
        engine.build(buildWeather(windSpeed: 30)).map((e) => e.id),
        contains('adviceWindy'),
      );
      expect(
        engine.build(buildWeather(windSpeed: 45)).map((e) => e.id),
        contains('adviceGale'),
      );
      expect(
        engine.build(buildWeather(uv: 7)).map((e) => e.id),
        contains('adviceUv'),
      );
      expect(
        engine.build(buildWeather(uv: 9)).map((e) => e.id),
        contains('adviceUvHigh'),
      );
    });

    test('fog and thunderstorm are surfaced', () {
      expect(
        engine.build(buildWeather(weatherCode: 45)).map((e) => e.id),
        contains('adviceFog'),
      );
      expect(
        engine.build(buildWeather(weatherCode: 95)).map((e) => e.id),
        contains('adviceThunder'),
      );
    });

    test('returns nothing without weather', () {
      expect(engine.build(null), isEmpty);
    });
  });

  group('AdviceEngine.conditionMatches', () {
    test('precipitation condition', () {
      final now = DateTime.now();
      final wet = buildWeather(
        weatherCode: 61,
        hourly: <HourlyForecast>[
          HourlyForecast(
            time: now.add(const Duration(hours: 1)),
            temperature: 15,
            precipitationProbability: 70,
            weatherCode: 61,
            kind: WeatherKind.rain,
          ),
        ],
      );
      expect(
        engine.conditionMatches(ChecklistCondition.precipitation, wet, 0),
        isTrue,
      );
      expect(
        engine.conditionMatches(
          ChecklistCondition.precipitation,
          buildWeather(),
          0,
        ),
        isFalse,
      );
    });

    test('always matches even without weather', () {
      expect(
        engine.conditionMatches(ChecklistCondition.always, null, 0),
        isTrue,
      );
    });

    test('hasSchedule depends on the agenda', () {
      expect(
        engine.conditionMatches(ChecklistCondition.hasSchedule, null, 2),
        isTrue,
      );
      expect(
        engine.conditionMatches(ChecklistCondition.hasSchedule, null, 0),
        isFalse,
      );
    });

    test('weekend condition', () {
      expect(
        engine.conditionMatches(
          ChecklistCondition.weekend,
          null,
          0,
          now: DateTime(2026, 12, 12), // Saturday
        ),
        isTrue,
      );
      expect(
        engine.conditionMatches(
          ChecklistCondition.weekend,
          null,
          0,
          now: DateTime(2026, 12, 7), // Monday
        ),
        isFalse,
      );
    });
  });

  group('BriefingComposer', () {
    const composer = BriefingComposer();

    test('sorts the agenda by start time', () {
      final items = <ScheduleItem>[
        ScheduleItem(
          id: 'c',
          title: 'Afternoon',
          start: DateTime(2026, 12, 7, 15, 0),
        ),
        ScheduleItem(
          id: 'a',
          title: 'Morning',
          start: DateTime(2026, 12, 7, 9, 0),
        ),
        ScheduleItem(
          id: 'b',
          title: 'Noon',
          start: DateTime(2026, 12, 7, 12, 30),
        ),
      ];
      final agenda = composer.agendaFor(items, DateTime(2026, 12, 7));
      expect(agenda.map((e) => e.title), <String>[
        'Morning',
        'Noon',
        'Afternoon',
      ]);
    });

    test('checklist only contains active and pending items', () {
      final checklist = <ChecklistItem>[
        const ChecklistItem(id: 'a', title: 'Keys'),
        const ChecklistItem(
          id: 'b',
          title: 'Umbrella',
          condition: ChecklistCondition.precipitation,
        ),
        const ChecklistItem(id: 'c', title: 'Disabled', enabled: false),
      ];

      final briefing = composer.compose(
        date: DateTime(2026, 12, 7, 7, 30),
        weather: buildWeather(),
        schedules: const <ScheduleItem>[],
        checklist: checklist,
        doneIds: const <String>{'a'},
      );

      expect(briefing.checklist.map((e) => e.id), <String>['a']);
      expect(briefing.pendingChecklist, isEmpty);
    });

    test('greeting follows the hour', () {
      expect(BriefingComposer.greetingFor(DateTime(2026, 1, 1, 8)), 'morning');
      expect(
        BriefingComposer.greetingFor(DateTime(2026, 1, 1, 14)),
        'afternoon',
      );
      expect(BriefingComposer.greetingFor(DateTime(2026, 1, 1, 20)), 'evening');
      expect(BriefingComposer.greetingFor(DateTime(2026, 1, 1, 2)), 'night');
    });
  });

  group('WeatherCodes', () {
    test('maps WMO codes to kinds', () {
      expect(WeatherCodes.kindOf(0), WeatherKind.clear);
      expect(WeatherCodes.kindOf(2), WeatherKind.partlyCloudy);
      expect(WeatherCodes.kindOf(3), WeatherKind.overcast);
      expect(WeatherCodes.kindOf(45), WeatherKind.fog);
      expect(WeatherCodes.kindOf(53), WeatherKind.drizzle);
      expect(WeatherCodes.kindOf(63), WeatherKind.rain);
      expect(WeatherCodes.kindOf(65), WeatherKind.heavyRain);
      expect(WeatherCodes.kindOf(73), WeatherKind.snow);
      expect(WeatherCodes.kindOf(75), WeatherKind.heavySnow);
      expect(WeatherCodes.kindOf(95), WeatherKind.thunderstorm);
      expect(WeatherCodes.kindOf(999), WeatherKind.unknown);
    });

    test('isWet recognises every precipitation code', () {
      for (final code in <int>[51, 61, 65, 71, 75, 95]) {
        expect(WeatherCodes.isWet(code), isTrue, reason: 'code $code');
      }
      for (final code in <int>[0, 2, 3, 45]) {
        expect(WeatherCodes.isWet(code), isFalse, reason: 'code $code');
      }
    });
  });

  group('Weather serialization', () {
    test('round-trips through JSON', () {
      final weather = buildWeather();
      final restored = Weather.fromJson(weather.toJson());
      expect(restored.locationName, weather.locationName);
      expect(restored.temperature, weather.temperature);
      expect(restored.weatherCode, weather.weatherCode);
      expect(restored.airQuality?.usAqi, weather.airQuality?.usAqi);
      expect(restored.daily, hasLength(1));
    });

    test('stale detection', () {
      final fresh = buildWeather();
      expect(fresh.isStale(), isFalse);

      final old = Weather(
        locationName: 'Old',
        latitude: 0,
        longitude: 0,
        fetchedAt: DateTime.now().subtract(const Duration(hours: 5)),
        temperature: 10,
        apparentTemperature: 10,
        humidity: 50,
        windSpeed: 5,
        precipitation: 0,
        weatherCode: 0,
        isDay: true,
        hourly: const <HourlyForecast>[],
        daily: const <DailyForecast>[],
      );
      expect(old.isStale(), isTrue);
    });
  });

  group('Advice serialization', () {
    test('carries the numeric payload', () {
      const advice = Advice(
        id: 'adviceCold',
        level: AdviceLevel.caution,
        value: 3,
      );
      expect(advice.value, 3);
      expect(advice.level, AdviceLevel.caution);
    });
  });
}
