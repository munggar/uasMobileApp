import 'package:flutter/foundation.dart';

import '../../data/services/local_store.dart';
import '../../data/models/football.dart';

class FavoriteStore extends ChangeNotifier {
  FavoriteStore(this._storage);
  final LocalStore _storage;
  Set<String> _keys = {};
  Map<int, Team> _teams = {};
  bool _ready = false;
  bool get ready => _ready;
  Set<String> get keys => Set.unmodifiable(_keys);
  List<Team> get teams => _teams.values.toList();
  bool contains(String key) => key.startsWith('team:')
      ? _teams.containsKey(int.tryParse(key.substring(5)))
      : _keys.contains(key);
  Future<void> load() async {
    _keys = await _storage.readFavorites();
    _teams = {
      for (final row in await _storage.readFavoriteTeams())
        (row['id'] as int? ?? 0): Team.fromJson(row),
    };
    _ready = true;
    notifyListeners();
  }

  Future<void> toggle(String key) async {
    if (_keys.contains(key)) {
      _keys.remove(key);
    } else {
      _keys.add(key);
    }
    notifyListeners();
    await _storage.writeFavorites(_keys);
  }

  Future<void> toggleTeam(Team team) async {
    if (_teams.remove(team.id) == null) {
      _teams[team.id] = team;
    }
    notifyListeners();
    await _storage.writeFavoriteTeams(
      _teams.values.map((team) => team.toJson()),
    );
  }
}
