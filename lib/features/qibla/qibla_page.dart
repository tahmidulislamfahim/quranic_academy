import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/home_controller.dart';
import '../../core/utils/number_formatter.dart';
import '../settings/location_picker_sheet.dart';
import '../settings/settings_controller.dart';
import 'widgets/qibla_compass_widget.dart';

class QiblaPage extends StatelessWidget {
  const QiblaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final homeCtrl = Get.find<HomeController>();
    final settingsCtrl = Get.find<SettingsController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('qibla_compass'.tr),
        actions: [
          IconButton(
            onPressed: () => LocationPickerSheet.show(context),
            icon: const Icon(Icons.edit_location_alt_outlined),
            tooltip: 'change_location'.tr,
          ),
        ],
      ),
      body: Obx(() {
        final info = homeCtrl.qiblaInfo.value;
        final lang = settingsCtrl.lang;
        final loc = homeCtrl.activeLocation;

        if (info == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final degStr = NumberFormatter.localizeDigits(
          info.bearingFromTrueNorth.toStringAsFixed(2),
          lang,
        );
        final distStr = NumberFormatter.localizeDigits(
          info.distanceKm.toStringAsFixed(0),
          lang,
        );
        final declStr = NumberFormatter.localizeDigits(
          '${info.magneticDeclinationDeg >= 0 ? '+' : ''}${info.magneticDeclinationDeg.toStringAsFixed(1)}°',
          lang,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
              // Active Location chip
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => LocationPickerSheet.show(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          loc.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              QiblaCompassWidget(qiblaInfo: info, maxSize: 310),
              const SizedBox(height: 24),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _statRow(
                        context,
                        'qibla_direction'.tr,
                        '$degStr° (${info.cardinal}) • ${'from_true_north'.tr}',
                      ),
                      const Divider(height: 20),
                      _statRow(
                        context,
                        'distance_to_kaaba'.tr,
                        '$distStr ${lang == 'bn' ? 'কি.মি.' : 'km'}',
                      ),
                      const Divider(height: 20),
                      _statRow(context, 'magnetic_declination'.tr, declStr),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Theme.of(
                    context,
                  ).colorScheme.secondary.withValues(alpha: 0.12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.screen_rotation_alt, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'qibla_calibrate_hint'.tr,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ),
        );
      }),
    );
  }

  Widget _statRow(BuildContext context, String k, String v) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(k, style: Theme.of(context).textTheme.bodyMedium)),
        const SizedBox(width: 12),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
