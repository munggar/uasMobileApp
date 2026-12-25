import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:project_uas/shared/widgets/motion.dart';

Widget _appWithReducedMotion(Widget child) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  testWidgets('NumberTicker immediately renders its value with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _appWithReducedMotion(
        const NumberTicker(
          value: 27,
          prefix: '+',
          suffix: ' PTS',
        ),
      ),
    );

    expect(find.text('+27 PTS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('NumberTicker animates to the latest score value', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: NumberTicker(value: 1)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: NumberTicker(value: 4)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScrambleText resolves to readable text without motion when reduced', (
    tester,
  ) async {
    await tester.pumpWidget(
      _appWithReducedMotion(
        const ScrambleText(text: 'IL CALCIO, OGNI GIORNO.'),
      ),
    );

    expect(find.text('IL CALCIO, OGNI GIORNO.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScrambleText reveals the full heading after its transition', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ScrambleText(text: 'TOUCHLINE MATCHDAY'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOUCHLINE MATCHDAY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('StackedCards keeps its foreground content visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: StackedCards(
              child: ColoredBox(
                color: Color(0xff153d32),
                child: Center(child: Text('Featured match')),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Featured match'), findsOneWidget);
    expect(tester.getSize(find.byType(StackedCards)).height, 236);
    expect(tester.takeException(), isNull);
  });
}
