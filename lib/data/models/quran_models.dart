class SurahMeta {
  final int number; // 1..114
  final String nameArabic;
  final String nameTranslit;
  final String nameBn;
  final String meaningEn;
  final String meaningBn;
  final int ayahCount;
  final bool isMakki;

  const SurahMeta({
    required this.number,
    required this.nameArabic,
    required this.nameTranslit,
    required this.nameBn,
    required this.meaningEn,
    required this.meaningBn,
    required this.ayahCount,
    required this.isMakki,
  });

  String displayName(String lang) => lang == 'bn' ? nameBn : nameTranslit;
  String displayMeaning(String lang) => lang == 'bn' ? meaningBn : meaningEn;
  String revelationLabel(String lang) {
    if (lang == 'bn') return isMakki ? 'মাক্কী' : 'মাদানী';
    return isMakki ? 'Makki' : 'Madani';
  }

  /// Surah At-Tawbah (9) does not begin with Basmalah; Surah Al-Fatihah (1)
  /// already includes Basmalah as Ayah 1 in Hafs numbering.
  bool get showPreSurahBasmalah => number != 1 && number != 9;
}

class JuzBoundary {
  final int juzNumber; // 1..30
  final String nameArabic;
  final String nameBn;
  final String nameEn;
  final int startSurah;
  final int startAyah;

  const JuzBoundary({
    required this.juzNumber,
    required this.nameArabic,
    required this.nameBn,
    required this.nameEn,
    required this.startSurah,
    required this.startAyah,
  });
}

class QuranAyah {
  final int globalId; // 1..6236
  final int surah;
  final int ayah;
  final String arabicUthmani;
  final String translation;
  final String footnotes;

  const QuranAyah({
    required this.globalId,
    required this.surah,
    required this.ayah,
    required this.arabicUthmani,
    required this.translation,
    required this.footnotes,
  });

  bool get hasFootnotes => footnotes.trim().isNotEmpty;
}

class QuranTranslationEdition {
  final String key;
  final String languageCode;
  final String titleEn;
  final String titleBn;
  final String version;
  final int lastUpdate;
  final bool isBundled;
  final String sqliteDownloadUrl;

  const QuranTranslationEdition({
    required this.key,
    required this.languageCode,
    required this.titleEn,
    required this.titleBn,
    required this.version,
    required this.lastUpdate,
    required this.isBundled,
    required this.sqliteDownloadUrl,
  });

  String displayTitle(String lang) => lang == 'bn' ? titleBn : titleEn;
}

class QuranBookmark {
  final int surah;
  final int ayah;
  final DateTime savedAt;
  final String? note;

  const QuranBookmark({
    required this.surah,
    required this.ayah,
    required this.savedAt,
    this.note,
  });

  String get compositeKey => '$surah:$ayah';

  Map<String, dynamic> toJson() => {
    'surah': surah,
    'ayah': ayah,
    'savedAt': savedAt.toIso8601String(),
    'note': note,
  };

  factory QuranBookmark.fromJson(Map<String, dynamic> map) {
    return QuranBookmark(
      surah: (map['surah'] as num).toInt(),
      ayah: (map['ayah'] as num).toInt(),
      savedAt:
          DateTime.tryParse(map['savedAt']?.toString() ?? '') ?? DateTime.now(),
      note: map['note'] as String?,
    );
  }
}

class LastReadPosition {
  final int surah;
  final int ayah;
  final DateTime updatedAt;

  const LastReadPosition({
    required this.surah,
    required this.ayah,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'surah': surah,
    'ayah': ayah,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory LastReadPosition.fromJson(Map<String, dynamic> map) {
    return LastReadPosition(
      surah: (map['surah'] as num).toInt(),
      ayah: (map['ayah'] as num).toInt(),
      updatedAt:
          DateTime.tryParse(map['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
