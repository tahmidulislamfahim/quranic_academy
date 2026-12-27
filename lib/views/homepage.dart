import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../controllers/home_controller.dart';
import '../core/constants/islamic_constants.dart';
import '../core/constants/quran_metadata.dart';
import '../core/utils/number_formatter.dart';
import '../data/models/prayer_models.dart';
import '../data/models/quran_models.dart';
import '../data/models/hadith_models.dart';
import '../features/about/attribution_page.dart';
import '../features/hadith/hadith_controller.dart';
import '../features/hadith/hadith_detail_page.dart';
import '../features/notifications/notification_settings_page.dart';
import '../features/prayer/monthly_timetable_page.dart';
import '../features/qibla/qibla_page.dart';
import '../features/quran/quran_controller.dart';
import '../features/quran/surah_reader_page.dart';
import '../features/settings/location_picker_sheet.dart';
import '../features/settings/settings_controller.dart';
import '../features/tasbih/tasbih_page.dart';
import '../features/zakat/zakat_calculator_page.dart';
import '../theme/app_theme.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HomeController>();
    final settingsCtrl = Get.find<SettingsController>();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.emeraldPrimary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.mosque_outlined,
                size: 20,
                color: AppTheme.emeraldPrimary,
              ),
            ),
            const SizedBox(width: 10),
            Text('app_title'.tr),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Get.to(() => const NotificationSettingsPage()),
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'notif_title'.tr,
          ),
          IconButton(
            onPressed: () => LocationPickerSheet.show(context),
            icon: const Icon(Icons.location_on_outlined),
            tooltip: 'change_location'.tr,
          ),
          IconButton(
            onPressed: ctrl.loadAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ctrl.loadAll,
        child: Obx(() {
          final sched = ctrl.schedule.value;
          final hijri = ctrl.hijriInfo.value;
          final qibla = ctrl.qiblaInfo.value;
          final nisab = ctrl.nisabSnapshot.value;
          final now = ctrl.now.value;
          final s = settingsCtrl.settings.value;
          final lang = s.languageCode;
          final use24 = s.use24HourFormat;

          if (sched == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final currentPrayer = sched.currentFardPrayer(now);
          final nextInfo = sched.nextFardPrayer(now);
          final activeProhibited = sched.activeProhibitedWindow(now);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // 1. Hero Prayer & Hijri Card
              _buildHeroCard(
                context: context,
                ctrl: ctrl,
                sched: sched,
                currentPrayer: currentPrayer,
                nextPrayer: nextInfo.prayer,
                nextTime: nextInfo.time,
                hijriText: hijri?.format(lang) ?? '',
                gregText: NumberFormatter.localizeDigits(
                  DateFormat('EEE, d MMM yyyy').format(now),
                  lang,
                ),
                locationLabel: ctrl.activeLocation.label,
                lang: lang,
                use24: use24,
              ),

              if (activeProhibited != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${'prohibited_active_banner'.tr} (${activeProhibited.label(lang)})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // 2. Quick Worship Actions Grid
              _buildQuickActions(context, qibla?.bearingFromTrueNorth, lang),

              // 2b. Continue Reading & Ayah of the Day (Phase 3)
              if (Get.isRegistered<QuranController>())
                _buildQuranHomeSection(
                  context,
                  Get.find<QuranController>(),
                  lang,
                ),

              // 2c. Hadith of the Day (Phase 4)
              if (Get.isRegistered<HadithController>())
                _buildHadithHomeSection(
                  context,
                  Get.find<HadithController>(),
                  lang,
                ),

              const SizedBox(height: 16),

              // 3. Ordered Prayer Schedule Card (fixes B1, B2, B6, B9)
              _buildPrayerScheduleCard(
                context: context,
                sched: sched,
                currentPrayer: currentPrayer,
                nextPrayer: nextInfo.prayer,
                lang: lang,
                use24: use24,
                madhabLabel: s.madhab.label(lang),
                methodLabel: s.calcMethod.label(lang),
              ),

              const SizedBox(height: 16),

              // 4. Sehri, Iftar & White Days Card (fixes B5)
              _buildFastingCard(
                context: context,
                sched: sched,
                isWhiteDay: hijri?.isWhiteDay ?? false,
                whiteDaysMap: ctrl.fastingSupplemental.value?.whiteDays ?? {},
                lang: lang,
                use24: use24,
              ),

              const SizedBox(height: 16),

              // 5. Prohibited Windows Card
              _buildProhibitedCard(context, sched, lang, use24),

              const SizedBox(height: 16),

              // 6. Zakat & Classical Nisab Card (fixes B8)
              _buildZakatSummaryCard(context, nisab, lang, s.currencyCode),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildHeroCard({
    required BuildContext context,
    required HomeController ctrl,
    required DailyPrayerSchedule sched,
    required ObligatoryPrayer? currentPrayer,
    required ObligatoryPrayer nextPrayer,
    required DateTime nextTime,
    required String hijriText,
    required String gregText,
    required String locationLabel,
    required String lang,
    required bool use24,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.emeraldPrimary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Location & Hijri Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: InkWell(
                  onTap: () => LocationPickerSheet.show(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: AppTheme.warmGold,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            locationLabel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hijriText,
                    style: const TextStyle(
                      color: AppTheme.warmGold,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    gregText,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Next Prayer & Live Countdown
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${'next_prayer'.tr} • ${NumberFormatter.formatTime(nextTime, lang, use24h: use24)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          nextPrayer.label(lang),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          nextPrayer.arabicLabel(),
                          style: AppTheme.arabicStyle(
                            fontSize: 22,
                            color: AppTheme.warmGold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'remaining'.tr,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    ctrl.formattedCountdown(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_filled,
                  size: 15,
                  color: AppTheme.warmGold,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentPrayer != null
                        ? '${'current_prayer'.tr}: ${currentPrayer.label(lang)}'
                        : 'post_sunrise_gap'.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(
    BuildContext context,
    double? qiblaDeg,
    String lang,
  ) {
    final actions = [
      (
        icon: Icons.explore_outlined,
        title: 'qibla_compass'.tr,
        sub: qiblaDeg != null
            ? '${NumberFormatter.localizeDigits(qiblaDeg.toStringAsFixed(0), lang)}°'
            : '',
        onTap: () => Get.to(() => const QiblaPage()),
      ),
      (
        icon: Icons.calculate_outlined,
        title: 'zakat_calculator'.tr,
        sub: '2.5%',
        onTap: () => Get.to(() => const ZakatCalculatorPage()),
      ),
      (
        icon: Icons.calendar_month_outlined,
        title: 'monthly_timetable'.tr,
        sub: lang == 'bn' ? '৩০ দিন' : '30 Days',
        onTap: () => Get.to(() => const MonthlyTimetablePage()),
      ),
      (
        icon: Icons.touch_app_outlined,
        title: 'tasbih_counter'.tr,
        sub: lang == 'bn' ? 'যিকির' : 'Dhikr',
        onTap: () => Get.to(() => const TasbihPage()),
      ),
    ];

    return Row(
      children: actions.map((a) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: a.onTap,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 6,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        a.icon,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (a.sub.isNotEmpty)
                        Text(
                          a.sub,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontSize: 11),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPrayerScheduleCard({
    required BuildContext context,
    required DailyPrayerSchedule sched,
    required ObligatoryPrayer? currentPrayer,
    required ObligatoryPrayer nextPrayer,
    required String lang,
    required bool use24,
    required String madhabLabel,
    required String methodLabel,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'prayer_times'.tr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(
                  onPressed: () => Get.to(() => const MonthlyTimetablePage()),
                  child: Text('monthly_timetable'.tr),
                ),
              ],
            ),
            Text(
              '$methodLabel • $madhabLabel',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),

            ...ObligatoryPrayer.values.map((p) {
              final dt = sched.timeFor(p);
              final isCurrent = p.isFardPrayer && currentPrayer == p;
              final isNext = p.isFardPrayer && nextPrayer == p && !isCurrent;
              final isSunrise = p == ObligatoryPrayer.sunrise;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: isCurrent
                      ? scheme.primary.withValues(alpha: 0.14)
                      : isNext
                      ? AppTheme.warmGold.withValues(alpha: 0.12)
                      : Colors.grey.withValues(alpha: 0.05),
                  border: isCurrent
                      ? Border.all(color: scheme.primary, width: 1.5)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      isSunrise
                          ? Icons.wb_twilight
                          : isCurrent
                          ? Icons.radio_button_checked
                          : Icons.schedule,
                      size: 18,
                      color: isSunrise
                          ? Colors.amber.shade700
                          : isCurrent
                          ? scheme.primary
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.label(lang),
                            style: TextStyle(
                              fontWeight: isCurrent || isNext
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          if (isSunrise)
                            Text(
                              'not_a_prayer_time'.tr,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontSize: 11),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      NumberFormatter.formatTime(dt, lang, use24h: use24),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: isCurrent ? scheme.primary : null,
                      ),
                    ),
                  ],
                ),
              );
            }),

            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                'night_and_extra_times'.tr,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              children: [
                _kvRow(
                  context,
                  'imsak_precaution'.tr,
                  NumberFormatter.formatTime(sched.imsak, lang, use24h: use24),
                ),
                _kvRow(
                  context,
                  'middle_of_night'.tr,
                  NumberFormatter.formatTime(
                    sched.middleOfTheNight,
                    lang,
                    use24h: use24,
                  ),
                ),
                _kvRow(
                  context,
                  'last_third_night'.tr,
                  NumberFormatter.formatTime(
                    sched.lastThirdOfTheNight,
                    lang,
                    use24h: use24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'hijri_disclaimer'.tr,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFastingCard({
    required BuildContext context,
    required DailyPrayerSchedule sched,
    required bool isWhiteDay,
    required Map<String, String> whiteDaysMap,
    required String lang,
    required bool use24,
  }) {
    final dur = sched.fastingDuration;
    final durStr = NumberFormatter.localizeDigits(
      '${dur.inHours}h ${dur.inMinutes % 60}m',
      lang,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'fasting_today'.tr,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _highlightBox(
                    context,
                    label: 'sehri_ends'.tr,
                    value: NumberFormatter.formatTime(
                      sched.fajr,
                      lang,
                      use24h: use24,
                    ),
                    icon: Icons.nightlight_round,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _highlightBox(
                    context,
                    label: 'iftar_starts'.tr,
                    value: NumberFormatter.formatTime(
                      sched.maghrib,
                      lang,
                      use24h: use24,
                    ),
                    icon: Icons.wb_twilight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _kvRow(context, 'fasting_duration'.tr, durStr),
            _kvRow(
              context,
              'imsak_precaution'.tr,
              NumberFormatter.formatTime(sched.imsak, lang, use24h: use24),
            ),
            if (isWhiteDay) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.emeraldPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.brightness_3,
                      size: 16,
                      color: AppTheme.emeraldPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'today_is_white_day'.tr,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (whiteDaysMap.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                '${'white_days'.tr}: ${whiteDaysMap.entries.map((e) => '${e.key}: ${NumberFormatter.localizeDigits(e.value, lang)}').join(' • ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProhibitedCard(
    BuildContext context,
    DailyPrayerSchedule sched,
    String lang,
    bool use24,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'prohibited_times'.tr,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ...sched.prohibitedWindows.map((w) {
              final range =
                  '${NumberFormatter.formatTime(w.start, lang, use24h: use24)} – ${NumberFormatter.formatTime(w.end, lang, use24h: use24)}';
              return _kvRow(context, w.label(lang), range);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildZakatSummaryCard(
    BuildContext context,
    NisabSnapshot? snap,
    String lang,
    String currency,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'zakat_and_nisab'.tr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  onPressed: () => Get.to(() => const AttributionPage()),
                  icon: const Icon(Icons.info_outline, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (snap != null && snap.hasMarketPrices) ...[
              _kvRow(
                context,
                'silver_nisab'.tr,
                NumberFormatter.formatCurrency(
                  snap.silverNisabAmount!,
                  currencyCode: snap.currency,
                  localeCode: lang,
                ),
              ),
              _kvRow(
                context,
                'gold_nisab'.tr,
                NumberFormatter.formatCurrency(
                  snap.goldNisabAmount!,
                  currencyCode: snap.currency,
                  localeCode: lang,
                ),
              ),
              if (snap.updatedAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${'market_updated_at'.tr} ${DateFormat.yMMMd().add_jm().format(snap.updatedAt!.toLocal())}${snap.isFromCache ? ' (cached)' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ] else ...[
              _kvRow(context, 'silver_nisab'.tr, '612.36 g (52.5 Bhori)'),
              _kvRow(context, 'gold_nisab'.tr, '87.48 g (7.5 Bhori)'),
              const SizedBox(height: 4),
              Text(
                'offline_weights_note'.tr,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () => Get.to(() => const ZakatCalculatorPage()),
                icon: const Icon(Icons.calculate_outlined),
                label: Text('open_calculator'.tr),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _highlightBox(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _kvRow(BuildContext context, String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(k, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: 10),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildQuranHomeSection(
    BuildContext context,
    QuranController quranCtrl,
    String lang,
  ) {
    return Obx(() {
      final last = quranCtrl.lastRead.value;
      final aotd = quranCtrl.ayahOfTheDay.value;
      if (last == null && aotd == null) return const SizedBox.shrink();

      return Column(
        children: [
          if (last != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.menu_book,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: Text(
                  'quran_continue_reading'.tr,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                subtitle: Text(
                  '${QuranMetadata.getSurah(last.surah).displayName(lang)} • ${'quran_ayahs_label'.tr} ${NumberFormatter.localizeDigits(last.ayah.toString(), lang)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.to(
                  () => SurahReaderPage(
                    surahNumber: last.surah,
                    initialAyah: last.ayah,
                  ),
                ),
              ),
            ),
          ],
          if (aotd != null) ...[
            const SizedBox(height: 16),
            _buildAyahOfTheDayCard(context, aotd, quranCtrl, lang),
          ],
        ],
      );
    });
  }

  Widget _buildAyahOfTheDayCard(
    BuildContext context,
    QuranAyah ayah,
    QuranController quranCtrl,
    String lang,
  ) {
    final meta = QuranMetadata.getSurah(ayah.surah);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Get.to(
          () => SurahReaderPage(
            surahNumber: ayah.surah,
            initialAyah: ayah.ayah,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 18,
                        color: AppTheme.warmGold,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'quran_ayah_of_day'.tr,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  Text(
                    '${meta.displayName(lang)} ${NumberFormatter.localizeDigits('${ayah.surah}:${ayah.ayah}', lang)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ayah.arabicUthmani,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: AppTheme.arabicStyle(fontSize: 23),
              ),
              const SizedBox(height: 10),
              Text(
                ayah.translation,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.55),
              ),
              const SizedBox(height: 8),
              Text(
                '${quranCtrl.activeEdition.displayTitle(lang)} • QuranEnc.com',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHadithHomeSection(
    BuildContext context,
    HadithController hadithCtrl,
    String lang,
  ) {
    return Obx(() {
      final hotd = hadithCtrl.hadithOfTheDay.value;
      if (hotd == null) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: _buildHadithOfTheDayCard(context, hotd, lang),
      );
    });
  }

  Widget _buildHadithOfTheDayCard(
    BuildContext context,
    HadithDetail d,
    String lang,
  ) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Get.to(() => HadithDetailPage(hadithId: d.id)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: AppTheme.emeraldPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'hadith_of_day'.tr,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (d.grade.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.emeraldPrimary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        d.grade,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.emeraldPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                d.hadeethTranslation,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.55),
              ),
              const SizedBox(height: 8),
              Text(
                '${d.attribution} • HadeethEnc.com',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
