import 'package:hijri/hijri_calendar.dart';
import '../../core/utils/number_formatter.dart';

class HijriDateInfo {
  final int day;
  final int month; // 1..12
  final int year;
  final int adjustmentDays;
  final String monthNameEn;
  final String monthNameBn;
  final String monthNameAr;

  const HijriDateInfo({
    required this.day,
    required this.month,
    required this.year,
    required this.adjustmentDays,
    required this.monthNameEn,
    required this.monthNameBn,
    required this.monthNameAr,
  });

  String format(String lang) {
    if (lang == 'bn') {
      final d = NumberFormatter.localizeDigits(day.toString(), 'bn');
      final y = NumberFormatter.localizeDigits(year.toString(), 'bn');
      return '$d $monthNameBn, $y হিজরি';
    }
    return '$day $monthNameEn $year AH';
  }

  bool get isWhiteDay => day == 13 || day == 14 || day == 15;
}

class HijriEngine {
  static const List<String> _monthsEn = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qa'dah",
    'Dhu al-Hijjah',
  ];

  static const List<String> _monthsBn = [
    'মুহাররম',
    'সফর',
    'রবিউল আউয়াল',
    'রবিউস সানি',
    'জমাদিউল আউয়াল',
    'জমাদিউস সানি',
    'রজব',
    'শাবান',
    'রমজান',
    'শাওয়াল',
    'জিলকদ',
    'জিলহজ',
  ];

  static const List<String> _monthsAr = [
    'مُحَرَّم',
    'صَفَر',
    'رَبِيع ٱلْأَوَّل',
    'رَبِيع ٱلثَّانِي',
    'جُمَادَىٰ ٱلْأُولَىٰ',
    'جُمَادَىٰ ٱلْآخِرَة',
    'رَجَب',
    'شَعْبَان',
    'رَمَضَان',
    'شَوَّال',
    'ذُو ٱلْقَعْدَة',
    'ذُو ٱلْحِجَّة',
  ];

  /// Converts Gregorian [date] to Umm al-Qura Hijri date with user's moon-sighting
  /// [adjustmentDays] (-2..+2).
  static HijriDateInfo fromGregorian(
    DateTime date, {
    int adjustmentDays = 0,
  }) {
    final baseDay = DateTime(date.year, date.month, date.day);
    final shifted = baseDay.add(Duration(days: adjustmentDays));
    final h = HijriCalendar.fromDate(shifted);
    final mIdx = (h.hMonth - 1).clamp(0, 11);

    return HijriDateInfo(
      day: h.hDay,
      month: h.hMonth,
      year: h.hYear,
      adjustmentDays: adjustmentDays,
      monthNameEn: _monthsEn[mIdx],
      monthNameBn: _monthsBn[mIdx],
      monthNameAr: _monthsAr[mIdx],
    );
  }
}
