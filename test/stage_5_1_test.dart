import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/core/config/competitions.dart';
import 'package:project_uas/core/time/touchline_time.dart';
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

  test('match events parse goals, assists, cards, and stoppage time', () {
    final match = Match.fromJson({
      'id': 42,
      'utcDate': '2026-12-03T12:00:00Z',
      'status': 'FINISHED',
      'homeTeam': {'name': 'Home FC'},
      'awayTeam': {'name': 'Away FC'},
      'goals': [
        {
          'minute': 90,
          'injuryTime': 3,
          'team': {'name': 'Home FC'},
          'scorer': {'name': 'Scorer'},
          'assist': {'name': 'Assister'},
        },
      ],
      'bookings': [
        {
          'minute': 62,
          'team': {'name': 'Away FC'},
          'player': {'name': 'Booked Player'},
          'card': 'YELLOW',
        },
      ],
    });

    expect(match.events, hasLength(2));
    expect(match.events.first.player, 'Booked Player');
    expect(match.events.first.minuteLabel, '62′');
    expect(match.events.last.player, 'Scorer');
    expect(match.events.last.assist, 'Assister');
    expect(match.events.last.minuteLabel, '90+3′');
  });

  test(
    'match detail parses API-provided minute, halftime, statistics and lineups',
    () {
      final match = Match.fromJson({
        'id': 50,
        'utcDate': '2026-12-03T12:00:00Z',
        'lastUpdated': '2026-12-03T14:00:00Z',
        'status': 'FINISHED',
        'minute': 90,
        'injuryTime': 5,
        'attendance': 42000,
        'score': {
          'fullTime': {'home': 2, 'away': 1},
          'halfTime': {'home': 1, 'away': 1},
        },
        'homeTeam': {
          'name': 'Home FC',
          'formation': '4-3-3',
          'coach': {'name': 'Coach One'},
          'lineup': [
            {
              'id': 7,
              'name': 'Player One',
              'position': 'Goalkeeper',
              'shirtNumber': 1,
            },
          ],
          'bench': [
            {
              'id': 8,
              'name': 'Substitute',
              'position': 'Forward',
              'shirtNumber': 12,
            },
          ],
          'statistics': {'ball_possession': 61, 'shots': 12},
        },
        'awayTeam': {
          'name': 'Away FC',
          'formation': '4-4-2',
          'lineup': [
            {
              'id': 9,
              'name': 'Player Two',
              'position': 'Goalkeeper',
              'shirtNumber': 1,
            },
          ],
          'statistics': {'ball_possession': 39, 'shots': 8},
        },
      });

      expect(match.minute, 90);
      expect(match.injuryTime, 5);
      expect(match.halfTimeHomeScore, 1);
      expect(match.halfTimeAwayScore, 1);
      expect(match.attendance, 42000);
      expect(match.homeDetails.formation, '4-3-3');
      expect(match.homeDetails.coach, 'Coach One');
      expect(match.homeDetails.lineup.single.name, 'Player One');
      expect(match.homeDetails.bench.single.shirtNumber, 12);
      expect(match.homeDetails.statistics['ball_possession'], 61);
      expect(match.awayDetails.statistics['shots'], 8);
    },
  );

  test(
    'competition options put Semua first and use complete display names',
    () {
      expect(competitionOptions.map((item) => item.displayName), [
        'Semua',
        'FIFA World Cup · Dunia',
        'UEFA Champions League · Eropa',
        'Bundesliga · Jerman',
        'Eredivisie · Belanda',
        'Campeonato Brasileiro Série A · Brasil',
        'La Liga · Spanyol',
        'Ligue 1 · Prancis',
        'EFL Championship · Inggris',
        'Primeira Liga · Portugal',
        'UEFA European Championship · Eropa',
        'Serie A · Italia',
        'Premier League · Inggris',
      ]);
      expect(competitionDisplayName('CL'), 'UEFA Champions League · Eropa');
      expect(competitionDisplayName('PL'), 'Premier League · Inggris');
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
      final allStatuses = filterAndGroupMatches(
        groups,
        date: date,
        status: MatchStatusFilter.all,
      );
      expect(
        allStatuses.expand((group) => group.matches).map((match) => match.id),
        [10, 11, 12],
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
      expect(
        transport.requestUris.where((uri) => uri.path == '/v4/matches'),
        hasLength(1),
      );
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
      expect(groups[11].code, 'PL');
      expect(groups[11].matches.single.competitionEmblem, contains('/PL.png'));
      expect(api.snapshotFor(api.matchesKey('PL', date: date)), isNotNull);
      expect(transport.requestUris, hasLength(1));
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
      expect(transport.requestUris, hasLength(1));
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
      expect(transport.requestUris, hasLength(1));
    },
  );

  test('refreshing a match bypasses its cached API response', () async {
    SharedPreferences.setMockInitialValues({});
    var version = 0;
    final transport = _TestTransport((_) {
      version++;
      return ApiResponse(
        200,
        jsonEncode({
          'id': 77,
          'utcDate': '2026-12-03T12:00:00Z',
          'status': 'IN_PLAY',
          'homeTeam': {'name': 'Home FC'},
          'awayTeam': {'name': 'Away FC'},
          'score': {
            'fullTime': {'home': version, 'away': 0},
          },
        }),
      );
    });
    final api = FootballApi(token: 'test-token', transport: transport);

    expect((await api.match(77)).homeScore, 1);
    expect((await api.match(77)).homeScore, 1);
    expect((await api.refreshMatch(77)).homeScore, 2);
    expect(transport.requestUris, hasLength(2));
  });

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
        [...competitions.map((item) => item.code)],
      );
      expect(transport.requestUris, hasLength(1));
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

  testWidgets('Home selector renders Semua before all competitions', (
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
    await tester.scrollUntilVisible(
      find.text('Semua'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('FIFA World Cup · Dunia'), findsOneWidget);
    expect(find.textContaining('Data diperbarui'), findsNothing);
    expect(find.textContaining('Cache Lokal'), findsNothing);
    final competitionFilter = find.byKey(
      const ValueKey('home-competition-filter'),
    );
    await tester.drag(competitionFilter, const Offset(-5000, 0));
    await tester.pumpAndSettle();
    expect(find.text('Premier League · Inggris'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home shows upcoming API matches when today has no fixtures', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final transport = _TestTransport((uri) {
      if (uri.path == '/v4/matches') {
        if (uri.queryParameters['dateTo'] == '2026-12-05') {
          return const ApiResponse(
            200,
            '{"matches":[{"id":9001,"utcDate":"2026-12-04T12:00:00Z","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League"},"homeTeam":{"name":"Arsenal FC"},"awayTeam":{"name":"Chelsea FC"}}]}',
          );
        }
        return const ApiResponse(200, '{"matches":[]}');
      }
      if (uri.path.endsWith('/standings')) {
        return const ApiResponse(
          200,
          '{"standings":[{"type":"TOTAL","group":"LEAGUE_PHASE","table":[{"position":1,"team":{"name":"Team One"},"playedGames":1,"won":1,"draw":0,"lost":0,"goalsFor":2,"goalsAgainst":0,"points":3},{"position":2,"team":{"name":"Team Two"},"playedGames":1,"won":1,"draw":0,"lost":0,"goalsFor":2,"goalsAgainst":0,"points":3},{"position":3,"team":{"name":"Team Three"},"playedGames":1,"won":1,"draw":0,"lost":0,"goalsFor":2,"goalsAgainst":0,"points":3},{"position":4,"team":{"name":"Team Four"},"playedGames":1,"won":1,"draw":0,"lost":0,"goalsFor":2,"goalsAgainst":0,"points":3},{"position":5,"team":{"name":"Team Five"},"playedGames":1,"won":1,"draw":0,"lost":0,"goalsFor":2,"goalsAgainst":0,"points":3}]}]}',
        );
      }
      return const ApiResponse(404, '{}');
    });
    DateTime? openedDate;
    int? openedTab;
    final api = FootballApi(
      token: 'test-token',
      transport: transport,
      requestLimitPerMinute: 100,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomePage(
            api: api,
            favorites: FavoriteStore(LocalStore()),
            competition: competitions.first,
            selectedOption: 0,
            onCompetition: (_) {},
            onOpen: (tab) => openedTab = tab,
            date: DateTime(2026, 12, 3),
            onDate: (date) => openedDate = date,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Laga besok'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Laga besok'), findsOneWidget);
    expect(find.text('Arsenal FC'), findsAtLeastNWidgets(1));
    expect(find.text('Chelsea FC'), findsAtLeastNWidgets(1));
    final matchRequests = transport.requestUris
        .where((uri) => uri.path == '/v4/matches')
        .toList();
    expect(matchRequests, hasLength(1));
    expect(
      matchRequests.map((uri) => uri.queryParameters['dateTo']),
      contains('2026-12-05'),
    );

    final scheduleButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Buka jadwal'),
        matching: find.byType(TextButton),
      ),
    );
    scheduleButton.onPressed!.call();
    await tester.pumpAndSettle();
    expect(openedDate, DateTime(2026, 12, 4));
    expect(openedTab, 1);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-standings-WC')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Lihat tabel lengkap'), findsAtLeastNWidgets(1));
    expect(find.text('Team Five'), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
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
            filter: MatchStatusFilter.all.index,
            onFilter: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Semua'), findsNWidgets(2));
    expect(find.text('Akan datang'), findsOneWidget);
    expect(find.text('Langsung'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('FIFA World Cup · Dunia'), findsOneWidget);
    final competitionFilter = find.byKey(
      const ValueKey('match-center-competition-filter'),
    );
    await tester.scrollUntilVisible(
      find.text('Premier League · Inggris'),
      250,
      scrollable: find
          .descendant(of: competitionFilter, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('Premier League · Inggris'), findsOneWidget);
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
      await tester.pumpAndSettle();
      if (find.text('Masuk ke TOUCHLINE').evaluate().isNotEmpty) {
        await tester.scrollUntilVisible(
          find.text('Lanjutkan sebagai tamu'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Lanjutkan sebagai tamu'));
        await tester.pumpAndSettle();
      }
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
    expect(find.text('Arsenal FC'), findsAtLeastNWidgets(1));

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
    expect(transport.requestUris, hasLength(14));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'club search reveals partial API results while requests are serial',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport((uri) {
        if (uri.pathSegments.last != 'teams') {
          return const ApiResponse(404, '{}');
        }
        final code = uri.pathSegments[2];
        if (code == 'CL') return const ApiResponse(403, '{}');
        return code == 'PL'
            ? const ApiResponse(
                200,
                '{"teams":[{"id":57,"name":"Arsenal FC","crest":"https://crests.football-data.org/57.png"}]}',
              )
            : const ApiResponse(200, '{"teams":[]}');
      });
      final api = FootballApi(
        token: 'test-token',
        transport: transport,
        requestLimitPerMinute: 100,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SearchPage(
            api: api,
            onOpenCompetition: (_) {},
            onOpenMatch: (_) {},
            onOpenTeam: (_) {},
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Arsenal');
      await tester.tap(find.byTooltip('Cari'));
      await tester.pumpAndSettle();

      expect(find.text('Arsenal FC'), findsOneWidget);
      expect(find.textContaining('Hasil sebagian').first, findsOneWidget);
      expect(find.textContaining('Data API'), findsOneWidget);
      expect(transport.requestUris, hasLength(12));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('club search labels stale fallback without a timestamp', (
    tester,
  ) async {
    final savedAt = DateTime.now().subtract(const Duration(days: 2));
    SharedPreferences.setMockInitialValues({
      'touchline.cache.v1.competitions/WC/teams': jsonEncode({
        'savedAt': savedAt.toIso8601String(),
        'data': {
          'teams': [
            {
              'id': 10,
              'name': 'Cached United',
              'crest': 'https://crests.football-data.org/10.png',
            },
          ],
        },
      }),
    });
    final transport = _TestTransport((_) => const ApiResponse(403, '{}'));
    final api = FootballApi(
      token: 'test-token',
      transport: transport,
      requestLimitPerMinute: 100,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: SearchPage(
          api: api,
          onOpenCompetition: (_) {},
          onOpenMatch: (_) {},
          onOpenTeam: (_) {},
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Cached');
    await tester.tap(find.byTooltip('Cari'));
    await tester.pumpAndSettle();

    expect(find.text('Cached United'), findsOneWidget);
    expect(find.textContaining('Cache Lokal'), findsOneWidget);
    expect(find.textContaining('Data API'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorites load all competitions with one combined request', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.now().toUtc().toIso8601String();
    final transport = _TestTransport((uri) {
      expect(uri.path, '/v4/matches');
      expect(
        uri.queryParameters['competitions'],
        competitions.map((item) => item.code).join(','),
      );
      return ApiResponse(
        200,
        '{"matches":[{"id":5,"utcDate":"$now","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League"},"homeTeam":{"name":"Arsenal FC"},"awayTeam":{"name":"Chelsea FC"}}]}',
      );
    });
    final store = FavoriteStore(LocalStore());
    await store.load();
    await store.toggleTeam(
      const Team(
        id: 57,
        name: 'Arsenal FC',
        crest: 'https://crest.test/57.png',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FavoritesPage(
            api: FootballApi(
              token: 'test-token',
              transport: transport,
              requestLimitPerMinute: 100,
            ),
            store: store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arsenal FC'), findsAtLeastNWidgets(1));
    expect(find.text('Chelsea FC'), findsOneWidget);
    expect(transport.requestUris, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('featured live and finished matches slide every three seconds', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime.now().toUtc().toIso8601String();
    final transport = _TestTransport(
      (_) => ApiResponse(
        200,
        jsonEncode({
          'matches': [
            {
              'id': 501,
              'utcDate': now,
              'status': 'FINISHED',
              'competition': {'code': 'PL', 'name': 'Premier League'},
              'homeTeam': {'name': 'First FC'},
              'awayTeam': {'name': 'Visitors FC'},
              'score': {
                'fullTime': {'home': 1, 'away': 0},
              },
            },
            {
              'id': 502,
              'utcDate': now,
              'status': 'IN_PLAY',
              'competition': {'code': 'PL', 'name': 'Premier League'},
              'homeTeam': {'name': 'Second FC'},
              'awayTeam': {'name': 'Rovers FC'},
              'score': {
                'fullTime': {'home': 2, 'away': 2},
              },
            },
          ],
        }),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomePage(
            api: FootballApi(
              token: 'test-token',
              transport: transport,
              requestLimitPerMinute: 100,
            ),
            favorites: FavoriteStore(LocalStore()),
            competition: competitions.first,
            selectedOption: 0,
            onCompetition: (_) {},
            onOpen: (_) {},
            date: DateTime.now(),
            onDate: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(
      (pageView.childrenDelegate as SliverChildBuilderDelegate).childCount,
      2,
    );
    expect(pageView.controller!.page, 0);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(pageView.controller!.page, 1);
    expect(
      transport.requestUris.where((uri) => uri.path == '/v4/matches'),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'WIB date switching loads realistic yesterday today tomorrow responses',
    () async {
      SharedPreferences.setMockInitialValues({});
      const yesterdayQuery = '2026-12-01';
      const todayQuery = '2026-12-02';
      const tomorrowQuery = '2026-12-03';
      final transport = _TestTransport((uri) {
        final date = uri.queryParameters['dateFrom'];
        final responseDate = switch (date) {
          yesterdayQuery => '2026-12-02T07:00:00Z',
          todayQuery => '2026-12-03T07:00:00Z',
          tomorrowQuery => '2026-12-04T07:00:00Z',
          _ => null,
        };
        if (responseDate == null) {
          return const ApiResponse(200, '{"matches":[]}');
        }
        return ApiResponse(
          200,
          jsonEncode({
            'matches': [
              {
                'id': date.hashCode,
                'utcDate': responseDate,
                'status': 'SCHEDULED',
                'competition': {'code': 'PL', 'name': 'Premier League'},
                'homeTeam': {'name': 'Arsenal'},
                'awayTeam': {'name': 'Chelsea'},
              },
            ],
          }),
        );
      });
      final api = FootballApi(token: 'test-token', transport: transport);

      final yesterdayDate = DateTime(2026, 12, 2);
      final todayDate = DateTime(2026, 12, 3);
      final tomorrowDate = DateTime(2026, 12, 4);

      final yesterdayGroups = await api.matchesForCompetitions([
        'PL',
      ], date: yesterdayDate);
      final todayGroups = await api.matchesForCompetitions([
        'PL',
      ], date: todayDate);
      final tomorrowGroups = await api.matchesForCompetitions([
        'PL',
      ], date: tomorrowDate);
      await api.matchesForCompetitions(['PL'], date: tomorrowDate);

      expect(
        yesterdayGroups.single.matches,
        isNotEmpty,
        reason: 'yesterday response must be parsed and retained',
      );
      expect(todayGroups.single.matches, isNotEmpty);
      expect(tomorrowGroups.single.matches, isNotEmpty);
      expect(
        transport.requestUris
            .where((uri) => uri.path.endsWith('/matches'))
            .map((uri) => uri.queryParameters['dateFrom'])
            .toSet(),
        {yesterdayQuery, todayQuery, tomorrowQuery},
      );
      expect(
        transport.requestUris
            .where((uri) => uri.path.endsWith('/matches'))
            .length,
        3,
        reason: 'tomorrow repeated rebuild request must reuse cache',
      );
    },
  );

  test(
    'WIB boundaries convert UTC midnight and range boundaries correctly',
    () {
      expect(
        TouchlineTime.jakartaDate(DateTime.utc(2026, 12, 2, 17, 0)),
        DateTime.utc(2026, 12, 3, 0, 0),
      );
      expect(
        TouchlineTime.isCalendarDate(
          DateTime.utc(2026, 12, 2, 16, 59),
          DateTime(2026, 12, 2),
        ),
        isTrue,
      );
      expect(
        TouchlineTime.isCalendarDate(
          DateTime.utc(2026, 12, 2, 17, 0),
          DateTime(2026, 12, 3),
        ),
        isTrue,
      );
    },
  );

  test('Jakarta today conversion applies the UTC offset exactly once', () {
    expect(
      TouchlineTime.todayInJakarta(DateTime.utc(2026, 12, 15, 16, 59)),
      DateTime(2026, 12, 15),
    );
    expect(
      TouchlineTime.todayInJakarta(DateTime.utc(2026, 12, 15, 17)),
      DateTime(2026, 12, 16),
    );
  });

  test('match requests default to the current Jakarta calendar date', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _TestTransport(
      (_) => const ApiResponse(200, '{"matches":[]}'),
    );
    final api = FootballApi(token: 'test-token', transport: transport);

    await api.matchesForCompetitions(['PL']);

    final request = transport.requestUris.singleWhere(
      (uri) => uri.path == '/v4/competitions/PL/matches',
    );
    final today = TouchlineTime.todayInJakarta();
    expect(
      request.queryParameters['dateFrom'],
      TouchlineTime.datePart(today.subtract(const Duration(days: 1))),
    );
    expect(
      request.queryParameters['dateTo'],
      TouchlineTime.datePart(today.add(const Duration(days: 1))),
    );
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

typedef _ResponseFactory = ApiResponse Function(Uri uri);

class _TestTransport implements ApiTransport {
  _TestTransport(this._responseFactory);

  final _ResponseFactory _responseFactory;
  final List<Uri> requestUris = [];

  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async {
    requestUris.add(uri);
    return _responseFactory(uri);
  }
}
