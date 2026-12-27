import 'package:adhan/adhan.dart';
import '../../core/constants/islamic_constants.dart';
import '../models/app_settings.dart';
import '../models/prayer_models.dart';

/// Deterministic on-device prayer-time calculation engine powered by `adhan`.
/// Never requires internet, never returns made-up static times, and ensures
/// a single source of truth for calculation method and Asr jurisprudence.
class PrayerCalculationEngine {
  static DailyPrayerSchedule calculateForDate({
    required DateTime date,
    required double latitude,
    required double longitude,
    required PrayerCalcMethodId method,
    required AsrJurisprudence madhab,
    HighLatRuleId highLatRule = HighLatRuleId.middleOfTheNight,
    PrayerMinuteAdjustments adjustments = const PrayerMinuteAdjustments(),
    Duration? targetUtcOffset,
  }) {
    final coordinates = Coordinates(latitude, longitude);
    final params = method.toParameters()
      ..madhab = madhab.toAdhanMadhab()
      ..highLatitudeRule = highLatRule.toAdhanRule()
      ..adjustments = PrayerAdjustments(
        fajr: adjustments.fajr,
        sunrise: adjustments.sunrise,
        dhuhr: adjustments.dhuhr,
        asr: adjustments.asr,
        maghrib: adjustments.maghrib,
        isha: adjustments.isha,
      );

    final dc = DateComponents(date.year, date.month, date.day);
    final nextDay = DateTime(date.year, date.month, date.day).add(
      const Duration(days: 1),
    );
    final nextDc = DateComponents(nextDay.year, nextDay.month, nextDay.day);

    final PrayerTimes pt;
    final PrayerTimes nextPt;
    if (targetUtcOffset != null) {
      pt = PrayerTimes(coordinates, dc, params, utcOffset: targetUtcOffset);
      nextPt = PrayerTimes(
        coordinates,
        nextDc,
        params,
        utcOffset: targetUtcOffset,
      );
    } else {
      pt = PrayerTimes.today(coordinates, params).dateComponents == dc
          ? PrayerTimes.today(coordinates, params)
          : PrayerTimes(coordinates, dc, params);
      nextPt = PrayerTimes(coordinates, nextDc, params);
    }

    final sunnah = SunnahTimes(pt);

    DateTime normalize(DateTime dt) =>
        targetUtcOffset != null ? dt : dt.toLocal();

    final fajr = normalize(pt.fajr);
    final sunrise = normalize(pt.sunrise);
    final dhuhr = normalize(pt.dhuhr);
    final asr = normalize(pt.asr);
    final maghrib = normalize(pt.maghrib);
    final isha = normalize(pt.isha);
    final nextFajr = normalize(nextPt.fajr);
    final middleOfNight = normalize(sunnah.middleOfTheNight);
    final lastThirdOfNight = normalize(sunnah.lastThirdOfTheNight);

    // Precaution Imsak = 10 minutes before Fajr start (standard scholarly precaution)
    final imsak = fajr.subtract(const Duration(minutes: 10));

    // Three authentic prohibited windows for voluntary (nafl) prayer:
    // 1. Sunrise until sun rises ~spear's height (~15 minutes after sunrise)
    // 2. Zawal (solar zenith) ~10 minutes immediately before Dhuhr begins
    // 3. Sunset ~15 minutes immediately before Maghrib
    final prohibited = <ProhibitedWindow>[
      ProhibitedWindow(
        id: 'sunrise',
        start: sunrise,
        end: sunrise.add(const Duration(minutes: 15)),
      ),
      ProhibitedWindow(
        id: 'zawal',
        start: dhuhr.subtract(const Duration(minutes: 10)),
        end: dhuhr,
      ),
      ProhibitedWindow(
        id: 'sunset',
        start: maghrib.subtract(const Duration(minutes: 15)),
        end: maghrib,
      ),
    ];

    return DailyPrayerSchedule(
      date: DateTime(date.year, date.month, date.day),
      imsak: imsak,
      fajr: fajr,
      sunrise: sunrise,
      dhuhr: dhuhr,
      asr: asr,
      maghrib: maghrib,
      isha: isha,
      middleOfTheNight: middleOfNight,
      lastThirdOfTheNight: lastThirdOfNight,
      nextDayFajr: nextFajr,
      prohibitedWindows: prohibited,
    );
  }
}
