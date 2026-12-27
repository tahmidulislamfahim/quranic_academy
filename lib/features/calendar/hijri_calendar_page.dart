import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/engines/hijri_engine.dart';
import '../../theme/app_theme.dart';
import '../settings/settings_controller.dart';

class IslamicEventDefinition {
  final int hijriMonth;
  final int hijriDay;
  final String titleEn;
  final String titleBn;
  final String noteEn;
  final String noteBn;

  const IslamicEventDefinition({
    required this.hijriMonth,
    required this.hijriDay,
    required this.titleEn,
    required this.titleBn,
    required this.noteEn,
    required this.noteBn,
  });

  String title(String lang) => lang == 'bn' ? titleBn : titleEn;
  String note(String lang) => lang == 'bn' ? noteBn : noteEn;
}

class HijriCalendarPage extends StatefulWidget {
  const HijriCalendarPage({super.key});

  static const List<IslamicEventDefinition> authenticEvents = [
    IslamicEventDefinition(
      hijriMonth: 1,
      hijriDay: 1,
      titleEn: 'Islamic New Year (1 Muharram)',
      titleBn: 'হিজরি নববর্ষ (১ মুহাররম)',
      noteEn: 'Beginning of the sacred month of Muharram.',
      noteBn: 'সম্মানিত মুহাররম মাসের সূচনা।',
    ),
    IslamicEventDefinition(
      hijriMonth: 1,
      hijriDay: 10,
      titleEn: 'Day of Ashura (10 Muharram)',
      titleBn: 'পবিত্র আশুরা (১০ মুহাররম)',
      noteEn: 'Sunnah to fast on the 9th & 10th (or 10th & 11th) of Muharram (Sahih Muslim 1162).',
      noteBn: '৯ ও ১০ মুহাররম (অথবা ১০ ও ১১) রোযা রাখা সুন্নাহ (সহীহ মুসলিম ১১৬২)।',
    ),
    IslamicEventDefinition(
      hijriMonth: 9,
      hijriDay: 1,
      titleEn: 'Start of Blessed Ramadan',
      titleBn: 'পবিত্র মাহে রমজান শুরু',
      noteEn: 'Subject to official local crescent moon sighting.',
      noteBn: 'স্থানীয় চাঁদ দেখার ওপর নির্ভরশীল।',
    ),
    IslamicEventDefinition(
      hijriMonth: 9,
      hijriDay: 21,
      titleEn: 'Last Ten Nights of Ramadan (Seek Laylat al-Qadr)',
      titleBn: 'রমজানের শেষ দশক ও লাইলাতুল কদর অনুসন্ধান',
      noteEn: 'Seek Laylat al-Qadr in the odd nights of the last ten nights (Sahih al-Bukhari 2017).',
      noteBn: 'শেষ দশকের বিজোড় রাতগুলোতে লাইলাতুল কদর তালাশ করা সুন্নাহ (সহীহ বুখারী ২০১৭)।',
    ),
    IslamicEventDefinition(
      hijriMonth: 10,
      hijriDay: 1,
      titleEn: 'Eid al-Fitr (1 Shawwal)',
      titleBn: 'পবিত্র ঈদুল ফিতর (১ শাওয়াল)',
      noteEn: 'Day of celebration; fasting is prohibited on Eid day (Sahih al-Bukhari 1990).',
      noteBn: 'ঈদের দিন রোযা রাখা নিষিদ্ধ; এর পর শাওয়ালে ৬টি সুন্নাহ রোযা রয়েছে (সহীহ মুসলিম ১১৬৪)।',
    ),
    IslamicEventDefinition(
      hijriMonth: 12,
      hijriDay: 1,
      titleEn: 'First Ten Days of Dhu al-Hijjah',
      titleBn: 'যিলহজ্জ মাসের প্রথম দশকের আমল',
      noteEn: 'Most beloved days to Allah for righteous deeds (Sahih al-Bukhari 969).',
      noteBn: 'নেক আমলের জন্য আল্লাহর নিকট সর্বাধিক প্রিয় দশ দিন (সহীহ বুখারী ৯৬৯)।',
    ),
    IslamicEventDefinition(
      hijriMonth: 12,
      hijriDay: 9,
      titleEn: 'Day of Arafah (9 Dhu al-Hijjah)',
      titleBn: 'ইয়াওমুল আরাফাহ (৯ যিলহজ্জ)',
      noteEn: 'Fasting for non-pilgrims expiates two years of minor sins (Sahih Muslim 1162).',
      noteBn: 'হাজীদের বাইরে অন্যদের জন্য আরাফার রোযা দুই বছরের গুনাহ মাফের মাধ্যম (সহীহ মুসলিম ১১৬২)।',
    ),
    IslamicEventDefinition(
      hijriMonth: 12,
      hijriDay: 10,
      titleEn: 'Eid al-Adha (10 Dhu al-Hijjah)',
      titleBn: 'পবিত্র ঈদুল আযহা (১০ যিলহজ্জ)',
      noteEn: 'Day of Sacrifice & Takbir; fasting is prohibited on Eid & Tashriq days.',
      noteBn: 'কুরবানী ও তাকবীরের দিন; ঈদ ও আইয়ামে তাশরীকে রোযা রাখা নিষিদ্ধ।',
    ),
  ];

  @override
  State<HijriCalendarPage> createState() => _HijriCalendarPageState();
}

class _HijriCalendarPageState extends State<HijriCalendarPage> {
  late DateTime _focusedGregorianMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedGregorianMonth = DateTime(now.year, now.month, 1);
  }

  List<({IslamicEventDefinition event, DateTime greg, HijriDateInfo hijri})>
  _upcomingEvents(int adjustDays) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final found =
        <({IslamicEventDefinition event, DateTime greg, HijriDateInfo hijri})>[];

    for (int i = 0; i < 370; i++) {
      final d = today.add(Duration(days: i));
      final h = HijriEngine.fromGregorian(d, adjustmentDays: adjustDays);
      for (final ev in HijriCalendarPage.authenticEvents) {
        if (h.month == ev.hijriMonth && h.day == ev.hijriDay) {
          found.add((event: ev, greg: d, hijri: h));
        }
      }
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final s = settingsCtrl.settings.value;
      final lang = s.languageCode;
      final bn = lang == 'bn';
      final adjust = s.hijriAdjustmentDays;

      final daysInMonth = DateUtils.getDaysInMonth(
        _focusedGregorianMonth.year,
        _focusedGregorianMonth.month,
      );
      final firstWeekdayOffset = _focusedGregorianMonth.weekday % 7; // Sun=0..Sat=6
      final midHijri = HijriEngine.fromGregorian(
        _focusedGregorianMonth.add(const Duration(days: 14)),
        adjustmentDays: adjust,
      );
      final upcoming = _upcomingEvents(adjust);
      final today = DateTime.now();

      final weekLabels = bn
          ? const ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি']
          : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

      return Scaffold(
        appBar: AppBar(title: Text('hijri_calendar_title'.tr)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Month Switcher Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => setState(() {
                            _focusedGregorianMonth = DateTime(
                              _focusedGregorianMonth.year,
                              _focusedGregorianMonth.month - 1,
                              1,
                            );
                          }),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Column(
                          children: [
                            Text(
                              '${bn ? midHijri.monthNameBn : midHijri.monthNameEn} ${NumberFormatter.localizeDigits(midHijri.year.toString(), lang)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              DateFormat(
                                'MMMM yyyy',
                              ).format(_focusedGregorianMonth),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _focusedGregorianMonth = DateTime(
                              _focusedGregorianMonth.year,
                              _focusedGregorianMonth.month + 1,
                              1,
                            );
                          }),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: weekLabels
                          .map(
                            (w) => Expanded(
                              child: Center(
                                child: Text(
                                  w,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: firstWeekdayOffset + daysInMonth,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            childAspectRatio: 0.9,
                          ),
                      itemBuilder: (context, idx) {
                        if (idx < firstWeekdayOffset) {
                          return const SizedBox.shrink();
                        }
                        final dayNum = idx - firstWeekdayOffset + 1;
                        final gDate = DateTime(
                          _focusedGregorianMonth.year,
                          _focusedGregorianMonth.month,
                          dayNum,
                        );
                        final h = HijriEngine.fromGregorian(
                          gDate,
                          adjustmentDays: adjust,
                        );
                        final isToday =
                            gDate.year == today.year &&
                            gDate.month == today.month &&
                            gDate.day == today.day;
                        final hasEvent = HijriCalendarPage.authenticEvents.any(
                          (e) => e.hijriMonth == h.month && e.hijriDay == h.day,
                        );

                        return Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: isToday
                                ? AppTheme.emeraldPrimary
                                : h.isWhiteDay
                                ? AppTheme.warmGold.withValues(alpha: 0.14)
                                : null,
                            border: hasEvent
                                ? Border.all(
                                    color: AppTheme.warmGold,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                NumberFormatter.localizeDigits(
                                  h.day.toString(),
                                  lang,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: isToday ? Colors.white : null,
                                ),
                              ),
                              Text(
                                NumberFormatter.localizeDigits(
                                  dayNum.toString(),
                                  lang,
                                ),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isToday
                                      ? Colors.white70
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'hijri_disclaimer'.tr,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'upcoming_islamic_events'.tr,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),

            ...upcoming.map((item) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x22C8A24A),
                    child: Icon(
                      Icons.auto_awesome_outlined,
                      size: 18,
                      color: AppTheme.warmGold,
                    ),
                  ),
                  title: Text(
                    item.event.title(lang),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${item.hijri.format(lang)} • ${NumberFormatter.localizeDigits(DateFormat('dd MMM yyyy').format(item.greg), lang)}\n'
                    '${item.event.note(lang)}',
                  ),
                  isThreeLine: true,
                ),
              );
            }),
          ],
        ),
      );
    });
  }
}
