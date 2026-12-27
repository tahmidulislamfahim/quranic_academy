import '../data/models/prayer_models.dart';
import 'api_service.dart';

class ZakatService {
  static Future<NisabSnapshot> getNisabSnapshot({
    required String currency,
  }) {
    return ApiService.fetchNisabSnapshot(currency: currency);
  }
}
