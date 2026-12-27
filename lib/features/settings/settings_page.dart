import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/islamic_constants.dart';
import '../../data/models/prayer_models.dart';
import '../about/attribution_page.dart';
import '../notifications/notification_settings_page.dart';
import '../onboarding/onboarding_page.dart';
import 'location_picker_sheet.dart';
import 'settings_controller.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text('nav_settings'.tr)),
      body: Obx(() {
        final s = ctrl.settings.value;
        final lang = s.languageCode;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Location & Notifications section
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(
                      s.savedLocation?.label ?? 'location_not_set'.tr,
                    ),
                    subtitle: s.savedLocation != null
                        ? Text(
                            '${s.savedLocation!.latitude.toStringAsFixed(4)}°, ${s.savedLocation!.longitude.toStringAsFixed(4)}°',
                          )
                        : null,
                    trailing: TextButton(
                      onPressed: () => LocationPickerSheet.show(context),
                      child: Text('change_location'.tr),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: Text('notif_title'.tr),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const NotificationSettingsPage()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Language & Theme
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'settings_language'.tr,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'bn', label: Text('বাংলা')),
                        ButtonSegment(value: 'en', label: Text('English')),
                      ],
                      selected: {s.languageCode},
                      onSelectionChanged: (set) => ctrl.setLanguage(set.first),
                    ),
                    const Divider(height: 24),
                    Text(
                      'settings_theme'.tr,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('theme_system'.tr),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('theme_light'.tr),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('theme_dark'.tr),
                        ),
                      ],
                      selected: {s.themeMode},
                      onSelectionChanged: (set) => ctrl.setThemeMode(set.first),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('settings_24h'.tr),
                      value: s.use24HourFormat,
                      onChanged: ctrl.setUse24Hour,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Fiqh & Calculation Settings
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'settings_fiqh'.tr,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'calc_method'.tr,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<PrayerCalcMethodId>(
                      initialValue: s.calcMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: PrayerCalcMethodId.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(
                                m.label(lang),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) ctrl.setCalcMethod(v);
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'asr_madhab'.tr,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<AsrJurisprudence>(
                      initialValue: s.madhab,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: AsrJurisprudence.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(
                                m.label(lang),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) ctrl.setMadhab(v);
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'high_lat_rule'.tr,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<HighLatRuleId>(
                      initialValue: s.highLatRule,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: HighLatRuleId.values
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r.label(lang)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) ctrl.setHighLatRule(v);
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'hijri_adjustment'.tr,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        Text(
                          '${s.hijriAdjustmentDays >= 0 ? '+${s.hijriAdjustmentDays}' : s.hijriAdjustmentDays} ${lang == 'bn' ? 'দিন' : 'day(s)'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    Slider(
                      value: s.hijriAdjustmentDays.toDouble(),
                      min: -2,
                      max: 2,
                      divisions: 4,
                      onChanged: (v) => ctrl.setHijriAdjustment(v.round()),
                    ),
                    Text(
                      'hijri_disclaimer'.tr,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Divider(height: 24),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text('minute_adjustments'.tr),
                      children: [
                        _offsetRow(
                          context,
                          ObligatoryPrayer.fajr.label(lang),
                          s.minuteAdjustments.fajr,
                          (v) => ctrl.setMinuteAdjustments(
                            s.minuteAdjustments.copyWith(fajr: v),
                          ),
                        ),
                        _offsetRow(
                          context,
                          ObligatoryPrayer.sunrise.label(lang),
                          s.minuteAdjustments.sunrise,
                          (v) => ctrl.setMinuteAdjustments(
                            s.minuteAdjustments.copyWith(sunrise: v),
                          ),
                        ),
                        _offsetRow(
                          context,
                          ObligatoryPrayer.dhuhr.label(lang),
                          s.minuteAdjustments.dhuhr,
                          (v) => ctrl.setMinuteAdjustments(
                            s.minuteAdjustments.copyWith(dhuhr: v),
                          ),
                        ),
                        _offsetRow(
                          context,
                          ObligatoryPrayer.asr.label(lang),
                          s.minuteAdjustments.asr,
                          (v) => ctrl.setMinuteAdjustments(
                            s.minuteAdjustments.copyWith(asr: v),
                          ),
                        ),
                        _offsetRow(
                          context,
                          ObligatoryPrayer.maghrib.label(lang),
                          s.minuteAdjustments.maghrib,
                          (v) => ctrl.setMinuteAdjustments(
                            s.minuteAdjustments.copyWith(maghrib: v),
                          ),
                        ),
                        _offsetRow(
                          context,
                          ObligatoryPrayer.isha.label(lang),
                          s.minuteAdjustments.isha,
                          (v) => ctrl.setMinuteAdjustments(
                            s.minuteAdjustments.copyWith(isha: v),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Zakat Currency
            Card(
              child: ListTile(
                leading: const Icon(Icons.currency_exchange),
                title: Text('settings_currency'.tr),
                trailing: DropdownButton<String>(
                  value: IslamicConstants.supportedCurrencies.contains(
                        s.currencyCode,
                      )
                      ? s.currencyCode
                      : 'BDT',
                  underline: const SizedBox.shrink(),
                  items: IslamicConstants.supportedCurrencies
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) ctrl.setCurrency(v);
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Attribution & Feedback
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.verified_outlined),
                    title: Text('about_attribution'.tr),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.to(() => const AttributionPage()),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.bug_report_outlined),
                    title: Text(
                      lang == 'bn'
                          ? 'তথ্যগত ত্রুটি রিপোর্ট করুন'
                          : 'Report a Content or Time Issue',
                    ),
                    onTap: () async {
                      final mail = Uri.parse(
                        'mailto:tahmidulislamfahim@gmail.com?subject=Quranic%20Academy%20Accuracy%20Report',
                      );
                      await launchUrl(mail);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.restart_alt),
                    title: Text('reset_onboarding'.tr),
                    onTap: () async {
                      await ctrl.resetOnboarding();
                      Get.offAll(() => const OnboardingPage());
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        );
      }),
    );
  }

  Widget _offsetRow(
    BuildContext context,
    String label,
    int current,
    ValueChanged<int> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Row(
            children: [
              IconButton(
                onPressed: current > -10 ? () => onChanged(current - 1) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  current >= 0 ? '+$current m' : '$current m',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: current < 10 ? () => onChanged(current + 1) : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
