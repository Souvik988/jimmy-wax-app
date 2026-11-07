import 'dart:async';

import 'package:geolocator/geolocator.dart';

enum LocationFailureKind {
  /// The device location switch is off.
  serviceDisabled,

  /// The customer declined (can be asked again).
  denied,

  /// Declined with "don't ask again"; only system settings can change it.
  deniedForever,

  /// No fix within the time limit.
  timeout,

  unknown,
}

class LocationFailure implements Exception {
  const LocationFailure(this.kind);
  final LocationFailureKind kind;

  @override
  String toString() => 'LocationFailure($kind)';
}

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

/// Device location, behind an interface so the UI can be tested without the
/// platform plugin.
abstract interface class LocationProvider {
  /// Asks for permission when needed and returns one position fix. Throws
  /// [LocationFailure].
  Future<GeoPoint> currentPosition();

  Future<void> openAppSettings();
  Future<void> openLocationSettings();
}

class GeolocatorLocationProvider implements LocationProvider {
  const GeolocatorLocationProvider();

  @override
  Future<GeoPoint> currentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationFailure(LocationFailureKind.serviceDisabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const LocationFailure(LocationFailureKind.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationFailure(LocationFailureKind.deniedForever);
      }
      // City/PIN level is enough, so a coarse, fast fix is requested.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return GeoPoint(position.latitude, position.longitude);
    } on LocationFailure {
      rethrow;
    } on TimeoutException {
      throw const LocationFailure(LocationFailureKind.timeout);
    } catch (_) {
      throw const LocationFailure(LocationFailureKind.unknown);
    }
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}
