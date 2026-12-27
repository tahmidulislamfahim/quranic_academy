import 'dart:async';
import 'package:get/get.dart';
import '../core/constants/islamic_constants.dart';
import '../core/utils/number_formatter.dart';
import '../data/engines/hijri_engine.dart';
import '../data/engines/prayer_calculation_engine.dart';
import '../data/engines/qibla_engine.dart';
import '../data/models/app_settings.dart';
import '../data/models/prayer_models.dart';
import '../features/settings/settings_controller.dart';
import '../services/api_service.dart';
import '../services/zakat_service.dart';

class HomeController extends GetxController {
  final SettingsController _settingsCtrl = Get.find<SettingsController>();

  final RxBool loading = false.obs;
  final Rxn<DailyPrayerSchedule> schedule = Rxn<DailyPrayerSchedule>();
  final Rxn<HijriDateInfo> hijriInfo = Rxn<HijriDateInfo>();
  final Rxn<QiblaInfo> qiblaInfo = Rxn<QiblaInfo>();
  final Rxn<NisabSnapshot> nisabSnapshot = Rxn<NisabSnapshot>();
  final Rxn<FastingApiInfo> fastingSupplemental = Rxn<FastingApiInfo>();
  final Rx<DateTime> now = DateTime.now().obs;

  Timer? _clockTimer;
  Worker? _settingsWorker;

  AppSettings get currentSettings => _settingsCtrl.settings.value;

  UserLocationConfig get activeLocation =>
      currentSettings.savedLocation ??
      UserLocationConfig.fromPreset(
        IslamicConstants.presetCities.first,
        lang: currentSettings.languageCode,
      );

  bool get hasConfiguredLocation => currentSettings.savedLocation != null;

  @override
  void onInit() {
    super.onInit();
    recalculateLocal();
    refreshRemoteSupplemental();

    _settingsWorker = ever<AppSettings>(_settingsCtrl.settings, (_) {
      recalculateLocal();
      refreshRemoteSupplemental();
    });

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = DateTime.now();
      final prev = now.value;
      now.value = current;
      if (current.day != prev.day ||
          current.month != prev.month ||
          current.year != prev.year) {
        recalculateLocal();
      }
    });
  }

  @override
  void onClose() {
    _clockTimer?.cancel();
    _settingsWorker?.dispose();
    super.onClose();
  }

  /// Instant, 100% deterministic offline calculation of prayer times, Qibla, and Hijri.
  void recalculateLocal() {
    final s = currentSettings;
    final loc = activeLocation;
    final today = DateTime.now();

    schedule.value = PrayerCalculationEngine.calculateForDate(
      date: today,
      latitude: loc.latitude,
      longitude: loc.longitude,
      method: s.calcMethod,
      madhab: s.madhab,
      highLatRule: s.highLatRule,
      adjustments: s.minuteAdjustments,
    );

    hijriInfo.value = HijriEngine.fromGregorian(
      today,
      adjustmentDays: s.hijriAdjustmentDays,
    );

    qiblaInfo.value = QiblaEngine.calculate(
      latitude: loc.latitude,
      longitude: loc.longitude,
    );
  }

  /// Fetches non-blocking live Nisab rates and supplemental White Days dates.
  Future<void> refreshRemoteSupplemental() async {
    loading.value = true;
    try {
      final loc = activeLocation;
      final results = await Future.wait([
        ZakatService.getNisabSnapshot(currency: currentSettings.currencyCode),
        ApiService.fetchFastingSupplemental(loc.latitude, loc.longitude),
      ]);
      nisabSnapshot.value = results[0] as NisabSnapshot;
      fastingSupplemental.value = results[1] as FastingApiInfo?;
    } finally {
      loading.value = false;
    }
  }

  Future<void> loadAll() async {
    recalculateLocal();
    await refreshRemoteSupplemental();
  }

  String formattedCountdown() {
    final sched = schedule.value;
    if (sched == null) return '--:--:--';
    final next = sched.nextFardPrayer(now.value);
    final diff = next.time.difference(now.value);
    final safe = diff.isNegative ? Duration.zero : diff;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return NumberFormatter.localizeDigits(
      '$h:$m:$s',
      currentSettings.languageCode,
    );
  }
}
