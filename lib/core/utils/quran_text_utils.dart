/// Utility for diacritic-insensitive Arabic search and safe footnote HTML sanitization.
class QuranTextUtils {
  static final RegExp _arabicDiacritics = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]',
  );

  /// Strips tashkeel/harakat, tatweel, and normalizes Uthmani orthography
  /// (such as dagger alif `\u0670` -> `ا` in `ٱلْعَٰلَمِينَ` vs modern keyboard `العالمين`)
  /// so users can search plain Arabic keyboard text against Uthmani script accurately.
  static String normalizeArabicForSearch(String input) {
    // First collapse skeleton Alefs (`ا` variants, stripped of dagger alif & harakat)
    return input
        .replaceAll('\u0670', 'ا') // Uthmani superscript alif -> standard alif
        .replaceAll('\u0640', '') // Tatweel / kashida
        .replaceAll(_arabicDiacritics, '')
        .replaceAll('ٱ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'ا{2,}'), 'ا')
        .trim();
  }

  /// Converts simple QuranEnc footnote markup (`<b>`, `<br>`, `<i>`, `<sup>`)
  /// into clean, readable plain text / structured blocks without any WebView.
  static String cleanFootnoteText(String rawHtml) {
    if (rawHtml.isEmpty) return '';
    return rawHtml
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
