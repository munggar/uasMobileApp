import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_uas/data/models/football.dart';
import 'package:project_uas/data/services/football_api.dart';
import 'package:project_uas/data/services/local_store.dart';
import 'package:project_uas/features/favorites/favorite_store.dart';
import 'package:project_uas/main.dart';
import 'package:project_uas/shared/widgets/motion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('API requests send only JSON Accept and X-Auth-Token headers', () {
    expect(apiRequestHeaders('test-token'), {
      'Accept': 'application/json',
      'X-Auth-Token': 'test-token',
    });
  });

  test('API uses the HTTPS v4 standings URL and forwards the token', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransport(
      const ApiResponse(200, '{"standings":[{"type":"TOTAL","table":[]}]}'),
    );
    await FootballApi(
      token: 'test-token',
      transport: transport,
    ).standings('PL');

    expect(
      transport.lastUri.toString(),
      'https://api.football-data.org/v4/competitions/PL/standings',
    );
    expect(transport.lastToken, 'test-token');
  });

  test('team and scorer parsing tolerates nullable API fields', () {
    final team = Team.fromJson({
      'id': 8,
      'name': 'North FC',
      'area': {'name': 'England'},
    });
    final scorer = Scorer.fromJson({
      'player': {'name': 'Alex'},
      'team': {'name': 'North FC'},
      'goals': 4,
    }, 1);
    expect(team.country, 'England');
    expect(team.venue, isNull);
    expect(scorer.position, 1);
    expect(scorer.assists, isNull);
    expect(scorer.goals, 4);
  });

  test(
    'favorite clubs and competitions persist between store instances',
    () async {
      SharedPreferences.setMockInitialValues({});
      final first = FavoriteStore(LocalStore());
      await first.load();
      await first.toggle('competition:PL');
      await first.toggleTeam(const Team(id: 10, name: 'North FC', tla: 'NOR'));
      final second = FavoriteStore(LocalStore());
      await second.load();
      expect(second.contains('competition:PL'), isTrue);
      expect(second.teams.single.name, 'North FC');
      await second.toggle('competition:PL');
      expect(second.contains('competition:PL'), isFalse);
    },
  );

  test(
    'persistent cache reuses a response and records its timestamp',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _FakeTransport(
        const ApiResponse(200, '{"teams":[{"id":1,"name":"FC One"}]}'),
      );
      final first = FootballApi(token: 'test-token', transport: transport);
      expect((await first.teams('PL')).single.name, 'FC One');
      final second = FootballApi(token: 'test-token', transport: transport);
      expect((await second.teams('PL')).single.id, 1);
      expect(transport.requests, 1);
      expect(await LocalStore().readCache('competitions/PL/teams'), isNotNull);
    },
  );

  test(
    '403 access restriction is remembered without another request',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _FakeTransport(const ApiResponse(403, '{}'));
      final api = FootballApi(token: 'test-token', transport: transport);
      await expectLater(
        api.scorers('PL'),
        throwsA(
          predicate(
            (e) => e is ApiFailure && e.kind == ApiFailureKind.restricted,
          ),
        ),
      );
      await expectLater(api.scorers('PL'), throwsA(isA<ApiFailure>()));
      expect(transport.requests, 1);
      expect(await LocalStore().readRestricted(), contains('PL/scorers'));
    },
  );

  test('expired cache refreshes from the API', () async {
    SharedPreferences.setMockInitialValues({
      'touchline.cache.v1.competitions/PL/teams': jsonEncode({
        'savedAt': DateTime.now()
            .subtract(const Duration(days: 2))
            .toIso8601String(),
        'data': {
          'teams': [
            {'id': 1, 'name': 'Old FC'},
          ],
        },
      }),
    });
    final transport = _FakeTransport(
      const ApiResponse(200, '{"teams":[{"id":2,"name":"New FC"}]}'),
    );
    expect(
      (await FootballApi(token: 'test', transport: transport).teams('PL'))
          .single
          .name,
      'New FC',
    );
    expect(transport.requests, 1);
  });

  testWidgets('match row opens match detail for the match ID', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final api = FootballApi(
      token: 'test',
      transport: _FakeTransport(
        const ApiResponse(
          200,
          '{"id":77,"utcDate":"2026-12-02T12:00:00Z","status":"FINISHED","homeTeam":{"name":"Home FC"},"awayTeam":{"name":"Away FC"},"score":{"fullTime":{"home":2,"away":1}},"goals":[{"minute":90,"injuryTime":3,"team":{"name":"Home FC"},"scorer":{"name":"Scorer FC"},"assist":{"name":"Assist FC"}}],"bookings":[{"minute":62,"team":{"name":"Away FC"},"player":{"name":"Carded FC"},"card":"YELLOW"}]}',
        ),
      ),
    );
    final match = Match.fromJson({
      'id': 77,
      'utcDate': '2026-12-02T12:00:00Z',
      'status': 'FINISHED',
      'homeTeam': {'name': 'Home FC'},
      'awayTeam': {'name': 'Away FC'},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchRow(
            match: match,
            onTap: () => Navigator.of(tester.element(find.byType(MatchRow)))
                .push(
                  MaterialPageRoute<void>(
                    builder: (_) => MatchDetailPage(api: api, matchId: 77),
                  ),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(MatchRow));
    await tester.pumpAndSettle();
    expect(find.text('DETAIL PERTANDINGAN'), findsOneWidget);
    expect(find.text('Home FC'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.ensureVisible(find.text('Scorer FC'));
    await tester.pumpAndSettle();
    expect(find.text('Asis: Assist FC · Home FC'), findsOneWidget);
    expect(find.text('Kartu kuning · Carded FC'), findsOneWidget);
    expect(find.text('90+3′'), findsOneWidget);
    expect(find.text('62′'), findsOneWidget);
  });

  testWidgets('press feedback retains a semantic tap target and action', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PressMotion(
            onTap: () => tapped = true,
            child: const SizedBox(
              width: 80,
              height: 48,
              child: Text('Open match'),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Open match'), findsOneWidget);
    await tester.tap(find.text('Open match'));
    expect(tapped, isTrue);
  });

  testWidgets('entrance motion becomes immediate under reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: EntranceMotion(child: Text('Ready'))),
        ),
      ),
    );
    await tester.pump();
    final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, 1);
  });

  testWidgets('settings theme selection updates the app theme', (tester) async {
    SharedPreferences.setMockInitialValues({
      'touchline.guest_access_confirmed': true,
    });
    await tester.pumpWidget(const TouchlineApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('unauthenticated app starts on the login screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TouchlineApp());
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke TOUCHLINE'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lanjutkan sebagai tamu'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lanjutkan sebagai tamu'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('401 reports invalid token and never logs token', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransport(const ApiResponse(401, '{}'));
    final api = FootballApi(token: 'secret-test-token', transport: transport);
    await expectLater(
      api.standings('PL'),
      throwsA(
        predicate(
          (e) =>
              e is ApiFailure &&
              e.kind == ApiFailureKind.unauthorized &&
              e.message.contains('tidak valid') &&
              !e.toString().contains('secret-test-token'),
        ),
      ),
    );
    expect(transport.requests, 1);
  });

  test('429 stops repeated calls after the rate limit response', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _FakeTransport(const ApiResponse(429, '{}'));
    final api = FootballApi(token: 'test', transport: transport);
    await expectLater(
      api.standings('PL'),
      throwsA(
        predicate(
          (e) => e is ApiFailure && e.kind == ApiFailureKind.rateLimited,
        ),
      ),
    );
    await expectLater(api.standings('PD'), throwsA(isA<ApiFailure>()));
    expect(transport.requests, 1);
  });

  test(
    'remaining quota and reset response headers pause later requests',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _FakeTransport(
        const ApiResponse(
          200,
          '{"standings":[]}',
          headers: {
            'X-Requests-Available-Minute': '0',
            'X-RequestCounter-Reset': '17',
          },
        ),
      );
      final api = FootballApi(token: 'test', transport: transport);

      expect(await api.standings('PL'), isEmpty);
      await expectLater(
        api.teams('PL'),
        throwsA(
          predicate(
            (e) => e is ApiFailure && e.kind == ApiFailureKind.rateLimited,
          ),
        ),
      );
      expect(transport.requests, 1);
    },
  );

  test(
    'timeouts and offline requests fail without repeated attempts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final timeout = _FakeTransport(const ApiResponse(200, '{}'))
        ..failure = TimeoutException('timeout');
      await expectLater(
        FootballApi(token: 'test', transport: timeout).standings('PL'),
        throwsA(
          predicate((e) => e is ApiFailure && e.kind == ApiFailureKind.timeout),
        ),
      );
      expect(timeout.requests, 1);
      final offline = _FakeTransport(const ApiResponse(200, '{}'))
        ..failure = const SocketException('offline');
      await expectLater(
        FootballApi(token: 'test', transport: offline).standings('PL'),
        throwsA(
          predicate((e) => e is ApiFailure && e.kind == ApiFailureKind.network),
        ),
      );
      expect(offline.requests, 1);
    },
  );

  test('browser Fetch failures carry CORS or network diagnosis', () async {
    SharedPreferences.setMockInitialValues({});
    final uri = Uri.https(
      'api.football-data.org',
      '/v4/competitions/PL/standings',
    );
    final transport = _FakeTransport(const ApiResponse(200, '{}'))
      ..failure = ApiNetworkException(uri);
    await expectLater(
      FootballApi(token: 'test', transport: transport).standings('PL'),
      throwsA(
        predicate(
          (e) =>
              e is ApiFailure &&
              e.kind == ApiFailureKind.browserCorsOrNetwork &&
              e.message.contains('OPTIONS/CORS'),
        ),
      ),
    );
    expect(transport.requests, 1);
  });

  test('empty and malformed bodies are handled without retry', () async {
    SharedPreferences.setMockInitialValues({});
    for (final body in ['', '{not json']) {
      final transport = _FakeTransport(ApiResponse(200, body));
      await expectLater(
        FootballApi(token: 'test', transport: transport).standings('PL'),
        throwsA(isA<ApiFailure>()),
      );
      expect(transport.requests, 1);
    }
  });

  test('expired standings are not shown after API failure', () async {
    SharedPreferences.setMockInitialValues({
      'touchline.cache.v1.competitions/PL/standings': jsonEncode({
        'savedAt': DateTime.now()
            .subtract(const Duration(days: 2))
            .toIso8601String(),
        'data': {
          'standings': [
            {
              'type': 'TOTAL',
              'table': [
                {
                  'position': 1,
                  'team': {'name': 'Cached FC'},
                  'points': 5,
                },
              ],
            },
          ],
        },
      }),
    });
    final transport = _FakeTransport(const ApiResponse(500, '{}'))
      ..failure = const SocketException('offline');
    final api = FootballApi(token: 'test', transport: transport);
    await expectLater(api.standings('PL'), throwsA(isA<ApiFailure>()));
    expect(api.snapshotFor(api.standingsKey('PL'))?.stale, isNot(true));
  });

  test('expired match results are not shown after API failure', () async {
    final date = DateTime(2026, 12, 2);
    final api = FootballApi(
      token: 'test',
      transport: _FakeTransport(const ApiResponse(503, '{}')),
    );
    final key = api.matchesKey('PL', date: date);
    SharedPreferences.setMockInitialValues({
      'touchline.cache.v1.$key': jsonEncode({
        'savedAt': DateTime.now()
            .subtract(const Duration(days: 2))
            .toIso8601String(),
        'data': {'matches': []},
      }),
    });
    await expectLater(
      api.matches('PL', date: date),
      throwsA(isA<ApiFailure>()),
    );
    expect(api.snapshotFor(key)?.stale, isNot(true));
  });
}

class _FakeTransport implements ApiTransport {
  _FakeTransport(this.response);
  final ApiResponse response;
  int requests = 0;
  Object? failure;
  Uri? lastUri;
  String? lastToken;
  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async {
    requests++;
    lastUri = uri;
    lastToken = headers['X-Auth-Token'];
    if (failure != null) throw failure!;
    return response;
  }
}
