import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/core/config/competitions.dart';
import 'package:project_uas/data/models/competition_matches.dart';
import 'package:project_uas/data/models/football.dart';
import 'package:project_uas/data/services/football_api.dart';
import 'package:project_uas/data/services/local_store.dart';
import 'package:project_uas/features/favorites/favorite_store.dart';
import 'package:project_uas/main.dart';
import 'package:project_uas/shared/widgets/team_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('football-data crest fields survive each supported model parser', () {
    const crest = 'https://crests.football-data.org/123.svg';
    final match = Match.fromJson({
      'id': 1,
      'utcDate': '2026-12-03T12:00:00Z',
      'status': 'SCHEDULED',
      'competition': {'code': 'PL', 'name': 'Premier League'},
      'homeTeam': {'name': 'Home FC', 'crest': crest},
      'awayTeam': {'name': 'Away FC', 'crest': crest},
    });
    final team = Team.fromJson({'id': 123, 'name': 'Home FC', 'crest': crest});
    final standing = Standing.fromJson({
      'position': 1,
      'team': {'name': 'Home FC', 'crest': crest},
    });
    final scorer = Scorer.fromJson({
      'player': {'name': 'Player'},
      'team': {'name': 'Home FC', 'crest': crest},
    }, 1);

    expect(match.homeCrest, crest);
    expect(match.awayCrest, crest);
    expect(match.competitionCode, 'PL');
    expect(team.crest, crest);
    expect(standing.crest, crest);
    expect(scorer.crest, crest);
    expect(
      FootballCompetition.fromJson({
        'id': 2021,
        'code': 'PL',
        'name': 'Premier League',
        'area': {'name': 'England'},
      }).area,
      'England',
    );
    expect(
      Match.fromJson({
        'homeTeam': <String, dynamic>{},
        'awayTeam': <String, dynamic>{},
      }).homeCrest,
      isNull,
    );
  });

  test(
    'competition options put Semua first and use complete display names',
    () {
      expect(competitionOptions.map((item) => item.name), [
        'Semua',
        'FIFA World Cup',
        'UEFA Champions League',
        'Bundesliga',
        'Eredivisie',
        'Campeonato Brasileiro Série A',
        'La Liga',
        'Ligue 1',
        'EFL Championship',
        'Primeira Liga',
        'UEFA European Championship',
        'Serie A',
        'Premier League',
      ]);
      expect(competitionDisplayName('CL'), 'UEFA Champions League');
    },
  );

  test(
    'match grouping filters local date and status and removes duplicates',
    () {
      final date = DateTime(2026, 12, 3);
      Match make(int id, String status, int hour) => Match(
        id: id,
        utcDate: DateTime(2026, 12, 3, hour).toUtc(),
        status: status,
        home: 'Home $id',
        away: 'Away $id',
      );
      final shared = make(10, 'SCHEDULED', 10);
      final groups = [
        CompetitionMatches('PL', [shared, make(11, 'IN_PLAY', 11)]),
        CompetitionMatches('PD', [shared, make(12, 'FINISHED', 12)]),
        CompetitionMatches(
          'SA',
          const [],
          error: const ApiFailure('Temporary failure'),
        ),
      ];

      final upcoming = filterAndGroupMatches(
        groups,
        date: date,
        status: MatchStatusFilter.upcoming,
      );
      expect(upcoming.map((group) => group.code), ['PL', 'SA']);
      expect(upcoming.first.matches.map((match) => match.id), [10]);
      expect(upcoming.last.error?.message, 'Temporary failure');
      expect(
        filterAndGroupMatches(
          groups,
          date: date,
          status: MatchStatusFilter.live,
          selectedCode: 'PL',
        ).single.matches.single.id,
        11,
      );
      expect(
        filterAndGroupMatches(
          groups,
          date: date,
          status: MatchStatusFilter.finished,
          selectedCode: 'PD',
        ).single.matches.single.id,
        12,
      );
      expect(
        filterAndGroupMatches(
          groups,
          date: date,
          status: MatchStatusFilter.upcoming,
          selectedCode: 'PD',
        ).single.matches.single.id,
        10,
      );
      final nextDate = filterAndGroupMatches(
        groups,
        date: date.add(const Duration(days: 1)),
        status: MatchStatusFilter.upcoming,
      );
      expect(nextDate.expand((group) => group.matches), isEmpty);
      expect(nextDate.every((group) => group.error != null), isTrue);
    },
  );

  test(
    'all competition requests reuse empty results from persistent cache',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport(
        (_) => const ApiResponse(200, '{"matches":[]}'),
      );
      final api = FootballApi(token: 'test-token', transport: transport);
      final date = DateTime(2026, 12, 3);

      final first = await api.matchesForCompetitions(
        competitions.map((item) => item.code),
        date: date,
      );
      final second = await api.matchesForCompetitions(
        competitions.map((item) => item.code),
        date: date,
      );

      expect(first, hasLength(12));
      expect(
        second.every((group) => group.matches.isEmpty && group.error == null),
        isTrue,
      );
      expect(transport.requests, 1);
    },
  );

  test(
    'all-competition match request is grouped and sorted with one API call',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport((uri) {
        expect(uri.path, '/v4/matches');
        expect(
          uri.queryParameters['competitions'],
          competitions.map((item) => item.code).join(','),
        );
        return const ApiResponse(
          200,
          '{"matches":[{"id":2,"utcDate":"2026-12-03T08:00:00Z","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League","emblem":"https://crests.football-data.org/PL.png"},"homeTeam":{"name":"Arsenal"},"awayTeam":{"name":"Chelsea"}},{"id":1,"utcDate":"2026-12-03T06:00:00Z","status":"FINISHED","competition":{"code":"WC","name":"FIFA World Cup"},"stage":"GROUP_STAGE","group":"GROUP_A","homeTeam":{"name":"Brazil"},"awayTeam":{"name":"Japan"}}]}',
        );
      });

      final api = FootballApi(token: 'test-token', transport: transport);
      final date = DateTime(2026, 12, 3);
      final groups = await api.matchesForCompetitions(
        competitions.map((item) => item.code),
        date: date,
      );

      expect(groups, hasLength(12));
      expect(groups.first.code, 'WC');
      expect(groups.first.matches.single.stage, 'GROUP_STAGE');
      expect(groups.first.matches.single.group, 'GROUP_A');
      expect(groups.last.code, 'PL');
      expect(groups.last.matches.single.competitionEmblem, contains('/PL.png'));
      expect(api.snapshotFor(api.matchesKey('PL', date: date)), isNotNull);
      expect(transport.requests, 1);
    },
  );

  test(
    'historical match range queries preserve season independent results',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport((uri) {
        expect(uri.path, '/v4/competitions/PL/matches');
        expect(uri.queryParameters['dateFrom'], isNotNull);
        expect(uri.queryParameters['dateTo'], isNotNull);
        return const ApiResponse(
          200,
          '{"matches":[{"id":1,"utcDate":"2025-11-01T15:00:00Z","status":"FINISHED","homeTeam":{"name":"A"},"awayTeam":{"name":"B"}},{"id":2,"utcDate":"2025-11-08T15:00:00Z","status":"FINISHED","homeTeam":{"name":"C"},"awayTeam":{"name":"D"}}]}',
        );
      });

      final matches =
          await FootballApi(
            token: 'test-token',
            transport: transport,
          ).matchesInRange(
            'PL',
            DateTime(2025, 11, 1),
            DateTime(2025, 11, 8),
            season: 2025,
          );

      expect(matches.map((match) => match.id), [1, 2]);
      expect(transport.requests, 1);
    },
  );

  test(
    'simultaneous requests for the same match query are deduplicated',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport(
        (_) => const ApiResponse(200, '{"matches":[]}'),
      );
      final api = FootballApi(token: 'test-token', transport: transport);
      await Future.wait([
        api.matches('PL', date: DateTime(2026, 12, 3)),
        api.matches('PL', date: DateTime(2026, 12, 3)),
      ]);
      expect(transport.requests, 1);
    },
  );

  test(
    'combined all-competition failure is represented for every group',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport((uri) {
        if (uri.path == '/v4/matches') return const ApiResponse(403, '{}');
        return const ApiResponse(200, '{"matches":[]}');
      });
      final groups =
          await FootballApi(
            token: 'test-token',
            transport: transport,
          ).matchesForCompetitions(
            competitions.map((item) => item.code),
            date: DateTime(2026, 12, 3),
          );

      expect(groups, hasLength(12));
      expect(
        groups.where((group) => group.error != null).map((group) => group.code),
        competitions.map((item) => item.code),
      );
      expect(transport.requests, 1);
    },
  );

  testWidgets('TeamLogo shows initials when crest is absent', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: TeamLogo(teamName: 'North City FC')),
      ),
    );
    expect(find.text('NC'), findsOneWidget);
    expect(tester.getSize(find.byType(TeamLogo)), const Size(38, 38));
  });

  testWidgets('Home selector renders Semua before all 12 competitions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomePage(
            api: FootballApi(token: ''),
            favorites: FavoriteStore(LocalStore()),
            competition: competitions.first,
            selectedOption: 0,
            onCompetition: (_) {},
            onOpen: (_) {},
            date: DateTime(2026, 12, 3),
            onDate: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('FIFA World Cup'), findsOneWidget);
    final competitionFilter = find.byKey(
      const ValueKey('home-competition-filter'),
    );
    await tester.drag(competitionFilter, const Offset(-5000, 0));
    await tester.pumpAndSettle();
    expect(find.text('Premier League'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Match Center renders all leagues and requested status filters', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchPage(
            api: FootballApi(token: ''),
            date: DateTime(2026, 12, 3),
            onDate: (_) {},
            selectedCompetition: 0,
            onCompetition: (_) {},
            filter: 0,
            onFilter: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('FIFA World Cup'), findsOneWidget);
    final competitionFilter = find.byKey(
      const ValueKey('match-center-competition-filter'),
    );
    await tester.scrollUntilVisible(
      find.text('Premier League'),
      250,
      scrollable: find
          .descendant(of: competitionFilter, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('Premier League'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app adapts primary navigation to compact and wide viewports', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final width in [320.0, 390.0]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpWidget(const TouchlineApp());
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(tester.takeException(), isNull, reason: 'viewport width $width');
    }

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpWidget(const TouchlineApp());
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Search queries real API resources for all three categories', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.now().toUtc().toIso8601String();
    final transport = _TestTransport((uri) {
      if (uri.path == '/v4/competitions') {
        return const ApiResponse(
          200,
          '{"competitions":[{"id":2021,"code":"PL","name":"Premier League","area":{"name":"England"}}]}',
        );
      }
      if (uri.pathSegments.last == 'teams') {
        final code = uri.pathSegments[2];
        return code == 'PL'
            ? const ApiResponse(
                200,
                '{"teams":[{"id":57,"name":"Arsenal FC","crest":""}]}',
              )
            : const ApiResponse(200, '{"teams":[]}');
      }
      if (uri.path == '/v4/matches') {
        return ApiResponse(
          200,
          '{"matches":[{"id":99,"utcDate":"$now","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League"},"homeTeam":{"name":"Arsenal FC"},"awayTeam":{"name":"Chelsea FC"}}]}',
        );
      }
      if (uri.pathSegments.last == 'matches') {
        final code = uri.pathSegments[2];
        return code == 'PL'
            ? ApiResponse(
                200,
                '{"matches":[{"id":99,"utcDate":"$now","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League"},"homeTeam":{"name":"Arsenal FC"},"awayTeam":{"name":"Chelsea FC"}}]}',
              )
            : const ApiResponse(200, '{"matches":[]}');
      }
      return const ApiResponse(404, '{}');
    });
    FootballApi createApi() => FootballApi(
      token: 'test-token',
      transport: transport,
      requestLimitPerMinute: 100,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(
          key: const ValueKey('club-search'),
          api: createApi(),
          onOpenCompetition: (_) {},
          onOpenMatch: (_) {},
          onOpenTeam: (_) {},
        ),
      ),
    );

    Future<void> submit(String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();
    }

    await submit('Arsenal');
    expect(find.text('Arsenal FC'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(
          key: const ValueKey('competition-search'),
          api: createApi(),
          onOpenCompetition: (_) {},
          onOpenMatch: (_) {},
          onOpenTeam: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kompetisi'));
    await tester.pumpAndSettle();
    await submit('Premier');
    expect(find.text('Premier League'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(
          key: const ValueKey('match-search'),
          api: createApi(),
          onOpenCompetition: (_) {},
          onOpenMatch: (_) {},
          onOpenTeam: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laga'));
    await tester.pumpAndSettle();
    await submit('Arsenal');
    expect(find.text('Arsenal FC — Chelsea FC'), findsOneWidget);
    expect(transport.requests, 14);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TeamLogo falls back when its image cannot decode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TeamLogo(
            teamName: 'Example United',
            crestUrl: 'https://example.invalid/crest.png',
            imageProviderOverride: MemoryImage(Uint8List.fromList([])),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('EU'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _TestTransport implements ApiTransport {
  _TestTransport(this.responseFor);
  final ApiResponse Function(Uri uri) responseFor;
  int requests = 0;
  final List<Uri> requestUris = [];

  @override
  Future<ApiResponse> get(Uri uri, String token) async {
    requests++;
    requestUris.add(uri);
    return responseFor(uri);
  }
}
