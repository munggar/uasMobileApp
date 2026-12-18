import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_uas/core/config/touchline_theme.dart';
import 'package:project_uas/shared/widgets/app_toast.dart';

void main() {
  testWidgets('floating success toast renders in light and dark themes', (
    tester,
  ) async {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final tokens = brightness == Brightness.dark
          ? TouchlineTheme.dark
          : TouchlineTheme.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, extensions: [tokens]),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showAppToast(
                    context,
                    'Berhasil disimpan ke favorit.',
                    kind: AppToastKind.success,
                  ),
                  child: const Text('Tampilkan'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Tampilkan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Berhasil disimpan ke favorit.'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('error toast announces a persistent readable message', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [TouchlineTheme.dark]),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showAppToast(
                  context,
                  'Koneksi gagal. Coba lagi.',
                  kind: AppToastKind.error,
                ),
                child: const Text('Tampilkan'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tampilkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Koneksi gagal. Coba lagi.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
