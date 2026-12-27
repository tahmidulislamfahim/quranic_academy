import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/islamic_constants.dart';
import '../core/utils/app_logger.dart';
import '../data/models/prayer_models.dart';
import '../secrets.dart';

class ApiService {
  static const String _envApiKey = String.fromEnvironment('ISLAMIC_API_KEY');

  static String? get apiKey {
    if (_envApiKey.isNotEmpty) return _envApiKey;
    if (kIslamicApiKey.isNotEmpty) return kIslamicApiKey;
    return null;
  }

  static const String defaultBase = 'https://islamicapi.com/api/v1';

  /// Non-invasive connectivity check using platform network state.
  static Future<bool> hasNetworkConnection() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (e) {
      AppLogger.warn('Connectivity check failed; assuming online', error: e);
      return true;
    }
  }

  /// Fetches live gold & silver Nisab prices for [currency] (e.g. 'bdt', 'usd').
  /// Caches per currency with timestamp and falls back cleanly to cached snapshot
  /// or pure weight thresholds (87.48g gold / 612.36g silver) when offline.
  static Future<NisabSnapshot> fetchNisabSnapshot({
    required String currency,
  }) async {
    final normalizedCurrency = currency.toLowerCase();
    final cacheKey = 'cache_zakat_nisab_v2_$normalizedCurrency';

    final online = await hasNetworkConnection();
    if (online) {
      final uri = Uri.parse('$defaultBase/zakat-nisab/').replace(
        queryParameters: {
          'standard': 'classical',
          'currency': normalizedCurrency,
          'unit': 'g',
          'api_key': ?apiKey,
        },
      );

      try {
        final res = await http.get(uri).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final body = json.decode(res.body) as Map<String, dynamic>;
          await _saveCached(cacheKey, body);
          final parsed = NisabSnapshot.tryParseApi(
            body,
            fallbackCurrency: normalizedCurrency,
            isFromCache: false,
          );
          if (parsed != null) return parsed;
        } else {
          AppLogger.warn(
            'zakat-nisab returned HTTP ${res.statusCode} for $normalizedCurrency',
          );
        }
      } catch (e) {
        AppLogger.warn('zakat-nisab request failed', error: e);
      }
    }

    // Try cached snapshot for this currency
    final cached = await getCachedWithMeta(cacheKey);
    if (cached != null && cached['body'] is Map<String, dynamic>) {
      final ts = DateTime.tryParse(cached['ts']?.toString() ?? '');
      final parsed = NisabSnapshot.tryParseApi(
        cached['body'] as Map<String, dynamic>,
        fallbackCurrency: normalizedCurrency,
        isFromCache: true,
        cachedTimestamp: ts,
      );
      if (parsed != null) return parsed;
    }

    // Pure classical gram fallback (consistent 87.48g / 612.36g — fixes B8)
    return NisabSnapshot(
      currency: currency.toUpperCase(),
      goldWeightGrams: IslamicConstants.classicalGoldNisabGrams,
      silverWeightGrams: IslamicConstants.classicalSilverNisabGrams,
      isFromCache: true,
    );
  }

  /// Fetches supplementary fasting metadata (white days / Ayyam al-Bid) if online.
  /// Core Sehri & Iftar times are always computed deterministically on-device.
  static Future<FastingApiInfo?> fetchFastingSupplemental(
    double lat,
    double lon,
  ) async {
    final cacheKey =
        'cache_fasting_v2_${lat.toStringAsFixed(2)}_${lon.toStringAsFixed(2)}';
    final online = await hasNetworkConnection();
    if (online) {
      final uri = Uri.parse('$defaultBase/fasting/').replace(
        queryParameters: {
          'lat': lat.toString(),
          'lon': lon.toString(),
          'api_key': ?apiKey,
        },
      );
      try {
        final res = await http.get(uri).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final body = json.decode(res.body) as Map<String, dynamic>;
          await _saveCached(cacheKey, body);
          return FastingApiInfo.tryParse(body);
        }
      } catch (e) {
        AppLogger.warn('fasting supplemental request failed', error: e);
      }
    }

    final cached = await getCachedWithMeta(cacheKey);
    if (cached != null && cached['body'] is Map<String, dynamic>) {
      return FastingApiInfo.tryParse(cached['body'] as Map<String, dynamic>);
    }
    return null;
  }

  static Future<void> _saveCached(
    String key,
    Map<String, dynamic> body,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wrapper = json.encode({
        'ts': DateTime.now().toIso8601String(),
        'body': body,
      });
      await prefs.setString(key, wrapper);
    } catch (e) {
      AppLogger.warn('Cache write failed for $key', error: e);
    }
  }

  static Future<Map<String, dynamic>?> getCachedWithMeta(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(key);
      if (s == null) return null;
      final wrapper = json.decode(s) as Map<String, dynamic>;
      return {'ts': wrapper['ts']?.toString(), 'body': wrapper['body']};
    } catch (e) {
      AppLogger.warn('Cache read failed for $key', error: e);
      return null;
    }
  }
}
