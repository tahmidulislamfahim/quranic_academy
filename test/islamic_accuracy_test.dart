import 'package:flutter_test/flutter_test.dart';
import 'package:quranic_academy/core/constants/islamic_constants.dart';
import 'package:quranic_academy/data/engines/hijri_engine.dart';
import 'package:quranic_academy/data/engines/prayer_calculation_engine.dart';
import 'package:quranic_academy/data/engines/qibla_engine.dart';
import 'package:quranic_academy/data/engines/zakat_engine.dart';
import 'package:quranic_academy/data/models/prayer_models.dart';

void main() {
  group('PrayerCalculationEngine — Accuracy & Reference Verification', () {
    test(
      'Dhaka (27 Dec 2026) Karachi + Hanafi matches live reference within ±1 minute and separates Hanafi vs Shafi Asr',
      () {
        // Verified live reference for Dhaka (23.8103, 90.4125, UTC+6) on 2026-12-27:
        // Fajr 05:18, Sunrise 06:39, Dhuhr 11:59, Asr (Hanafi) 15:44, Asr (Shafi) 14:59, Maghrib 17:20, Isha 18:40
        final date = DateTime(2026, 12, 27);
        const dhakaOffset = Duration(hours: 6);

        final hanafi = PrayerCalculationEngine.calculateForDate(
          date: date,
          latitude: 23.8103,
          longitude: 90.4125,
          method: PrayerCalcMethodId.karachi,
          madhab: AsrJurisprudence.hanafi,
          targetUtcOffset: dhakaOffset,
        );

        final shafi = PrayerCalculationEngine.calculateForDate(
          date: date,
          latitude: 23.8103,
          longitude: 90.4125,
          method: PrayerCalcMethodId.karachi,
          madhab: AsrJurisprudence.shafi,
          targetUtcOffset: dhakaOffset,
        );

        int minutesOfDay(DateTime dt) => dt.hour * 60 + dt.minute;

        expect((minutesOfDay(hanafi.fajr) - (5 * 60 + 18)).abs(), lessThanOrEqualTo(1));
        expect((minutesOfDay(hanafi.sunrise) - (6 * 60 + 39)).abs(), lessThanOrEqualTo(1));
        expect((minutesOfDay(hanafi.dhuhr) - (11 * 60 + 59)).abs(), lessThanOrEqualTo(1));
        expect((minutesOfDay(hanafi.asr) - (15 * 60 + 44)).abs(), lessThanOrEqualTo(1));
        expect((minutesOfDay(shafi.asr) - (14 * 60 + 59)).abs(), lessThanOrEqualTo(1));
        expect((minutesOfDay(hanafi.maghrib) - (17 * 60 + 20)).abs(), lessThanOrEqualTo(1));
        expect((minutesOfDay(hanafi.isha) - (18 * 60 + 40)).abs(), lessThanOrEqualTo(1));

        // Regression test for Bug B1: Hanafi Asr MUST be ~45 minutes later than Shafi Asr
        expect(
          hanafi.asr.difference(shafi.asr).inMinutes,
          inInclusiveRange(43, 47),
        );
      },
    );

    test(
      'All 8 Bangladesh divisions + international cities produce strictly ordered valid prayer times across 12 months',
      () {
        for (final city in IslamicConstants.presetCities) {
          final offset = Duration(minutes: city.utcOffsetMinutes);
          final method = IslamicConstants.defaultMethodForCountry(
            city.countryCode,
          );
          final madhab = IslamicConstants.defaultMadhabForCountry(
            city.countryCode,
          );

          for (int month = 1; month <= 12; month++) {
            final d = DateTime(2026, month, 15);
            final sched = PrayerCalculationEngine.calculateForDate(
              date: d,
              latitude: city.latitude,
              longitude: city.longitude,
              method: method,
              madhab: madhab,
              targetUtcOffset: offset,
            );

            expect(
              sched.imsak.isBefore(sched.fajr),
              isTrue,
              reason: '${city.nameEn} m=$month imsak < fajr',
            );
            expect(
              sched.fajr.isBefore(sched.sunrise),
              isTrue,
              reason: '${city.nameEn} m=$month fajr < sunrise',
            );
            expect(
              sched.sunrise.isBefore(sched.dhuhr),
              isTrue,
              reason: '${city.nameEn} m=$month sunrise < dhuhr',
            );
            expect(
              sched.dhuhr.isBefore(sched.asr),
              isTrue,
              reason: '${city.nameEn} m=$month dhuhr < asr',
            );
            expect(
              sched.asr.isBefore(sched.maghrib),
              isTrue,
              reason: '${city.nameEn} m=$month asr < maghrib',
            );
            expect(
              sched.maghrib.isBefore(sched.isha),
              isTrue,
              reason: '${city.nameEn} m=$month maghrib < isha',
            );
          }
        }
      },
    );
  });

  group('QiblaEngine — Great-Circle Bearing & Distance', () {
    test('Dhaka Qibla bearing matches astronomical ~277.6° W and ~5170 km', () {
      final info = QiblaEngine.calculate(latitude: 23.8103, longitude: 90.4125);
      expect(info.bearingFromTrueNorth, closeTo(277.6, 0.5));
      expect(info.distanceKm, closeTo(5170, 35));
      expect(info.cardinal, equals('W'));
    });

    test('London Qibla bearing is ~119° ESE', () {
      final info = QiblaEngine.calculate(latitude: 51.5074, longitude: -0.1278);
      expect(info.bearingFromTrueNorth, closeTo(118.99, 0.5));
      expect(info.cardinal, equals('ESE'));
    });
  });

  group('Fasting & Nisab API Parsers + ZakatEngine', () {
    test('FastingApiInfo parses real islamicapi.com nested shape (Bug B5 fix)', () {
      final raw = {
        'code': 200,
        'status': 'success',
        'data': {
          'fasting': [
            {
              'date': '2026-12-27',
              'hijri': '1448-07-17',
              'hijri_readable': '17 Rajab 1448 AH',
              'time': {
                'sahur': '05:18',
                'iftar': '17:20',
                'duration': '12 hours 2 minutes',
              },
            },
          ],
          'white_days': {
            'status': 'next_month',
            'days': {
              '13th': '2026-12-23',
              '14th': '2026-12-24',
              '15th': '2026-12-25',
            },
          },
        },
      };

      final parsed = FastingApiInfo.tryParse(raw);
      expect(parsed, isNotNull);
      expect(parsed!.sahur24h, '05:18');
      expect(parsed.iftar24h, '17:20');
      expect(parsed.whiteDays['13th'], '2026-12-23');
    });

    test('ZakatEngine enforces classical 87.48g / 612.36g thresholds and 2.5% rate', () {
      final res = ZakatEngine.calculate(
        const ZakatCalculationInput(
          nisabBasis: NisabStandardBasis.silver,
          goldPricePerGram24k: 14600,
          silverPricePerGram: 170,
          cashOnHandAndBank: 200000,
          goldWeight: 2, // 2 bhori of 22K
          goldUnit: WeightInputUnit.bhori,
          goldKarat: GoldPurityKarat.k22,
          immediateDebtsDue: 50000,
        ),
      );

      // Silver nisab = 612.36 * 170 = 104,101.20 BDT
      expect(res.silverNisabThreshold, closeTo(104101.20, 0.1));
      // Gold nisab = 87.48 * 14600 = 1,277,208 BDT
      expect(res.goldNisabThreshold, closeTo(1277208.0, 0.5));
      expect(res.meetsNisab, isTrue);
      expect(res.zakatPayable, closeTo(res.netZakatableWealth * 0.025, 0.01));
    });

    test('HijriEngine applies moon-sighting adjustment accurately', () {
      final base = HijriEngine.fromGregorian(
        DateTime(2026, 12, 27),
        adjustmentDays: -1,
      );
      expect(base.year, 1448);
      expect(base.month, 7); // Rajab
      expect(base.day, 17); // Matches verified live BD shift=-1 response (17 Rajab 1448)
    });
  });
}
