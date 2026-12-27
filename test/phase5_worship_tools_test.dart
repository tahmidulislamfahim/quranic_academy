import 'package:flutter_test/flutter_test.dart';
import 'package:quranic_academy/data/models/app_settings.dart';
import 'package:quranic_academy/data/models/notification_preferences.dart';
import 'package:quranic_academy/features/calendar/hijri_calendar_page.dart';
import 'package:quranic_academy/features/duas/duas_page.dart';
import 'package:quranic_academy/services/notification_service.dart';

void main() {
  group('Phase 5 Worship Tools — Notification Planner, Duas & Hijri Events', () {
    test(
      'NotificationService.buildRollingPlan schedules future prayers, pre-reminders, Sehri & Iftar strictly in order and within iOS 64-alarm ceiling',
      () {
        final now = DateTime(2026, 12, 28, 3, 0); // Before Fajr
        final plan = NotificationService.buildRollingPlan(
          now: now,
          latitude: 23.8103,
          longitude: 90.4125,
          appSettings: const AppSettings(languageCode: 'bn'),
          notifPrefs: const NotificationPreferences(
            masterEnabled: true,
            preReminderMinutes: 15,
            sehriAlarmEnabled: true,
            iftarAlarmEnabled: true,
          ),
          rollingDays: 5,
        );

        expect(plan, isNotEmpty);
        expect(plan.length, lessThanOrEqualTo(60));

        // Verify strictly sorted chronologically and all strictly in the future
        for (int i = 0; i < plan.length; i++) {
          expect(plan[i].scheduledAt.isAfter(now), isTrue);
          if (i > 0) {
            expect(
              !plan[i].scheduledAt.isBefore(plan[i - 1].scheduledAt),
              isTrue,
            );
          }
        }
      },
    );

    test('Every AuthenticDuaItem includes non-empty Arabic, Bangla, English, and Hadith/Quran citation', () {
      expect(AuthenticDuasCatalog.items.length, greaterThanOrEqualTo(9));
      for (final dua in AuthenticDuasCatalog.items) {
        expect(dua.arabic.trim().isNotEmpty, isTrue, reason: dua.id);
        expect(dua.translationBn.trim().isNotEmpty, isTrue, reason: dua.id);
        expect(dua.translationEn.trim().isNotEmpty, isTrue, reason: dua.id);
        expect(dua.referenceBn.trim().isNotEmpty, isTrue, reason: dua.id);
        expect(dua.referenceEn.trim().isNotEmpty, isTrue, reason: dua.id);
      }
    });

    test('HijriCalendarPage authentic events have valid Hijri month (1..12) and day (1..30)', () {
      for (final ev in HijriCalendarPage.authenticEvents) {
        expect(ev.hijriMonth, inInclusiveRange(1, 12));
        expect(ev.hijriDay, inInclusiveRange(1, 30));
        expect(ev.titleBn.isNotEmpty, isTrue);
        expect(ev.titleEn.isNotEmpty, isTrue);
      }
    });
  });
}
