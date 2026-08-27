import 'package:flutter/foundation.dart';

import '../models/recent_entry.dart';
import '../repositories/recent_files_repository.dart';

class RecentFilesNotifier extends ChangeNotifier {
  RecentFilesNotifier(this._repo) : _entries = _repo.load();

  final RecentFilesRepository _repo;
  List<RecentEntry> _entries;

  List<RecentEntry> get entries => List.unmodifiable(_entries);
  bool get isEmpty => _entries.isEmpty;

  Future<void> record(RecentEntry entry) async {
    _entries = await _repo.add(entry);
    notifyListeners();
  }

  Future<void> clear() async {
    await _repo.clear();
    _entries = [];
    notifyListeners();
  }
}
