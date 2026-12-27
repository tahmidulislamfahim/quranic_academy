import '../core/constants/islamic_constants.dart';
import '../data/engines/prayer_calculation_engine.dart';
import '../data/models/app_settings.dart';
import '../data/models/prayer_models.dart';

/// Thin facade over [PrayerCalculationEngine] maintaining clean service boundaries.
class PrayerService {
  static DailyPrayerSchedule computeSchedule({
    required DateTime date,
    required double latitude,
    required double longitude,
    required AppSettings settings,
  }) {
    return PrayerCalculationEngine.calculateForDate(
      date: date,
      latitude: latitude,
      longitude: longitude,
      method: settings.calcMethod,
      madhab: settings.madhab,
      highLatRule: settings.highLatRule,
      adjustments: settings.minuteAdjustments,
    );
  }

  static DailyPrayerSchedule computeForParams({
    required DateTime date,
    required double latitude,
    required double longitude,
    required PrayerCalcMethodId method,
    required AsrJurisprudence madhab,
    Duration? targetUtcOffset,
  }) {
    return PrayerCalculationEngine.calculateForDate(
      date: date,
      latitude: latitude,
      longitude: longitude,
      method: method,
      madhab: madhab,
      targetUtcOffset: targetUtcOffset,
    );
  }
}
