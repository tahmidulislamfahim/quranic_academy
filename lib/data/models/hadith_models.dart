import 'dart:convert';

class HadithCategory {
  final int id;
  final String title;
  final int hadeethsCount;
  final int? parentId;

  const HadithCategory({
    required this.id,
    required this.title,
    required this.hadeethsCount,
    this.parentId,
  });

  bool get isRoot => parentId == null || parentId == 0;

  factory HadithCategory.fromApiJson(Map<String, dynamic> map) {
    final rawParent = map['parent_id'];
    final parsedParent = rawParent == null
        ? null
        : int.tryParse(rawParent.toString());
    return HadithCategory(
      id: int.parse(map['id'].toString()),
      title: (map['title'] ?? '').toString(),
      hadeethsCount: int.tryParse(map['hadeeths_count'].toString()) ?? 0,
      parentId: (parsedParent == null || parsedParent == 0)
          ? null
          : parsedParent,
    );
  }

  factory HadithCategory.fromSqliteRow(Map<String, Object?> row) {
    final p = (row['parent_id'] as num?)?.toInt();
    return HadithCategory(
      id: (row['id'] as num).toInt(),
      title: (row['title'] as String?) ?? '',
      hadeethsCount: (row['num'] as num?)?.toInt() ?? 0,
      parentId: (p == null || p == 0) ? null : p,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'hadeeths_count': hadeethsCount,
    'parent_id': parentId,
  };
}

class HadithSummary {
  final int id;
  final String title;

  const HadithSummary({required this.id, required this.title});

  factory HadithSummary.fromJson(Map<String, dynamic> map) {
    return HadithSummary(
      id: int.parse(map['id'].toString()),
      title: (map['title'] ?? '').toString(),
    );
  }
}

class HadithWordMeaning {
  final String word;
  final String meaning;

  const HadithWordMeaning({required this.word, required this.meaning});
}

enum HadithAuthenticityTone { sahih, hasan, daifOrOther }

class HadithDetail {
  final int id;
  final String languageCode;
  final String title;
  final String hadeethAr;
  final String hadeethTranslation;
  final String grade;
  final String? gradeAr;
  final String attribution;
  final String? attributionAr;
  final String explanation;
  final List<String> hints; // Benefits / Fajayel & Shiksha
  final List<HadithWordMeaning> wordMeanings;

  const HadithDetail({
    required this.id,
    required this.languageCode,
    required this.title,
    required this.hadeethAr,
    required this.hadeethTranslation,
    required this.grade,
    this.gradeAr,
    required this.attribution,
    this.attributionAr,
    required this.explanation,
    required this.hints,
    this.wordMeanings = const [],
  });

  /// Classifies visual badge color strictly from the scholar-provided grade string
  /// without altering or re-wording the grade text itself.
  HadithAuthenticityTone get gradeTone {
    final g = '${grade.toLowerCase()} ${(gradeAr ?? '').toLowerCase()}';
    if (g.contains('সহীহ') ||
        g.contains('সহিহ') ||
        g.contains('sahih') ||
        g.contains('authentic') ||
        g.contains('صحيح') ||
        g.contains('متفق')) {
      return HadithAuthenticityTone.sahih;
    }
    if (g.contains('হাসান') ||
        g.contains('hasan') ||
        g.contains('good') ||
        g.contains('حسن')) {
      return HadithAuthenticityTone.hasan;
    }
    return HadithAuthenticityTone.daifOrOther;
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = json.decode(raw);
        if (decoded is List) {
          return decoded
              .map((e) => e?.toString().trim() ?? '')
              .where((s) => s.isNotEmpty)
              .toList();
        }
      } catch (_) {
        return [raw.trim()];
      }
    }
    return const [];
  }

  static List<HadithWordMeaning> _parseWordMeanings(dynamic raw) {
    if (raw is! List) return const [];
    final out = <HadithWordMeaning>[];
    for (final item in raw) {
      if (item is Map) {
        final w = item['word']?.toString().trim() ?? '';
        final m = item['meaning']?.toString().trim() ?? '';
        if (w.isNotEmpty && m.isNotEmpty) {
          out.add(HadithWordMeaning(word: w, meaning: m));
        }
      }
    }
    return out;
  }

  factory HadithDetail.fromApiJson(
    Map<String, dynamic> map, {
    required String languageCode,
  }) {
    final wm = _parseWordMeanings(map['words_meanings']);
    final wmAr = _parseWordMeanings(map['words_meanings_ar']);

    return HadithDetail(
      id: int.parse(map['id'].toString()),
      languageCode: languageCode,
      title: (map['title'] ?? '').toString().trim(),
      hadeethAr: (map['hadeeth_ar'] ?? '').toString().trim(),
      hadeethTranslation: (map['hadeeth'] ?? '').toString().trim(),
      grade: (map['grade'] ?? '').toString().trim(),
      gradeAr: map['grade_ar']?.toString().trim(),
      attribution: (map['attribution'] ?? '').toString().trim(),
      attributionAr: map['attribution_ar']?.toString().trim(),
      explanation: (map['explanation'] ?? '').toString().trim(),
      hints: _parseStringList(map['hints']),
      wordMeanings: wm.isNotEmpty ? wm : wmAr,
    );
  }

  factory HadithDetail.fromSqliteRow(
    Map<String, Object?> row, {
    required String languageCode,
  }) {
    return HadithDetail(
      id: (row['id'] as num).toInt(),
      languageCode: languageCode,
      title: (row['title'] as String?)?.trim() ?? '',
      hadeethAr: (row['hadeeth_ar'] as String?)?.trim() ?? '',
      hadeethTranslation: (row['hadeeth'] as String?)?.trim() ?? '',
      grade: (row['grade'] as String?)?.trim() ?? '',
      attribution: (row['attribution'] as String?)?.trim() ?? '',
      explanation: (row['explanation'] as String?)?.trim() ?? '',
      hints: _parseStringList(row['hints']),
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'id': id,
    'languageCode': languageCode,
    'title': title,
    'hadeeth_ar': hadeethAr,
    'hadeeth': hadeethTranslation,
    'grade': grade,
    'grade_ar': gradeAr,
    'attribution': attribution,
    'attribution_ar': attributionAr,
    'explanation': explanation,
    'hints': hints,
    'words_meanings': wordMeanings
        .map((w) => {'word': w.word, 'meaning': w.meaning})
        .toList(),
  };
}

class HadithFavourite {
  final int id;
  final String title;
  final String grade;
  final String attribution;
  final String languageCode;
  final DateTime savedAt;

  const HadithFavourite({
    required this.id,
    required this.title,
    required this.grade,
    required this.attribution,
    required this.languageCode,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'grade': grade,
    'attribution': attribution,
    'languageCode': languageCode,
    'savedAt': savedAt.toIso8601String(),
  };

  factory HadithFavourite.fromJson(Map<String, dynamic> map) {
    return HadithFavourite(
      id: (map['id'] as num).toInt(),
      title: (map['title'] as String?) ?? '',
      grade: (map['grade'] as String?) ?? '',
      attribution: (map['attribution'] as String?) ?? '',
      languageCode: (map['languageCode'] as String?) ?? 'bn',
      savedAt:
          DateTime.tryParse(map['savedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
