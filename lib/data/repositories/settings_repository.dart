import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/app_logger.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  static const String _prefsKey = 'qa_app_settings_v2';

  Future<AppSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      return AppSettings.fromJsonString(raw);
    } catch (e, st) {
      AppLogger.error('Failed to load AppSettings', error: e, stackTrace: st);
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, settings.toJsonString());
    } catch (e, st) {
      AppLogger.error('Failed to save AppSettings', error: e, stackTrace: st);
    }
  }
}
