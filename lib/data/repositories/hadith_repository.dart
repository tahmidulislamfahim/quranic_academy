import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../core/utils/app_logger.dart';
import '../models/hadith_models.dart';

class PagedHadithResponse {
  final List<HadithSummary> items;
  final int currentPage;
  final int lastPage;
  final int totalItems;

  const PagedHadithResponse({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.totalItems,
  });
}

class HadithRepository {
  static const String baseUrl = 'https://hadeethenc.com/api/v1';
  static const String _favPrefsKey = 'qa_hadith_favourites_v1';

  /// Curated authentic starter IDs on HadeethEnc so Hadith of the Day works
  /// deterministically even before downloading the full offline pack.
  static const List<int> curatedDailyIds = [
    5913, // Best of you is he who learns the Quran and teaches it
    5907, // Keep refreshing your knowledge of the Quran
    2962, // First matter judged on Day of Resurrection
    3005, // Three men in the gathering of the Prophet ﷺ
    2750, // Hajj of a young Companion
    2918,
    2922,
    2931,
    2950,
    3102,
  ];

  final Map<String, Database> _offlineDbs = {};

  Future<void> _ensureDesktopFfi() async {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<String> _hadithDir({String? overrideDir}) async {
    if (overrideDir != null) return overrideDir;
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'hadeethenc_packs'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  Future<bool> hasOfflinePack(
    String langCode, {
    String? overrideDir,
  }) async {
    await _ensureDesktopFfi();
    if (_offlineDbs.containsKey(langCode)) return true;
    final dir = await _hadithDir(overrideDir: overrideDir);
    final f = File(p.join(dir, '$langCode.sqlite'));
    return await f.exists() && (await f.length()) > 200000;
  }

  Future<Database?> _getOfflineDb(
    String langCode, {
    String? overrideDir,
  }) async {
    await _ensureDesktopFfi();
    if (_offlineDbs.containsKey(langCode)) return _offlineDbs[langCode];
    final dir = await _hadithDir(overrideDir: overrideDir);
    final f = File(
      p.normalize(File(p.join(dir, '$langCode.sqlite')).absolute.path),
    );
    if (await f.exists() && (await f.length()) > 200000) {
      final db = await openDatabase(f.path, readOnly: true);
      _offlineDbs[langCode] = db;
      return db;
    }
    return null;
  }

  /// Downloads and extracts the official HadeethEnc SQLite ZIP pack
  /// (`https://hadeethenc.com/en/browse/download/{lang}/sqlite`), verifies the
  /// `categories` and `hadeeths` tables before activating, and opens it for 100% offline use.
  Future<bool> downloadOfflinePack(String langCode) async {
    await _ensureDesktopFfi();
    final url = 'https://hadeethenc.com/en/browse/download/$langCode/sqlite';
    try {
      final res = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 90));
      if (res.statusCode != 200 || res.bodyBytes.length < 100000) {
        AppLogger.warn('HadeethEnc offline pack HTTP ${res.statusCode}');
        return false;
      }

      final archive = ZipDecoder().decodeBytes(res.bodyBytes);
      ArchiveFile? sqliteEntry;
      for (final file in archive) {
        if (file.isFile && file.name.endsWith('.sqlite')) {
          sqliteEntry = file;
          break;
        }
      }
      if (sqliteEntry == null) {
        AppLogger.error('No .sqlite file inside HadeethEnc zip for $langCode');
        return false;
      }

      final dir = await _hadithDir();
      final tmpFile = File(p.join(dir, '$langCode.tmp.sqlite'));
      await tmpFile.writeAsBytes(sqliteEntry.content, flush: true);

      // Verify schema & non-empty content before activating
      final checkDb = await openDatabase(tmpFile.path, readOnly: true);
      final hCountRes = await checkDb.rawQuery(
        'SELECT COUNT(*) as c FROM hadeeths',
      );
      final cCountRes = await checkDb.rawQuery(
        'SELECT COUNT(*) as c FROM categories',
      );
      final hCount = (hCountRes.first['c'] as num?)?.toInt() ?? 0;
      final cCount = (cCountRes.first['c'] as num?)?.toInt() ?? 0;
      await checkDb.close();

      if (hCount < 50 || cCount < 5) {
        await tmpFile.delete();
        AppLogger.error(
          'HadeethEnc pack failed verification (hadeeths=$hCount, categories=$cCount)',
        );
        return false;
      }

      if (_offlineDbs.containsKey(langCode)) {
        await _offlineDbs[langCode]?.close();
        _offlineDbs.remove(langCode);
      }

      final finalFile = File(p.join(dir, '$langCode.sqlite'));
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await tmpFile.rename(finalFile.path);
      _offlineDbs[langCode] = await openDatabase(
        finalFile.path,
        readOnly: true,
      );
      return true;
    } catch (e, st) {
      AppLogger.error(
        'Failed to download HadeethEnc offline pack ($langCode)',
        error: e,
        stackTrace: st,
      );
      return false;
    }
  }

  /// Fetches all categories for [langCode] (offline SQLite first, then live API + SharedPreferences cache).
  Future<List<HadithCategory>> getAllCategories(
    String langCode, {
    String? overrideOfflineDir,
  }) async {
    final db = await _getOfflineDb(langCode, overrideDir: overrideOfflineDir);
    if (db != null) {
      final rows = await db.query('categories', orderBy: 'id ASC');
      return rows.map(HadithCategory.fromSqliteRow).toList();
    }

    final cacheKey = 'cache_hadeeth_cats_$langCode';
    final uri = Uri.parse(
      '$baseUrl/categories/list/',
    ).replace(queryParameters: {'language': langCode});

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final list = json.decode(res.body) as List<dynamic>;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(cacheKey, res.body);
        return list
            .map((e) => HadithCategory.fromApiJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      AppLogger.warn('Categories API fallback to cache ($langCode)', error: e);
    }

    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      final list = json.decode(cached) as List<dynamic>;
      return list
          .map((e) => HadithCategory.fromApiJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [];
  }

  /// Lists hadiths inside [categoryId] (including direct subcategories when offline).
  Future<PagedHadithResponse> getHadithsByCategory({
    required String langCode,
    required int categoryId,
    int page = 1,
    int perPage = 25,
    String? overrideOfflineDir,
  }) async {
    final db = await _getOfflineDb(langCode, overrideDir: overrideOfflineDir);
    if (db != null) {
      final offset = (page - 1) * perPage;
      final countRows = await db.rawQuery(
        '''
        SELECT COUNT(DISTINCT h.id) as total
        FROM hadeeths h
        INNER JOIN category_hadeeth ch ON ch.hadeeth_id = h.id
        LEFT JOIN categories c ON c.id = ch.category_id
        WHERE ch.category_id = ? OR c.parent_id = ?
        ''',
        [categoryId, categoryId],
      );
      final total = (countRows.first['total'] as num?)?.toInt() ?? 0;

      final rows = await db.rawQuery(
        '''
        SELECT DISTINCT h.id, h.title
        FROM hadeeths h
        INNER JOIN category_hadeeth ch ON ch.hadeeth_id = h.id
        LEFT JOIN categories c ON c.id = ch.category_id
        WHERE ch.category_id = ? OR c.parent_id = ?
        ORDER BY h.tarteeb ASC, h.id ASC
        LIMIT ? OFFSET ?
        ''',
        [categoryId, categoryId, perPage, offset],
      );

      final items = rows
          .map(
            (r) => HadithSummary(
              id: (r['id'] as num).toInt(),
              title: (r['title'] as String?) ?? '',
            ),
          )
          .toList();
      final lastPage = total == 0 ? 1 : ((total + perPage - 1) ~/ perPage);

      return PagedHadithResponse(
        items: items,
        currentPage: page,
        lastPage: lastPage,
        totalItems: total,
      );
    }

    final cacheKey = 'cache_hadeeth_list_${langCode}_${categoryId}_p$page';
    final uri = Uri.parse('$baseUrl/hadeeths/list/').replace(
      queryParameters: {
        'language': langCode,
        'category_id': categoryId.toString(),
        'page': page.toString(),
        'per_page': perPage.toString(),
      },
    );

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(cacheKey, res.body);
        return _parsePagedJson(json.decode(res.body) as Map<String, dynamic>);
      }
    } catch (e) {
      AppLogger.warn('Hadith list fallback to cache', error: e);
    }

    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      return _parsePagedJson(json.decode(cached) as Map<String, dynamic>);
    }

    return const PagedHadithResponse(
      items: [],
      currentPage: 1,
      lastPage: 1,
      totalItems: 0,
    );
  }

  PagedHadithResponse _parsePagedJson(Map<String, dynamic> map) {
    final data = (map['data'] as List<dynamic>? ?? const [])
        .map((e) => HadithSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = map['meta'] as Map<String, dynamic>? ?? const {};
    return PagedHadithResponse(
      items: data,
      currentPage: int.tryParse(meta['current_page']?.toString() ?? '1') ?? 1,
      lastPage: int.tryParse(meta['last_page']?.toString() ?? '1') ?? 1,
      totalItems: int.tryParse(meta['total_items']?.toString() ?? '0') ?? 0,
    );
  }

  /// Fetches full graded & explained hadith detail (offline SQLite -> live API -> local item cache).
  Future<HadithDetail?> getHadithDetail({
    required int id,
    required String langCode,
    String? overrideOfflineDir,
  }) async {
    final db = await _getOfflineDb(langCode, overrideDir: overrideOfflineDir);
    if (db != null) {
      final rows = await db.query(
        'hadeeths',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return HadithDetail.fromSqliteRow(rows.first, languageCode: langCode);
      }
    }

    final cacheKey = 'cache_hadeeth_one_${langCode}_$id';
    final uri = Uri.parse('$baseUrl/hadeeths/one/').replace(
      queryParameters: {
        'language': langCode,
        'id': id.toString(),
      },
    );

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final map = json.decode(res.body) as Map<String, dynamic>;
        final detail = HadithDetail.fromApiJson(map, languageCode: langCode);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(cacheKey, json.encode(detail.toCacheJson()));
        return detail;
      }
    } catch (e) {
      AppLogger.warn('Hadith detail fallback to cache ($id)', error: e);
    }

    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      return HadithDetail.fromApiJson(
        json.decode(cached) as Map<String, dynamic>,
        languageCode: langCode,
      );
    }
    return null;
  }

  /// Searches hadiths via offline SQLite (when installed) or live HadeethEnc search endpoint.
  Future<List<HadithSummary>> searchHadiths({
    required String query,
    required String langCode,
    int limit = 50,
    String? overrideOfflineDir,
  }) async {
    final q = query.trim();
    if (q.length < 2) return const [];

    final db = await _getOfflineDb(langCode, overrideDir: overrideOfflineDir);
    if (db != null) {
      final rows = await db.query(
        'hadeeths',
        columns: ['id', 'title'],
        where: 'title LIKE ? OR hadeeth LIKE ? OR explanation LIKE ? OR hadeeth_ar LIKE ?',
        whereArgs: ['%$q%', '%$q%', '%$q%', '%$q%'],
        orderBy: 'tarteeb ASC, id ASC',
        limit: limit,
      );
      return rows
          .map(
            (r) => HadithSummary(
              id: (r['id'] as num).toInt(),
              title: (r['title'] as String?) ?? '',
            ),
          )
          .toList();
    }

    final uri = Uri.parse('$baseUrl/hadeeths/search/').replace(
      queryParameters: {
        'language': langCode,
        'phrase': q,
      },
    );

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final decoded = json.decode(res.body);
        final List<dynamic> list;
        if (decoded is List) {
          list = decoded;
        } else if (decoded is Map<String, dynamic> && decoded['data'] is List) {
          list = decoded['data'] as List<dynamic>;
        } else {
          list = const [];
        }
        return list
            .take(limit)
            .map((e) => HadithSummary.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      AppLogger.warn('Hadith live search failed', error: e);
    }
    return const [];
  }

  /// Deterministic Hadith of the Day based on calendar date.
  Future<HadithDetail?> getHadithOfTheDay({
    required DateTime date,
    required String langCode,
    String? overrideOfflineDir,
  }) async {
    final daySeed = date.year * 366 + date.month * 31 + date.day;
    final db = await _getOfflineDb(langCode, overrideDir: overrideOfflineDir);
    if (db != null) {
      final countRes = await db.rawQuery(
        'SELECT COUNT(*) as c FROM hadeeths',
      );
      final total = (countRes.first['c'] as num?)?.toInt() ?? 0;
      if (total > 0) {
        final offset = daySeed % total;
        final rows = await db.query(
          'hadeeths',
          orderBy: 'id ASC',
          limit: 1,
          offset: offset,
        );
        if (rows.isNotEmpty) {
          return HadithDetail.fromSqliteRow(rows.first, languageCode: langCode);
        }
      }
    }

    final fallbackId = curatedDailyIds[daySeed % curatedDailyIds.length];
    return getHadithDetail(id: fallbackId, langCode: langCode);
  }

  Future<List<HadithFavourite>> loadFavourites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_favPrefsKey);
    if (raw == null || raw.isEmpty) return const [];
    final list = json.decode(raw) as List<dynamic>;
    return list
        .map((e) => HadithFavourite.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFavourites(List<HadithFavourite> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _favPrefsKey,
      json.encode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> closeAll() async {
    for (final db in _offlineDbs.values) {
      await db.close();
    }
    _offlineDbs.clear();
  }
}
