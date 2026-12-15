import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/main.dart' show TouchlineApp;
import 'package:project_uas/core/config/competitions.dart';
import 'package:project_uas/core/config/touchline_theme.dart';
import 'package:project_uas/data/models/football.dart';
import 'package:project_uas/shared/widgets/motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Touchline visual identity uses central sports typography', () {
    expect(TouchlineTypography.display, 'Barlow Condensed');
    expect(TouchlineTypography.body, 'IBM Plex Sans');
    expect(TouchlineTypography.scoreScale, 48);
  });

  test(
    'Midnight Stadium palette matches the light and dark specifications',
    () {
      expect(
        [
          TouchlineTheme.dark.canvas,
          TouchlineTheme.dark.surface,
          TouchlineTheme.dark.surfaceMuted,
          TouchlineTheme.dark.surfaceRaised,
          TouchlineTheme.dark.accent,
          TouchlineTheme.dark.accentSecondary,
          TouchlineTheme.dark.contentPrimary,
          TouchlineTheme.dark.contentSecondary,
          TouchlineTheme.dark.contentMuted,
          TouchlineTheme.dark.border,
          TouchlineTheme.dark.error,
          TouchlineTheme.dark.warning,
        ],
        [
          const Color(0xff0b1220),
          const Color(0xff111c2d),
          const Color(0xff172438),
          const Color(0xff1d2b40),
          const Color(0xffb8f34a),
          const Color(0xff64d8a5),
          const Color(0xfff4f7fb),
          const Color(0xffa5b3c6),
          const Color(0xff8291a6),
          const Color(0xff26364d),
          const Color(0xffff647c),
          const Color(0xffffc857),
        ],
      );
      expect(
        [
          TouchlineTheme.light.canvas,
          TouchlineTheme.light.surface,
          TouchlineTheme.light.surfaceMuted,
          TouchlineTheme.light.surfaceRaised,
          TouchlineTheme.light.accent,
          TouchlineTheme.light.accentSecondary,
          TouchlineTheme.light.contentPrimary,
          TouchlineTheme.light.contentSecondary,
          TouchlineTheme.light.contentMuted,
          TouchlineTheme.light.border,
          TouchlineTheme.light.error,
          TouchlineTheme.light.warning,
        ],
        [
          const Color(0xfff4f6f9),
          const Color(0xffffffff),
          const Color(0xffe9eef4),
          const Color(0xffffffff),
          const Color(0xff7fae22),
          const Color(0xff218a64),
          const Color(0xff142033),
          const Color(0xff526176),
          const Color(0xff77869a),
          const Color(0xffdce3ec),
          const Color(0xffd83f57),
          const Color(0xffa66a00),
        ],
      );
    },
  );

  testWidgets('page transitions remove spatial motion when reduced', (
    tester,
  ) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  TouchlinePageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('Detail')),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Detail'), findsOneWidget);
      expect(
        find.byType(SlideTransition),
        reduced ? findsNothing : findsOneWidget,
      );
    }
  });

  testWidgets('application theme setting switches light and dark palettes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TouchlineApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terang'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(NavigationBar)))
          .scaffoldBackgroundColor,
      TouchlineTheme.light.canvas,
    );

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(NavigationBar)))
          .scaffoldBackgroundColor,
      TouchlineTheme.dark.canvas,
    );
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
