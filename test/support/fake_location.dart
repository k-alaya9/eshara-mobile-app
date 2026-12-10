import 'dart:async';

import 'package:fleet_platform_mobile/core/location/location_service.dart';

/// A [LocationService] with a scripted answer. No permission dialog, no GPS, nothing leaves the process.
class FakeLocationService implements LocationService {
  /// What [current] answers; the default is a position in Damascus.
  LocationResult result = const LocationResult.found(33.5138, 36.2765);

  /// When set, [current] waits for it (to look at the «locating» state).
  Completer<LocationResult>? hold;

  int requests = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<LocationResult> current() async {
    requests++;
    return hold?.future ?? result;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened++;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened++;
}
