import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/constants/islamic_constants.dart';

enum LocationMode { gps, manual }

class UserLocationConfig {
  final LocationMode mode;
  final double latitude;
  final double longitude;
  final String label;
  final String countryCode;

  const UserLocationConfig({
    required this.mode,
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.countryCode,
  });

  factory UserLocationConfig.fromPreset(PresetCity city, {String lang = 'bn'}) {
    return UserLocationConfig(
      mode: LocationMode.manual,
      latitude: city.latitude,
      longitude: city.longitude,
      label: city.displayName(lang),
      countryCode: city.countryCode,
    );
  }

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'latitude': latitude,
    'longitude': longitude,
    'label': label,
    'countryCode': countryCode,
  };

  factory UserLocationConfig.fromJson(Map<String, dynamic> map) {
    return UserLocationConfig(
      mode: map['mode'] == 'gps' ? LocationMode.gps : LocationMode.manual,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      label: (map['label'] as String?) ?? '',
      countryCode: (map['countryCode'] as String?) ?? 'BD',
    );
  }
}

class PrayerMinuteAdjustments {
  final int fajr;
  final int sunrise;
  final int dhuhr;
  final int asr;
  final int maghrib;
  final int isha;

  const PrayerMinuteAdjustments({
    this.fajr = 0,
    this.sunrise = 0,
    this.dhuhr = 0,
    this.asr = 0,
    this.maghrib = 0,
    this.isha = 0,
  });

  PrayerMinuteAdjustments copyWith({
    int? fajr,
    int? sunrise,
    int? dhuhr,
    int? asr,
    int? maghrib,
    int? isha,
  }) {
    return PrayerMinuteAdjustments(
      fajr: fajr ?? this.fajr,
      sunrise: sunrise ?? this.sunrise,
      dhuhr: dhuhr ?? this.dhuhr,
      asr: asr ?? this.asr,
      maghrib: maghrib ?? this.maghrib,
      isha: isha ?? this.isha,
    );
  }

  Map<String, int> toMap() => {
    'fajr': fajr,
    'sunrise': sunrise,
    'dhuhr': dhuhr,
    'asr': asr,
    'maghrib': maghrib,
    'isha': isha,
  };

  factory PrayerMinuteAdjustments.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const PrayerMinuteAdjustments();
    return PrayerMinuteAdjustments(
      fajr: (map['fajr'] as num?)?.toInt() ?? 0,
      sunrise: (map['sunrise'] as num?)?.toInt() ?? 0,
      dhuhr: (map['dhuhr'] as num?)?.toInt() ?? 0,
      asr: (map['asr'] as num?)?.toInt() ?? 0,
      maghrib: (map['maghrib'] as num?)?.toInt() ?? 0,
      isha: (map['isha'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppSettings {
  final bool onboardingComplete;
  final String languageCode; // 'bn' or 'en'
  final ThemeMode themeMode;
  final bool use24HourFormat;
  final PrayerCalcMethodId calcMethod;
  final AsrJurisprudence madhab;
  final HighLatRuleId highLatRule;
  final int hijriAdjustmentDays; // -2..+2
  final PrayerMinuteAdjustments minuteAdjustments;
  final String currencyCode;
  final double arabicFontScale;
  final double translationFontScale;
  final UserLocationConfig? savedLocation;

  const AppSettings({
    this.onboardingComplete = false,
    this.languageCode = 'bn',
    this.themeMode = ThemeMode.system,
    this.use24HourFormat = false,
    this.calcMethod = PrayerCalcMethodId.karachi,
    this.madhab = AsrJurisprudence.hanafi,
    this.highLatRule = HighLatRuleId.middleOfTheNight,
    this.hijriAdjustmentDays = -1,
    this.minuteAdjustments = const PrayerMinuteAdjustments(),
    this.currencyCode = 'BDT',
    this.arabicFontScale = 1.0,
    this.translationFontScale = 1.0,
    this.savedLocation,
  });

  AppSettings copyWith({
    bool? onboardingComplete,
    String? languageCode,
    ThemeMode? themeMode,
    bool? use24HourFormat,
    PrayerCalcMethodId? calcMethod,
    AsrJurisprudence? madhab,
    HighLatRuleId? highLatRule,
    int? hijriAdjustmentDays,
    PrayerMinuteAdjustments? minuteAdjustments,
    String? currencyCode,
    double? arabicFontScale,
    double? translationFontScale,
    UserLocationConfig? savedLocation,
  }) {
    return AppSettings(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      calcMethod: calcMethod ?? this.calcMethod,
      madhab: madhab ?? this.madhab,
      highLatRule: highLatRule ?? this.highLatRule,
      hijriAdjustmentDays: hijriAdjustmentDays ?? this.hijriAdjustmentDays,
      minuteAdjustments: minuteAdjustments ?? this.minuteAdjustments,
      currencyCode: currencyCode ?? this.currencyCode,
      arabicFontScale: arabicFontScale ?? this.arabicFontScale,
      translationFontScale: translationFontScale ?? this.translationFontScale,
      savedLocation: savedLocation ?? this.savedLocation,
    );
  }

  String toJsonString() => json.encode({
    'onboardingComplete': onboardingComplete,
    'languageCode': languageCode,
    'themeMode': themeMode.name,
    'use24HourFormat': use24HourFormat,
    'calcMethod': calcMethod.name,
    'madhab': madhab.name,
    'highLatRule': highLatRule.name,
    'hijriAdjustmentDays': hijriAdjustmentDays,
    'minuteAdjustments': minuteAdjustments.toMap(),
    'currencyCode': currencyCode,
    'arabicFontScale': arabicFontScale,
    'translationFontScale': translationFontScale,
    'savedLocation': savedLocation?.toJson(),
  });

  factory AppSettings.fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return const AppSettings();
    final map = json.decode(raw) as Map<String, dynamic>;

    ThemeMode parseTheme(String? s) {
      return ThemeMode.values.firstWhere(
        (e) => e.name == s,
        orElse: () => ThemeMode.system,
      );
    }

    PrayerCalcMethodId parseMethod(String? s) {
      return PrayerCalcMethodId.values.firstWhere(
        (e) => e.name == s,
        orElse: () => PrayerCalcMethodId.karachi,
      );
    }

    AsrJurisprudence parseMadhab(String? s) {
      return AsrJurisprudence.values.firstWhere(
        (e) => e.name == s,
        orElse: () => AsrJurisprudence.hanafi,
      );
    }

    HighLatRuleId parseHighLat(String? s) {
      return HighLatRuleId.values.firstWhere(
        (e) => e.name == s,
        orElse: () => HighLatRuleId.middleOfTheNight,
      );
    }

    return AppSettings(
      onboardingComplete: (map['onboardingComplete'] as bool?) ?? false,
      languageCode: (map['languageCode'] as String?) ?? 'bn',
      themeMode: parseTheme(map['themeMode'] as String?),
      use24HourFormat: (map['use24HourFormat'] as bool?) ?? false,
      calcMethod: parseMethod(map['calcMethod'] as String?),
      madhab: parseMadhab(map['madhab'] as String?),
      highLatRule: parseHighLat(map['highLatRule'] as String?),
      hijriAdjustmentDays: (map['hijriAdjustmentDays'] as num?)?.toInt() ?? -1,
      minuteAdjustments: PrayerMinuteAdjustments.fromMap(
        map['minuteAdjustments'] as Map<String, dynamic>?,
      ),
      currencyCode: (map['currencyCode'] as String?) ?? 'BDT',
      arabicFontScale: (map['arabicFontScale'] as num?)?.toDouble() ?? 1.0,
      translationFontScale:
          (map['translationFontScale'] as num?)?.toDouble() ?? 1.0,
      savedLocation: map['savedLocation'] is Map<String, dynamic>
          ? UserLocationConfig.fromJson(
              map['savedLocation'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
