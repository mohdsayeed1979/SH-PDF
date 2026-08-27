import 'dart:convert';

import '../models/recent_entry.dart';
import '../services/preferences/preferences_service.dart';

/// Local history of completed operations (spec §45). Capped so it can't grow
/// without bound. Metadata only.
class RecentFilesRepository {
  RecentFilesRepository(this._prefs, {this.maxEntries = 40});

  final PreferencesService _prefs;
  final int maxEntries;

  List<RecentEntry> load() {
    final raw = _prefs.getRecentJson();
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => RecentEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<RecentEntry>> add(RecentEntry entry) async {
    final entries = load()..insert(0, entry);
    final trimmed = entries.length > maxEntries
        ? entries.sublist(0, maxEntries)
        : entries;
    await _prefs.setRecentJson(
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
    return trimmed;
  }

  Future<void> clear() => _prefs.clearHistory();
}
