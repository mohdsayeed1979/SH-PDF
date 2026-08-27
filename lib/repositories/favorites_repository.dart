import '../models/tool.dart';
import '../models/tool_catalog.dart';
import '../services/preferences/preferences_service.dart';

/// Local favourite-tools store (spec §46). Works without an account.
class FavoritesRepository {
  FavoritesRepository(this._prefs);

  final PreferencesService _prefs;

  Set<String> loadIds() => _prefs.getFavorites().toSet();

  List<Tool> loadTools() =>
      loadIds().map(ToolCatalog.byId).whereType<Tool>().toList();

  bool isFavorite(String toolId) => loadIds().contains(toolId);

  Future<Set<String>> toggle(String toolId) async {
    final ids = loadIds();
    if (!ids.add(toolId)) ids.remove(toolId);
    await _prefs.setFavorites(ids.toList());
    return ids;
  }

  Future<void> clear() => _prefs.setFavorites(const []);
}
