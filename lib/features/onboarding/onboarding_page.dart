import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/islamic_constants.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/engines/hijri_engine.dart';
import '../../data/models/app_settings.dart';
import '../../theme/app_theme.dart';
import '../settings/location_picker_sheet.dart';
import '../settings/settings_controller.dart';
import '../shell/main_shell_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = Get.find<SettingsController>();

    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final s = settingsCtrl.settings.value;
          final lang = s.languageCode;
          final hasLoc = s.savedLocation != null;

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header brand banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.warmGold.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.mosque_outlined,
                              color: AppTheme.warmGold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'onboard_welcome_title'.tr,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'onboard_welcome_desc'.tr,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Step indicator bar
                Row(
                  children: List.generate(3, (i) {
                    final active = i <= _step;
                    return Expanded(
                      child: Container(
                        height: 5,
                        margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: active
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.withValues(alpha: 0.25),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 22),

                Expanded(
                  child: SingleChildScrollView(
                    child: _buildStepBody(context, settingsCtrl, s, lang),
                  ),
                ),

                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_step > 0) ...[
                      OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: Text('back_btn'.tr),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: (_step == 1 && !hasLoc)
                            ? null
                            : () async {
                                if (_step < 2) {
                                  setState(() => _step++);
                                } else {
                                  await settingsCtrl.completeOnboarding();
                                  Get.offAll(() => const MainShellPage());
                                }
                              },
                        child: Text(
                          _step < 2 ? 'continue_btn'.tr : 'finish_setup'.tr,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepBody(
    BuildContext context,
    SettingsController ctrl,
    AppSettings s,
    String lang,
  ) {
    if (_step == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'onboard_step_lang'.tr,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _choiceTile(
            context: context,
            title: 'বাংলা (Bangla)',
            subtitle: 'বাংলা অনুবাদ, বাংলা সংখ্যা ও সালাতের নাম',
            selected: lang == 'bn',
            onTap: () => ctrl.setLanguage('bn'),
          ),
          const SizedBox(height: 12),
          _choiceTile(
            context: context,
            title: 'English',
            subtitle: 'English interface, numerals, and labels',
            selected: lang == 'en',
            onTap: () => ctrl.setLanguage('en'),
          ),
        ],
      );
    }

    if (_step == 1) {
      final loc = s.savedLocation;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'onboard_step_loc'.tr,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        loc != null
                            ? Icons.check_circle
                            : Icons.location_searching,
                        color: loc != null
                            ? Theme.of(context).colorScheme.primary
                            : Colors.orange,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          loc?.label ?? 'location_not_set'.tr,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (loc != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${loc.latitude.toStringAsFixed(4)}°, ${loc.longitude.toStringAsFixed(4)}° (${loc.mode == LocationMode.gps ? "GPS" : "Manual"})',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () => LocationPickerSheet.show(
                        context,
                        autoApplyRegionalDefaults: true,
                      ),
                      icon: const Icon(Icons.edit_location_alt_outlined),
                      label: Text(
                        loc == null
                            ? 'choose_city'.tr
                            : 'change_location'.tr,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: IslamicConstants.presetCities.take(8).map((city) {
              final isSelected =
                  loc != null &&
                  (loc.latitude - city.latitude).abs() < 0.01 &&
                  (loc.longitude - city.longitude).abs() < 0.01;
              return ChoiceChip(
                label: Text(lang == 'bn' ? city.nameBn : city.nameEn),
                selected: isSelected,
                onSelected: (_) => ctrl.setLocation(
                  UserLocationConfig.fromPreset(city, lang: lang),
                  autoApplyRegionalDefaults: true,
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    // Step 2: Fiqh & Calculation Method confirmation (Karachi + Hanafi pre-selected for BD)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'onboard_step_fiqh'.tr,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'onboard_fiqh_note'.tr,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Text(
          'asr_madhab'.tr,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...AsrJurisprudence.values.map((m) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _choiceTile(
              context: context,
              title: m.label(lang),
              selected: s.madhab == m,
              onTap: () => ctrl.setMadhab(m),
            ),
          );
        }),
        const SizedBox(height: 12),
        Text(
          'calc_method'.tr,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<PrayerCalcMethodId>(
          initialValue: s.calcMethod,
          isExpanded: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
          onChanged: (val) {
            if (val != null) ctrl.setCalcMethod(val);
          },
        ),
        const SizedBox(height: 16),
        Builder(
          builder: (context) {
            final previewHijri = HijriEngine.fromGregorian(
              DateTime.now(),
              adjustmentDays: s.hijriAdjustmentDays,
            ).format(lang);
            final adjText = NumberFormatter.localizeDigits(
              '${s.hijriAdjustmentDays >= 0 ? '+${s.hijriAdjustmentDays}' : s.hijriAdjustmentDays}',
              lang,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${'hijri_adjustment'.tr}: $adjText ${lang == 'bn' ? 'দিন' : 'day(s)'}',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  lang == 'bn'
                      ? 'আজকের হিজরি তারিখ: $previewHijri (বাংলাদেশে চাঁদ দেখা সাধারণত সৌদি আরবের চেয়ে ১ দিন পেছনে -১ থাকে)'
                      : "Today's Hijri preview: $previewHijri (South Asia moon-sighting is typically -1 day from Umm al-Qura)",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
        Slider(
          value: s.hijriAdjustmentDays.toDouble(),
          min: -2,
          max: 2,
          divisions: 4,
          label: '${s.hijriAdjustmentDays}',
          onChanged: (v) => ctrl.setHijriAdjustment(v.round()),
        ),
      ],
    );
  }

  Widget _choiceTile({
    required BuildContext context,
    required String title,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? scheme.primary
                : Colors.grey.withValues(alpha: 0.3),
            width: selected ? 2 : 1,
          ),
          color: selected ? scheme.primary.withValues(alpha: 0.08) : null,
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? scheme.primary : Colors.grey,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
