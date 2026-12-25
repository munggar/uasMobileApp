import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';


class LocalStore {
  static const _favoritesKey = 'touchline.favorites.v1';
  static const _favoriteTeamsKey = 'touchline.favoriteTeams.v1';
  static const _cachePrefix = 'touchline.cache.v1.';
  static const _restrictedKey = 'touchline.restricted.v1';
  static const _legacyFavoritesMigratedKey =
      'touchline.favoritesCloudMigration.v1';
  final Map<String, Future<void>> _pendingFavoriteQueueTails = {};
  static String _favoritesMigratedKey(String userId) =>
      'touchline.favoritesCloudMigration.v2.$userId';
  static const _favoritesOwnerKey = 'touchline.favoritesOwner.v1';
  static String _pendingFavoriteChangesKey(String userId) =>
      'touchline.pendingFavoriteChanges.v1.$userId';

  Future<bool> hasMigratedFavoritesToCloud(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final userMarker = _favoritesMigratedKey(userId);
    if (prefs.getBool(userMarker) == true) return true;

    // Older releases stored one global flag. If it was already set, local
    // favorites may belong to a different account. Treat cloud as authoritative
    // rather than importing that device cache into whichever account logs in.
    if (prefs.getBool(_legacyFavoritesMigratedKey) == true) {
      await prefs.setBool(userMarker, true);
      return true;
    }
    return false;
  }

  Future<void> markFavoritesMigratedToCloud(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_favoritesMigratedKey(userId), true);
  }

  Future<String?> readFavoritesOwner() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_favoritesOwnerKey);
  }

  Future<void> writeFavoritesOwner(String? userId) async {
    final prefs = await SharedPreferences.getInstance();
    if (userId == null || userId.isEmpty) {
      await prefs.remove(_favoritesOwnerKey);
    } else {
      await prefs.setString(_favoritesOwnerKey, userId);
    }
  }

  Future<T> _withPendingFavoriteQueueLock<T>(
    String userId,
    Future<T> Function() operation,
  ) {
    final previous = _pendingFavoriteQueueTails[userId] ?? Future<void>.value();
    final next = previous.then<T>((_) => operation());
    final tail = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    _pendingFavoriteQueueTails[userId] = tail;
    return next.whenComplete(() {
      if (identical(_pendingFavoriteQueueTails[userId], tail)) {
        _pendingFavoriteQueueTails.remove(userId);
      }
    });
  }

  Future<List<Map<String, dynamic>>> _readPendingFavoriteChanges(
    String userId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingFavoriteChangesKey(userId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((value) => Map<String, dynamic>.from(value))
          .toList();
    } on Object {
      await prefs.remove(_pendingFavoriteChangesKey(userId));
      return [];
    }
  }

  Future<void> _writePendingFavoriteChanges(
    String userId,
    List<Map<String, dynamic>> changes,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _pendingFavoriteChangesKey(userId);
    if (changes.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, jsonEncode(changes));
    }
  }

  Future<List<Map<String, dynamic>>> readPendingFavoriteChanges(
    String userId,
  ) => _withPendingFavoriteQueueLock(
    userId,
    () => _readPendingFavoriteChanges(userId),
  );

  /// Persist the newest operation for a favorite before attempting network I/O.
  /// Each replacement gets a revision so an older in-flight flush cannot erase it.
  Future<void> queueFavoriteChange(
    String userId,
    Map<String, dynamic> change,
  ) => _withPendingFavoriteQueueLock(userId, () async {
    final key = change['key'];
    if (key is! String || key.isEmpty) {
      throw ArgumentError.value(key, 'change.key', 'Must be a non-empty string');
    }
    final changes = await _readPendingFavoriteChanges(userId);
    final index = changes.indexWhere((item) => item['key'] == key);
    final previousRevision = index == -1
        ? 0
        : (changes[index]['_revision'] as num?)?.toInt() ?? 0;
    final queued = <String, dynamic>{
      ...change,
      '_revision': previousRevision + 1,
    };
    if (index == -1) {
      changes.add(queued);
    } else {
      changes[index] = queued;
    }
    await _writePendingFavoriteChanges(userId, changes);
  });

  /// Remove only the exact operations that completed. A newer replacement for
  /// the same favorite remains queued for the next flush.
  Future<void> removeFlushedFavoriteChanges(
    String userId,
    List<Map<String, dynamic>> flushedChanges,
  ) => _withPendingFavoriteQueueLock(userId, () async {
    final remaining = await _readPendingFavoriteChanges(userId);
    for (final flushed in flushedChanges) {
      final key = flushed['key'];
      final revision = flushed['_revision'];
      final index = remaining.indexWhere(
        (queued) =>
            queued['key'] == key && queued['_revision'] == revision,
      );
      if (index >= 0) remaining.removeAt(index);
    }
    await _writePendingFavoriteChanges(userId, remaining);
  });

  Future<void> clearPendingFavoriteChanges(String userId) =>
      _withPendingFavoriteQueueLock(userId, () async {
        await _writePendingFavoriteChanges(userId, const []);
      });

  Future<Set<String>> readRestricted() async =>
      (await SharedPreferences.getInstance())
          .getStringList(_restrictedKey)
          ?.toSet() ??
      {};

  Future<void> addRestricted(String route) async {
    final prefs = await SharedPreferences.getInstance();
    final routes = (prefs.getStringList(_restrictedKey) ?? <String>[]).toSet()
      ..add(route);
    await prefs.setStringList(_restrictedKey, routes.toList());
  }

  Future<Set<String>> readFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoritesKey) ?? const <String>[]).toSet();
  }

  Future<void> writeFavorites(Set<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, keys.toList()..sort());
  }

  Future<List<Map<String, dynamic>>> readFavoriteTeams() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_favoriteTeamsKey) ?? const <String>[];
    return values
        .map((value) => jsonDecode(value))
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Future<void> writeFavoriteTeams(Iterable<Map<String, dynamic>> teams) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _favoriteTeamsKey,
      teams.map(jsonEncode).toList(),
    );
  }

  Future<({DateTime savedAt, Map<String, dynamic> data})?> readCache(
    String key,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_cachePrefix$key');
    if (raw == null) return null;
    try {
      final value = jsonDecode(raw) as Map<String, dynamic>;
      return (
        savedAt: DateTime.parse(value['savedAt'] as String),
        data: value['data'] as Map<String, dynamic>,
      );
    } on Object {
      await prefs.remove('$_cachePrefix$key');
      return null;
    }
  }

  Future<void> writeCache(String key, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_cachePrefix$key',
      jsonEncode({'savedAt': DateTime.now().toIso8601String(), 'data': data}),
    );
  }

  Future<void> invalidateCache([String? key]) async {
    final prefs = await SharedPreferences.getInstance();
    if (key != null) {
      await prefs.remove('$_cachePrefix$key');
      return;
    }
    for (final name
        in prefs
            .getKeys()
            .where((name) => name.startsWith(_cachePrefix))
            .toList()) {
      await prefs.remove(name);
    }
  }
}
