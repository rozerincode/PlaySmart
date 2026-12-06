import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/widgets/pause_dialog.dart';

import '../helpers/themed_harness.dart';

void main() {
  Future<List<PauseAction>> openDialog(
    WidgetTester tester, {
    bool fromBackground = false,
    bool dark = false,
    int score = 320,
    Size size = const Size(390, 844),
  }) async {
    final results = <PauseAction>[];
    await pumpThemed(
      tester,
      DialogLauncher<PauseAction>(
        open: (context) => showPauseDialog(
          context,
          game: GameId.math,
          score: score,
          fromBackground: fromBackground,
        ),
        onResult: results.add,
      ),
      dark: dark,
      size: size,
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('başlık, skor ve üç eylem gösterilir', (tester) async {
    await openDialog(tester);

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text('Skorun: 320'), findsOneWidget);
    expect(find.text('Devam Et'), findsOneWidget);
    expect(find.text('Yeniden Başlat'), findsOneWidget);
    expect(find.text('Ana Menüye Dön'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsNothing);
  });

  testWidgets('skor binlik ayraçla gösterilir', (tester) async {
    await openDialog(tester, score: 12500);
    expect(find.text('Skorun: 12.500'), findsOneWidget);
  });

  testWidgets('küçük ekranda büyük yazıyla taşmaz, butonlara kaydırılır', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final results = await openDialog(
      tester,
      fromBackground: true,
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Ana Menüye Dön'),
      100,
      scrollable: find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();
    expect(results, [PauseAction.exit]);
  });

  testWidgets('arka plan notu yalnızca fromBackground ile görünür', (
    tester,
  ) async {
    await openDialog(tester, fromBackground: true);
    expect(find.text(PauseDialog.backgroundNote), findsOneWidget);
  });

  for (final (label, action) in [
    ('Devam Et', PauseAction.resume),
    ('Yeniden Başlat', PauseAction.restart),
    ('Ana Menüye Dön', PauseAction.exit),
  ]) {
    testWidgets('"$label" ${action.name} döner ve pencereyi kapatır', (
      tester,
    ) async {
      final results = await openDialog(tester);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(results, [action]);
      expect(find.byType(AlertDialog), findsNothing);
    });
  }

  testWidgets('dışarı dokunmak pencereyi kapatmaz', (tester) async {
    final results = await openDialog(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(results, isEmpty);
  });

  testWidgets('geri tuşu devam etmek sayılır', (tester) async {
    final results = await openDialog(tester);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(results, [PauseAction.resume]);
  });

  testWidgets('koyu temada taşma olmadan çizilir', (tester) async {
    await openDialog(tester, dark: true, fromBackground: true);
    expect(tester.takeException(), isNull);
    expect(find.text('Devam Et'), findsOneWidget);
  });
}
