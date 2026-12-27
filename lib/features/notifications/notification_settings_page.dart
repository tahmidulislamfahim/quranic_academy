import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/home_controller.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/models/notification_preferences.dart';
import '../../data/models/prayer_models.dart';
import '../../services/notification_service.dart';
import '../settings/settings_controller.dart';

class NotificationSettingsController extends GetxController {
  final NotificationService service;
  NotificationSettingsController({NotificationService? notificationService})
    : service = notificationService ?? NotificationService();

  final Rx<NotificationPreferences> prefs =
      const NotificationPreferences().obs;
  final RxInt scheduledCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _loadAndSync();
  }

  Future<void> _loadAndSync() async {
    prefs.value = await service.loadPreferences();
    if (prefs.value.masterEnabled) {
      await _applySchedule();
    }
  }

  Future<void> updatePrefs(NotificationPreferences next) async {
    if (next.masterEnabled && !prefs.value.masterEnabled) {
      final granted = await service.requestPermissions();
      if (!granted) {
        Get.snackbar(
          'Notifications',
          'Please allow notification permission in device settings.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    }
    prefs.value = next;
    await service.savePreferences(next);
    await _applySchedule();
  }

  Future<void> _applySchedule() async {
    final homeCtrl = Get.find<HomeController>();
    final settingsCtrl = Get.find<SettingsController>();
    final loc = homeCtrl.activeLocation;
    scheduledCount.value = await service.rescheduleRollingWindow(
      latitude: loc.latitude,
      longitude: loc.longitude,
      appSettings: settingsCtrl.settings.value,
      notifPrefs: prefs.value,
    );
  }
}

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<NotificationSettingsController>()
        ? Get.find<NotificationSettingsController>()
        : Get.put(NotificationSettingsController(), permanent: true);
    final settingsCtrl = Get.find<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text('notif_title'.tr)),
      body: Obx(() {
        final p = ctrl.prefs.value;
        final lang = settingsCtrl.lang;
        final bn = lang == 'bn';

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: SwitchListTile(
                title: Text(
                  'notif_master'.tr,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  p.masterEnabled
                      ? '${NumberFormatter.localizeDigits(ctrl.scheduledCount.value.toString(), lang)} ${'notif_scheduled_count'.tr}'
                      : 'notif_master_sub'.tr,
                ),
                value: p.masterEnabled,
                onChanged: (v) => ctrl.updatePrefs(
                  p.copyWith(masterEnabled: v),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 5 Daily Prayers
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text(ObligatoryPrayer.fajr.label(lang)),
                      value: p.fajrEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(p.copyWith(fajrEnabled: v))
                          : null,
                    ),
                    SwitchListTile(
                      title: Text(ObligatoryPrayer.dhuhr.label(lang)),
                      value: p.dhuhrEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(p.copyWith(dhuhrEnabled: v))
                          : null,
                    ),
                    SwitchListTile(
                      title: Text(ObligatoryPrayer.asr.label(lang)),
                      value: p.asrEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(p.copyWith(asrEnabled: v))
                          : null,
                    ),
                    SwitchListTile(
                      title: Text(ObligatoryPrayer.maghrib.label(lang)),
                      value: p.maghribEnabled,
                      onChanged: p.masterEnabled
                          ? (v) =>
                                ctrl.updatePrefs(p.copyWith(maghribEnabled: v))
                          : null,
                    ),
                    SwitchListTile(
                      title: Text(ObligatoryPrayer.isha.label(lang)),
                      value: p.ishaEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(p.copyWith(ishaEnabled: v))
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Pre-reminder & Sehri / Iftar / Jumu'ah
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'notif_pre_reminder'.tr,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: 0,
                          label: Text(bn ? 'বন্ধ' : 'Off'),
                        ),
                        ButtonSegment(
                          value: 10,
                          label: Text(bn ? '১০ মি.' : '10m'),
                        ),
                        ButtonSegment(
                          value: 15,
                          label: Text(bn ? '১৫ মি.' : '15m'),
                        ),
                        ButtonSegment(
                          value: 20,
                          label: Text(bn ? '২০ মি.' : '20m'),
                        ),
                      ],
                      selected: {p.preReminderMinutes},
                      onSelectionChanged: p.masterEnabled
                          ? (s) => ctrl.updatePrefs(
                              p.copyWith(preReminderMinutes: s.first),
                            )
                          : null,
                    ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('notif_sehri'.tr),
                      subtitle: Text(
                        bn
                            ? 'ফজরের ৩০ মিনিট পূর্বে সতর্কবার্তা'
                            : '30 minutes before Fajr begins',
                      ),
                      value: p.sehriAlarmEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(
                              p.copyWith(sehriAlarmEnabled: v),
                            )
                          : null,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('notif_iftar'.tr),
                      value: p.iftarAlarmEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(
                              p.copyWith(iftarAlarmEnabled: v),
                            )
                          : null,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('notif_jumuah'.tr),
                      value: p.jumuahReminderEnabled,
                      onChanged: p.masterEnabled
                          ? (v) => ctrl.updatePrefs(
                              p.copyWith(jumuahReminderEnabled: v),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Battery Optimization Note + Test Trigger
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.amber.withValues(alpha: 0.12),
              ),
              child: Text(
                'notif_battery_tip'.tr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                await ctrl.service.requestPermissions();
                await ctrl.service.sendTestNotification(lang);
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text('notif_test_btn'.tr),
            ),
          ],
        );
      }),
    );
  }
}
