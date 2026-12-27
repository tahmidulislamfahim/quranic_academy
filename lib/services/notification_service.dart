import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../core/utils/app_logger.dart';
import '../core/utils/number_formatter.dart';
import '../data/engines/prayer_calculation_engine.dart';
import '../data/models/app_settings.dart';
import '../data/models/notification_preferences.dart';
import '../data/models/prayer_models.dart';

class NotificationService {
  static const String _prefsKey = 'qa_notification_prefs_v1';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (e) {
      AppLogger.warn('Local timezone lookup fallback to UTC', error: e);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open',
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'Quranic Academy',
      appUserModelId: 'com.quranicacademy.app',
      guid: '81d8033a-2d49-45a2-b68d-68378772e90b',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    try {
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (e, st) {
      AppLogger.error('Notification plugin init failed', error: e, stackTrace: st);
    }
  }

  Future<NotificationPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return NotificationPreferences.fromJsonString(prefs.getString(_prefsKey));
  }

  Future<void> savePreferences(NotificationPreferences prefsData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, prefsData.toJsonString());
  }

  Future<bool> requestPermissions() async {
    await init();
    if (kIsWeb) return false;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final notifGranted =
            await androidImpl?.requestNotificationsPermission() ?? true;
        await androidImpl?.requestExactAlarmsPermission();
        return notifGranted;
      } else if (Platform.isIOS) {
        final iosImpl = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return await iosImpl?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return true;
    } catch (e) {
      AppLogger.warn('Notification permission request failed', error: e);
      return false;
    }
  }

  /// Pure planner testable in unit tests without platform channels.
  /// Builds up to [rollingDays] of future prayer, pre-reminder, Sehri, Iftar,
  /// and Jumu'ah notifications capped cleanly below iOS's 64-notification limit.
  static List<PlannedAlarmItem> buildRollingPlan({
    required DateTime now,
    required double latitude,
    required double longitude,
    required AppSettings appSettings,
    required NotificationPreferences notifPrefs,
    int rollingDays = 5,
  }) {
    if (!notifPrefs.masterEnabled) return const [];

    final lang = appSettings.languageCode;
    final bn = lang == 'bn';
    final use24 = appSettings.use24HourFormat;
    final planned = <PlannedAlarmItem>[];

    final startDay = DateTime(now.year, now.month, now.day);

    for (int d = 0; d < rollingDays; d++) {
      final date = startDay.add(Duration(days: d));
      final sched = PrayerCalculationEngine.calculateForDate(
        date: date,
        latitude: latitude,
        longitude: longitude,
        method: appSettings.calcMethod,
        madhab: appSettings.madhab,
        highLatRule: appSettings.highLatRule,
        adjustments: appSettings.minuteAdjustments,
      );

      final dayBaseId = (d + 1) * 100;

      // 5 Fard Prayers + optional Pre-reminders
      final fardPrayers = [
        ObligatoryPrayer.fajr,
        ObligatoryPrayer.dhuhr,
        ObligatoryPrayer.asr,
        ObligatoryPrayer.maghrib,
        ObligatoryPrayer.isha,
      ];

      for (int pIdx = 0; pIdx < fardPrayers.length; pIdx++) {
        final prayer = fardPrayers[pIdx];
        if (!notifPrefs.isPrayerEnabled(prayer)) continue;

        final pTime = sched.timeFor(prayer);
        final timeStr = NumberFormatter.formatTime(pTime, lang, use24h: use24);

        if (pTime.isAfter(now)) {
          final isJumuah =
              prayer == ObligatoryPrayer.dhuhr &&
              date.weekday == DateTime.friday;
          final title = isJumuah && notifPrefs.jumuahReminderEnabled
              ? (bn ? 'জুমুআর সালাতের ওয়াক্ত হয়েছে' : "Jumu'ah / Dhuhr Time")
              : (bn
                    ? '${prayer.label(lang)}-এর ওয়াক্ত শুরু হয়েছে'
                    : '${prayer.label(lang)} Prayer Time');
          final body = bn
              ? '${prayer.label(lang)}-এর সময়: $timeStr। সালাতের প্রস্তুতি নিন।'
              : 'It is now $timeStr (${prayer.label(lang)}).';

          planned.add(
            PlannedAlarmItem(
              id: dayBaseId + pIdx + 1,
              scheduledAt: pTime,
              title: title,
              body: body,
              channelId: 'qa_prayer_${prayer.name}',
            ),
          );
        }

        if (notifPrefs.preReminderMinutes > 0) {
          final preTime = pTime.subtract(
            Duration(minutes: notifPrefs.preReminderMinutes),
          );
          if (preTime.isAfter(now)) {
            final minsStr = NumberFormatter.localizeDigits(
              notifPrefs.preReminderMinutes.toString(),
              lang,
            );
            planned.add(
              PlannedAlarmItem(
                id: dayBaseId + 20 + pIdx,
                scheduledAt: preTime,
                title: bn
                    ? '${prayer.label(lang)}-এর বাকি $minsStr মিনিট'
                    : '$minsStr min until ${prayer.label(lang)}',
                body: bn
                    ? '${prayer.label(lang)} শুরু হবে $timeStr-এ।'
                    : '${prayer.label(lang)} begins at $timeStr.',
                channelId: 'qa_pre_reminder',
              ),
            );
          }
        }
      }

      // Sehri Alarm
      if (notifPrefs.sehriAlarmEnabled) {
        final sehriTime = sched.fajr.subtract(
          Duration(minutes: notifPrefs.sehriMinutesBeforeFajr),
        );
        if (sehriTime.isAfter(now)) {
          final fajrStr = NumberFormatter.formatTime(
            sched.fajr,
            lang,
            use24h: use24,
          );
          final minsStr = NumberFormatter.localizeDigits(
            notifPrefs.sehriMinutesBeforeFajr.toString(),
            lang,
          );
          planned.add(
            PlannedAlarmItem(
              id: dayBaseId + 40,
              scheduledAt: sehriTime,
              title: bn ? 'সাহরীর শেষ সময়ের সতর্কবার্তা' : 'Sehri Reminder',
              body: bn
                  ? 'সাহরীর শেষ সময় (ফজর শুরু) হতে $minsStr মিনিট বাকি ($fajrStr)।'
                  : '$minsStr minutes left before Sehri ends at $fajrStr.',
              channelId: 'qa_fasting_alarm',
            ),
          );
        }
      }

      // Iftar Alarm
      if (notifPrefs.iftarAlarmEnabled && sched.maghrib.isAfter(now)) {
        final maghribStr = NumberFormatter.formatTime(
          sched.maghrib,
          lang,
          use24h: use24,
        );
        planned.add(
          PlannedAlarmItem(
            id: dayBaseId + 41,
            scheduledAt: sched.maghrib,
            title: bn ? 'ইফতারের সময় হয়েছে (মাগরিব)' : 'Iftar Time (Maghrib)',
            body: bn
                ? 'আলহামদুলিল্লাহ, ইফতারের সময় হয়েছে ($maghribStr)।'
                : 'It is time to break your fast ($maghribStr).',
            channelId: 'qa_fasting_alarm',
          ),
        );
      }
    }

    planned.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    // Stay safely within iOS 64-notification ceiling
    return planned.take(60).toList();
  }

  /// Cancels existing alarms and schedules a fresh rolling window.
  Future<int> rescheduleRollingWindow({
    required double latitude,
    required double longitude,
    required AppSettings appSettings,
    required NotificationPreferences notifPrefs,
  }) async {
    await init();
    if (!_initialized) return 0;

    try {
      await _plugin.cancelAll();
      if (!notifPrefs.masterEnabled) return 0;

      final items = buildRollingPlan(
        now: DateTime.now(),
        latitude: latitude,
        longitude: longitude,
        appSettings: appSettings,
        notifPrefs: notifPrefs,
      );

      for (final item in items) {
        final tzDate = tz.TZDateTime.from(item.scheduledAt, tz.local);
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: item.body,
          scheduledDate: tzDate,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              item.channelId,
              'Prayer & Worship Reminders',
              channelDescription:
                  'Accurate prayer times, Sehri, and Iftar reminders',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      return items.length;
    } catch (e, st) {
      AppLogger.error('Rescheduling notifications failed', error: e, stackTrace: st);
      return 0;
    }
  }

  Future<void> sendTestNotification(String lang) async {
    await init();
    if (!_initialized) return;
    final bn = lang == 'bn';
    await _plugin.show(
      id: 99999,
      title: bn ? 'কুরআনিক একাডেমি — টেস্ট রিমাইন্ডার' : 'Quranic Academy — Test Reminder',
      body: bn
          ? 'সালাত ও সাহরী-ইফতারের নোটিফিকেশন সঠিকভাবে কাজ করছে।'
          : 'Prayer, Sehri & Iftar notifications are active and working.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'qa_test_channel',
          'Test Notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }
}
