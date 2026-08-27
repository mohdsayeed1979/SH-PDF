import '../models/cv_data.dart';
import '../services/preferences/preferences_service.dart';

/// Persists the single local CV document (spec §21).
class CvRepository {
  CvRepository(this._prefs);

  final PreferencesService _prefs;

  CvData load() {
    final raw = _prefs.getCvJson();
    if (raw == null || raw.isEmpty) return CvData();
    try {
      return CvData.decode(raw);
    } catch (_) {
      return CvData();
    }
  }

  Future<void> save(CvData data) => _prefs.setCvJson(data.encode());

  Future<void> clear() => _prefs.clearCv();
}
