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
  Future<void>? _pendingFlushTask;
  bool _syncRequested = false;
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

    final owner = await _storage.readFavoritesOwner();
    final currentUserId = _account.userId;
    _keys = await _storage.readFavorites();
    _teams = {
      for (final row in await _storage.readFavoriteTeams())
        (row['id'] as int? ?? 0): Team.fromJson(row),
    };

    // A local cache owned by another account (or left behind after sign-out)
    // must never be imported into the current user's cloud account.
    if (owner != null && owner != currentUserId) {
      _keys.clear();
      _teams.clear();
      await _storage.writeFavorites(_keys);
      await _storage.writeFavoriteTeams(const []);
    }

    _ready = true;
    _lastSyncedUserId = currentUserId;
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
    final userId = _account.userId;
    if (userId == null) {
      // Favorites changed while signed out are unowned local preferences.
      await _storage.writeFavoritesOwner(null);
      return;
    }
    final recordedOwner = await _storage.readFavoritesOwner();
    if (recordedOwner == null || recordedOwner == userId) {
      await _storage.writeFavoritesOwner(userId);
    }
    if (code == null || code.isEmpty) return;

    await _queueAndFlush(
      userId,
      {
        'key': 'competition:$code',
        'type': 'competition',
        'action': adding ? 'add' : 'remove',
        'competition_code': code,
      },
    );
  }

  Future<void> toggleTeam(Team team) async {
    final removing = _teams.remove(team.id) != null;
    if (!removing) _teams[team.id] = team;
    notifyListeners();
    await _storage.writeFavoriteTeams(
      _teams.values.map((item) => item.toJson()),
    );

    final userId = _account.userId;
    if (userId == null) {
      await _storage.writeFavoritesOwner(null);
      return;
    }
    final recordedOwner = await _storage.readFavoritesOwner();
    if (recordedOwner == null || recordedOwner == userId) {
      await _storage.writeFavoritesOwner(userId);
    }
    await _queueAndFlush(
      userId,
      {
        'key': 'team:${team.id}',
        'type': 'team',
        'action': removing ? 'remove' : 'add',
        'team_id': team.id,
        'team_name': team.name,
        'short_name': team.shortName,
        'crest_url': team.crest,
        'country': team.country,
      },
    );
  }

  Future<void> _queueAndFlush(
    String userId,
    Map<String, dynamic> change,
  ) async {
    await _storage.queueFavoriteChange(userId, change);
    await _waitForSync();
    final client = _account.client;
    if (client == null || _account.userId != userId) {
      _syncError = 'Perubahan favorit tersimpan lokal dan menunggu sinkronisasi.';
      notifyListeners();
      return;
    }
    await _flushPendingChanges(client, userId);
    notifyListeners();
  }

  void _accountChanged() {
    final previousUserId = _lastSyncedUserId;
    final currentUserId = _account.userId;
    if (currentUserId == previousUserId) return;
    _lastSyncedUserId = currentUserId;

    if (!_ready) return;
    if (previousUserId != null && currentUserId == null) {
      unawaited(_clearAfterSignOut(previousUserId));
    } else if (currentUserId != null) {
      // A->B changes are safe: _mergeAndUpload checks the recorded local owner
      // and replaces A's cache with B's cloud rows rather than importing it.
      unawaited(_syncFromCloud());
    }
  }

  Future<void> _clearAfterSignOut(String previousUserId) async {
    await _waitForSync();
    if (_account.userId != null) return;
    _keys.clear();
    _teams.clear();
    await _storage.writeFavorites(_keys);
    await _storage.writeFavoriteTeams(const []);
    // Keep the previous owner marker. A different account must not inherit
    // this device's former user's cached favorites.
    await _storage.writeFavoritesOwner(previousUserId);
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
      // A newer session may have replaced the one being synchronized. Mark a
      // follow-up pass instead of recursively waiting on the same future.
      _syncRequested = true;
      await pending;
      return;
    }

    final task = _mergeAndUpload(client, userId);
    _syncTask = task;
    try {
      await task;
    } finally {
      if (identical(_syncTask, task)) _syncTask = null;
    }

    final repeat = _syncRequested || _account.userId != userId;
    _syncRequested = false;
    if (repeat) await _syncFromCloud();
  }

  Future<void> _mergeAndUpload(SupabaseClient client, String userId) async {
    try {
      final localOwner = await _storage.readFavoritesOwner();
      final migrationPending =
          !await _storage.hasMigratedFavoritesToCloud(userId);
      final mayImportLegacy = localOwner == null || localOwner == userId;
      if (!mayImportLegacy) {
        // Hide the previous account's cache immediately, before network reads.
        _keys.clear();
        _teams.clear();
        await _storage.writeFavorites(_keys);
        await _storage.writeFavoriteTeams(const []);
      }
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

      if (migrationPending && mayImportLegacy) {
        _keys.addAll(cloudKeys);
        _teams.addAll(cloudTeamMap);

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
      } else {
        // Existing cloud state wins unless this UID has an explicit queued
        // add/remove operation. Local data from another UID is never imported.
        _keys = cloudKeys;
        _teams = cloudTeamMap;
      }

      await _storage.writeFavorites(_keys);
      await _storage.writeFavoriteTeams(
        _teams.values.map((team) => team.toJson()),
      );
      await _storage.writeFavoritesOwner(userId);
      await _storage.markFavoritesMigratedToCloud(userId);

      // Apply queued changes locally first, then replay them remotely. If the
      // network fails, the queue remains durable and the UI retains the user's
      // latest intended state.
      await _flushPendingChanges(client, userId);
    } on Object {
      _syncError = 'Sinkronisasi tertunda; perubahan favorit disimpan lokal.';
    }
    notifyListeners();
  }

  Future<void> _flushPendingChanges(
    SupabaseClient client,
    String userId,
  ) async {
    final pending = _pendingFlushTask;
    if (pending != null) {
      await pending;
      if (_account.userId == userId) {
        await _flushPendingChanges(client, userId);
      }
      return;
    }

    final task = _flushPendingChangesUntilEmpty(client, userId);
    _pendingFlushTask = task;
    try {
      await task;
    } finally {
      if (identical(_pendingFlushTask, task)) _pendingFlushTask = null;
    }
  }

  Future<void> _flushPendingChangesUntilEmpty(
    SupabaseClient client,
    String userId,
  ) async {
    while (_account.userId == userId) {
      final changes = await _storage.readPendingFavoriteChanges(userId);
      if (changes.isEmpty) {
        _syncError = null;
        return;
      }

      for (final change in changes) {
        _applyPendingChangeLocally(change);
      }
      await _storage.writeFavorites(_keys);
      await _storage.writeFavoriteTeams(
        _teams.values.map((team) => team.toJson()),
      );

      try {
        for (final change in changes) {
          if (_account.userId != userId) {
            throw const AccountException(
              'Sesi berubah sebelum sinkronisasi favorit selesai.',
            );
          }
          final type = change['type'];
          final action = change['action'];
          if (type == 'competition') {
            final code = change['competition_code'] as String?;
            if (code == null || code.isEmpty) continue;
            if (action == 'add') {
              await client.from('favorite_competitions').upsert(
                {'user_id': userId, 'competition_code': code},
                onConflict: 'user_id,competition_code',
              );
            } else if (action == 'remove') {
              await client
                  .from('favorite_competitions')
                  .delete()
                  .eq('user_id', userId)
                  .eq('competition_code', code);
            }
          } else if (type == 'team') {
            final teamId = (change['team_id'] as num?)?.toInt();
            if (teamId == null) continue;
            if (action == 'remove') {
              await client
                  .from('favorite_teams')
                  .delete()
                  .eq('user_id', userId)
                  .eq('team_id', teamId);
            } else if (action == 'add') {
              await client.from('favorite_teams').upsert(
                {
                  'user_id': userId,
                  'team_id': teamId,
                  'team_name': change['team_name'],
                  'short_name': change['short_name'],
                  'crest_url': change['crest_url'],
                  'country': change['country'],
                },
                onConflict: 'user_id,team_id',
              );
            }
          }
        }
        await _storage.removeFlushedFavoriteChanges(userId, changes);
      } on Object {
        _syncError = 'Perubahan favorit tersimpan lokal dan akan disinkronkan ulang.';
        return;
      }
    }
  }

  void _applyPendingChangeLocally(Map<String, dynamic> change) {
    final action = change['action'];
    if (change['type'] == 'competition') {
      final code = change['competition_code'] as String?;
      if (code == null || code.isEmpty) return;
      final key = 'competition:$code';
      if (action == 'add') {
        _keys.add(key);
      } else if (action == 'remove') {
        _keys.remove(key);
      }
    } else if (change['type'] == 'team') {
      final teamId = (change['team_id'] as num?)?.toInt();
      if (teamId == null) return;
      if (action == 'remove') {
        _teams.remove(teamId);
      } else if (action == 'add') {
        final name = change['team_name'] as String?;
        if (name == null || name.isEmpty) return;
        _teams[teamId] = Team(
          id: teamId,
          name: name,
          shortName: change['short_name'] as String?,
          crest: change['crest_url'] as String?,
          country: change['country'] as String?,
        );
      }
    }
  }

  @override
  void dispose() {
    _account.removeListener(_accountChanged);
    if (_ownsAccount) _account.dispose();
    super.dispose();
  }
}
