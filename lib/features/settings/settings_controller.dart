import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/islamic_constants.dart';
import '../../data/models/app_settings.dart';
import '../../data/repositories/settings_repository.dart';

class SettingsController extends GetxController {
  final SettingsRepository _repo;
  SettingsController({SettingsRepository? repo})
    : _repo = repo ?? SettingsRepository();

  final Rx<AppSettings> settings = const AppSettings().obs;
  final RxBool isLoaded = false.obs;

  String get lang => settings.value.languageCode;
  bool get isBn => lang == 'bn';

  Future<void> init() async {
    final loaded = await _repo.load();
    settings.value = loaded;
    isLoaded.value = true;
  }

  Future<void> _persist(AppSettings updated) async {
    settings.value = updated;
    await _repo.save(updated);
  }

  Future<void> setLanguage(String code) async {
    await _persist(settings.value.copyWith(languageCode: code));
    Get.updateLocale(Locale(code));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _persist(settings.value.copyWith(themeMode: mode));
    Get.changeThemeMode(mode);
  }

  Future<void> setUse24Hour(bool val) async {
    await _persist(settings.value.copyWith(use24HourFormat: val));
  }

  Future<void> setCalcMethod(PrayerCalcMethodId method) async {
    await _persist(settings.value.copyWith(calcMethod: method));
  }

  Future<void> setMadhab(AsrJurisprudence madhab) async {
    await _persist(settings.value.copyWith(madhab: madhab));
  }

  Future<void> setHighLatRule(HighLatRuleId rule) async {
    await _persist(settings.value.copyWith(highLatRule: rule));
  }

  Future<void> setHijriAdjustment(int days) async {
    await _persist(
      settings.value.copyWith(hijriAdjustmentDays: days.clamp(-2, 2)),
    );
  }

  Future<void> setMinuteAdjustments(PrayerMinuteAdjustments adj) async {
    await _persist(settings.value.copyWith(minuteAdjustments: adj));
  }

  Future<void> setCurrency(String code) async {
    await _persist(settings.value.copyWith(currencyCode: code.toUpperCase()));
  }

  Future<void> setArabicFontScale(double scale) async {
    await _persist(
      settings.value.copyWith(arabicFontScale: scale.clamp(0.75, 1.75)),
    );
  }

  Future<void> setTranslationFontScale(double scale) async {
    await _persist(
      settings.value.copyWith(translationFontScale: scale.clamp(0.8, 1.6)),
    );
  }

  Future<void> setLocation(
    UserLocationConfig location, {
    bool autoApplyRegionalDefaults = false,
  }) async {
    var next = settings.value.copyWith(savedLocation: location);
    if (autoApplyRegionalDefaults) {
      next = next.copyWith(
        calcMethod: IslamicConstants.defaultMethodForCountry(
          location.countryCode,
        ),
        madhab: IslamicConstants.defaultMadhabForCountry(location.countryCode),
        hijriAdjustmentDays: IslamicConstants.defaultHijriAdjustmentForCountry(
          location.countryCode,
        ),
        currencyCode: IslamicConstants.defaultCurrencyForCountry(
          location.countryCode,
        ),
      );
    }
    await _persist(next);
  }

  Future<void> completeOnboarding() async {
    await _persist(settings.value.copyWith(onboardingComplete: true));
  }

  Future<void> resetOnboarding() async {
    await _persist(settings.value.copyWith(onboardingComplete: false));
  }
}
