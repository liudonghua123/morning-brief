import 'package:flutter/foundation.dart';

/// Broad weather category derived from a WMO weather code.
///
/// The icon set and advice engine only care about these coarse buckets, which
/// keeps the WMO code table in one place.
enum WeatherKind {
  clear,
  partlyCloudy,
  overcast,
  fog,
  drizzle,
  rain,
  heavyRain,
  snow,
  heavySnow,
  thunderstorm,
  unknown,
}

/// A single hourly forecast point.
@immutable
class HourlyForecast {
  const HourlyForecast({
    required this.time,
    required this.temperature,
    required this.precipitationProbability,
    required this.kind,
    required this.weatherCode,
  });

  final DateTime time;
  final double temperature;
  final int precipitationProbability;
  final WeatherKind kind;
  final int weatherCode;

  factory HourlyForecast.fromJson(Map<String, dynamic> json) {
    return HourlyForecast(
      time: DateTime.parse(json['time'] as String),
      temperature: (json['temperature'] as num).toDouble(),
      precipitationProbability:
          (json['precipitationProbability'] as num?)?.round() ?? 0,
      weatherCode: (json['weatherCode'] as num).toInt(),
      kind: WeatherCodes.kindOf((json['weatherCode'] as num).toInt()),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'time': time.toIso8601String(),
    'temperature': temperature,
    'precipitationProbability': precipitationProbability,
    'weatherCode': weatherCode,
  };
}

/// A single daily forecast point.
@immutable
class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.kind,
    required this.tempMax,
    required this.tempMin,
    required this.precipitationProbabilityMax,
    required this.sunrise,
    required this.sunset,
    required this.uvIndexMax,
    required this.windSpeedMax,
  });

  final DateTime date;
  final int weatherCode;
  final WeatherKind kind;
  final double tempMax;
  final double tempMin;
  final int precipitationProbabilityMax;
  final DateTime? sunrise;
  final DateTime? sunset;
  final double uvIndexMax;
  final double windSpeedMax;

  factory DailyForecast.fromJson(Map<String, dynamic> json) {
    final code = (json['weatherCode'] as num).toInt();
    return DailyForecast(
      date: DateTime.parse(json['date'] as String),
      weatherCode: code,
      kind: WeatherCodes.kindOf(code),
      tempMax: (json['tempMax'] as num).toDouble(),
      tempMin: (json['tempMin'] as num).toDouble(),
      precipitationProbabilityMax:
          (json['precipitationProbabilityMax'] as num?)?.round() ?? 0,
      sunrise: json['sunrise'] == null
          ? null
          : DateTime.parse(json['sunrise'] as String),
      sunset: json['sunset'] == null
          ? null
          : DateTime.parse(json['sunset'] as String),
      uvIndexMax: (json['uvIndexMax'] as num?)?.toDouble() ?? 0,
      windSpeedMax: (json['windSpeedMax'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'date': date.toIso8601String(),
    'weatherCode': weatherCode,
    'tempMax': tempMax,
    'tempMin': tempMin,
    'precipitationProbabilityMax': precipitationProbabilityMax,
    'sunrise': sunrise?.toIso8601String(),
    'sunset': sunset?.toIso8601String(),
    'uvIndexMax': uvIndexMax,
    'windSpeedMax': windSpeedMax,
  };
}

/// Air quality snapshot.
@immutable
class AirQuality {
  const AirQuality({
    required this.usAqi,
    required this.pm25,
    required this.pm10,
  });

  final int usAqi;
  final double pm25;
  final double pm10;

  /// US AQI bucket index: 0 good, 1 moderate, 2 sensitive, 3 unhealthy,
  /// 4 very unhealthy, 5 hazardous.
  int get level {
    if (usAqi <= 50) return 0;
    if (usAqi <= 100) return 1;
    if (usAqi <= 150) return 2;
    if (usAqi <= 200) return 3;
    if (usAqi <= 300) return 4;
    return 5;
  }

  factory AirQuality.fromJson(Map<String, dynamic> json) {
    return AirQuality(
      usAqi: (json['usAqi'] as num?)?.round() ?? 0,
      pm25: (json['pm25'] as num?)?.toDouble() ?? 0,
      pm10: (json['pm10'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'usAqi': usAqi,
    'pm25': pm25,
    'pm10': pm10,
  };
}

/// A complete weather snapshot for one location.
@immutable
class Weather {
  const Weather({
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.fetchedAt,
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
    required this.weatherCode,
    required this.isDay,
    required this.hourly,
    required this.daily,
    this.airQuality,
  });

  final String locationName;
  final double latitude;
  final double longitude;
  final DateTime fetchedAt;

  final double temperature;
  final double apparentTemperature;
  final int humidity;
  final double windSpeed;
  final double precipitation;
  final int weatherCode;
  final bool isDay;

  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final AirQuality? airQuality;

  WeatherKind get kind => WeatherCodes.kindOf(weatherCode);

  DailyForecast? get today => daily.isEmpty ? null : daily.first;

  double get tempMax => today?.tempMax ?? temperature;
  double get tempMin => today?.tempMin ?? temperature;

  /// True when any of the next [hours] hours is likely to bring rain or snow.
  bool willPrecipitateWithin(int hours) {
    final limit = DateTime.now().add(Duration(hours: hours));
    return hourly.any(
      (h) =>
          h.time.isAfter(DateTime.now()) &&
          h.time.isBefore(limit) &&
          (h.precipitationProbability >= 50 ||
              h.kind == WeatherKind.rain ||
              h.kind == WeatherKind.heavyRain ||
              h.kind == WeatherKind.drizzle ||
              h.kind == WeatherKind.snow ||
              h.kind == WeatherKind.heavySnow ||
              h.kind == WeatherKind.thunderstorm),
    );
  }

  /// The hourly slice covering the next [hours] hours, for the UI strip.
  List<HourlyForecast> nextHours(int hours) {
    final now = DateTime.now();
    final limit = now.add(Duration(hours: hours));
    return hourly
        .where(
          (h) =>
              h.time.isAfter(now.subtract(const Duration(minutes: 30))) &&
              h.time.isBefore(limit),
        )
        .toList(growable: false);
  }

  /// True when the cached data is older than [maxAge].
  bool isStale({Duration maxAge = const Duration(hours: 2)}) {
    return DateTime.now().difference(fetchedAt) > maxAge;
  }

  Weather copyWith({String? locationName, AirQuality? airQuality}) {
    return Weather(
      locationName: locationName ?? this.locationName,
      latitude: latitude,
      longitude: longitude,
      fetchedAt: fetchedAt,
      temperature: temperature,
      apparentTemperature: apparentTemperature,
      humidity: humidity,
      windSpeed: windSpeed,
      precipitation: precipitation,
      weatherCode: weatherCode,
      isDay: isDay,
      hourly: hourly,
      daily: daily,
      airQuality: airQuality ?? this.airQuality,
    );
  }

  factory Weather.fromJson(Map<String, dynamic> json) {
    return Weather(
      locationName: json['locationName'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      fetchedAt: DateTime.parse(json['fetchedAt'] as String),
      temperature: (json['temperature'] as num).toDouble(),
      apparentTemperature: (json['apparentTemperature'] as num).toDouble(),
      humidity: (json['humidity'] as num).toInt(),
      windSpeed: (json['windSpeed'] as num).toDouble(),
      precipitation: (json['precipitation'] as num).toDouble(),
      weatherCode: (json['weatherCode'] as num).toInt(),
      isDay: json['isDay'] as bool? ?? true,
      hourly: (json['hourly'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (e) => HourlyForecast.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false),
      daily: (json['daily'] as List<dynamic>? ?? const <dynamic>[])
          .map(
            (e) => DailyForecast.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false),
      airQuality: json['airQuality'] == null
          ? null
          : AirQuality.fromJson(
              Map<String, dynamic>.from(json['airQuality'] as Map),
            ),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'locationName': locationName,
    'latitude': latitude,
    'longitude': longitude,
    'fetchedAt': fetchedAt.toIso8601String(),
    'temperature': temperature,
    'apparentTemperature': apparentTemperature,
    'humidity': humidity,
    'windSpeed': windSpeed,
    'precipitation': precipitation,
    'weatherCode': weatherCode,
    'isDay': isDay,
    'hourly': hourly.map((e) => e.toJson()).toList(growable: false),
    'daily': daily.map((e) => e.toJson()).toList(growable: false),
    'airQuality': airQuality?.toJson(),
  };
}

/// WMO weather interpretation codes (as used by Open-Meteo).
class WeatherCodes {
  WeatherCodes._();

  static WeatherKind kindOf(int code) {
    switch (code) {
      case 0:
        return WeatherKind.clear;
      case 1:
      case 2:
        return WeatherKind.partlyCloudy;
      case 3:
        return WeatherKind.overcast;
      case 45:
      case 48:
        return WeatherKind.fog;
      case 51:
      case 53:
      case 55:
      case 56:
      case 57:
        return WeatherKind.drizzle;
      case 61:
      case 63:
      case 66:
      case 80:
      case 81:
        return WeatherKind.rain;
      case 65:
      case 67:
      case 82:
        return WeatherKind.heavyRain;
      case 71:
      case 73:
      case 77:
      case 85:
        return WeatherKind.snow;
      case 75:
      case 86:
        return WeatherKind.heavySnow;
      case 95:
      case 96:
      case 99:
        return WeatherKind.thunderstorm;
      default:
        return WeatherKind.unknown;
    }
  }

  /// True when the code implies precipitation of any kind.
  static bool isWet(int code) {
    final kind = kindOf(code);
    return kind == WeatherKind.drizzle ||
        kind == WeatherKind.rain ||
        kind == WeatherKind.heavyRain ||
        kind == WeatherKind.snow ||
        kind == WeatherKind.heavySnow ||
        kind == WeatherKind.thunderstorm;
  }
}
