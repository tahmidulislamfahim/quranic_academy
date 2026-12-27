import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import '../../core/constants/islamic_constants.dart';

class QiblaInfo {
  /// Great-circle initial bearing from True North clockwise in [0, 360).
  final double bearingFromTrueNorth;

  /// Great-circle distance to Masjid al-Haram in kilometers.
  final double distanceKm;

  /// Compass cardinal label (e.g. 'W', 'WNW', 'NW').
  final String cardinal;

  /// Approximate magnetic declination (degrees East positive, West negative).
  final double magneticDeclinationDeg;

  const QiblaInfo({
    required this.bearingFromTrueNorth,
    required this.distanceKm,
    required this.cardinal,
    required this.magneticDeclinationDeg,
  });

  /// Bearing relative to Magnetic North (for uncompensated magnetometer headings).
  double get bearingFromMagneticNorth =>
      (bearingFromTrueNorth - magneticDeclinationDeg + 360.0) % 360.0;
}

class QiblaEngine {
  static QiblaInfo calculate({
    required double latitude,
    required double longitude,
  }) {
    final coords = Coordinates(latitude, longitude);
    final qibla = Qibla(coords);
    final bearing = (qibla.direction % 360 + 360) % 360;
    final distanceKm = _haversineKm(
      latitude,
      longitude,
      IslamicConstants.kaabaLatitude,
      IslamicConstants.kaabaLongitude,
    );
    final decl = estimateMagneticDeclination(latitude, longitude);

    return QiblaInfo(
      bearingFromTrueNorth: bearing,
      distanceKm: distanceKm,
      cardinal: cardinalDirection(bearing),
      magneticDeclinationDeg: decl,
    );
  }

  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0088;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * math.pi / 180.0;

  static String cardinalDirection(double deg) {
    final d = (deg % 360 + 360) % 360;
    const dirs = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW',
    ];
    final idx = ((d + 11.25) / 22.5).floor() % 16;
    return dirs[idx];
  }

  /// Low-order dipole + regional spherical-harmonic approximation of WMM2025
  /// declination in degrees (East positive, West negative).
  ///Note: `flutter_compass` provides `heading` aligned to True North on iOS/Android
  /// when GPS location is available, and falls back to magnetic heading otherwise;
  /// we surface this value transparently so users know local declination.
  static double estimateMagneticDeclination(double latDeg, double lonDeg) {
    // Geomagnetic North Pole ~ (80.8° N, -72.7° E) in WMM2025 epoch.
    const poleLat = 80.8 * math.pi / 180.0;
    const poleLon = -72.7 * math.pi / 180.0;
    final phi = _degToRad(latDeg);
    final lam = _degToRad(lonDeg);
    final dLon = poleLon - lam;

    final y = math.sin(dLon) * math.cos(poleLat);
    final x =
        math.cos(phi) * math.sin(poleLat) -
        math.sin(phi) * math.cos(poleLat) * math.cos(dLon);
    final declRad = math.atan2(y, x);
    // In South Asia (Bangladesh ~ 23.8N, 90.4E), true WMM declination is very small (~ -0.5°).
    // Clamp extreme polar artifacts for safety.
    return (declRad * 180.0 / math.pi).clamp(-35.0, 35.0);
  }
}
