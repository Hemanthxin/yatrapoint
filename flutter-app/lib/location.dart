import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

/// Asks for location permission when needed and returns the phone's position,
/// or throws a readable message.
Future<Position> currentPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw 'Turn on location in your phone settings to use this.';
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw 'Location permission was not given.';
  }
  if (permission == LocationPermission.deniedForever) {
    throw 'Location is blocked for Saafera. Allow it in Settings › Apps › Saafera › Permissions.';
  }
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)),
  );
}

/// Straight-line distance in km.
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return 2 * r * math.asin(math.sqrt(a));
}
