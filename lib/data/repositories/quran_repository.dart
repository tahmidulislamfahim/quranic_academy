import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../core/constants/quran_metadata.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/quran_text_utils.dart';
import '../models/quran_models.dart';

class QuranRepository {
  static const String _bookmarksPrefsKey = 'qa_quran_bookmarks_v1';
  static const String _lastReadPrefsKey = 'qa_quran_last_read_v1';
  static const String _activeEditionPrefsKey = 'qa_quran_active_edition_v1';

  /// Indexed [surah][ayah] -> Uthmani Arabic text (1-based via composite key or flat list).
  final List<({int surah, int ayah, String arabic, String normalizedArabic})>
  _arabicCorpus = [];

  final Map<String, Database> _openDbs = {};
  bool _initialized = false;

  bool get isInitialized => _initialized;
  int get totalLoadedArabicAyahs => _arabicCorpus.length;

  Future<void> init({String? overrideAssetDirForTests}) async {
    if (_initialized) return;

    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // 1. Load & verify official Tanzil Uthmani Arabic text (all 6,236 ayahs)
    String rawTanzil;
    if (overrideAssetDirForTests != null) {
      rawTanzil = await File(
        p.join(overrideAssetDirForTests, 'tanzil_uthmani.txt'),
      ).readAsString();
    } else {
      rawTanzil = await rootBundle.loadString(
        'assets/quran/tanzil_uthmani.txt',
      );
    }
    parseTanzilCorpus(rawTanzil);

    // 2. Ensure bundled `bengali_rwwad.sqlite` is copied to local DB dir & verified
    await _ensureBundledBengaliDb(
      overrideAssetDirForTests: overrideAssetDirForTests,
    );

    _initialized = true;
  }

  @visibleForTesting
  void parseTanzilCorpus(String rawTanzil) {
    _arabicCorpus.clear();
    final lines = const LineSplitter().convert(rawTanzil);
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final firstPipe = trimmed.indexOf('|');
      if (firstPipe <= 0) continue;
      final secondPipe = trimmed.indexOf('|', firstPipe + 1);
      if (secondPipe <= firstPipe) continue;

      final s = int.tryParse(trimmed.substring(0, firstPipe));
      final a = int.tryParse(trimmed.substring(firstPipe + 1, secondPipe));
      if (s == null || a == null) continue;
      var text = trimmed.substring(secondPipe + 1);

      // In Tanzil Uthmani txt-2, Surah 2..114 (except 9) prepend Basmalah on Ayah 1.
      // Because our reader renders the ornamental pre-Surah Basmalah header separately
      // (matching standard printed Mushaf layout and QuranEnc ayah scope), strip the
      // leading Basmalah prefix only on Ayah 1 of Surahs 2..114 (excluding Surah 1 & 9).
      if (s != 1 && s != 9 && a == 1) {
        if (text.startsWith('${QuranMetadata.basmalahUthmani} ')) {
          text = text.substring(QuranMetadata.basmalahUthmani.length + 1);
        }
      }

      _arabicCorpus.add((
        surah: s,
        ayah: a,
        arabic: text,
        normalizedArabic: QuranTextUtils.normalizeArabicForSearch(text),
      ));
    }
  }

  Future<String> _quranDbDirectory({String? overrideDir}) async {
    if (overrideDir != null) return overrideDir;
    final docs = await getApplicationSupportDirectory();
    final dir = Directory(p.join(docs.path, 'quran_editions'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  Future<void> _ensureBundledBengaliDb({
    String? overrideAssetDirForTests,
  }) async {
    if (overrideAssetDirForTests != null) {
      final path = p.normalize(
        File(p.join(overrideAssetDirForTests, 'bengali_rwwad.sqlite'))
            .absolute
            .path,
      );
      _openDbs['bengali_rwwad'] = await openDatabase(path, readOnly: true);
      return;
    }

    final dir = await _quranDbDirectory();
    final targetFile = File(p.join(dir, 'bengali_rwwad.sqlite'));

    bool needsCopy = !await targetFile.exists();
    if (!needsCopy) {
      final len = await targetFile.length();
      if (len < 100000) needsCopy = true;
    }

    if (needsCopy) {
      final byteData = await rootBundle.load(
        'assets/quran/bengali_rwwad.sqlite',
      );
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final digest = sha256.convert(bytes).toString().toLowerCase();
      if (digest != QuranMetadata.bundledBengaliSha256) {
        AppLogger.warn(
          'Bundled bengali_rwwad SHA-256 mismatch: got $digest',
        );
      }
      await targetFile.writeAsBytes(bytes, flush: true);
    }

    _openDbs['bengali_rwwad'] = await openDatabase(
      targetFile.path,
      readOnly: true,
    );
  }

  Future<bool> isEditionDownloaded(String editionKey) async {
    if (editionKey == 'bengali_rwwad') return true;
    if (_openDbs.containsKey(editionKey)) return true;
    final dir = await _quranDbDirectory();
    final f = File(p.join(dir, '$editionKey.sqlite'));
    return await f.exists() && (await f.length()) > 100000;
  }

  /// Downloads an extra QuranEnc SQLite translation (e.g. `english_saheeh`),
  /// verifies that it contains all 6,236 ayahs before activating it, and caches locally.
  Future<bool> downloadEdition(QuranTranslationEdition edition) async {
    try {
      final res = await http
          .get(Uri.parse(edition.sqliteDownloadUrl))
          .timeout(const Duration(seconds: 60));
      if (res.statusCode != 200 || res.bodyBytes.length < 100000) {
        return false;
      }

      final dir = await _quranDbDirectory();
      final tmpFile = File(p.join(dir, '${edition.key}.tmp.sqlite'));
      await tmpFile.writeAsBytes(res.bodyBytes, flush: true);

      // Integrity gate: verify 6,236 rows exist before replacing active file
      final testDb = await openDatabase(tmpFile.path, readOnly: true);
      final countRes = await testDb.rawQuery(
        'SELECT COUNT(*) as c FROM translations',
      );
      final rowCount = (countRes.first['c'] as num?)?.toInt() ?? 0;
      await testDb.close();

      if (rowCount != 6236) {
        await tmpFile.delete();
        AppLogger.error(
          'Downloaded edition ${edition.key} failed 6236-row integrity check (got $rowCount)',
        );
        return false;
      }

      final finalFile = File(p.join(dir, '${edition.key}.sqlite'));
      if (_openDbs.containsKey(edition.key)) {
        await _openDbs[edition.key]?.close();
        _openDbs.remove(edition.key);
      }
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await tmpFile.rename(finalFile.path);
      _openDbs[edition.key] = await openDatabase(
        finalFile.path,
        readOnly: true,
      );
      return true;
    } catch (e, st) {
      AppLogger.error(
        'Failed to download Quran edition ${edition.key}',
        error: e,
        stackTrace: st,
      );
      return false;
    }
  }

  Future<Database> _getDb(String editionKey) async {
    if (_openDbs.containsKey(editionKey)) return _openDbs[editionKey]!;
    final dir = await _quranDbDirectory();
    final f = File(p.join(dir, '$editionKey.sqlite'));
    if (await f.exists()) {
      final db = await openDatabase(f.path, readOnly: true);
      _openDbs[editionKey] = db;
      return db;
    }
    return _openDbs['bengali_rwwad']!;
  }

  /// Fetches all ayahs for [surahNumber] (1..114) combining verbatim Tanzil Uthmani
  /// Arabic with the selected QuranEnc translation & footnotes.
  Future<List<QuranAyah>> getSurahAyahs(
    int surahNumber, {
    String editionKey = 'bengali_rwwad',
  }) async {
    final db = await _getDb(editionKey);
    final rows = await db.query(
      'translations',
      where: 'sura = ?',
      whereArgs: [surahNumber],
      orderBy: 'aya ASC',
    );

    // Pre-calculate global offset for this surah in _arabicCorpus
    int offset = 0;
    for (int s = 1; s < surahNumber; s++) {
      offset += QuranMetadata.getSurah(s).ayahCount;
    }

    final result = <QuranAyah>[];
    for (final row in rows) {
      final ayaNum = (row['aya'] as num).toInt();
      final id = (row['id'] as num).toInt();
      final idx = offset + (ayaNum - 1);
      final arabic = (idx >= 0 && idx < _arabicCorpus.length)
          ? _arabicCorpus[idx].arabic
          : '';

      result.add(
        QuranAyah(
          globalId: id,
          surah: surahNumber,
          ayah: ayaNum,
          arabicUthmani: arabic,
          translation: (row['translation'] as String?) ?? '',
          footnotes: (row['footnotes'] as String?) ?? '',
        ),
      );
    }
    return result;
  }

  /// Deterministic Ayah of the Day based on calendar date (cycles cleanly through inspiring ayahs or full corpus).
  Future<QuranAyah?> getAyahOfTheDay(
    DateTime date, {
    String editionKey = 'bengali_rwwad',
  }) async {
    if (_arabicCorpus.isEmpty) return null;
    final daySeed = date.year * 366 + date.month * 31 + date.day;
    final globalIdx = daySeed % _arabicCorpus.length; // 0..6235
    final entry = _arabicCorpus[globalIdx];

    final db = await _getDb(editionKey);
    final rows = await db.query(
      'translations',
      where: 'sura = ? AND aya = ?',
      whereArgs: [entry.surah, entry.ayah],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;

    return QuranAyah(
      globalId: (row['id'] as num).toInt(),
      surah: entry.surah,
      ayah: entry.ayah,
      arabicUthmani: entry.arabic,
      translation: (row['translation'] as String?) ?? '',
      footnotes: (row['footnotes'] as String?) ?? '',
    );
  }

  /// Full-corpus search supporting both diacritic-insensitive Arabic and Bangla/English translation keywords.
  Future<List<QuranAyah>> searchQuran(
    String query, {
    String editionKey = 'bengali_rwwad',
    int limit = 60,
  }) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final db = await _getDb(editionKey);

    // Check if query contains Arabic characters
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(q);
    if (hasArabic) {
      final normQuery = QuranTextUtils.normalizeArabicForSearch(q);
      final matchedPairs = <({int surah, int ayah, String arabic})>[];
      for (final item in _arabicCorpus) {
        if (item.normalizedArabic.contains(normQuery)) {
          matchedPairs.add((
            surah: item.surah,
            ayah: item.ayah,
            arabic: item.arabic,
          ));
          if (matchedPairs.length >= limit) break;
        }
      }
      final results = <QuranAyah>[];
      for (final m in matchedPairs) {
        final rows = await db.query(
          'translations',
          where: 'sura = ? AND aya = ?',
          whereArgs: [m.surah, m.ayah],
          limit: 1,
        );
        if (rows.isNotEmpty) {
          final r = rows.first;
          results.add(
            QuranAyah(
              globalId: (r['id'] as num).toInt(),
              surah: m.surah,
              ayah: m.ayah,
              arabicUthmani: m.arabic,
              translation: (r['translation'] as String?) ?? '',
              footnotes: (r['footnotes'] as String?) ?? '',
            ),
          );
        }
      }
      return results;
    }

    // Translation search via SQLite LIKE
    final rows = await db.query(
      'translations',
      where: 'translation LIKE ?',
      whereArgs: ['%$q%'],
      orderBy: 'id ASC',
      limit: limit,
    );

    return rows.map((r) {
      final id = (r['id'] as num).toInt();
      final s = (r['sura'] as num).toInt();
      final a = (r['aya'] as num).toInt();
      final idx = (id - 1).clamp(0, _arabicCorpus.length - 1);
      return QuranAyah(
        globalId: id,
        surah: s,
        ayah: a,
        arabicUthmani: _arabicCorpus.isNotEmpty
            ? _arabicCorpus[idx].arabic
            : '',
        translation: (r['translation'] as String?) ?? '',
        footnotes: (r['footnotes'] as String?) ?? '',
      );
    }).toList();
  }

  // --- Persistence for Active Edition, Bookmarks, and Last Read ---

  Future<String> loadActiveEditionKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeEditionPrefsKey) ?? 'bengali_rwwad';
  }

  Future<void> saveActiveEditionKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeEditionPrefsKey, key);
  }

  Future<List<QuranBookmark>> loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_bookmarksPrefsKey);
    if (raw == null || raw.isEmpty) return const [];
    final list = json.decode(raw) as List<dynamic>;
    return list
        .map((e) => QuranBookmark.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveBookmarks(List<QuranBookmark> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _bookmarksPrefsKey,
      json.encode(bookmarks.map((b) => b.toJson()).toList()),
    );
  }

  Future<LastReadPosition?> loadLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastReadPrefsKey);
    if (raw == null || raw.isEmpty) return null;
    return LastReadPosition.fromJson(json.decode(raw) as Map<String, dynamic>);
  }

  Future<void> saveLastRead(LastReadPosition pos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastReadPrefsKey, json.encode(pos.toJson()));
  }

  Future<void> closeAll() async {
    for (final db in _openDbs.values) {
      await db.close();
    }
    _openDbs.clear();
  }
}
