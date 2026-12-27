import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../controllers/home_controller.dart';
import '../../core/constants/islamic_constants.dart';
import '../../core/utils/number_formatter.dart';
import '../../data/engines/hijri_engine.dart';
import '../../data/engines/prayer_calculation_engine.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/prayer_models.dart';
import '../settings/settings_controller.dart';

class MonthlyTimetablePage extends StatelessWidget {
  const MonthlyTimetablePage({super.key});

  Future<void> _exportPdf({
    required AppSettings settings,
    required UserLocationConfig loc,
    required DateTime monthStart,
    required int daysInMonth,
  }) async {
    final doc = pw.Document();
    final monthLabel = DateFormat('MMMM yyyy').format(monthStart);

    String fmtAscii(DateTime dt) => settings.use24HourFormat
        ? DateFormat('HH:mm').format(dt)
        : DateFormat('h:mm a').format(dt);

    final tableData = <List<String>>[];
    for (int i = 0; i < daysInMonth; i++) {
      final d = monthStart.add(Duration(days: i));
      final sched = PrayerCalculationEngine.calculateForDate(
        date: d,
        latitude: loc.latitude,
        longitude: loc.longitude,
        method: settings.calcMethod,
        madhab: settings.madhab,
        highLatRule: settings.highLatRule,
        adjustments: settings.minuteAdjustments,
      );
      final hij = HijriEngine.fromGregorian(
        d,
        adjustmentDays: settings.hijriAdjustmentDays,
      );
      tableData.add([
        DateFormat('dd MMM (EEE)').format(d),
        '${hij.day} ${hij.monthNameEn}',
        fmtAscii(sched.fajr),
        fmtAscii(sched.sunrise),
        fmtAscii(sched.dhuhr),
        fmtAscii(sched.asr),
        fmtAscii(sched.maghrib),
        fmtAscii(sched.isha),
      ]);
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Text(
            'Quranic Academy — Prayer Timetable ($monthLabel)',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Location: ${loc.latitude.toStringAsFixed(3)}, ${loc.longitude.toStringAsFixed(3)} • '
            '${settings.calcMethod.label('en')} • ${settings.madhab.label('en')}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date',
              'Hijri',
              'Fajr',
              'Sunrise',
              'Dhuhr',
              'Asr',
              'Maghrib',
              'Isha',
            ],
            data: tableData,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey200,
            ),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Quranic_Academy_Timetable_${DateFormat('yyyy_MM').format(monthStart)}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final homeCtrl = Get.find<HomeController>();
    final settingsCtrl = Get.find<SettingsController>();

    return Obx(() {
      final s = settingsCtrl.settings.value;
      final lang = s.languageCode;
      final loc = homeCtrl.activeLocation;
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, 1);
      final daysInMonth = DateUtils.getDaysInMonth(today.year, today.month);

      return Scaffold(
        appBar: AppBar(
          title: Text('monthly_timetable'.tr),
          actions: [
            IconButton(
              onPressed: () => _exportPdf(
                settings: s,
                loc: loc,
                monthStart: start,
                daysInMonth: daysInMonth,
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'export_pdf'.tr,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.08),
              child: Text(
                '${loc.label} • ${s.calcMethod.label(lang)} • ${s.madhab.label(lang)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 16,
                    headingRowHeight: 44,
                    dataRowMinHeight: 38,
                    dataRowMaxHeight: 42,
                    columns: [
                      DataColumn(label: Text(lang == 'bn' ? 'তারিখ' : 'Date')),
                      DataColumn(label: Text(lang == 'bn' ? 'হিজরি' : 'Hijri')),
                      DataColumn(
                        label: Text(ObligatoryPrayer.fajr.label(lang)),
                      ),
                      DataColumn(
                        label: Text(ObligatoryPrayer.sunrise.label(lang)),
                      ),
                      DataColumn(
                        label: Text(ObligatoryPrayer.dhuhr.label(lang)),
                      ),
                      DataColumn(label: Text(ObligatoryPrayer.asr.label(lang))),
                      DataColumn(
                        label: Text(ObligatoryPrayer.maghrib.label(lang)),
                      ),
                      DataColumn(
                        label: Text(ObligatoryPrayer.isha.label(lang)),
                      ),
                    ],
                    rows: List.generate(daysInMonth, (index) {
                      final d = start.add(Duration(days: index));
                      final sched = PrayerCalculationEngine.calculateForDate(
                        date: d,
                        latitude: loc.latitude,
                        longitude: loc.longitude,
                        method: s.calcMethod,
                        madhab: s.madhab,
                        highLatRule: s.highLatRule,
                        adjustments: s.minuteAdjustments,
                      );
                      final hij = HijriEngine.fromGregorian(
                        d,
                        adjustmentDays: s.hijriAdjustmentDays,
                      );
                      final isToday = d.day == today.day;

                      String t(DateTime dt) =>
                          NumberFormatter.formatCompactTime(
                            dt,
                            lang,
                            use24h: s.use24HourFormat,
                          );

                      return DataRow(
                        selected: isToday,
                        cells: [
                          DataCell(
                            Text(
                              NumberFormatter.localizeDigits(
                                DateFormat('dd MMM').format(d),
                                lang,
                              ),
                              style: TextStyle(
                                fontWeight: isToday
                                    ? FontWeight.w800
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              NumberFormatter.localizeDigits(
                                '${hij.day} ${lang == 'bn' ? hij.monthNameBn : hij.monthNameEn}',
                                lang,
                              ),
                            ),
                          ),
                          DataCell(Text(t(sched.fajr))),
                          DataCell(Text(t(sched.sunrise))),
                          DataCell(Text(t(sched.dhuhr))),
                          DataCell(Text(t(sched.asr))),
                          DataCell(Text(t(sched.maghrib))),
                          DataCell(Text(t(sched.isha))),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
