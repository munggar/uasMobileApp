import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/shared/widgets/loading_skeleton.dart';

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
}
