import 'package:intl/intl.dart';

class NumberFormatter {
  static const List<String> _bnDigits = [
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  /// Converts ASCII digits 0-9 into Bengali digits ০-৯ when [localeCode] is 'bn'.
  static String localizeDigits(String input, String localeCode) {
    if (localeCode != 'bn') return input;
    final buffer = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buffer.write(_bnDigits[code - 48]);
      } else {
        buffer.write(input[i]);
      }
    }
    return buffer.toString();
  }

  static String formatTime(DateTime dt, String localeCode, {bool use24h = false}) {
    final fmt = use24h ? DateFormat('HH:mm') : DateFormat('h:mm a');
    var formatted = fmt.format(dt);
    if (localeCode == 'bn' && !use24h) {
      formatted = formatted
          .replaceAll('AM', 'পূর্বাহ্ণ')
          .replaceAll('PM', 'অপরাহ্ণ');
    }
    return localizeDigits(formatted, localeCode);
  }

  static String formatCompactTime(DateTime dt, String localeCode, {bool use24h = false}) {
    final fmt = use24h ? DateFormat('HH:mm') : DateFormat('h:mm a');
    return localizeDigits(fmt.format(dt), localeCode);
  }

  static String formatCurrency(
    double amount, {
    required String currencyCode,
    required String localeCode,
  }) {
    final nf = NumberFormat('#,##0.##');
    final symbol = switch (currencyCode.toUpperCase()) {
      'BDT' => '৳',
      'USD' => '\$',
      'GBP' => '£',
      'EUR' => '€',
      'SAR' => 'SAR ',
      'AED' => 'AED ',
      'INR' => '₹',
      'PKR' => '₨',
      'MYR' => 'RM ',
      _ => '${currencyCode.toUpperCase()} ',
    };
    return '$symbol${localizeDigits(nf.format(amount), localeCode)}';
  }
}
