import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/football.dart';
import '../models/api_failure.dart';
import '../models/competition_matches.dart';
import 'api_transport_contract.dart';
import 'api_transport_factory.dart';
import 'local_store.dart';

export 'api_transport_contract.dart';
export '../models/api_failure.dart';

class CacheSnapshot {
  const CacheSnapshot(this.updatedAt, this.cached);
  final DateTime updatedAt;
  final bool cached;
}

class FootballApi {
  FootballApi({
    String? token,
    ApiTransport? transport,
    LocalStore? storage,
    String baseUrl = 'https://api.football-data.org/v4',
    this._requestLimitPerMinute = 9,
    this._maxConcurrentRequests = 4,
  }) : _token = token ?? const String.fromEnvironment('FOOTBALL_DATA_API_KEY'),
       _transport = transport ?? createDefaultApiTransport(),
       _storage = storage ?? LocalStore(),
       _baseUri = Uri.parse(baseUrl);
  final String _token;
  final ApiTransport _transport;
  final LocalStore _storage;
  final int _requestLimitPerMinute;
  final int _maxConcurrentRequests;
  final Uri _baseUri;
  bool get hasApiKey => _token.isNotEmpty;
  ApiFailure get missingApiKeyFailure => const ApiFailure(
    'Tambahkan API key melalui --dart-define=FOOTBALL_DATA_API_KEY=...',
    kind: ApiFailureKind.configuration,
  );
  final Map<String, ({DateTime saved, Object value})> _cache = {};
  final Map<String, Future<Object>> _pending = {};
  final List<DateTime> _requests = [];
  DateTime? _blockedUntil;
  DateTime? _lastUpdated;
  DateTime? get lastUpdated => _lastUpdated;
  bool lastResponseCached = false;
  final Set<String> _restricted = {};
  final Map<String, DateTime> _savedAt = {};
  final Set<String> _cachedKeys = {};
  final Map<String, CacheSnapshot> _snapshotAliases = {};
  int _activeRequests = 0;
  CacheSnapshot? snapshotFor(String key) {
    final alias = _snapshotAliases[key];
    if (alias != null) return alias;
    final saved = _savedAt[key];
    return saved == null
        ? null
        : CacheSnapshot(saved, _cachedKeys.contains(key));
  }

  String matchesKey(String code, {DateTime? date, int? season}) {
    if (season != null) {
      return _seasonPath('competitions/$code/matches', season);
    }
    return _matchesPath(code, date ?? DateTime.now());
  }

  String matchesRangeKey(
    String code,
    DateTime from,
    DateTime to, {
    int? season,
  }) => _matchesRangePath(code, from, to, season: season);

  String _matchesPath(String code, DateTime date, {int? season}) {
    final localStart = DateTime(date.year, date.month, date.day);
    final utcStartDate = localStart.toUtc();
    final utcEndDate = DateTime(
      date.year,
      date.month,
      date.day + 1,
    ).subtract(const Duration(microseconds: 1)).toUtc();
    final from = utcStartDate.toIso8601String().substring(0, 10);
    final to = utcEndDate.toIso8601String().substring(0, 10);
    final seasonQuery = season == null ? '' : '&season=$season';
    return 'competitions/$code/matches?dateFrom=$from&dateTo=$to$seasonQuery';
  }

  String _matchesRangePath(
    String code,
    DateTime from,
    DateTime to, {
    int? season,
  }) {
    final start = DateTime(from.year, from.month, from.day).toUtc();
    final end = DateTime(
      to.year,
      to.month,
      to.day + 1,
    ).subtract(const Duration(microseconds: 1)).toUtc();
    return 'competitions/$code/matches?dateFrom=${_datePart(start)}&dateTo=${_datePart(end)}${season == null ? '' : '&season=$season'}';
  }

  String _matchesForCompetitionsPath(
    Iterable<String> codes,
    DateTime from,
    DateTime to,
  ) {
    final localStart = DateTime(from.year, from.month, from.day);
    final utcStart = localStart.toUtc();
    final utcEnd = DateTime(
      to.year,
      to.month,
      to.day + 1,
    ).subtract(const Duration(microseconds: 1)).toUtc();
    final params = <String, String>{
      'competitions': codes.join(','),
      'dateFrom': _datePart(utcStart),
      'dateTo': _datePart(utcEnd),
    };
    return 'matches?${Uri(queryParameters: params).query}';
  }

  String _datePart(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _seasonPath(String path, int season) => '$path?season=$season';

  String standingsKey(String code, {int? season}) => season == null
      ? 'competitions/$code/standings'
      : _seasonPath('competitions/$code/standings', season);
  String teamsKey(String code, {int? season}) => season == null
      ? 'competitions/$code/teams'
      : _seasonPath('competitions/$code/teams', season);
  String scorersKey(String code, {int? season}) => season == null
      ? 'competitions/$code/scorers'
      : _seasonPath('competitions/$code/scorers', season);
  bool isCached(String path) => _savedAt.containsKey(path);
  bool isRestricted(String code, String endpoint) =>
      _restricted.contains('$code/$endpoint');
  Future<void> invalidateCache() async {
    _cache.clear();
    _savedAt.clear();
    _snapshotAliases.clear();
    await _storage.invalidateCache();
  }

  Future<List<Match>> refreshMatches(String code, {DateTime? date}) async {
    final key = _matchesPath(code, date ?? DateTime.now());
    _cache.remove(key);
    _savedAt.remove(key);
    _snapshotAliases.remove(key);
    await _storage.invalidateCache(key);
    return matches(code, date: date);
  }

  Future<Object> _get(String path, Duration ttl) {
    final cached = _cache[path];
    if (cached != null &&
        DateTime.now().difference(cached.saved) <
            _effectiveTtl(path, cached.value, ttl)) {
      lastResponseCached = true;
      _cachedKeys.add(path);
      return Future<Object>.value(cached.value);
    }
    final existing = _pending[path];
    if (existing != null) return existing;
    final future = _load(path, ttl);
    _pending[path] = future;
    return future.whenComplete(() => _pending.remove(path));
  }

  Future<Object> _load(String path, Duration ttl) async {
    final local = await _storage.readCache(path);
    final now = DateTime.now();
    if (local != null &&
        now.difference(local.savedAt) < _effectiveTtl(path, local.data, ttl)) {
      lastResponseCached = true;
      _cache[path] = (saved: local.savedAt, value: local.data);
      _savedAt[path] = local.savedAt;
      _cachedKeys.add(path);
      _lastUpdated = local.savedAt;
      return local.data;
    }
    try {
      final result = await _fetch(path);
      lastResponseCached = false;
      if (_isUseful(path, result)) {
        _cache[path] = (saved: DateTime.now(), value: result);
        _savedAt[path] = DateTime.now();
        _cachedKeys.remove(path);
        _lastUpdated = DateTime.now();
        await _storage.writeCache(path, result as Map<String, dynamic>);
      }
      return result;
    } catch (_) {
      final stale = local ?? await _storage.readCache(path);
      if (stale != null) {
        lastResponseCached = true;
        _cache[path] = (saved: stale.savedAt, value: stale.data);
        _savedAt[path] = stale.savedAt;
        _cachedKeys.add(path);
        _lastUpdated = stale.savedAt;
        return stale.data;
      }
      rethrow;
    }
  }

  Duration _effectiveTtl(String path, Object data, Duration fallback) {
    final endpoint = path.split('?').first;
    if ((endpoint.endsWith('/matches') || endpoint == 'matches') &&
        data is Map<String, dynamic>) {
      final matches = data['matches'] as List<dynamic>? ?? [];
      if (matches.isNotEmpty &&
          matches.every(
            (item) =>
                item is Map<String, dynamic> && item['status'] == 'FINISHED',
          )) {
        return const Duration(hours: 6);
      }
      return const Duration(minutes: 15);
    }
    return fallback;
  }

  bool _isUseful(String path, Object data) {
    if (data is! Map<String, dynamic>) return false;
    final key = path.split('?').first;
    if (key.endsWith('/matches') || key == 'matches') {
      return data['matches'] is List<dynamic>;
    }
    if (key.endsWith('/teams')) {
      return data['teams'] is List<dynamic>;
    }
    if (key.endsWith('/scorers')) {
      return data['scorers'] is List<dynamic>;
    }
    if (key.endsWith('/standings')) {
      return data['standings'] is List<dynamic>;
    }
    return true;
  }

  Future<Object> _fetch(String path) async {
    if (!hasApiKey) throw missingApiKeyFailure;
    if (_blockedUntil != null && DateTime.now().isBefore(_blockedUntil!)) {
      throw const ApiFailure(
        'Batas permintaan API tercapai. Coba lagi beberapa saat.',
        kind: ApiFailureKind.rateLimited,
      );
    }
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final response = await _request(path);
        final body = response.body;
        _recordQuotaHeaders(response);
        if (response.statusCode == 429) {
          throw const ApiFailure(
            'Terlalu banyak permintaan. Data API dibatasi, coba lagi nanti.',
            kind: ApiFailureKind.rateLimited,
          );
        }
        if (response.statusCode == 401) {
          throw const ApiFailure(
            'API key tidak valid. Periksa konfigurasi token.',
            kind: ApiFailureKind.unauthorized,
          );
        }
        if (response.statusCode == 403) {
          final parts = path.split('/');
          if (parts.length > 1) {
            final route = '${parts[1]}/${parts.last.split('?').first}';
            _restricted.add(route);
            await _storage.addRestricted(route);
          }
          throw const ApiFailure(
            'Akses ini memerlukan paket Football-Data.org yang mendukung.',
            kind: ApiFailureKind.restricted,
          );
        }
        if (response.statusCode == 404) {
          throw const ApiFailure(
            'Data untuk kompetisi ini tidak tersedia.',
            kind: ApiFailureKind.httpStatus,
          );
        }
        if (response.statusCode >= 500 && attempt < 2) {
          await Future<void>.delayed(Duration(seconds: 1 << attempt));
          continue;
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw ApiFailure(
            'Layanan data merespons HTTP ${response.statusCode}.',
            kind: response.statusCode >= 500
                ? ApiFailureKind.serviceUnavailable
                : ApiFailureKind.httpStatus,
          );
        }
        final decoded = jsonDecode(body);
        if (decoded is! Map<String, dynamic>) {
          throw const ApiFailure(
            'Format data dari layanan tidak sesuai.',
            kind: ApiFailureKind.malformedResponse,
          );
        }
        return decoded;
      } on TimeoutException {
        if (attempt == 2) {
          throw const ApiFailure(
            'Permintaan melewati batas waktu.',
            kind: ApiFailureKind.timeout,
          );
        }
      } on SocketException {
        throw const ApiFailure(
          'Tidak ada koneksi jaringan ke layanan data.',
          kind: ApiFailureKind.network,
        );
      } on ApiNetworkException catch (error) {
        throw ApiFailure(
          'Browser tidak dapat membaca respons dari ${error.uri.host}. Periksa OPTIONS/CORS; browser juga menyamarkan kegagalan DNS, TLS, atau jaringan di DevTools.',
          kind: ApiFailureKind.browserCorsOrNetwork,
        );
      } on FormatException {
        throw const ApiFailure(
          'Respons data tidak dapat dibaca.',
          kind: ApiFailureKind.malformedResponse,
        );
      }
    }
    throw const ApiFailure(
      'Layanan sedang bermasalah. Coba lagi nanti.',
      kind: ApiFailureKind.serviceUnavailable,
    );
  }

  Future<void> _acquireRequestSlot() async {
    while (true) {
      final now = DateTime.now();
      _requests.removeWhere(
        (time) => now.difference(time) >= const Duration(minutes: 1),
      );
      if (_requests.length < _requestLimitPerMinute &&
          _activeRequests < _maxConcurrentRequests) {
        _requests.add(now);
        _activeRequests++;
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  Future<ApiResponse> _request(String path) async {
    await _acquireRequestSlot();
    try {
      return await _transport
          .get(
            _baseUri.resolve(
              '/${_baseUri.pathSegments.where((part) => part.isNotEmpty).join('/')}/$path',
            ),
            _token,
          )
          .timeout(const Duration(seconds: 15));
    } finally {
      _activeRequests--;
    }
  }

  void _recordQuotaHeaders(ApiResponse response) {
    final available = int.tryParse(
      response.headers['X-Requests-Available-Minute'] ?? '',
    );
    if (response.statusCode != 429 && (available == null || available > 0)) {
      return;
    }
    final reset = int.tryParse(
      response.headers['X-RequestCounter-Reset'] ?? '',
    );
    _blockedUntil = DateTime.now().add(
      Duration(seconds: reset != null && reset > 0 ? reset : 60),
    );
  }

  Future<List<Match>> matches(
    String code, {
    DateTime? date,
    int? season,
  }) async {
    final d = date ?? DateTime.now();
    final ttl = const Duration(minutes: 15);
    final data = await _get(
      season == null
          ? _matchesPath(code, d)
          : _matchesPath(code, d, season: season),
      ttl,
    ) as Map<String, dynamic>;
    final localDay = DateTime(d.year, d.month, d.day);
    return ((data['matches'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Match.fromJson)
        .where((match) {
          final local = match.utcDate.toLocal();
          return local.year == localDay.year &&
              local.month == localDay.month &&
              local.day == localDay.day;
        })
        .toList()
      ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
  }

  Future<List<FootballCompetition>> competitions() async {
    final data = await _get(
      'competitions',
      const Duration(hours: 24),
    ) as Map<String, dynamic>;
    return ((data['competitions'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(FootballCompetition.fromJson)
        .toList();
  }

  Future<FootballCompetition> competition(String code) async {
    final data = await _get(
      'competitions/$code',
      const Duration(hours: 24),
    ) as Map<String, dynamic>;
    return FootballCompetition.fromJson(data);
  }

  Future<List<Standing>> standings(String code, {int? season}) async {
    final data = await _get(
      season == null
          ? 'competitions/$code/standings'
          : _seasonPath('competitions/$code/standings', season),
      const Duration(minutes: 45),
    ) as Map<String, dynamic>;
    final lists = (data['standings'] as List<dynamic>?) ?? [];
    final containers = lists.whereType<Map<String, dynamic>>().toList();
    final totals = containers.where((item) => item['type'] == 'TOTAL').toList();
    final selected = totals.isEmpty ? containers : totals;
    return selected
        .expand((container) {
          final group = container['group'] as String?;
          return ((container['table'] as List<dynamic>?) ?? [])
              .whereType<Map<String, dynamic>>()
              .map((entry) => {...entry, '_group': group});
        })
        .map(Standing.fromJson)
        .toList();
  }

  Future<List<Match>> allMatches(String code, {int? season}) async {
    final path = season == null
        ? 'competitions/$code/matches'
        : _seasonPath('competitions/$code/matches', season);
    final data =
        await _get(path, const Duration(minutes: 15)) as Map<String, dynamic>;
    return ((data['matches'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Match.fromJson)
        .toList()
      ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
  }

  Future<List<Match>> matchesInRange(
    String code,
    DateTime from,
    DateTime to, {
    int? season,
  }) async {
    final data = await _get(
      _matchesRangePath(code, from, to, season: season),
      const Duration(minutes: 15),
    ) as Map<String, dynamic>;
    return ((data['matches'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Match.fromJson)
        .toList()
      ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
  }

  Future<List<CompetitionMatches>> matchesForCompetitions(
    Iterable<String> codes, {
    DateTime? date,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final uniqueCodes = codes.toSet().toList();
    final rangeStart = dateFrom ?? date ?? DateTime.now();
    final rangeEnd = dateTo ?? date ?? DateTime.now();
    final isRange = dateFrom != null || dateTo != null;
    if (uniqueCodes.length > 1) {
      try {
        final combinedKey = _matchesForCompetitionsPath(
          uniqueCodes,
          rangeStart,
          rangeEnd,
        );
        final data = await _get(
          combinedKey,
          const Duration(minutes: 15),
        ) as Map<String, dynamic>;
        final combinedSnapshot = snapshotFor(combinedKey);
        if (combinedSnapshot != null) {
          for (final code in uniqueCodes) {
            final aliasKey = isRange
                ? _matchesRangePath(code, rangeStart, rangeEnd)
                : _matchesPath(code, rangeStart);
            _snapshotAliases[aliasKey] = combinedSnapshot;
          }
        }
        final localStart = DateTime(
          rangeStart.year,
          rangeStart.month,
          rangeStart.day,
        );
        final localEnd = DateTime(
          rangeEnd.year,
          rangeEnd.month,
          rangeEnd.day + 1,
        );
        final allMatches =
            ((data['matches'] as List<dynamic>?) ?? [])
                .whereType<Map<String, dynamic>>()
                .map(Match.fromJson)
                .where((match) {
                  final local = match.utcDate.toLocal();
                  return !local.isBefore(localStart) &&
                      local.isBefore(localEnd);
                })
                .toList()
              ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
        final byCode = <String, List<Match>>{
          for (final code in uniqueCodes) code: <Match>[],
        };
        for (final match in allMatches) {
          final code = match.competitionCode;
          if (code != null && byCode.containsKey(code)) {
            byCode[code]!.add(match);
          }
        }
        return uniqueCodes
            .map((code) => CompetitionMatches(code, byCode[code]!))
            .toList();
      } on ApiFailure catch (error) {
        return uniqueCodes
            .map((code) => CompetitionMatches(code, const [], error: error))
            .toList();
      } catch (error) {
        final failure = ApiFailure('Gagal memuat semua kompetisi: $error');
        return uniqueCodes
            .map((code) => CompetitionMatches(code, const [], error: failure))
            .toList();
      }
    }
    final loaded = await Future.wait(
      uniqueCodes.map((code) async {
        try {
          return CompetitionMatches(
            code,
            isRange
                ? await matchesInRange(code, rangeStart, rangeEnd)
                : await matches(code, date: date),
          );
        } on ApiFailure catch (error) {
          return CompetitionMatches(code, const [], error: error);
        } catch (error) {
          return CompetitionMatches(
            code,
            const [],
            error: ApiFailure('Gagal memuat $code: $error'),
          );
        }
      }),
    );
    final seen = <int>{};
    return loaded
        .map(
          (group) => CompetitionMatches(
            group.code,
            group.matches.where((match) => seen.add(match.id)).toList(),
            error: group.error,
          ),
        )
        .toList();
  }

  Future<void> refreshMatchesForCompetitions(
    Iterable<String> codes, {
    DateTime? date,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final uniqueCodes = codes.toSet().toList();
    if (uniqueCodes.length > 1) {
      final rangeStart = dateFrom ?? date ?? DateTime.now();
      final rangeEnd = dateTo ?? date ?? DateTime.now();
      final key = _matchesForCompetitionsPath(
        uniqueCodes,
        rangeStart,
        rangeEnd,
      );
      _cache.remove(key);
      _savedAt.remove(key);
      _snapshotAliases.removeWhere(
        (alias, _) => uniqueCodes.any(
          (code) => alias.startsWith('competitions/$code/matches'),
        ),
      );
      await _storage.invalidateCache(key);
      await matchesForCompetitions(
        uniqueCodes,
        date: date,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
      return;
    }
    for (final code in uniqueCodes) {
      try {
        if (dateFrom != null || dateTo != null) {
          final rangeStart = dateFrom ?? date ?? DateTime.now();
          final rangeEnd = dateTo ?? date ?? DateTime.now();
          final key = _matchesRangePath(code, rangeStart, rangeEnd);
          _cache.remove(key);
          _savedAt.remove(key);
          await _storage.invalidateCache(key);
          await matchesInRange(code, rangeStart, rangeEnd);
        } else {
          await refreshMatches(code, date: date);
        }
      } on Object {
        // Continue after a failure in this single-competition refresh.
      }
    }
  }

  Future<List<Team>> teams(String code, {int? season}) async {
    if (_restricted.isEmpty) {
      _restricted.addAll(await _storage.readRestricted());
    }
    if (isRestricted(code, 'teams')) {
      throw const ApiFailure(
        'Daftar klub memerlukan paket API yang mendukung endpoint teams.',
      );
    }
    final data = await _get(
      season == null
          ? 'competitions/$code/teams'
          : _seasonPath('competitions/$code/teams', season),
      const Duration(hours: 24),
    ) as Map<String, dynamic>;
    return ((data['teams'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Team.fromJson)
        .toList();
  }

  Future<List<Scorer>> scorers(String code, {int? season}) async {
    if (_restricted.isEmpty) {
      _restricted.addAll(await _storage.readRestricted());
    }
    if (isRestricted(code, 'scorers')) {
      throw const ApiFailure(
        'Top scorer memerlukan paket API yang mendukung endpoint scorers.',
      );
    }
    final data = await _get(
      season == null
          ? 'competitions/$code/scorers'
          : _seasonPath('competitions/$code/scorers', season),
      const Duration(hours: 6),
    ) as Map<String, dynamic>;
    final entries = ((data['scorers'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return List.generate(
      entries.length,
      (i) => Scorer.fromJson(entries[i], i + 1),
    );
  }

  Future<Match> match(int id) async {
    final data = await _get(
      'matches/$id',
      const Duration(minutes: 15),
    ) as Map<String, dynamic>;
    return Match.fromJson((data['match'] as Map<String, dynamic>?) ?? data);
  }
}
