import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/core/config/touchline_theme.dart';
import 'package:project_uas/shared/widgets/loading_skeleton.dart';
import 'package:project_uas/shared/widgets/motion.dart';

void main() {
  testWidgets('football skeleton animates and fits compact layouts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final type in FootballSkeletonType.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FootballSkeleton(type: type, lines: 4)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Memuat konten'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'skeleton type $type');
    }
  });

  testWidgets('skeleton remains static when Reduce Motion is enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(
            body: FootballSkeleton(type: FootballSkeletonType.matches),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));

    expect(find.bySemanticsLabel('Memuat konten'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skeleton colors follow light and dark surface tokens', (
    tester,
  ) async {
    for (final palette in [TouchlineTheme.light, TouchlineTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(palette.surface),
          theme: ThemeData(extensions: [palette]),
          home: const Scaffold(
            body: FootballSkeleton(type: FootballSkeletonType.matches),
          ),
        ),
      );

      final usesThemeSurface = tester
          .widgetList<Container>(find.byType(Container))
          .any((container) {
            final decoration = container.decoration;
            return decoration is BoxDecoration &&
                decoration.color == palette.surfaceMuted;
          });
      final renderedColors = tester
          .widgetList<Container>(find.byType(Container))
          .map((container) => container.decoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.color)
          .whereType<Color>()
          .toList();
      expect(
        usesThemeSurface,
        isTrue,
        reason:
            'Expected ${palette.surfaceMuted} in skeleton surface tokens; saw $renderedColors',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('page route uses a restrained scale and fade entrance', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                TouchlinePageRoute<void>(builder: (_) => const Text('Detail')),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(find.byType(ScaleTransition), findsAtLeastNWidgets(1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Detail'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('page route is immediate when Reduce Motion is requested', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                TouchlinePageRoute<void>(
                  reduceMotion: true,
                  builder: (_) => const Text('Detail'),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(find.text('Detail'), findsOneWidget);
    expect(find.byType(ScaleTransition), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('press feedback remains static when Reduce Motion is enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: const Scaffold(body: PressMotion(child: Text('Tekan'))),
        ),
      ),
    );
    await tester.tap(find.text('Tekan'));
    await tester.pump();

    final press = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(press.scale, 1);
    expect(press.duration, Duration.zero);
    expect(tester.takeException(), isNull);
  });
}
