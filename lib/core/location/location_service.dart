import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// How a request for the phone's position ended.
enum LocationOutcome {
  /// A position was found.
  found,

  /// The user refused the permission (it can be asked again).
  denied,

  /// The permission is refused for good: only the phone's settings can change it.
  deniedForever,

  /// The phone's location service is switched off.
  serviceOff,

  /// Permission and service are fine but no position came (timeout, no signal).
  failed,
}

class LocationResult {
  const LocationResult.found(this.latitude, this.longitude)
    : outcome = LocationOutcome.found;

  const LocationResult.failure(this.outcome)
    : latitude = null,
      longitude = null;

  final LocationOutcome outcome;
  final double? latitude;
  final double? longitude;

  bool get isFound => outcome == LocationOutcome.found;
}

/// The phone's own position, for «موقعي» on the map (M08). The position stays on the phone: it is shown on the map and
/// never sent, stored or logged.
abstract interface class LocationService {
  /// Asks for the permission when it is not decided yet, then reads the position once.
  Future<LocationResult> current();

  /// Opens the app's page in the phone's settings (to grant a refused permission).
  Future<void> openAppSettings();

  /// Opens the phone's location settings (to switch the service on).
  Future<void> openLocationSettings();
}

/// [LocationService] over the `geolocator` package.
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService({this.timeout = const Duration(seconds: 15)});

  final Duration timeout;

  @override
  Future<LocationResult> current() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failure(LocationOutcome.deniedForever);
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        return const LocationResult.failure(LocationOutcome.denied);
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failure(LocationOutcome.serviceOff);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
      return LocationResult.found(position.latitude, position.longitude);
    } on LocationServiceDisabledException {
      return const LocationResult.failure(LocationOutcome.serviceOff);
    } on PermissionDeniedException {
      return const LocationResult.failure(LocationOutcome.denied);
    } on TimeoutException {
      return const LocationResult.failure(LocationOutcome.failed);
    } on Object {
      return const LocationResult.failure(LocationOutcome.failed);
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
