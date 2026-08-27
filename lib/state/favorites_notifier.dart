import 'package:flutter/foundation.dart';

import '../models/tool.dart';
import '../repositories/favorites_repository.dart';

class FavoritesNotifier extends ChangeNotifier {
  FavoritesNotifier(this._repo) : _ids = _repo.loadIds();

  final FavoritesRepository _repo;
  Set<String> _ids;

  Set<String> get ids => _ids;
  bool isFavorite(String toolId) => _ids.contains(toolId);
  List<Tool> get tools => _repo.loadTools();

  Future<void> toggle(String toolId) async {
    _ids = await _repo.toggle(toolId);
    notifyListeners();
  }

  Future<void> clear() async {
    await _repo.clear();
    _ids = {};
    notifyListeners();
  }
}
