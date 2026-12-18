import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/config/competitions.dart' as config;
import '../../core/time/touchline_time.dart';
import '../models/football.dart';
import '../models/api_failure.dart';
import '../models/competition_matches.dart';
import 'api_transport_contract.dart';
import 'firebase_api_transport.dart';
import 'local_store.dart';

export 'api_transport_contract.dart';
export '../models/api_failure.dart';

class CacheSnapshot {
  const CacheSnapshot(this.updatedAt, this.cached, {this.stale = false});
  final DateTime updatedAt;
  final bool cached;
  final bool stale;
}

class FootballApi {
  FootballApi({
    String? token,
    ApiTransport? transport,
    LocalStore? storage,
    String baseUrl = 'https://api.football-data.org/v4',
    this._requestLimitPerMinute = 9,
    this._maxConcurrentRequests = 4,
  }) : _token = token ?? '',
       _transport = transport ?? FirebaseApiTransport(),
       _storage = storage ?? LocalStore(),
       _baseUri = Uri.parse(baseUrl);
  final String _token;
  // Additional league providers were removed from the active application.
  // Keep provider-only cached payloads unreachable and never read their keys.
  final ApiTransport _transport;
  final LocalStore _storage;
  final int _requestLimitPerMinute;
  final int _maxConcurrentRequests;
  final Uri _baseUri;
  // The API accepts a maximum dateFrom/dateTo difference of 10 days
  // (11 calendar dates inclusive).
  static const int _maxMatchQueryDays = 11;
  bool get hasApiKey {
    final transport = _transport;
    return _token.isNotEmpty ||
        (transport is FirebaseApiTransport && transport.isConfigured);
  }

  ApiFailure get missingApiKeyFailure => const ApiFailure(
    'Konfigurasikan Firebase dan deploy footballDataProxy agar layanan data tersedia.',
    kind: ApiFailureKind.configuration,
  );
  final Map<String, ({DateTime saved, Object value})> _cache = {};
  final Map<String, Future<Object>> _pending = {};
  final List<DateTime> _requests = [];
  DateTime? _blockedUntil;
  final Set<String> _restricted = {};
  final Map<String, DateTime> _savedAt = {};
  final Set<String> _cachedKeys = {};
  void _requireSupportedCompetition(String code) {
    if (!config.competitions.any((competition) => competition.code == code)) {
      throw ApiFailure(
        'Kompetisi $code tidak tersedia di TOUCHLINE.',
        kind: ApiFailureKind.configuration,
      );
    }
  }

  final Set<String> _staleKeys = {};
  final Map<String, CacheSnapshot> _snapshotAliases = {};
  int _activeRequests = 0;
  CacheSnapshot? snapshotFor(String key) {
    final alias = _snapshotAliases[key];
    if (alias != null) return alias;
    final saved = _savedAt[key];
    return saved == null
        ? null
        : CacheSnapshot(
            saved,
            _cachedKeys.contains(key),
            stale: _staleKeys.contains(key),
          );
  }

  String matchesKey(String code, {DateTime? date, int? season}) {
    if (season != null) {
      return _seasonPath('competitions/$code/matches', season);
    }
    return _matchesPath(code, date ?? TouchlineTime.todayInJakarta());
  }

  String matchesRangeKey(
    String code,
    DateTime from,
    DateTime to, {
    int? season,
  }) => _matchesRangePath(code, from, to, season: season);

  String _matchesPath(String code, DateTime date, {int? season}) {
    final selected = TouchlineTime.calendarDate(date);
    // The API filters by UTC calendar days; request adjacent days around
    // Jakarta midnight and filter the response back to the selected day.
    final from = TouchlineTime.datePart(
      selected.subtract(const Duration(days: 1)),
    );
    final to = TouchlineTime.datePart(selected.add(const Duration(days: 1)));
    final seasonQuery = season == null ? '' : '&season=$season';
    return 'competitions/$code/matches?dateFrom=$from&dateTo=$to$seasonQuery';
  }

  String _matchesRangePath(
    String code,
    DateTime from,
    DateTime to, {
    int? season,
  }) {
    final start = TouchlineTime.calendarDate(from);
    final end = TouchlineTime.calendarDate(to);
    return 'competitions/$code/matches?dateFrom=${_datePart(start)}&dateTo=${_datePart(end)}${season == null ? '' : '&season=$season'}';
  }

  String _matchesForCompetitionsPath(
    Iterable<String> codes,
    DateTime from,
    DateTime to,
  ) {
    final localStart = TouchlineTime.calendarDate(from);
    final localEnd = TouchlineTime.calendarDate(to);
    final params = <String, String>{
      'competitions': codes.join(','),
      'dateFrom': _datePart(localStart),
      'dateTo': _datePart(localEnd),
    };
    return 'matches?${Uri(queryParameters: params).query}';
  }

  String _datePart(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  List<({DateTime from, DateTime to})> _matchDateWindows(
    DateTime from,
    DateTime to,
  ) {
    final first = TouchlineTime.calendarDate(from);
    final last = TouchlineTime.calendarDate(to);
    if (last.isBefore(first)) return const [];
    final windows = <({DateTime from, DateTime to})>[];
    var cursor = first;
    while (!cursor.isAfter(last)) {
      final candidate = cursor.add(
        const Duration(days: _maxMatchQueryDays - 1),
      );
      final windowEnd = candidate.isAfter(last) ? last : candidate;
      windows.add((from: cursor, to: windowEnd));
      cursor = windowEnd.add(const Duration(days: 1));
    }
    return windows;
  }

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
    _cachedKeys.clear();
    _staleKeys.clear();
    await _storage.invalidateCache();
  }

  Future<List<Match>> refreshMatches(String code, {DateTime? date}) async {
    _requireSupportedCompetition(code);
    final key = _matchesPath(code, date ?? TouchlineTime.todayInJakarta());
    _cache.remove(key);
    _savedAt.remove(key);
    _snapshotAliases.remove(key);
    _cachedKeys.remove(key);
    _staleKeys.remove(key);
    await _storage.invalidateCache(key);
    return matches(code, date: date);
  }

  Future<Object> _get(String path, Duration ttl) {
    final cached = _cache[path];
    if (cached != null &&
        DateTime.now().difference(cached.saved) <
            _effectiveTtl(path, cached.value, ttl)) {
      _cachedKeys.add(path);
      if (kDebugMode) {
        debugPrint('TOUCHLINE_DATA provider=football-data cache=hit key=$path');
      }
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
      _cache[path] = (saved: local.savedAt, value: local.data);
      _savedAt[path] = local.savedAt;
      _cachedKeys.add(path);
      _staleKeys.remove(path);
      return local.data;
    }
    try {
      final result = await _fetch(path);
      if (_isUseful(path, result)) {
        _cache[path] = (saved: DateTime.now(), value: result);
        _savedAt[path] = DateTime.now();
        _cachedKeys.remove(path);
        _staleKeys.remove(path);
        await _storage.writeCache(path, result as Map<String, dynamic>);
      }
      return result;
    } catch (_) {
      if (_mustRejectStale(path)) rethrow;
      final stale = local ?? await _storage.readCache(path);
      if (stale != null) {
        _cache[path] = (saved: stale.savedAt, value: stale.data);
        _savedAt[path] = stale.savedAt;
        _cachedKeys.add(path);
        _staleKeys.add(path);
        return stale.data;
      }
      rethrow;
    }
  }

  bool _mustRejectStale(String path) {
    final endpoint = path.split('?').first;
    return endpoint == 'matches' ||
        endpoint.startsWith('matches/') ||
        endpoint.endsWith('/matches') ||
        endpoint.endsWith('/standings');
  }

  Duration _effectiveTtl(String path, Object data, Duration fallback) {
    final endpoint = path.split('?').first;
    if (data is Map<String, dynamic> &&
        (endpoint == 'matches' ||
            endpoint.endsWith('/matches') ||
            endpoint.startsWith('matches/'))) {
      final detail = data['match'] as Map<String, dynamic>? ?? data;
      final rawMatches = data['matches'];
      final matches = rawMatches is List<dynamic>
          ? rawMatches.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[detail];
      if (matches.isNotEmpty &&
          matches.every((match) => match['status'] == 'FINISHED')) {
        // Finished fixtures are stable, but the provider can attach event
        // details after the first result response. Refresh a single-match
        // detail more often so the timeline does not stay empty for hours.
        if (RegExp(r'^matches/\d+$').hasMatch(endpoint)) {
          return const Duration(minutes: 15);
        }
        return const Duration(hours: 6);
      }
      if (matches.any(
        (match) => const {
          'SCHEDULED',
          'TIMED',
          'IN_PLAY',
          'PAUSED',
          'HALFTIME',
          'LIVE',
          'EXTRA_TIME',
          'PENALTY_SHOOTOUT',
        }.contains(match['status']),
      )) {
        return const Duration(minutes: 1);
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
        if (kDebugMode) {
          debugPrint(
            'TOUCHLINE_DATA provider=football-data status=${response.statusCode} key=$path',
          );
        }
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
          String? detail;
          try {
            final payload = jsonDecode(body);
            if (payload is Map<String, dynamic>) {
              final rawDetail = payload['message'] ?? payload['error'];
              if (rawDetail is String && rawDetail.trim().isNotEmpty) {
                detail = rawDetail.trim().replaceAll(_token, '[redacted]');
                if (detail.length > 180) {
                  detail = '${detail.substring(0, 177)}…';
                }
              }
            }
          } on FormatException {
            // Keep the status message useful even if the server error isn't JSON.
          }
          throw ApiFailure(
            detail == null
                ? 'Layanan data merespons HTTP ${response.statusCode}.'
                : 'Layanan data menolak permintaan (HTTP ${response.statusCode}): $detail',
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
        throw const ApiFailure(
          'Permintaan melewati batas waktu.',
          kind: ApiFailureKind.timeout,
        );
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
            apiRequestHeaders(_token),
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
    _requireSupportedCompetition(code);
    final d = date ?? TouchlineTime.todayInJakarta();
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
          final local = TouchlineTime.jakartaDate(match.utcDate);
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
    _requireSupportedCompetition(code);
    final data = await _get(
      'competitions/$code',
      const Duration(hours: 24),
    ) as Map<String, dynamic>;
    return FootballCompetition.fromJson(data);
  }

  Future<List<Standing>> standings(String code, {int? season}) async {
    _requireSupportedCompetition(code);
    final data = await _get(
      season == null
          ? 'competitions/$code/standings'
          : _seasonPath('competitions/$code/standings', season),
      const Duration(minutes: 45),
    ) as Map<String, dynamic>;
    return _parseStandings(data);
  }

  List<Standing> _parseStandings(Map<String, dynamic> data) {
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
    _requireSupportedCompetition(code);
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
    _requireSupportedCompetition(code);
    final matchesById = <int, Match>{};
    final queryFrom = TouchlineTime.calendarDate(from)
        .subtract(const Duration(days: 1));
    final queryTo = TouchlineTime.calendarDate(to).add(const Duration(days: 1));
    for (final window in _matchDateWindows(queryFrom, queryTo)) {
      final data = await _get(
        _matchesRangePath(code, window.from, window.to, season: season),
        const Duration(minutes: 15),
      ) as Map<String, dynamic>;
      for (final raw
          in (data['matches'] as List<dynamic>? ?? [])
              .whereType<Map<String, dynamic>>()) {
        final match = Match.fromJson(raw);
        matchesById[match.id] = match;
      }
    }
    return matchesById.values.toList()
      ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
  }

  Future<List<CompetitionMatches>> matchesForCompetitions(
    Iterable<String> codes, {
    DateTime? date,
    DateTime? dateFrom,
    DateTime? dateTo,
    void Function(List<CompetitionMatches> groups)? onPrimaryReady,
  }) async {
    final uniqueCodes = codes
        .where((code) => config.competitions.any((item) => item.code == code))
        .toSet()
        .toList();
    if (uniqueCodes.isEmpty) return const [];
    final from = dateFrom ?? date ?? TouchlineTime.todayInJakarta();
    final to = dateTo ?? date ?? TouchlineTime.todayInJakarta();
    final isRange = dateFrom != null || dateTo != null;
    final queryFrom = TouchlineTime.calendarDate(from)
        .subtract(const Duration(days: 1));
    final queryTo = TouchlineTime.calendarDate(to).add(const Duration(days: 1));
    final groups = <String, CompetitionMatches>{
      for (final code in uniqueCodes) code: CompetitionMatches(code, const []),
    };
    if (uniqueCodes.length > 1) {
      final matchesByCode = <String, Map<int, Match>>{
        for (final code in uniqueCodes) code: <int, Match>{},
      };
      final failuresByCode = <String, ApiFailure>{};
      for (final window in _matchDateWindows(queryFrom, queryTo)) {
        try {
          final path = _matchesForCompetitionsPath(
            uniqueCodes,
            window.from,
            window.to,
          );
          final data = await _get(
            path,
            const Duration(minutes: 15),
          ) as Map<String, dynamic>;
          final snapshot = snapshotFor(path);
          if (snapshot != null) {
            for (final code in uniqueCodes) {
              _snapshotAliases[matchesKey(code, date: from)] = snapshot;
            }
          }
          final start = TouchlineTime.calendarDate(from);
          final end = TouchlineTime.calendarDate(to)
              .add(const Duration(days: 1));
          for (final raw
              in (data['matches'] as List<dynamic>? ?? [])
                  .whereType<Map<String, dynamic>>()) {
            final match = Match.fromJson(raw);
            final code = match.competitionCode;
            final local = TouchlineTime.calendarDate(
              TouchlineTime.jakartaDate(match.utcDate),
            );
            if (code != null &&
                matchesByCode.containsKey(code) &&
                !local.isBefore(start) &&
                local.isBefore(end)) {
              matchesByCode[code]![match.id] = match;
            }
          }
        } on ApiFailure catch (error) {
          for (final code in uniqueCodes) {
            failuresByCode[code] = error;
          }
        } catch (error) {
          final failure = ApiFailure('Gagal memuat semua kompetisi: $error');
          for (final code in uniqueCodes) {
            failuresByCode[code] = failure;
          }
        }
        final partial = List<CompetitionMatches>.unmodifiable(
          uniqueCodes.map(
            (code) => CompetitionMatches(
              code,
              matchesByCode[code]!.values.toList()
                ..sort((a, b) => a.utcDate.compareTo(b.utcDate)),
              error: failuresByCode[code],
            ),
          ),
        );
        onPrimaryReady?.call(partial);
      }
      for (final code in uniqueCodes) {
        groups[code] = CompetitionMatches(
          code,
          matchesByCode[code]!.values.toList()
            ..sort((a, b) => a.utcDate.compareTo(b.utcDate)),
          error: failuresByCode[code],
        );
      }
    } else {
      final code = uniqueCodes.single;
      try {
        groups[code] = CompetitionMatches(
          code,
          isRange
              ? await matchesInRange(code, from, to)
              : await matches(code, date: date),
        );
      } on ApiFailure catch (error) {
        groups[code] = CompetitionMatches(code, const [], error: error);
      } catch (error) {
        groups[code] = CompetitionMatches(
          code,
          const [],
          error: ApiFailure('Gagal memuat $code: $error'),
        );
      }
    }
    final result = List<CompetitionMatches>.unmodifiable(
      uniqueCodes.map((code) => groups[code]!),
    );
    if (uniqueCodes.length <= 1) onPrimaryReady?.call(result);
    return result;
  }

  Future<void> refreshMatchesForCompetitions(
    Iterable<String> codes, {
    DateTime? date,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final uniqueCodes = codes
        .where((code) => config.competitions.any((item) => item.code == code))
        .toSet()
        .toList();
    final from = dateFrom ?? date ?? TouchlineTime.todayInJakarta();
    final to = dateTo ?? date ?? TouchlineTime.todayInJakarta();
    final queryFrom = TouchlineTime.calendarDate(from)
        .subtract(const Duration(days: 1));
    final queryTo = TouchlineTime.calendarDate(to).add(const Duration(days: 1));
    final windows = _matchDateWindows(queryFrom, queryTo);
    if (uniqueCodes.length > 1) {
      for (final window in windows) {
        final key = _matchesForCompetitionsPath(
          uniqueCodes,
          window.from,
          window.to,
        );
        _cache.remove(key);
        _savedAt.remove(key);
        _cachedKeys.remove(key);
        _staleKeys.remove(key);
        await _storage.invalidateCache(key);
      }
      _snapshotAliases.removeWhere(
        (alias, _) => uniqueCodes.any(
          (code) => alias.startsWith('competitions/$code/matches'),
        ),
      );
    } else if (uniqueCodes.length == 1) {
      final code = uniqueCodes.single;
      for (final window in windows) {
        final key = dateFrom != null || dateTo != null
            ? _matchesRangePath(code, window.from, window.to)
            : _matchesPath(code, date ?? TouchlineTime.todayInJakarta());
        _cache.remove(key);
        _savedAt.remove(key);
        _cachedKeys.remove(key);
        _staleKeys.remove(key);
        await _storage.invalidateCache(key);
      }
    }
    if (uniqueCodes.isNotEmpty) {
      await matchesForCompetitions(
        uniqueCodes,
        date: date,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
    }
  }

  Future<List<Team>> teams(String code, {int? season}) async {
    _requireSupportedCompetition(code);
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

  Future<List<Match>> teamMatches(
    int teamId, {
    required DateTime dateFrom,
    required DateTime dateTo,
  }) async {
    if (teamId <= 0 || dateTo.isBefore(dateFrom)) {
      throw const ApiFailure('Klub atau rentang tanggal kuis tidak valid.');
    }
    final path =
        'teams/$teamId/matches?${Uri(queryParameters: {'dateFrom': TouchlineTime.datePart(dateFrom), 'dateTo': TouchlineTime.datePart(dateTo), 'limit': '100'}).query}';
    final data =
        await _get(path, const Duration(minutes: 15)) as Map<String, dynamic>;
    return ((data['matches'] as List<dynamic>?) ?? [])
        .whereType<Map<String, dynamic>>()
        .map(Match.fromJson)
        .where(
          (match) =>
              match.finished &&
              match.homeScore != null &&
              match.awayScore != null,
        )
        .toList()
      ..sort((a, b) => b.utcDate.compareTo(a.utcDate));
  }

  Future<List<Scorer>> scorers(String code, {int? season}) async {
    _requireSupportedCompetition(code);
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

  Future<List<Match>> matchHeadToHead(int id) async {
    final data = await _get(
      'matches/$id/head2head',
      const Duration(hours: 12),
    ) as Map<String, dynamic>;
    return ((data['matches'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Match.fromJson)
        .where((match) => match.homeScore != null && match.awayScore != null)
        .toList()
      ..sort((a, b) => b.utcDate.compareTo(a.utcDate));
  }

  Future<Map<String, dynamic>> playerDetails(int id) async =>
      await _get('persons/$id', const Duration(hours: 24))
          as Map<String, dynamic>;

  Future<Match> matchDetails(int id, {bool refresh = false}) =>
      refresh ? refreshMatch(id) : match(id);

  Future<Match> matchFor(Match fixture, {bool refresh = false}) =>
      matchDetails(fixture.id, refresh: refresh);

  Future<Match> refreshMatch(int id) async {
    final key = 'matches/$id';
    _cache.remove(key);
    _savedAt.remove(key);
    _cachedKeys.remove(key);
    _staleKeys.remove(key);
    await _storage.invalidateCache(key);
    return match(id);
  }

  Future<Match> refreshMatchFor(Match fixture) =>
      matchFor(fixture, refresh: true);
}
