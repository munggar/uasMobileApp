import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/core/config/competitions.dart';
import 'package:project_uas/core/config/touchline_theme.dart';
import 'package:project_uas/data/models/football.dart';

void main() {
  test('Touchline visual identity uses central sports typography', () {
    expect(TouchlineTypography.display, 'Barlow Condensed');
    expect(TouchlineTypography.body, 'IBM Plex Sans');
    expect(TouchlineTypography.scoreScale, 48);
  });
  test('competition codes are centrally configured', () {
    expect(competitions.map((e) => e.code), [
      'WC',
      'CL',
      'BL1',
      'DED',
      'BSA',
      'PD',
      'FL1',
      'ELC',
      'PPL',
      'EC',
      'SA',
      'PL',
      'ID1',
    ]);
    expect(competitions.map((e) => e.id), [
      2000,
      2001,
      2002,
      2003,
      2013,
      2014,
      2015,
      2016,
      2017,
      2018,
      2019,
      2021,
      0,
    ]);
    expect(
      competitions
          .where((e) => !e.providerOnly)
          .every((e) => e.emblemUrl.startsWith('https://')),
      isTrue,
    );
    expect(competitionForCode('EC').standingsSupported, isFalse);
    expect(competitionForCode('ID1').providerOnly, isTrue);
    expect(competitionForCode('ID1').standingsSupported, isFalse);
  });

  test('competition metadata keeps API and display names distinct', () {
    final apiCompetition = FootballCompetition.fromJson({
      'id': 2014,
      'code': 'PD',
      'name': 'Primera Division',
      'type': 'LEAGUE',
      'emblem': 'https://example.test/laliga.png',
      'currentSeason': {
        'id': 99,
        'startDate': '2026-08-16',
        'endDate': '2027-05-30',
        'currentMatchday': 17,
        'stages': ['REGULAR_SEASON'],
      },
      'seasons': [
        {'id': 98, 'startDate': '2025-08-01', 'endDate': '2026-05-30'},
      ],
    });

    expect(apiCompetition.id, 2014);
    expect(apiCompetition.code, 'PD');
    expect(apiCompetition.name, 'Primera Division');
    expect(competitionForCode('PD').name, 'La Liga');
    expect(apiCompetition.emblem, 'https://example.test/laliga.png');
    expect(apiCompetition.currentSeason?.currentMatchday, 17);
    expect(apiCompetition.seasons.single.startYear, 2025);
  });

  test('match model tolerates missing API fields and maps status', () {
    final match = Match.fromJson({'id': 4, 'status': 'POSTPONED'});
    expect(match.home, 'Tuan rumah');
    expect(match.away, 'Tim tamu');
    expect(match.statusLabel, 'Ditunda');
    expect(match.homeScore, isNull);
  });

  test('standing model derives goal difference from API values', () {
    final item = Standing.fromJson({
      'position': 1,
      'team': {'name': 'Club'},
      'playedGames': 2,
      'won': 1,
      'draw': 1,
      'lost': 0,
      'goalsFor': 5,
      'goalsAgainst': 2,
      'points': 4,
    });
    expect(item.goalDifference, 3);
    expect(item.points, 4);
  });
}
