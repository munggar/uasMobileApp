import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  static const _favoritesKey = 'touchline.favorites.v1';
  static const _favoriteTeamsKey = 'touchline.favoriteTeams.v1';
  static const _cachePrefix = 'touchline.cache.v1.';
  static const _restrictedKey = 'touchline.restricted.v1';
  static String _favoritesMigratedKey(String userId) =>
      'touchline.favoritesCloudMigration.v2.$userId';
  static const _favoritesOwnerKey = 'touchline.favoritesOwner.v1';
  static String _pendingFavoriteChangesKey(String userId) =>
      'touchline.pendingFavoriteChanges.v1.$userId';

  Future<bool> hasMigratedFavoritesToCloud(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_favoritesMigratedKey(userId)) ?? false;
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

  Future<List<Map<String, dynamic>>> readPendingFavoriteChanges(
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

  /// Persist the newest operation for a favorite before attempting network I/O.
  /// Replaying upserts/deletes is safe, so an interrupted flush is idempotent.
  Future<void> queueFavoriteChange(
    String userId,
    Map<String, dynamic> change,
  ) async {
    final key = change['key'];
    if (key is! String || key.isEmpty) {
      throw ArgumentError.value(key, 'change.key', 'Must be a non-empty string');
    }
    final changes = await readPendingFavoriteChanges(userId);
    final index = changes.indexWhere((item) => item['key'] == key);
    if (index == -1) {
      changes.add(Map<String, dynamic>.from(change));
    } else {
      changes[index] = Map<String, dynamic>.from(change);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingFavoriteChangesKey(userId), jsonEncode(changes));
  }

  Future<void> clearPendingFavoriteChanges(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingFavoriteChangesKey(userId));
  }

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
