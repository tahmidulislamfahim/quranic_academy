import 'dart:convert';
import 'prayer_models.dart';

class NotificationPreferences {
  final bool masterEnabled;
  final bool fajrEnabled;
  final bool dhuhrEnabled;
  final bool asrEnabled;
  final bool maghribEnabled;
  final bool ishaEnabled;

  /// Optional pre-prayer reminder minutes (0 = off, e.g. 10 or 15 min before).
  final int preReminderMinutes;

  /// Fasting & Sunnah reminders
  final bool sehriAlarmEnabled;
  final int sehriMinutesBeforeFajr; // e.g. 30 min before Fajr
  final bool iftarAlarmEnabled;
  final bool jumuahReminderEnabled;

  const NotificationPreferences({
    this.masterEnabled = false,
    this.fajrEnabled = true,
    this.dhuhrEnabled = true,
    this.asrEnabled = true,
    this.maghribEnabled = true,
    this.ishaEnabled = true,
    this.preReminderMinutes = 0,
    this.sehriAlarmEnabled = false,
    this.sehriMinutesBeforeFajr = 30,
    this.iftarAlarmEnabled = false,
    this.jumuahReminderEnabled = true,
  });

  bool isPrayerEnabled(ObligatoryPrayer p) {
    switch (p) {
      case ObligatoryPrayer.fajr:
        return fajrEnabled;
      case ObligatoryPrayer.sunrise:
        return false;
      case ObligatoryPrayer.dhuhr:
        return dhuhrEnabled;
      case ObligatoryPrayer.asr:
        return asrEnabled;
      case ObligatoryPrayer.maghrib:
        return maghribEnabled;
      case ObligatoryPrayer.isha:
        return ishaEnabled;
    }
  }

  NotificationPreferences copyWith({
    bool? masterEnabled,
    bool? fajrEnabled,
    bool? dhuhrEnabled,
    bool? asrEnabled,
    bool? maghribEnabled,
    bool? ishaEnabled,
    int? preReminderMinutes,
    bool? sehriAlarmEnabled,
    int? sehriMinutesBeforeFajr,
    bool? iftarAlarmEnabled,
    bool? jumuahReminderEnabled,
  }) {
    return NotificationPreferences(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      fajrEnabled: fajrEnabled ?? this.fajrEnabled,
      dhuhrEnabled: dhuhrEnabled ?? this.dhuhrEnabled,
      asrEnabled: asrEnabled ?? this.asrEnabled,
      maghribEnabled: maghribEnabled ?? this.maghribEnabled,
      ishaEnabled: ishaEnabled ?? this.ishaEnabled,
      preReminderMinutes: preReminderMinutes ?? this.preReminderMinutes,
      sehriAlarmEnabled: sehriAlarmEnabled ?? this.sehriAlarmEnabled,
      sehriMinutesBeforeFajr:
          sehriMinutesBeforeFajr ?? this.sehriMinutesBeforeFajr,
      iftarAlarmEnabled: iftarAlarmEnabled ?? this.iftarAlarmEnabled,
      jumuahReminderEnabled:
          jumuahReminderEnabled ?? this.jumuahReminderEnabled,
    );
  }

  String toJsonString() => json.encode({
    'masterEnabled': masterEnabled,
    'fajrEnabled': fajrEnabled,
    'dhuhrEnabled': dhuhrEnabled,
    'asrEnabled': asrEnabled,
    'maghribEnabled': maghribEnabled,
    'ishaEnabled': ishaEnabled,
    'preReminderMinutes': preReminderMinutes,
    'sehriAlarmEnabled': sehriAlarmEnabled,
    'sehriMinutesBeforeFajr': sehriMinutesBeforeFajr,
    'iftarAlarmEnabled': iftarAlarmEnabled,
    'jumuahReminderEnabled': jumuahReminderEnabled,
  });

  factory NotificationPreferences.fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return const NotificationPreferences();
    final map = json.decode(raw) as Map<String, dynamic>;
    return NotificationPreferences(
      masterEnabled: (map['masterEnabled'] as bool?) ?? false,
      fajrEnabled: (map['fajrEnabled'] as bool?) ?? true,
      dhuhrEnabled: (map['dhuhrEnabled'] as bool?) ?? true,
      asrEnabled: (map['asrEnabled'] as bool?) ?? true,
      maghribEnabled: (map['maghribEnabled'] as bool?) ?? true,
      ishaEnabled: (map['ishaEnabled'] as bool?) ?? true,
      preReminderMinutes: (map['preReminderMinutes'] as num?)?.toInt() ?? 0,
      sehriAlarmEnabled: (map['sehriAlarmEnabled'] as bool?) ?? false,
      sehriMinutesBeforeFajr:
          (map['sehriMinutesBeforeFajr'] as num?)?.toInt() ?? 30,
      iftarAlarmEnabled: (map['iftarAlarmEnabled'] as bool?) ?? false,
      jumuahReminderEnabled: (map['jumuahReminderEnabled'] as bool?) ?? true,
    );
  }
}

class PlannedAlarmItem {
  final int id;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final String channelId;

  const PlannedAlarmItem({
    required this.id,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.channelId,
  });
}
