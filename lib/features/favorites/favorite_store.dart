import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/football.dart';
import '../../data/services/local_store.dart';
import '../account/account_controller.dart';

class FavoriteStore extends ChangeNotifier {
  FavoriteStore(this._storage, {AccountController? account})
    : _account = account ?? AccountController(),
      _ownsAccount = account == null {
    _account.addListener(_accountChanged);
  }

  final LocalStore _storage;
  final AccountController _account;
  final bool _ownsAccount;
  Set<String> _keys = {};
  Map<int, Team> _teams = {};
  bool _ready = false;
  String? _syncError;
  Future<void>? _syncTask;
  String? _lastSyncedUserId;

  bool get ready => _ready;
  String? get syncError => _syncError;
  Set<String> get keys => Set.unmodifiable(_keys);
  List<Team> get teams => _teams.values.toList();

  bool contains(String key) => key.startsWith('team:')
      ? _teams.containsKey(int.tryParse(key.substring(5)))
      : _keys.contains(key);

  Future<void> load() async {
    await _account.initialize();
    _keys = await _storage.readFavorites();
    _teams = {
      for (final row in await _storage.readFavoriteTeams())
        (row['id'] as int? ?? 0): Team.fromJson(row),
    };
    _ready = true;
    _lastSyncedUserId = _account.userId;
    notifyListeners();
    await _syncFromCloud();
  }

  Future<void> toggle(String key) async {
    final adding = !_keys.contains(key);
    if (adding) {
      _keys.add(key);
    } else {
      _keys.remove(key);
    }
    notifyListeners();
    await _storage.writeFavorites(_keys);

    final code = key.startsWith('competition:')
        ? key.substring('competition:'.length)
        : null;
    if (code == null || code.isEmpty) return;

    await _waitForSync();
    final client = _account.client;
    final userId = _account.userId;
    if (client == null || userId == null) return;

    try {
      if (adding) {
        await client.from('favorite_competitions').upsert(
          {'user_id': userId, 'competition_code': code},
          onConflict: 'user_id,competition_code',
        );
      } else {
        await client
            .from('favorite_competitions')
            .delete()
            .eq('user_id', userId)
            .eq('competition_code', code);
      }
      _syncError = null;
    } on Object {
      _syncError = 'Sinkronisasi tertunda; favorit tetap tersimpan lokal.';
    }
    notifyListeners();
  }

  Future<void> toggleTeam(Team team) async {
    final removing = _teams.remove(team.id) != null;
    if (!removing) _teams[team.id] = team;
    notifyListeners();
    await _storage.writeFavoriteTeams(
      _teams.values.map((item) => item.toJson()),
    );

    await _waitForSync();
    final client = _account.client;
    final userId = _account.userId;
    if (client == null || userId == null) return;

    try {
      if (removing) {
        await client
            .from('favorite_teams')
            .delete()
            .eq('user_id', userId)
            .eq('team_id', team.id);
      } else {
        await client.from('favorite_teams').upsert(
          {
            'user_id': userId,
            'team_id': team.id,
            'team_name': team.name,
            'short_name': team.shortName,
            'crest_url': team.crest,
            'country': team.country,
          },
          onConflict: 'user_id,team_id',
        );
      }
      _syncError = null;
    } on Object {
      _syncError = 'Sinkronisasi tertunda; favorit tetap tersimpan lokal.';
    }
    notifyListeners();
  }

  void _accountChanged() {
    final previousUserId = _lastSyncedUserId;
    final currentUserId = _account.userId;
    if (currentUserId == previousUserId) return;
    _lastSyncedUserId = currentUserId;

    if (!_ready) return;
    if (previousUserId != null && currentUserId == null) {
      unawaited(_clearAfterSignOut());
    } else if (currentUserId != null) {
      unawaited(_syncFromCloud());
    }
  }

  Future<void> _clearAfterSignOut() async {
    await _waitForSync();
    if (_account.userId != null) return;
    _keys.clear();
    _teams.clear();
    await _storage.writeFavorites(_keys);
    await _storage.writeFavoriteTeams(const []);
    _syncError = null;
    notifyListeners();
  }

  Future<void> _waitForSync() async {
    final task = _syncTask;
    if (task != null) await task;
  }

  Future<void> _syncFromCloud() async {
    if (!_ready) return;
    final client = _account.client;
    final userId = _account.userId;
    if (client == null || userId == null) return;

    final pending = _syncTask;
    if (pending != null) {
      await pending;
      if (_account.userId != userId) await _syncFromCloud();
      return;
    }

    final task = _mergeAndUpload(client, userId);
    _syncTask = task;
    try {
      await task;
    } finally {
      if (identical(_syncTask, task)) _syncTask = null;
    }
    if (_account.userId != userId) await _syncFromCloud();
  }

  Future<void> _mergeAndUpload(SupabaseClient client, String userId) async {
    try {
      final migrateLegacy = !await _storage.hasMigratedFavoritesToCloud(userId);
      final cloudCompetitions = await client
          .from('favorite_competitions')
          .select('competition_code');
      final cloudTeams = await client
          .from('favorite_teams')
          .select('team_id,team_name,short_name,crest_url,country');

      final cloudKeys = <String>{};
      for (final row in cloudCompetitions) {
        final code = row['competition_code'] as String?;
        if (code != null && code.isNotEmpty) {
          cloudKeys.add('competition:$code');
        }
      }

      final cloudTeamMap = <int, Team>{};
      for (final row in cloudTeams) {
        final id = (row['team_id'] as num?)?.toInt();
        final name = row['team_name'] as String?;
        if (id == null || name == null || name.isEmpty) continue;
        cloudTeamMap[id] = Team(
          id: id,
          name: name,
          shortName: row['short_name'] as String?,
          crest: row['crest_url'] as String?,
          country: row['country'] as String?,
        );
      }

      if (migrateLegacy) {
        _keys.addAll(cloudKeys);
        _teams.addAll(cloudTeamMap);
      } else {
        // Device-local values from a previously signed-in user must never
        // be uploaded to a different account after an account switch.
        _keys = cloudKeys;
        _teams = cloudTeamMap;
      }

      await _storage.writeFavorites(_keys);
      await _storage.writeFavoriteTeams(
        _teams.values.map((team) => team.toJson()),
      );

      if (migrateLegacy) {
        final codes = _keys
            .where((key) => key.startsWith('competition:'))
            .map((key) => key.substring('competition:'.length))
            .where((code) => code.isNotEmpty)
            .toList();
        if (codes.isNotEmpty) {
          await client.from('favorite_competitions').upsert(
            [
              for (final code in codes)
                {'user_id': userId, 'competition_code': code},
            ],
            onConflict: 'user_id,competition_code',
          );
        }

        if (_teams.isNotEmpty) {
          await client.from('favorite_teams').upsert(
            [
              for (final team in _teams.values)
                {
                  'user_id': userId,
                  'team_id': team.id,
                  'team_name': team.name,
                  'short_name': team.shortName,
                  'crest_url': team.crest,
                  'country': team.country,
                },
            ],
            onConflict: 'user_id,team_id',
          );
        }
        await _storage.markFavoritesMigratedToCloud(userId);
      }
      _syncError = null;
    } on Object {
      _syncError = 'Sinkronisasi tertunda; favorit tetap tersimpan lokal.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _account.removeListener(_accountChanged);
    if (_ownsAccount) _account.dispose();
    super.dispose();
  }
}
