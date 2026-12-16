import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/config/competitions.dart';
import '../../core/time/touchline_time.dart';
import '../models/football.dart';
import '../models/api_failure.dart';
import '../models/competition_matches.dart';
import 'api_transport_contract.dart';
import 'api_transport_factory.dart';
import 'local_store.dart';

export 'api_transport_contract.dart';
export '../models/api_failure.dart';

Uri? _optionalUri(String value) => value.isEmpty ? null : Uri.parse(value);

class CacheSnapshot {
  const CacheSnapshot(this.updatedAt, this.cached, {this.stale = false});
  final DateTime updatedAt;
  final bool cached;
  final bool stale;
}

class FootballApi {
  FootballApi({
    String? token,
    String? apiFootballToken,
    String? sportMonksToken,
    String? sportMonksProxyUrl,
    ApiTransport? transport,
    LocalStore? storage,
    String baseUrl = 'https://api.football-data.org/v4',
    this._requestLimitPerMinute = 9,
    this._maxConcurrentRequests = 4,
  }) : _token = token ?? const String.fromEnvironment('FOOTBALL_DATA_API_KEY'),
       _apiFootballToken =
           apiFootballToken ??
           const String.fromEnvironment('API_FOOTBALL_API_KEY'),
       _sportMonksToken =
           sportMonksToken ??
           (kIsWeb ? '' : const String.fromEnvironment('SPORTMONKS_API_KEY')),
       _sportMonksProxyUri = _optionalUri(
         sportMonksProxyUrl ??
             const String.fromEnvironment('SPORTMONKS_PROXY_URL'),
       ),
       _transport = transport ?? createDefaultApiTransport(),
       _storage = storage ?? LocalStore(),
       _baseUri = Uri.parse(baseUrl);
  final String _token;
  final String _apiFootballToken;
  final String _sportMonksToken;
  final Uri? _sportMonksProxyUri;
  final ApiTransport _transport;
  final LocalStore _storage;
  final int _requestLimitPerMinute;
  final int _maxConcurrentRequests;
  final Uri _baseUri;
  bool get hasApiKey => _token.isNotEmpty;
  bool get hasLiga1Provider =>
      _apiFootballToken.isNotEmpty || _hasSportMonksProvider;
  ApiFailure get missingApiKeyFailure => const ApiFailure(
    'Tambahkan API key melalui --dart-define=FOOTBALL_DATA_API_KEY=...',
    kind: ApiFailureKind.configuration,
  );
  final Map<String, ({DateTime saved, Object value})> _cache = {};
  final Map<String, Future<Object>> _pending = {};
  final Map<String, ({DateTime saved, Map<String, dynamic> value})>
  _additionalCache = {};
  final Map<String, Future<Map<String, dynamic>>> _additionalPending = {};
  final List<DateTime> _requests = [];
  DateTime? _blockedUntil;
  final Set<String> _restricted = {};
  final Map<String, DateTime> _savedAt = {};
  final Set<String> _cachedKeys = {};
  final Map<String, List<DateTime>> _providerRequests = {
    'api-football': <DateTime>[],
    'sportmonks': <DateTime>[],
  };
  final Map<String, DateTime?> _providerBlockedUntil = {
    'api-football': null,
    'sportmonks': null,
  };

  bool get _hasSportMonksProvider =>
      _sportMonksToken.isNotEmpty || (kIsWeb && _sportMonksProxyUri != null);

  Uri _sportMonksUri(String path, Map<String, String> queryParameters) {
    if (kIsWeb) {
      final proxyUri = _sportMonksProxyUri;
      if (proxyUri == null) {
        throw const ApiFailure(
          'Atur SPORTMONKS_PROXY_URL untuk memakai SportMonks di Flutter Web.',
          kind: ApiFailureKind.configuration,
        );
      }
      return proxyUri.replace(
        path: '${proxyUri.path}$path',
        queryParameters: queryParameters,
      );
    }
    return Uri.https('api.sportmonks.com', path, queryParameters);
  }

  Map<String, String> _sportMonksHeaders() => {
    'Accept': 'application/json',
    if (!kIsWeb) 'Authorization': _sportMonksToken,
  };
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
    final from = TouchlineTime.datePart(selected);
    final to = TouchlineTime.datePart(selected);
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
    _additionalCache.clear();
    _savedAt.clear();
    _snapshotAliases.clear();
    _cachedKeys.clear();
    _staleKeys.clear();
    await _storage.invalidateCache();
  }

  Future<List<Match>> refreshMatches(String code, {DateTime? date}) async {
    if (competitionForCode(code).providerOnly) {
      final selectedDate = date ?? TouchlineTime.todayInJakarta();
      await _invalidateAdditionalFixtures(selectedDate, selectedDate);
      return _liga1Fixtures(selectedDate, selectedDate, refresh: true);
    }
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

  Future<void> _acquireProviderSlot(String provider) async {
    final blockedUntil = _providerBlockedUntil[provider];
    if (blockedUntil != null && DateTime.now().isBefore(blockedUntil)) {
      throw ApiFailure(
        'Kuota $provider terbatas. Coba lagi beberapa saat.',
        kind: ApiFailureKind.rateLimited,
      );
    }
    final limit = provider == 'api-football' ? 9 : 10;
    while (true) {
      final now = DateTime.now();
      final requests = _providerRequests[provider]!;
      requests.removeWhere(
        (time) => now.difference(time) >= const Duration(minutes: 1),
      );
      if (requests.length < limit) return requests.add(now);
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }

  void _recordAdditionalQuota(String provider, ApiResponse response) {
    String header(String name) => response.headers.entries
        .firstWhere(
          (entry) => entry.key.toLowerCase() == name.toLowerCase(),
          orElse: () => const MapEntry('', ''),
        )
        .value;
    final remaining = int.tryParse(
      header(
        provider == 'api-football'
            ? 'x-ratelimit-requests-remaining-minute'
            : 'X-RateLimit-Remaining-Minute',
      ),
    );
    if (response.statusCode == 429) {
      final reset = int.tryParse(
        header('Retry-After').isNotEmpty
            ? header('Retry-After')
            : header('X-RequestCounter-Reset'),
      );
      _providerBlockedUntil[provider] = DateTime.now().add(
        Duration(seconds: reset != null && reset > 0 ? reset : 60),
      );
    } else if (remaining != null && remaining <= 0) {
      _providerBlockedUntil[provider] = DateTime.now().add(
        const Duration(seconds: 60),
      );
    } else if (remaining != null && remaining > 0) {
      _providerBlockedUntil[provider] = null;
    }
  }

  Future<Map<String, dynamic>> _getAdditionalJson(
    String key,
    Uri uri,
    Map<String, String> headers, {
    bool refresh = false,
    String provider = 'api-football',
  }) async {
    final cached = _additionalCache[key];
    if (!refresh &&
        cached != null &&
        DateTime.now().difference(cached.saved) < const Duration(minutes: 1)) {
      if (kDebugMode) {
        debugPrint('TOUCHLINE_DATA provider=$provider cache=hit key=$key');
      }
      return cached.value;
    }
    final pending = _additionalPending[key];
    if (pending != null) {
      if (!refresh) return pending;
      await pending.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    }
    final request = _loadAdditionalJson(
      key,
      uri,
      headers,
      refresh: refresh,
      provider: provider,
    );
    _additionalPending[key] = request;
    return request.whenComplete(() => _additionalPending.remove(key));
  }

  Future<Map<String, dynamic>> _loadAdditionalJson(
    String key,
    Uri uri,
    Map<String, String> headers, {
    required bool refresh,
    required String provider,
  }) async {
    final local = refresh ? null : await _storage.readCache(key);
    if (local != null &&
        DateTime.now().difference(local.savedAt) < const Duration(minutes: 1)) {
      _additionalCache[key] = (saved: local.savedAt, value: local.data);
      return local.data;
    }
    try {
      await _acquireProviderSlot(provider);
      final response = await _transport
          .get(uri, headers)
          .timeout(const Duration(seconds: 15));
      _recordAdditionalQuota(provider, response);
      if (kDebugMode) {
        debugPrint(
          'TOUCHLINE_DATA provider=$provider status=${response.statusCode} key=$key',
        );
      }
      if (response.statusCode == 429) {
        throw const ApiFailure(
          'Kuota API pertandingan tambahan habis. Coba lagi nanti.',
          kind: ApiFailureKind.rateLimited,
        );
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw ApiFailure(
          'API key ${uri.host} tidak valid atau paket tidak memiliki akses.',
          kind: response.statusCode == 401
              ? ApiFailureKind.unauthorized
              : ApiFailureKind.restricted,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiFailure(
          'Layanan pertandingan tambahan merespons HTTP ${response.statusCode}.',
          kind: response.statusCode >= 500
              ? ApiFailureKind.serviceUnavailable
              : ApiFailureKind.httpStatus,
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiFailure(
          'Format respons API pertandingan tambahan tidak sesuai.',
          kind: ApiFailureKind.malformedResponse,
        );
      }
      final errors = decoded['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = errors.values
            .map((value) => value.toString())
            .toList();
        final season = uri.queryParameters['season'];
        if (provider == 'api-football' &&
            messages.any(
              (message) => message.toLowerCase().contains(
                'free plans do not have access to this season',
              ),
            )) {
          throw ApiFailure(
            'Paket gratis API-Football tidak mencakup musim ${season ?? 'ini'}. Gunakan paket yang mendukung musim berjalan atau aktifkan SportMonks untuk jadwal Liga 1.',
            kind: ApiFailureKind.restricted,
          );
        }
        throw ApiFailure(
          'API ${uri.host} menolak permintaan: ${messages.join(', ')}',
          kind: ApiFailureKind.httpStatus,
        );
      }
      if (decoded['message'] is String && decoded['data'] == null) {
        throw ApiFailure(
          'API pertandingan tambahan: ${decoded['message']}',
          kind: ApiFailureKind.httpStatus,
        );
      }
      _additionalCache[key] = (saved: DateTime.now(), value: decoded);
      await _storage.writeCache(key, decoded);
      return decoded;
    } on TimeoutException {
      if (local != null) return local.data;
      throw const ApiFailure(
        'API pertandingan tambahan melewati batas waktu.',
        kind: ApiFailureKind.timeout,
      );
    } on ApiNetworkException catch (error) {
      if (local != null) return local.data;
      throw ApiFailure(
        'Browser tidak dapat membaca respons dari ${error.uri.host}; periksa izin CORS API.',
        kind: ApiFailureKind.browserCorsOrNetwork,
      );
    } on SocketException {
      if (local != null) return local.data;
      throw const ApiFailure(
        'Tidak ada koneksi ke API pertandingan tambahan.',
        kind: ApiFailureKind.network,
      );
    } on ApiFailure {
      if (local != null) return local.data;
      rethrow;
    } on FormatException {
      if (local != null) return local.data;
      throw const ApiFailure(
        'Respons API pertandingan tambahan tidak dapat dibaca.',
        kind: ApiFailureKind.malformedResponse,
      );
    }
  }

  String _additionalFixturesKey(String provider, DateTime from, DateTime to) =>
      '$provider/fixtures?from=${_datePart(from)}&to=${_datePart(to)}';

  int _apiFootballSeasonForDate(DateTime date) =>
      date.month >= 7 ? date.year : date.year - 1;

  List<({DateTime from, DateTime to, int season})> _apiFootballSeasonRanges(
    DateTime from,
    DateTime to,
  ) {
    final lastDay = DateTime(to.year, to.month, to.day);
    var day = DateTime(from.year, from.month, from.day);
    final ranges = <({DateTime from, DateTime to, int season})>[];
    while (!day.isAfter(lastDay)) {
      final season = _apiFootballSeasonForDate(day);
      final seasonEnd = DateTime(season + 1, 6, 30);
      final end = lastDay.isBefore(seasonEnd) ? lastDay : seasonEnd;
      ranges.add((from: day, to: end, season: season));
      day = end.add(const Duration(days: 1));
    }
    return ranges;
  }

  String _apiFootballRangeKey(DateTime from, DateTime to, int season) =>
      'api-football/fixtures?from=${_datePart(from)}&to=${_datePart(to)}&season=$season&timezone=Asia/Jakarta&league=$apiFootballIndonesiaLiga1Id';

  Future<({List<Match> matches, ApiFailure? error})> _additionalFixtures(
    DateTime from,
    DateTime to, {
    bool refresh = false,
  }) async {
    final localStart = DateTime(from.year, from.month, from.day);
    final requests = <Future<List<Match>>>[];
    if (_apiFootballToken.isNotEmpty) {
      Future<List<Match>> loadApiFootballDate(Uri uri, String key) =>
          _getAdditionalJson(
            key,
            uri,
            {
              'Accept': 'application/json',
              'x-apisports-key': _apiFootballToken,
            },
            refresh: refresh,
            provider: 'api-football',
          ).then((data) {
            final entries = data['response'];
            return entries is List<dynamic>
                ? entries
                      .whereType<Map<String, dynamic>>()
                      .map(Match.fromApiFootballJson)
                      .where((match) => _withinLocalRange(match, from, to))
                      .toList()
                : throw const ApiFailure(
                    'API-Football tidak mengembalikan daftar pertandingan.',
                    kind: ApiFailureKind.malformedResponse,
                  );
          });
      final localToDate = DateTime(to.year, to.month, to.day);
      if (localStart == localToDate) {
        var day = DateTime(localStart.year, localStart.month, localStart.day);
        final lastDay = DateTime(
          localToDate.year,
          localToDate.month,
          localToDate.day,
        );
        while (!day.isAfter(lastDay)) {
          final dayPart = _datePart(day);
          final season = _apiFootballSeasonForDate(day);
          final uri = Uri.https('v3.football.api-sports.io', '/fixtures', {
            'date': dayPart,
            'season': '$season',
            'timezone': 'Asia/Jakarta',
            'league': '$apiFootballIndonesiaLiga1Id',
          });
          final key =
              'api-football/fixtures?date=$dayPart&season=$season&timezone=Asia/Jakarta&league=$apiFootballIndonesiaLiga1Id';
          requests.add(loadApiFootballDate(uri, key));
          day = day.add(const Duration(days: 1));
        }
      } else {
        for (final range in _apiFootballSeasonRanges(from, to)) {
          final key = _apiFootballRangeKey(range.from, range.to, range.season);
          final uri = Uri.https('v3.football.api-sports.io', '/fixtures', {
            'from': _datePart(range.from),
            'to': _datePart(range.to),
            'season': '${range.season}',
            'timezone': 'Asia/Jakarta',
            'league': '$apiFootballIndonesiaLiga1Id',
          });
          requests.add(loadApiFootballDate(uri, key));
        }
      }
    }
    if (_hasSportMonksProvider) {
      final key = _additionalFixturesKey(
        'sportmonks',
        localStart,
        DateTime(to.year, to.month, to.day),
      );
      final uri = _sportMonksUri(
        '/v3/football/fixtures/between/${_datePart(localStart)}/${_datePart(DateTime(to.year, to.month, to.day))}',
        {
          'include': 'participants;league.country;scores;state;venue',
          'per_page': '50',
        },
      );
      requests.add(
        _getAdditionalJson(
          key,
          uri,
          {..._sportMonksHeaders()},
          refresh: refresh,
          provider: 'sportmonks',
        ).then((data) {
          final entries = data['data'];
          return entries is List<dynamic>
              ? entries
                    .whereType<Map<String, dynamic>>()
                    .map(Match.fromSportMonksJson)
                    .where((match) => _withinLocalRange(match, from, to))
                    .toList()
              : throw const ApiFailure(
                  'SportMonks tidak mengembalikan daftar pertandingan.',
                  kind: ApiFailureKind.malformedResponse,
                );
        }),
      );
    }
    if (requests.isEmpty) return (matches: const <Match>[], error: null);
    final settled = await Future.wait(
      requests.map((request) async {
        try {
          return (
            matches: await request.timeout(const Duration(seconds: 4)),
            error: null as ApiFailure?,
          );
        } on TimeoutException {
          return (
            matches: const <Match>[],
            error: const ApiFailure(
              'API pertandingan tambahan melewati batas waktu.',
              kind: ApiFailureKind.timeout,
            ),
          );
        } on ApiFailure catch (error) {
          return (matches: const <Match>[], error: error);
        } catch (error) {
          return (
            matches: const <Match>[],
            error: ApiFailure('Gagal memuat API pertandingan tambahan: $error'),
          );
        }
      }),
    );
    final failures = settled
        .map((result) => result.error)
        .whereType<ApiFailure>()
        .toList();
    final allSourcesFailed = failures.length == settled.length;
    final error = !allSourcesFailed || failures.isEmpty
        ? null
        : failures.length == 1
        ? failures.single
        : ApiFailure(
            failures.map((failure) => failure.message).toSet().join(' · '),
            kind: failures.first.kind,
          );
    return (
      matches: settled.expand((result) => result.matches).toList(),
      error: error,
    );
  }

  bool _withinLocalRange(Match match, DateTime from, DateTime to) {
    final local = TouchlineTime.calendarDate(
      TouchlineTime.jakartaDate(match.utcDate),
    );
    final start = TouchlineTime.calendarDate(from);
    final end = TouchlineTime.calendarDate(to).add(const Duration(days: 1));
    return !local.isBefore(start) && local.isBefore(end);
  }

  Future<void> _invalidateAdditionalFixtures(DateTime from, DateTime to) async {
    final localStart = DateTime(from.year, from.month, from.day);
    final localEnd = DateTime(to.year, to.month, to.day);

    Future<void> invalidate(String key) async {
      final pending = _additionalPending[key];
      if (pending != null) {
        await pending.then<void>((_) {}, onError: (Object _, StackTrace _) {});
      }
      _additionalCache.remove(key);
      await _storage.invalidateCache(key);
    }

    if (localStart == localEnd) {
      final season = _apiFootballSeasonForDate(localStart);
      final date = _datePart(localStart);
      await invalidate(
        'api-football/fixtures?date=$date&season=$season&timezone=Asia/Jakarta&league=$apiFootballIndonesiaLiga1Id',
      );
    } else {
      for (final range in _apiFootballSeasonRanges(localStart, localEnd)) {
        await invalidate(
          _apiFootballRangeKey(range.from, range.to, range.season),
        );
      }
    }
    await invalidate(
      _additionalFixturesKey('sportmonks', localStart, localEnd),
    );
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
    final d = date ?? TouchlineTime.todayInJakarta();
    if (competitionForCode(code).providerOnly) {
      return _liga1Fixtures(d, d);
    }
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
    if (competitionForCode(code).providerOnly) {
      if (_apiFootballToken.isEmpty) {
        throw const ApiFailure(
          'Metadata Liga 1 memerlukan API-Football.',
          kind: ApiFailureKind.configuration,
        );
      }
      const key = 'api-football/leagues?id=$apiFootballIndonesiaLiga1Id';
      final data = await _getAdditionalJson(
        key,
        Uri.https('v3.football.api-sports.io', '/leagues', {
          'id': '$apiFootballIndonesiaLiga1Id',
        }),
        {'Accept': 'application/json', 'x-apisports-key': _apiFootballToken},
      );
      final response = data['response'];
      if (response is! List<dynamic> || response.isEmpty) {
        throw const ApiFailure(
          'API-Football tidak mengembalikan metadata Liga 1.',
          kind: ApiFailureKind.malformedResponse,
        );
      }
      final item = response.first;
      if (item is! Map<String, dynamic>) {
        throw const ApiFailure(
          'Format metadata Liga 1 tidak sesuai.',
          kind: ApiFailureKind.malformedResponse,
        );
      }
      final league = item['league'] as Map<String, dynamic>? ?? const {};
      final country = item['country'] as Map<String, dynamic>? ?? const {};
      final seasons = ((item['seasons'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map((season) {
            final year = season['year'] as int?;
            final start = season['start'] as String?;
            final end = season['end'] as String?;
            return FootballSeason(
              id: year ?? 0,
              startDate: start == null ? null : DateTime.tryParse(start),
              endDate: end == null ? null : DateTime.tryParse(end),
            );
          })
          .toList();
      return FootballCompetition(
        id: apiFootballIndonesiaLiga1Id,
        code: 'ID1',
        name: league['name'] as String? ?? 'Liga 1 Indonesia',
        area: country['name'] as String? ?? 'Indonesia',
        type: 'LEAGUE',
        emblem: league['logo'] as String?,
        currentSeason: seasons.isEmpty ? null : seasons.last,
        seasons: seasons,
      );
    }
    final data = await _get(
      'competitions/$code',
      const Duration(hours: 24),
    ) as Map<String, dynamic>;
    return FootballCompetition.fromJson(data);
  }

  Future<List<Standing>> standings(String code, {int? season}) async {
    if (competitionForCode(code).providerOnly) {
      throw const ApiFailure(
        'Klasemen Liga 1 belum disediakan oleh API pertandingan tambahan.',
        kind: ApiFailureKind.restricted,
      );
    }
    final data = await _get(
      season == null
          ? 'competitions/$code/standings'
          : _seasonPath('competitions/$code/standings', season),
      const Duration(minutes: 45),
    ) as Map<String, dynamic>;
    return _parseStandings(data);
  }

  /// Returns an expired standings snapshot immediately and refreshes it in the
  /// background. [onFreshData] fires only after a successful fresh response.
  /// The regular [standings] method remains network-first after TTL expiry.
  Future<List<Standing>> standingsForHome(
    String code, {
    VoidCallback? onFreshData,
  }) async {
    if (competitionForCode(code).providerOnly ||
        !competitionForCode(code).standingsSupported) {
      return standings(code);
    }
    const ttl = Duration(minutes: 45);
    final key = standingsKey(code);
    final memory = _cache[key];
    final local = memory == null ? await _storage.readCache(key) : null;
    final savedAt = memory?.saved ?? local?.savedAt;
    final cachedData = memory?.value ?? local?.data;
    if (savedAt == null ||
        cachedData is! Map<String, dynamic> ||
        DateTime.now().difference(savedAt) < ttl) {
      return standings(code);
    }

    _cache[key] = (saved: savedAt, value: cachedData);
    _savedAt[key] = savedAt;
    _cachedKeys.add(key);
    _staleKeys.add(key);
    final existing = _pending[key];
    final refresh = existing ?? _load(key, ttl);
    if (existing == null) _pending[key] = refresh;
    unawaited(
      refresh
          .then<void>((_) {
            if (snapshotFor(key)?.stale != true) onFreshData?.call();
          })
          .catchError((Object _) {})
          .whenComplete(() {
            if (existing == null && identical(_pending[key], refresh)) {
              _pending.remove(key);
            }
          }),
    );
    return _parseStandings(cachedData);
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
    if (competitionForCode(code).providerOnly) {
      throw const ApiFailure(
        'Fixture Liga 1 tersedia berdasarkan tanggal, bukan seluruh musim.',
        kind: ApiFailureKind.restricted,
      );
    }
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
    if (competitionForCode(code).providerOnly) {
      return _liga1Fixtures(from, to);
    }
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

  Future<List<Match>> _liga1Fixtures(
    DateTime from,
    DateTime to, {
    bool refresh = false,
  }) async {
    if (_apiFootballToken.isEmpty && !_hasSportMonksProvider) {
      throw const ApiFailure(
        'Liga 1 memerlukan API_FOOTBALL_API_KEY atau SPORTMONKS_API_KEY.',
        kind: ApiFailureKind.configuration,
      );
    }
    final result = await _additionalFixtures(from, to, refresh: refresh);
    if (result.matches.isEmpty && result.error != null) throw result.error!;
    return result.matches
        .where((match) => match.competitionCode == 'ID1')
        .toList()
      ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
  }

  Future<List<CompetitionMatches>> matchesForCompetitions(
    Iterable<String> codes, {
    DateTime? date,
    DateTime? dateFrom,
    DateTime? dateTo,
    void Function(List<CompetitionMatches> groups)? onPrimaryReady,
    void Function(List<CompetitionMatches> groups)? onAdditionalReady,
  }) async {
    final uniqueCodes = codes.toSet().toList();
    if (uniqueCodes.isEmpty) return const [];
    final rangeStart = dateFrom ?? date ?? TouchlineTime.todayInJakarta();
    final rangeEnd = dateTo ?? date ?? TouchlineTime.todayInJakarta();
    final isRange = dateFrom != null || dateTo != null;
    final apiCodes = uniqueCodes
        .where((code) => !competitionForCode(code).providerOnly)
        .toList();
    final groups = <String, CompetitionMatches>{
      for (final code in uniqueCodes) code: CompetitionMatches(code, const []),
    };
    final noProviderKey = _apiFootballToken.isEmpty && !_hasSportMonksProvider;
    final additionalFuture = noProviderKey
        ? Future.value((matches: const <Match>[], error: null))
        : _additionalFixtures(rangeStart, rangeEnd);

    if (apiCodes.length > 1) {
      try {
        final combinedKey = _matchesForCompetitionsPath(
          apiCodes,
          rangeStart,
          rangeEnd,
        );
        final data = await _get(
          combinedKey,
          const Duration(minutes: 15),
        ) as Map<String, dynamic>;
        final combinedSnapshot = snapshotFor(combinedKey);
        if (combinedSnapshot != null) {
          for (final code in apiCodes) {
            final aliasKey = isRange
                ? _matchesRangePath(code, rangeStart, rangeEnd)
                : _matchesPath(code, rangeStart);
            _snapshotAliases[aliasKey] = combinedSnapshot;
          }
        }
        final localStart = TouchlineTime.calendarDate(rangeStart);
        final localEnd = TouchlineTime.calendarDate(rangeEnd)
            .add(const Duration(days: 1));
        final allMatches =
            ((data['matches'] as List<dynamic>?) ?? [])
                .whereType<Map<String, dynamic>>()
                .map(Match.fromJson)
                .where((match) {
                  final local = TouchlineTime.calendarDate(
                    TouchlineTime.jakartaDate(match.utcDate),
                  );
                  return !local.isBefore(localStart) &&
                      local.isBefore(localEnd);
                })
                .toList()
              ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
        for (final match in allMatches) {
          final code = match.competitionCode;
          if (code != null && groups.containsKey(code)) {
            groups[code] = CompetitionMatches(code, [
              ...groups[code]!.matches,
              match,
            ]);
          }
        }
      } on ApiFailure catch (error) {
        for (final code in apiCodes) {
          groups[code] = CompetitionMatches(code, const [], error: error);
        }
      } catch (error) {
        final failure = ApiFailure('Gagal memuat semua kompetisi: $error');
        for (final code in apiCodes) {
          groups[code] = CompetitionMatches(code, const [], error: failure);
        }
      }
    } else if (apiCodes.length == 1) {
      final code = apiCodes.single;
      try {
        groups[code] = CompetitionMatches(
          code,
          isRange
              ? await matchesInRange(code, rangeStart, rangeEnd)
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

    // Let screens render Football-Data.org's primary result before slower,
    // optional provider requests finish. The returned Future still resolves
    // with fully merged Liga 1 fixtures and cross-provider enrichment.
    if (onPrimaryReady != null) {
      onPrimaryReady(
        List<CompetitionMatches>.unmodifiable(
          uniqueCodes.map((code) {
            if (code == 'ID1' && !noProviderKey) {
              return CompetitionMatches(code, const [], isLoading: true);
            }
            if (code == 'ID1' && noProviderKey) {
              return CompetitionMatches(
                code,
                const [],
                error: const ApiFailure(
                  'Liga 1 memerlukan API_FOOTBALL_API_KEY atau SPORTMONKS_API_KEY.',
                  kind: ApiFailureKind.configuration,
                ),
              );
            }
            return groups[code]!;
          }),
        ),
      );
    }

    Future<List<CompetitionMatches>> finishWithAdditional() async {
      final additional = await additionalFuture;
      final matchesByCode = <String, List<Match>>{
        for (final code in uniqueCodes) code: groups[code]!.matches.toList(),
      };
      for (final code in apiCodes) {
        matchesByCode[code] = matchesByCode[code]!.map((match) {
          var merged = match;
          for (final candidate in additional.matches) {
            if (_sameFixture(match, candidate)) {
              merged = _enrichMatch(merged, candidate);
            }
          }
          return merged;
        }).toList();
      }
      if (matchesByCode.containsKey('ID1')) {
        final availableLiga1 =
            additional.matches
                .where((match) => match.competitionCode == 'ID1')
                .toList()
              ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
        for (final match in availableLiga1) {
          if (!matchesByCode['ID1']!.any((item) => _sameFixture(item, match))) {
            matchesByCode['ID1']!.add(match);
          }
        }
      }

      return uniqueCodes.map((code) {
        final error =
            groups[code]!.error ??
            (code == 'ID1' && noProviderKey
                ? const ApiFailure(
                    'Liga 1 memerlukan API_FOOTBALL_API_KEY atau SPORTMONKS_API_KEY.',
                    kind: ApiFailureKind.configuration,
                  )
                : code == 'ID1' && matchesByCode[code]!.isEmpty
                ? additional.error
                : null);
        return CompetitionMatches(code, matchesByCode[code]!, error: error);
      }).toList();
    }

    if (onAdditionalReady != null && !noProviderKey) {
      final fullResult = finishWithAdditional();
      unawaited(
        fullResult.then<void>(onAdditionalReady).catchError((Object _) {}),
      );
      return uniqueCodes.map((code) {
        if (code == 'ID1') {
          return CompetitionMatches(code, const [], isLoading: true);
        }
        return groups[code]!;
      }).toList();
    }
    return finishWithAdditional();
  }

  bool _sameFixture(Match a, Match b) {
    String normalize(String value) => value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(
          RegExp(r'\b(ca|cd|ud|sd|rcd|fc|cf|sc|ac|club|football|the)\b'),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (a.competitionCode != null &&
        b.competitionCode != null &&
        a.competitionCode != b.competitionCode) {
      return false;
    }
    if (a.source == b.source &&
        a.sourceId != null &&
        b.sourceId != null &&
        a.sourceId != b.sourceId) {
      return false;
    }
    return normalize(a.home) == normalize(b.home) &&
        normalize(a.away) == normalize(b.away) &&
        a.utcDate.difference(b.utcDate).abs() <= const Duration(minutes: 15);
  }

  Match _enrichMatch(Match primary, Match additional) => primary.copyWith(
    homeScore: additional.homeScore,
    awayScore: additional.awayScore,
    status:
        primary.status == 'SCHEDULED' &&
            additional.status != 'SCHEDULED' &&
            additional.status != 'TIMED'
        ? additional.status
        : null,
    homeCrest: additional.homeCrest,
    awayCrest: additional.awayCrest,
    venue: additional.venue,
    competitionEmblem: additional.competitionEmblem,
    events: additional.events.isEmpty ? null : additional.events,
    eventsWarning: additional.eventsWarning,
  );

  Future<void> refreshMatchesForCompetitions(
    Iterable<String> codes, {
    DateTime? date,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final uniqueCodes = codes.toSet().toList();
    final rangeStart = dateFrom ?? date ?? TouchlineTime.todayInJakarta();
    final rangeEnd = dateTo ?? date ?? TouchlineTime.todayInJakarta();
    await _invalidateAdditionalFixtures(rangeStart, rangeEnd);
    final apiCodes = uniqueCodes
        .where((code) => !competitionForCode(code).providerOnly)
        .toList();
    if (apiCodes.length > 1) {
      final key = _matchesForCompetitionsPath(apiCodes, rangeStart, rangeEnd);
      _cache.remove(key);
      _savedAt.remove(key);
      _cachedKeys.remove(key);
      _staleKeys.remove(key);
      _snapshotAliases.removeWhere(
        (alias, _) => apiCodes.any(
          (code) => alias.startsWith('competitions/$code/matches'),
        ),
      );
      await _storage.invalidateCache(key);
    } else {
      for (final code in apiCodes) {
        final key = dateFrom != null || dateTo != null
            ? _matchesRangePath(code, rangeStart, rangeEnd)
            : _matchesPath(code, date ?? TouchlineTime.todayInJakarta());
        _cache.remove(key);
        _savedAt.remove(key);
        _cachedKeys.remove(key);
        _staleKeys.remove(key);
        await _storage.invalidateCache(key);
      }
    }
    await matchesForCompetitions(
      uniqueCodes,
      date: date,
      dateFrom: dateFrom,
      dateTo: dateTo,
    );
  }

  Future<List<Team>> teams(String code, {int? season}) async {
    if (competitionForCode(code).providerOnly) {
      throw const ApiFailure(
        'Daftar klub Liga 1 belum disediakan oleh API pertandingan tambahan.',
        kind: ApiFailureKind.restricted,
      );
    }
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
    if (competitionForCode(code).providerOnly) {
      throw const ApiFailure(
        'Top scorer Liga 1 belum disediakan oleh API pertandingan tambahan.',
        kind: ApiFailureKind.restricted,
      );
    }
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

  Future<Match> matchDetails(int id, {bool refresh = false}) async {
    final primary = refresh ? await refreshMatch(id) : await match(id);
    return _withProviderEvents(primary, refresh: refresh);
  }

  Future<Match> _withProviderEvents(
    Match primary, {
    required bool refresh,
  }) async {
    if (primary.events.isNotEmpty ||
        (_apiFootballToken.isEmpty && !_hasSportMonksProvider)) {
      return primary;
    }

    final localDate = TouchlineTime.calendarDate(
      TouchlineTime.jakartaDate(primary.utcDate),
    );
    final additional = await _additionalFixtures(
      localDate,
      localDate,
      refresh: refresh,
    );
    final candidates = additional.matches
        .where((candidate) => _sameFixture(primary, candidate))
        .toList();
    final warnings = <String>[
      if (additional.error != null) additional.error!.message,
    ];
    for (final candidate in candidates) {
      try {
        final details = await matchFor(candidate, refresh: refresh);
        if (details.events.isNotEmpty) {
          return _enrichMatch(primary, details);
        }
        final warning = details.eventsWarning;
        if (warning != null) warnings.add(warning);
      } on ApiFailure catch (error) {
        warnings.add(error.message);
      }
    }
    return warnings.isEmpty
        ? primary
        : primary.copyWith(
            eventsWarning:
                'Gagal memuat timeline dari API tambahan: ${warnings.first}',
          );
  }

  Future<Match> matchFor(Match fixture, {bool refresh = false}) async {
    if (fixture.sourceId == null || fixture.source == 'football-data') {
      return matchDetails(fixture.id, refresh: refresh);
    }
    final id = fixture.sourceId!;
    if (fixture.source == 'api-football' && _apiFootballToken.isNotEmpty) {
      final key = 'api-football/fixtures?id=$id';
      final uri = Uri.https('v3.football.api-sports.io', '/fixtures', {
        'id': '$id',
      });
      final data = await _getAdditionalJson(key, uri, {
        'Accept': 'application/json',
        'x-apisports-key': _apiFootballToken,
      }, refresh: refresh);
      final entries = data['response'];
      if (entries is List<dynamic> && entries.isNotEmpty) {
        final item = entries.first;
        if (item is Map<String, dynamic>) {
          final fixtureMatch = Match.fromApiFootballJson(item);
          if (fixtureMatch.events.isNotEmpty) return fixtureMatch;
          try {
            final eventData = await _getAdditionalJson(
              'api-football/fixtures/events?fixture=$id',
              Uri.https('v3.football.api-sports.io', '/fixtures/events', {
                'fixture': '$id',
              }),
              {
                'Accept': 'application/json',
                'x-apisports-key': _apiFootballToken,
              },
              refresh: refresh,
            );
            final events = eventData['response'];
            if (events is List<dynamic>) {
              return fixtureMatch.copyWith(
                events: Match.fromApiFootballJson({...item, 'events': events})
                    .events,
              );
            }
          } on ApiFailure catch (error) {
            return fixtureMatch.copyWith(eventsWarning: error.message);
          }
          return fixtureMatch;
        }
      }
      throw const ApiFailure(
        'API-Football tidak menemukan detail pertandingan ini.',
        kind: ApiFailureKind.httpStatus,
      );
    } else if (fixture.source == 'sportmonks' && _hasSportMonksProvider) {
      final key = 'sportmonks/fixtures/$id';
      final uri = _sportMonksUri('/v3/football/fixtures/$id', {
        'include': 'participants;league.country;scores;state;venue;events;events.type;events.participant',
      });
      final data = await _getAdditionalJson(
        key,
        uri,
        _sportMonksHeaders(),
        refresh: refresh,
      );
      final item = data['data'];
      if (item is Map<String, dynamic>) {
        return Match.fromSportMonksJson(item);
      }
      throw const ApiFailure(
        'SportMonks tidak menemukan detail pertandingan ini.',
        kind: ApiFailureKind.httpStatus,
      );
    }
    return fixture;
  }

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
