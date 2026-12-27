import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/home_controller.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/engines/hijri_engine.dart';
import '../../data/engines/prayer_calculation_engine.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';

class RamadanFastingPage extends StatefulWidget {
  const RamadanFastingPage({super.key});

  @override
  State<RamadanFastingPage> createState() => _RamadanFastingPageState();
}

class _RamadanFastingPageState extends State<RamadanFastingPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  /// Scans up to 385 days forward from today to collect the upcoming/active
  /// 29–30 days of Hijri month 9 (Ramadan) with user's moon-sighting adjustment.
  List<({DateTime greg, HijriDateInfo hijri})> _computeUpcomingRamadanDays(
    int hijriAdjust,
  ) {
    final today = DateTime.now();
    final base = DateTime(today.year, today.month, today.day);
    final ramadanDays = <({DateTime greg, HijriDateInfo hijri})>[];
    bool started = false;

    // If currently in Ramadan, step back to 1 Ramadan first
    var cursor = base;
    final todayH = HijriEngine.fromGregorian(cursor, adjustmentDays: hijriAdjust);
    if (todayH.month == 9) {
      cursor = cursor.subtract(Duration(days: todayH.day + 2));
    }

    for (int i = 0; i < 385; i++) {
      final d = cursor.add(Duration(days: i));
      final h = HijriEngine.fromGregorian(d, adjustmentDays: hijriAdjust);
      if (h.month == 9) {
        started = true;
        ramadanDays.add((greg: d, hijri: h));
      } else if (started) {
        break;
      }
    }
    return ramadanDays;
  }

  /// Next 30 days highlighting Sunnah White Days (13, 14, 15 Hijri) and Mondays/Thursdays.
  List<({DateTime greg, HijriDateInfo hijri, String? sunnahTag})>
  _computeSunnahFastingDays(int hijriAdjust, String lang) {
    final bn = lang == 'bn';
    final today = DateTime.now();
    final base = DateTime(today.year, today.month, today.day);
    final list = <({DateTime greg, HijriDateInfo hijri, String? sunnahTag})>[];

    for (int i = 0; i < 35; i++) {
      final d = base.add(Duration(days: i));
      final h = HijriEngine.fromGregorian(d, adjustmentDays: hijriAdjust);
      final tags = <String>[];
      if (h.isWhiteDay) {
        tags.add(bn ? 'আইয়ামে বীয (${NumberFormatter.localizeDigits(h.day.toString(), lang)})' : 'White Day (${h.day}th)');
      }
      if (d.weekday == DateTime.monday) {
        tags.add(bn ? 'সোমবার সুন্নাহ রোযা' : 'Monday Sunnah');
      } else if (d.weekday == DateTime.thursday) {
        tags.add(bn ? 'বৃহস্পতিবার সুন্নাহ রোযা' : 'Thursday Sunnah');
      }
      if (h.month == 1 && h.day == 10) {
        tags.add(bn ? 'আশুরা' : 'Ashura');
      }
      if (h.month == 12 && h.day == 9) {
        tags.add(bn ? 'আরাফাহ দিবস' : 'Day of Arafah');
      }
      if (tags.isNotEmpty) {
        list.add((greg: d, hijri: h, sunnahTag: tags.join(' • ')));
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final homeCtrl = Get.find<HomeController>();
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final s = settingsCtrl.settings.value;
      final lang = s.languageCode;
      final bn = lang == 'bn';
      final loc = homeCtrl.activeLocation;
      final ramadanDays = _computeUpcomingRamadanDays(s.hijriAdjustmentDays);
      final sunnahDays = _computeSunnahFastingDays(
        s.hijriAdjustmentDays,
        lang,
      );

      return Scaffold(
        appBar: AppBar(
          title: Text('ramadan_fasting_title'.tr),
          bottom: TabBar(
            controller: _tabCtrl,
            tabs: [
              Tab(text: bn ? 'রমজান ক্যালেন্ডার' : 'Ramadan 30-Day'),
              Tab(text: bn ? 'সুন্নাহ ও নফল সিয়াম' : 'Sunnah & White Days'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            // Tab 1: Full Ramadan 30-Day Sehri & Iftar
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: ramadanDays.length + 1,
              itemBuilder: (context, idx) {
                if (idx == 0) {
                  final first = ramadanDays.isNotEmpty ? ramadanDays.first : null;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [AppTheme.emeraldDeep, AppTheme.emeraldPrimary],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          first != null
                              ? '${bn ? "রমজান" : "Ramadan"} ${NumberFormatter.localizeDigits(first.hijri.year.toString(), lang)} • ${loc.label}'
                              : loc.label,
                          style: const TextStyle(
                            color: AppTheme.warmGold,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'hijri_disclaimer'.tr,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final entry = ramadanDays[idx - 1];
                final sched = PrayerCalculationEngine.calculateForDate(
                  date: entry.greg,
                  latitude: loc.latitude,
                  longitude: loc.longitude,
                  method: s.calcMethod,
                  madhab: s.madhab,
                  highLatRule: s.highLatRule,
                  adjustments: s.minuteAdjustments,
                );

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.12),
                      child: Text(
                        NumberFormatter.localizeDigits(
                          entry.hijri.day.toString(),
                          lang,
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      NumberFormatter.localizeDigits(
                        DateFormat('EEE, dd MMM yyyy').format(entry.greg),
                        lang,
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${'sehri_ends'.tr}: ${NumberFormatter.formatTime(sched.fajr, lang, use24h: s.use24HourFormat)}\n'
                      '${'iftar_starts'.tr}: ${NumberFormatter.formatTime(sched.maghrib, lang, use24h: s.use24HourFormat)}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),

            // Tab 2: Upcoming 35 days Sunnah Fasting (Mon/Thu + White Days 13-15)
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sunnahDays.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final item = sunnahDays[i];
                final sched = PrayerCalculationEngine.calculateForDate(
                  date: item.greg,
                  latitude: loc.latitude,
                  longitude: loc.longitude,
                  method: s.calcMethod,
                  madhab: s.madhab,
                  highLatRule: s.highLatRule,
                  adjustments: s.minuteAdjustments,
                );
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.brightness_3,
                      color: AppTheme.warmGold,
                    ),
                    title: Text(
                      item.sunnahTag ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${NumberFormatter.localizeDigits(DateFormat('EEE, dd MMM').format(item.greg), lang)} • ${item.hijri.format(lang)}\n'
                      '${bn ? "সাহরী শেষ" : "Sehri"}: ${NumberFormatter.formatTime(sched.fajr, lang, use24h: s.use24HourFormat)}  |  '
                      '${bn ? "ইফতার" : "Iftar"}: ${NumberFormatter.formatTime(sched.maghrib, lang, use24h: s.use24HourFormat)}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          ],
        ),
      );
    });
  }
}
