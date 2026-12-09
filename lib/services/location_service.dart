import 'package:geolocator/geolocator.dart';

/// Result of a location request.
class LocationResult {
  const LocationResult({required this.latitude, required this.longitude});
  final double latitude;
  final double longitude;
}

/// Why a location request failed.
enum LocationFailure {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

/// Thrown when the device location cannot be obtained.
class LocationException implements Exception {
  const LocationException(this.reason, [this.detail = '']);
  final LocationFailure reason;
  final String detail;

  @override
  String toString() => 'LocationException($reason, $detail)';
}

/// Wrapper around `geolocator` that normalizes errors.
class LocationService {
  /// Ask for location permission without reading a position.
  ///
  /// Android requires this permission to expose the current Wi-Fi SSID.
  Future<bool> requestPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  /// Request the current position, prompting for permission when needed.
  Future<LocationResult> current() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const LocationException(LocationFailure.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationFailure.permissionDenied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationFailure.permissionDeniedForever);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      throw LocationException(LocationFailure.unavailable, '$e');
    }
  }
}
