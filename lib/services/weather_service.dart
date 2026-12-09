import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_settings.dart';
import '../models/weather.dart';

/// Thrown when a network call fails in a way the UI should surface.
class WeatherException implements Exception {
  const WeatherException(this.message);
  final String message;

  @override
  String toString() => 'WeatherException: $message';
}

/// Client for the Open-Meteo APIs.
///
/// Open-Meteo requires no API key and no account, which keeps the app free of
/// credential management. Three endpoints are used: forecast, geocoding and
/// air quality.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  static const String _forecastHost = 'api.open-meteo.com';
  static const String _geocodeHost = 'geocoding-api.open-meteo.com';
  static const String _airHost = 'air-quality-api.open-meteo.com';

  final http.Client _client;

  /// Fetch a full forecast for a coordinate.
  ///
  /// [locationName] is only used for display; it is not sent to the API.
  Future<Weather> fetchForecast({
    required double latitude,
    required double longitude,
    required String locationName,
    bool includeAirQuality = true,
  }) async {
    final forecastUri = Uri.https(_forecastHost, '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': [
        'temperature_2m',
        'apparent_temperature',
        'relative_humidity_2m',
        'is_day',
        'precipitation',
        'weather_code',
        'wind_speed_10m',
      ].join(','),
      'hourly': [
        'temperature_2m',
        'precipitation_probability',
        'weather_code',
      ].join(','),
      'daily': [
        'weather_code',
        'temperature_2m_max',
        'temperature_2m_min',
        'precipitation_probability_max',
        'sunrise',
        'sunset',
        'uv_index_max',
        'wind_speed_10m_max',
      ].join(','),
      'timezone': 'auto',
      'forecast_days': '7',
    });

    final Map<String, dynamic> data = await _getJson(forecastUri);

    AirQuality? air;
    if (includeAirQuality) {
      // Air quality is a nice-to-have: never fail the whole forecast for it.
      try {
        air = await _fetchAirQuality(latitude, longitude);
      } catch (_) {
        air = null;
      }
    }

    return _parseForecast(data, latitude, longitude, locationName, air);
  }

  Future<AirQuality> _fetchAirQuality(double latitude, double longitude) async {
    final uri = Uri.https(_airHost, '/v1/air-quality', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': ['us_aqi', 'pm2_5', 'pm10'].join(','),
    });
    final data = await _getJson(uri);
    final current = Map<String, dynamic>.from(data['current'] as Map);
    return AirQuality.fromJson(<String, dynamic>{
      'usAqi': current['us_aqi'],
      'pm25': current['pm2_5'],
      'pm10': current['pm10'],
    });
  }

  /// Search cities by name. Returns an empty list when nothing matches.
  Future<List<CityResult>> searchCity(
    String query, {
    String language = 'zh',
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <CityResult>[];

    final uri = Uri.https(_geocodeHost, '/v1/search', {
      'name': trimmed,
      'count': '12',
      'language': language,
      'format': 'json',
    });

    final data = await _getJson(uri);
    final results = data['results'] as List<dynamic>?;
    if (results == null) return const <CityResult>[];

    return results
        .map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          return CityResult(
            name: m['name'] as String? ?? '',
            latitude: (m['latitude'] as num).toDouble(),
            longitude: (m['longitude'] as num).toDouble(),
            admin1: m['admin1'] as String? ?? '',
            country: m['country'] as String? ?? '',
            countryCode: m['country_code'] as String? ?? '',
          );
        })
        .where((c) => c.name.isNotEmpty)
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 20));
    } catch (e) {
      throw WeatherException('network: $e');
    }
    if (response.statusCode != 200) {
      throw WeatherException('http ${response.statusCode}');
    }
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw WeatherException('decode: $e');
    }
  }

  Weather _parseForecast(
    Map<String, dynamic> data,
    double latitude,
    double longitude,
    String locationName,
    AirQuality? air,
  ) {
    final current = Map<String, dynamic>.from(data['current'] as Map);

    final hourlyRaw = data['hourly'] as Map<String, dynamic>?;
    final hourly = <HourlyForecast>[];
    if (hourlyRaw != null) {
      final times = (hourlyRaw['time'] as List<dynamic>?) ?? const <dynamic>[];
      final temps =
          (hourlyRaw['temperature_2m'] as List<dynamic>?) ?? const <dynamic>[];
      final probs =
          (hourlyRaw['precipitation_probability'] as List<dynamic>?) ??
          const <dynamic>[];
      final codes =
          (hourlyRaw['weather_code'] as List<dynamic>?) ?? const <dynamic>[];

      for (var i = 0; i < times.length; i++) {
        if (i >= temps.length || i >= codes.length) break;
        hourly.add(
          HourlyForecast(
            time: DateTime.parse(times[i] as String),
            temperature: (temps[i] as num).toDouble(),
            precipitationProbability: i < probs.length && probs[i] != null
                ? (probs[i] as num).round()
                : 0,
            weatherCode: (codes[i] as num).toInt(),
            kind: WeatherCodes.kindOf((codes[i] as num).toInt()),
          ),
        );
      }
    }

    final dailyRaw = data['daily'] as Map<String, dynamic>?;
    final daily = <DailyForecast>[];
    if (dailyRaw != null) {
      final dates = (dailyRaw['time'] as List<dynamic>?) ?? const <dynamic>[];
      final codes =
          (dailyRaw['weather_code'] as List<dynamic>?) ?? const <dynamic>[];
      final maxes =
          (dailyRaw['temperature_2m_max'] as List<dynamic>?) ??
          const <dynamic>[];
      final mins =
          (dailyRaw['temperature_2m_min'] as List<dynamic>?) ??
          const <dynamic>[];
      final probs =
          (dailyRaw['precipitation_probability_max'] as List<dynamic>?) ??
          const <dynamic>[];
      final sunrises =
          (dailyRaw['sunrise'] as List<dynamic>?) ?? const <dynamic>[];
      final sunsets =
          (dailyRaw['sunset'] as List<dynamic>?) ?? const <dynamic>[];
      final uvs =
          (dailyRaw['uv_index_max'] as List<dynamic>?) ?? const <dynamic>[];
      final winds =
          (dailyRaw['wind_speed_10m_max'] as List<dynamic>?) ??
          const <dynamic>[];

      for (var i = 0; i < dates.length; i++) {
        if (i >= codes.length || i >= maxes.length || i >= mins.length) break;
        daily.add(
          DailyForecast(
            date: DateTime.parse(dates[i] as String),
            weatherCode: (codes[i] as num).toInt(),
            kind: WeatherCodes.kindOf((codes[i] as num).toInt()),
            tempMax: (maxes[i] as num).toDouble(),
            tempMin: (mins[i] as num).toDouble(),
            precipitationProbabilityMax: i < probs.length && probs[i] != null
                ? (probs[i] as num).round()
                : 0,
            sunrise: i < sunrises.length && sunrises[i] != null
                ? DateTime.parse(sunrises[i] as String)
                : null,
            sunset: i < sunsets.length && sunsets[i] != null
                ? DateTime.parse(sunsets[i] as String)
                : null,
            uvIndexMax: i < uvs.length && uvs[i] != null
                ? (uvs[i] as num).toDouble()
                : 0,
            windSpeedMax: i < winds.length && winds[i] != null
                ? (winds[i] as num).toDouble()
                : 0,
          ),
        );
      }
    }

    return Weather(
      locationName: locationName,
      latitude: latitude,
      longitude: longitude,
      fetchedAt: DateTime.now(),
      temperature: (current['temperature_2m'] as num).toDouble(),
      apparentTemperature: (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num?)?.round() ?? 0,
      windSpeed: (current['wind_speed_10m'] as num?)?.toDouble() ?? 0,
      precipitation: (current['precipitation'] as num?)?.toDouble() ?? 0,
      weatherCode: (current['weather_code'] as num).toInt(),
      isDay: ((current['is_day'] as num?)?.toInt() ?? 1) == 1,
      hourly: hourly,
      daily: daily,
      airQuality: air,
    );
  }

  void dispose() => _client.close();
}
