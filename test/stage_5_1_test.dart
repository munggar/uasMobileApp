import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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

  test('SportMonks fixtures normalize Liga 1 metadata and score fields', () {
    final match = Match.fromSportMonksJson({
      'id': 801,
      'starting_at': '2026-12-03 14:00:00',
      'state': {'developer_name': 'FT'},
      'participants': [
        {
          'name': 'Persija Jakarta',
          'image_path': 'https://example.test/persija.png',
          'meta': {'location': 'home'},
        },
        {
          'name': 'Persib Bandung',
          'meta': {'location': 'away'},
        },
      ],
      'league': {
        'name': 'Liga 1',
        'country': {'name': 'Indonesia'},
      },
      'scores': [
        {
          'description': 'CURRENT',
          'score': {'goals': 2, 'participant': 'home'},
        },
        {
          'description': 'CURRENT',
          'score': {'goals': 1, 'participant': 'away'},
        },
      ],
      'events': [
        {
          'type_id': 14,
          'minute': 36,
          'extra_minute': 2,
          'player_name': 'Goal Scorer',
          'related_player_name': 'Assist Provider',
          'participant': {'name': 'Persija Jakarta'},
        },
        {
          'type_id': 19,
          'minute': 62,
          'player_name': 'Booked Player',
          'participant': {'name': 'Persib Bandung'},
        },
      ],
    });

    expect(match.source, 'sportmonks');
    expect(match.status, 'FINISHED');
    expect(match.competitionCode, 'ID1');
    expect(match.homeScore, 2);
    expect(match.awayScore, 1);
    expect(match.homeCrest, 'https://example.test/persija.png');
    expect(match.events, hasLength(2));
    expect(match.events.first.minuteLabel, '36+2′');
    expect(match.events.first.player, 'Goal Scorer');
    expect(match.events.first.assist, 'Assist Provider');
    expect(match.events.last.card, 'YELLOW');
  });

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
        'Liga 1 Indonesia',
      ]);
      expect(competitionDisplayName('CL'), 'UEFA Champions League · Eropa');
      expect(competitionDisplayName('PL'), 'Premier League · Inggris');
      expect(competitionDisplayName('ID1'), 'Liga 1 Indonesia');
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

      expect(first, hasLength(13));
      expect(
        second
            .where((group) => group.code != 'ID1')
            .every((group) => group.matches.isEmpty && group.error == null),
        isTrue,
      );
      expect(second.last.code, 'ID1');
      expect(second.last.error?.kind, ApiFailureKind.configuration);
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
          competitions
              .where((item) => !item.providerOnly)
              .map((item) => item.code)
              .join(','),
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

      expect(groups, hasLength(13));
      expect(groups.first.code, 'WC');
      expect(groups.first.matches.single.stage, 'GROUP_STAGE');
      expect(groups.first.matches.single.group, 'GROUP_A');
      expect(groups[11].code, 'PL');
      expect(groups[11].matches.single.competitionEmblem, contains('/PL.png'));
      expect(api.snapshotFor(api.matchesKey('PL', date: date)), isNotNull);
      expect(transport.requests, 1);
    },
  );

  test(
    'three providers load together, enrich existing matches, and add Liga 1',
    () async {
      SharedPreferences.setMockInitialValues({});
      final kickoff = DateTime(2026, 12, 3, 14).toUtc().toIso8601String();
      final transport = _TestTransport((uri) {
        if (uri.host == 'api.football-data.org') {
          return ApiResponse(
            200,
            jsonEncode({
              'matches': [
                {
                  'id': 42,
                  'utcDate': kickoff,
                  'status': 'SCHEDULED',
                  'competition': {'code': 'PL', 'name': 'Premier League'},
                  'homeTeam': {'name': 'Arsenal'},
                  'awayTeam': {'name': 'Chelsea'},
                },
              ],
            }),
          );
        }
        if (uri.host == 'v3.football.api-sports.io') {
          if (uri.queryParameters['id'] == '501') {
            return ApiResponse(
              200,
              jsonEncode({
                'response': [
                  {
                    'fixture': {
                      'id': 501,
                      'date': kickoff,
                      'status': {'short': 'NS'},
                    },
                    'league': {'id': 274, 'name': 'Liga 1'},
                    'teams': {
                      'home': {'name': 'Persija Jakarta'},
                      'away': {'name': 'Persib Bandung'},
                    },
                    'goals': {'home': null, 'away': null},
                  },
                ],
              }),
            );
          }
          return ApiResponse(
            200,
            jsonEncode({
              'response': [
                {
                  'fixture': {
                    'id': 500,
                    'date': kickoff,
                    'status': {'short': 'FT'},
                    'venue': {'name': 'Emirates Stadium'},
                  },
                  'league': {
                    'id': 39,
                    'name': 'Premier League',
                    'logo': 'https://example.test/pl.png',
                  },
                  'teams': {
                    'home': {
                      'name': 'Arsenal',
                      'logo': 'https://example.test/arsenal.png',
                    },
                    'away': {'name': 'Chelsea'},
                  },
                  'goals': {'home': 2, 'away': 1},
                  'score': {
                    'fulltime': {'home': 2, 'away': 1},
                  },
                },
                {
                  'fixture': {
                    'id': 501,
                    'date': kickoff,
                    'status': {'short': 'NS'},
                  },
                  'league': {'id': 274, 'name': 'Liga 1'},
                  'teams': {
                    'home': {'name': 'Persija Jakarta'},
                    'away': {'name': 'Persib Bandung'},
                  },
                  'goals': {'home': null, 'away': null},
                  'score': {
                    'fulltime': {'home': null, 'away': null},
                  },
                },
              ],
            }),
          );
        }
        if (uri.host == 'api.sportmonks.com') {
          return ApiResponse(
            200,
            jsonEncode({
              'data': [
                {
                  'id': 700,
                  'starting_at': kickoff,
                  'state': {'developer_name': 'NS'},
                  'participants': [
                    {
                      'name': 'Persija Jakarta',
                      'meta': {'location': 'home'},
                    },
                    {
                      'name': 'Persib Bandung',
                      'meta': {'location': 'away'},
                    },
                  ],
                  'league': {
                    'name': 'Liga 1',
                    'country': {'name': 'Indonesia'},
                  },
                  'scores': [],
                },
              ],
            }),
          );
        }
        fail('Unexpected provider host: ${uri.host}');
      });

      final date = DateTime(2026, 12, 3);
      final api = FootballApi(
        token: 'football-data-test',
        apiFootballToken: 'api-football-test',
        sportMonksToken: 'sportmonks-test',
        transport: transport,
      );
      final groups = await api.matchesForCompetitions([
        'PL',
        'ID1',
      ], date: date);
      final premierLeague = groups.singleWhere((group) => group.code == 'PL');
      final liga1 = groups.singleWhere((group) => group.code == 'ID1');

      final apiFootballRequests = transport.requestUris
          .where((uri) => uri.host == 'v3.football.api-sports.io')
          .toList();
      expect(apiFootballRequests, isNotEmpty);
      expect(
        apiFootballRequests.every(
          (uri) =>
              uri.queryParameters.containsKey('date') &&
              uri.queryParameters['season'] == '2026' &&
              uri.queryParameters['timezone'] == 'Asia/Jakarta' &&
              uri.queryParameters['league'] == '274',
        ),
        isTrue,
      );
      expect(
        transport.requestUris.map((uri) => uri.host).toSet(),
        containsAll([
          'api.football-data.org',
          'v3.football.api-sports.io',
          'api.sportmonks.com',
        ]),
      );
      expect(
        transport.requestHeaders.any(
          (headers) => headers['x-apisports-key'] == 'api-football-test',
        ),
        isTrue,
      );
      expect(
        transport.requestHeaders.any(
          (headers) => headers['Authorization'] == 'sportmonks-test',
        ),
        isTrue,
      );
      expect(premierLeague.matches.single.id, 42);
      expect(premierLeague.matches.single.homeScore, 2);
      expect(premierLeague.matches.single.status, 'FINISHED');
      expect(
        premierLeague.matches.single.homeCrest,
        'https://example.test/arsenal.png',
      );
      expect(liga1.matches, hasLength(1));
      expect(liga1.matches.single.source, 'api-football');
      expect(liga1.matches.single.competitionCode, 'ID1');
      expect(
        (await api.matchFor(liga1.matches.single)).home,
        'Persija Jakarta',
      );
    },
  );

  test(
    'free API-Football season restriction does not hide other league schedules',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport((uri) {
        if (uri.host == 'api.football-data.org') {
          return const ApiResponse(
            200,
            '{"matches":[{"id":11,"utcDate":"2026-12-15T10:00:00Z","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League"},"homeTeam":{"name":"Arsenal"},"awayTeam":{"name":"Chelsea"}},{"id":12,"utcDate":"2026-12-15T12:00:00Z","status":"SCHEDULED","competition":{"code":"PD","name":"La Liga"},"homeTeam":{"name":"Barcelona"},"awayTeam":{"name":"Atletico Madrid"}}]}',
          );
        }
        return const ApiResponse(
          200,
          '{"errors":{"plan":"Free plans do not have access to this season, try from 2022 to 2024."},"response":[]}',
        );
      });
      final api = FootballApi(
        token: 'football-data-test',
        apiFootballToken: 'api-football-test',
        transport: transport,
      );

      final groups = await api.matchesForCompetitions([
        'PL',
        'PD',
        'ID1',
      ], date: DateTime(2026, 12, 15));
      final premierLeague = groups.singleWhere((group) => group.code == 'PL');
      final laLiga = groups.singleWhere((group) => group.code == 'PD');
      final liga1 = groups.singleWhere((group) => group.code == 'ID1');
      final visible = filterAndGroupMatches(
        groups,
        date: DateTime(2026, 12, 15),
        status: MatchStatusFilter.all,
      );

      expect(premierLeague.matches.single.id, 11);
      expect(laLiga.matches.single.id, 12);
      expect(liga1.matches, isEmpty);
      expect(liga1.error?.kind, ApiFailureKind.restricted);
      expect(liga1.error?.message, contains('Paket gratis API-Football'));
      expect(visible.map((group) => group.code), ['PL', 'PD', 'ID1']);
      expect(
        transport.requestUris
            .singleWhere((uri) => uri.host == 'v3.football.api-sports.io')
            .queryParameters['season'],
        '2026',
      );
    },
  );

  test('slow additional providers do not hide primary matches and report Liga 1 timeout', () async {
    SharedPreferences.setMockInitialValues({});
    final api = FootballApi(
      token: 'football-data-test',
      apiFootballToken: 'api-football-test',
      sportMonksToken: 'sportmonks-test',
      transport: _DelayedAdditionalTransport(),
    );

    final groups = await api.matchesForCompetitions([
      'PL',
      'ID1',
    ], date: DateTime(2026, 12, 3));

    final premierLeague = groups.singleWhere((group) => group.code == 'PL');
    final liga1 = groups.singleWhere((group) => group.code == 'ID1');
    expect(premierLeague.matches, hasLength(1));
    expect(liga1.matches, isEmpty);
    expect(liga1.error?.kind, ApiFailureKind.timeout);
  });

  test(
    'match detail supplements missing Football-Data events from API-Football',
    () async {
      SharedPreferences.setMockInitialValues({});
      const kickoff = '2026-12-13T20:00:00Z';
      final providerFixture = {
        'fixture': {
          'id': 900,
          'date': kickoff,
          'status': {'short': 'FT'},
        },
        'league': {'id': 140, 'name': 'La Liga'},
        'teams': {
          'home': {'name': 'Real Madrid'},
          'away': {'name': 'Osasuna'},
        },
        'goals': {'home': 5, 'away': 0},
        'score': {
          'fulltime': {'home': 5, 'away': 0},
        },
      };
      final transport = _TestTransport((uri) {
        if (uri.host == 'api.football-data.org') {
          return ApiResponse(
            200,
            jsonEncode({
              'match': {
                'id': 42,
                'utcDate': kickoff,
                'status': 'FINISHED',
                'competition': {'name': 'La Liga', 'code': 'PD'},
                'homeTeam': {'name': 'Real Madrid CF'},
                'awayTeam': {'name': 'CA Osasuna'},
                'score': {
                  'fullTime': {'home': 5, 'away': 0},
                },
              },
            }),
          );
        }
        if (uri.host == 'v3.football.api-sports.io') {
          if (uri.path.endsWith('/fixtures/events')) {
            return const ApiResponse(
              200,
              '{"response":[{"time":{"elapsed":27,"extra":null},"team":{"name":"Real Madrid"},"player":{"name":"Goal Scorer"},"assist":{"name":"Assist Provider"},"type":"Goal","detail":"Normal Goal"}]}',
            );
          }
          if (uri.queryParameters.containsKey('id')) {
            return ApiResponse(
              200,
              jsonEncode({
                'response': [providerFixture],
              }),
            );
          }
          if (uri.queryParameters.containsKey('date')) {
            return ApiResponse(
              200,
              jsonEncode({
                'response': [providerFixture],
              }),
            );
          }
        }
        fail('Unexpected detail request: $uri');
      });

      final details =
          await FootballApi(
            token: 'football-data-test',
            apiFootballToken: 'api-football-test',
            transport: transport,
          ).matchFor(
            Match.fromJson({
              'id': 42,
              'utcDate': kickoff,
              'status': 'FINISHED',
              'competition': {'name': 'La Liga', 'code': 'PD'},
              'homeTeam': {'name': 'Real Madrid CF'},
              'awayTeam': {'name': 'CA Osasuna'},
              'score': {
                'fullTime': {'home': 5, 'away': 0},
              },
            }),
          );

      expect(details.id, 42);
      expect(details.source, 'football-data');
      expect(details.homeScore, 5);
      expect(details.events, hasLength(1));
      expect(details.events.single.player, 'Goal Scorer');
      expect(details.events.single.assist, 'Assist Provider');
      expect(details.events.single.minuteLabel, '27′');
      expect(
        transport.requestUris.any(
          (uri) => uri.path.endsWith('/fixtures/events'),
        ),
        isTrue,
      );
    },
  );

  test(
    'match detail supplements missing Football-Data events from SportMonks',
    () async {
      SharedPreferences.setMockInitialValues({});
      const kickoff = '2026-12-13T20:00:00Z';
      final sportMonksFixture = {
        'id': 701,
        'starting_at': '2026-12-13 20:00:00',
        'state': {'developer_name': 'FT'},
        'participants': [
          {
            'name': 'Club A',
            'meta': {'location': 'home'},
          },
          {
            'name': 'Club B',
            'meta': {'location': 'away'},
          },
        ],
        'league': {
          'name': 'Test League',
          'country': {'name': 'England'},
        },
        'scores': [],
      };
      final transport = _TestTransport((uri) {
        if (uri.host == 'api.football-data.org') {
          return ApiResponse(
            200,
            jsonEncode({
              'match': {
                'id': 43,
                'utcDate': kickoff,
                'status': 'FINISHED',
                'competition': {'name': 'Test League', 'code': 'PL'},
                'homeTeam': {'name': 'Club A'},
                'awayTeam': {'name': 'Club B'},
              },
            }),
          );
        }
        if (uri.host == 'api.sportmonks.com') {
          if (uri.path.contains('/between/')) {
            return ApiResponse(
              200,
              jsonEncode({
                'data': [sportMonksFixture],
              }),
            );
          }
          if (uri.path.endsWith('/fixtures/701')) {
            return ApiResponse(
              200,
              jsonEncode({
                'data': {
                  ...sportMonksFixture,
                  'events': [
                    {
                      'type_id': 14,
                      'minute': 52,
                      'player_name': 'SportMonks Scorer',
                      'participant': {'name': 'Club A'},
                    },
                  ],
                },
              }),
            );
          }
        }
        fail('Unexpected detail request: $uri');
      });

      final details = await FootballApi(
        token: 'football-data-test',
        sportMonksToken: 'sportmonks-test',
        transport: transport,
      ).matchDetails(43);

      expect(details.id, 43);
      expect(details.source, 'football-data');
      expect(details.events.single.player, 'SportMonks Scorer');
      final detailRequest = transport.requestUris.singleWhere(
        (uri) => uri.path.endsWith('/fixtures/701'),
      );
      expect(detailRequest.queryParameters['include'], contains('events'));
      expect(
        transport.requestHeaders[transport.requestUris.indexOf(
          detailRequest,
        )]['Authorization'],
        'sportmonks-test',
      );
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
    expect(transport.requests, 2);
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

      expect(groups, hasLength(13));
      expect(
        groups.where((group) => group.error != null).map((group) => group.code),
        [
          ...competitions
              .where((item) => !item.providerOnly)
              .map((item) => item.code),
          'ID1',
        ],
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
        if (uri.queryParameters['dateTo'] == '2026-12-07') {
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
      find.text('Laga 5 hari mendatang'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Laga 5 hari mendatang'), findsOneWidget);
    expect(find.text('Arsenal FC'), findsAtLeastNWidgets(1));
    expect(find.text('Chelsea FC'), findsAtLeastNWidgets(1));
    final matchRequests = transport.requestUris
        .where((uri) => uri.path == '/v4/matches')
        .toList();
    expect(matchRequests, hasLength(2));
    expect(
      matchRequests.map((uri) => uri.queryParameters['dateTo']),
      containsAll(['2026-12-03', '2026-12-07']),
    );

    await tester.scrollUntilVisible(
      find.text('Buka jadwal'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Buka jadwal'));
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
    expect(transport.requests, 14);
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
      expect(find.textContaining('Hasil sebagian'), findsOneWidget);
      expect(find.textContaining('Data API'), findsOneWidget);
      expect(transport.requests, 12);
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
        competitions
            .where((item) => !item.providerOnly)
            .map((item) => item.code)
            .join(','),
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
    expect(transport.requests, 1);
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
      const yesterday = '2026-12-02';
      const today = '2026-12-03';
      const tomorrow = '2026-12-04';
      final transport = _TestTransport((uri) {
        final date = uri.queryParameters['dateFrom'];
        final responseDate = switch (date) {
          yesterday => '2026-12-02T07:00:00Z',
          today => '2026-12-03T07:00:00Z',
          tomorrow => '2026-12-04T07:00:00Z',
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
        {yesterday, today, tomorrow},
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
    expect(request.queryParameters['dateFrom'], TouchlineTime.datePart(today));
    expect(request.queryParameters['dateTo'], TouchlineTime.datePart(today));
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

  test(
    'Liga 1 metadata and fixtures use API-Football, not Football-Data',
    () async {
      SharedPreferences.setMockInitialValues({});
      final transport = _TestTransport((uri) {
        if (uri.host == 'api.football-data.org') {
          fail('Liga 1 must not call Football-Data.org');
        }
        if (uri.path == '/leagues') {
          return const ApiResponse(
            200,
            '{"response":[{"league":{"id":274,"name":"Liga 1","logo":"https://example.test/id1.png"},"country":{"name":"Indonesia"},"seasons":[{"year":2025,"start":"2025-08-01","end":"2026-05-30","current":true},{"year":2024,"start":"2024-08-01","end":"2025-05-30","current":false}]}]}',
          );
        }
        if (uri.path == '/fixtures') {
          return ApiResponse(
            200,
            jsonEncode({
              'response': [
                {
                  'fixture': {
                    'id': 27401,
                    'date': '2026-12-03T10:00:00+07:00',
                    'status': {'short': 'NS'},
                    'venue': {'name': 'Gelora Stadium'},
                  },
                  'league': {'id': 274, 'name': 'Liga 1'},
                  'teams': {
                    'home': {'id': 1, 'name': 'Persija Jakarta'},
                    'away': {'id': 2, 'name': 'Persib Bandung'},
                  },
                  'goals': {'home': null, 'away': null},
                },
              ],
            }),
          );
        }
        fail('Unexpected provider request: ${uri.host}${uri.path}');
      });
      final api = FootballApi(
        token: 'unused',
        apiFootballToken: 'api-football-test',
        transport: transport,
      );

      final metadata = await api.competition('ID1');
      final date = DateTime(2026, 12, 3);
      final first = await api.matches('ID1', date: date);
      final repeated = await api.matches('ID1', date: date);

      expect(metadata.name, 'Liga 1');
      expect(metadata.seasons, hasLength(2));
      expect(first, hasLength(1));
      expect(repeated, hasLength(1));
      expect(
        transport.requestUris.where((uri) => uri.path == '/fixtures'),
        hasLength(1),
      );
      expect(
        transport.requestUris
            .where((uri) => uri.path == '/fixtures')
            .every(
              (uri) =>
                  uri.queryParameters['league'] == '274' &&
                  uri.queryParameters['season'] == '2026' &&
                  uri.queryParameters['timezone'] == 'Asia/Jakarta',
            ),
        isTrue,
      );

      await expectLater(
        api.standings('ID1'),
        throwsA(
          isA<ApiFailure>().having(
            (error) => error.kind,
            'kind',
            ApiFailureKind.restricted,
          ),
        ),
      );
      await expectLater(api.teams('ID1'), throwsA(isA<ApiFailure>()));
      await expectLater(api.scorers('ID1'), throwsA(isA<ApiFailure>()));
    },
  );

  test('Liga 1 fixture ranges include API-Football seasons and refresh each segment', () async {
    SharedPreferences.setMockInitialValues({});
    final transport = _TestTransport(
      (_) => const ApiResponse(200, '{"response":[]}'),
    );
    final api = FootballApi(
      apiFootballToken: 'api-football-test',
      transport: transport,
    );
    final from = DateTime(2026, 6, 30);
    final to = DateTime(2026, 7, 1);

    final groups = await api.matchesForCompetitions(
      ['ID1'],
      dateFrom: from,
      dateTo: to,
    );
    final firstRequests = transport.requestUris
        .where((uri) => uri.path == '/fixtures')
        .toList();

    expect(groups.single.error, isNull);
    expect(firstRequests, hasLength(2));
    expect(firstRequests.map((uri) => uri.queryParameters['season']).toSet(), {
      '2025',
      '2026',
    });

    await api.refreshMatchesForCompetitions(
      ['ID1'],
      dateFrom: from,
      dateTo: to,
    );
    expect(
      transport.requestUris.where((uri) => uri.path == '/fixtures'),
      hasLength(4),
    );
  });
}

class _TestTransport implements ApiTransport {
  _TestTransport(this.responseFor);
  final ApiResponse Function(Uri uri) responseFor;
  int requests = 0;
  final List<Uri> requestUris = [];
  final List<Map<String, String>> requestHeaders = [];

  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async {
    requests++;
    requestUris.add(uri);
    requestHeaders.add(headers);
    return responseFor(uri);
  }
}

class _DelayedAdditionalTransport implements ApiTransport {
  @override
  Future<ApiResponse> get(Uri uri, Map<String, String> headers) async {
    if (uri.host != 'api.football-data.org') {
      return Completer<ApiResponse>().future;
    }
    return const ApiResponse(
      200,
      '{"matches":[{"id":42,"utcDate":"2026-12-03T08:00:00Z","status":"SCHEDULED","competition":{"code":"PL","name":"Premier League"},"homeTeam":{"name":"Arsenal"},"awayTeam":{"name":"Chelsea"}}]}',
    );
  }
}
