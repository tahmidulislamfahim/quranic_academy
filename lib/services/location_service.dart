import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../core/utils/app_logger.dart';
import '../data/models/app_settings.dart';

enum LocationFailureReason {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeoutOrError,
}

class GpsLookupOutcome {
  final UserLocationConfig? location;
  final LocationFailureReason? failure;

  const GpsLookupOutcome.success(UserLocationConfig loc)
    : location = loc,
      failure = null;

  const GpsLookupOutcome.failed(LocationFailureReason reason)
    : location = null,
      failure = reason;

  bool get isSuccess => location != null;
}

/// Clean GPS location resolver that NEVER silently substitutes Dhaka coordinates
/// and NEVER opens system location settings unprompted (fixes B3 and B11).
class LocationService {
  static Future<GpsLookupOutcome> detectGpsLocation({
    bool requestPermissionIfNeeded = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const GpsLookupOutcome.failed(
          LocationFailureReason.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied &&
          requestPermissionIfNeeded) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const GpsLookupOutcome.failed(
          LocationFailureReason.permissionDenied,
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const GpsLookupOutcome.failed(
          LocationFailureReason.permissionDeniedForever,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      String label =
          '${pos.latitude.toStringAsFixed(3)}°, ${pos.longitude.toStringAsFixed(3)}°';
      String countryCode = 'BD';

      try {
        final places = await placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (places.isNotEmpty) {
          final p = places.first;
          final parts = <String>[];
          if (p.locality != null && p.locality!.isNotEmpty) {
            parts.add(p.locality!);
          } else if (p.subAdministrativeArea != null &&
              p.subAdministrativeArea!.isNotEmpty) {
            parts.add(p.subAdministrativeArea!);
          }
          if (p.administrativeArea != null &&
              p.administrativeArea!.isNotEmpty &&
              !parts.contains(p.administrativeArea)) {
            parts.add(p.administrativeArea!);
          }
          if (p.country != null && p.country!.isNotEmpty) {
            parts.add(p.country!);
          }
          if (parts.isNotEmpty) {
            label = parts.join(', ');
          }
          if (p.isoCountryCode != null && p.isoCountryCode!.isNotEmpty) {
            countryCode = p.isoCountryCode!.toUpperCase();
          }
        }
      } catch (e) {
        AppLogger.warn('Reverse geocoding unavailable; using coords', error: e);
      }

      return GpsLookupOutcome.success(
        UserLocationConfig(
          mode: LocationMode.gps,
          latitude: pos.latitude,
          longitude: pos.longitude,
          label: label,
          countryCode: countryCode,
        ),
      );
    } catch (e, st) {
      AppLogger.error('GPS detection error', error: e, stackTrace: st);
      return const GpsLookupOutcome.failed(
        LocationFailureReason.timeoutOrError,
      );
    }
  }
}
