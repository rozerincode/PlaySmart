import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/logic/game_2048_logic.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/theme/tile_palette.dart';
import 'package:playsmart/widgets/game_2048_board.dart';

/// İlk satırda iki adet 2 bulunan tahta: sola kaydırınca birleşir.
Game2048Logic _mergeableLogic() => Game2048Logic.fromGrid([
  [0, 2, 0, 2],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
], random: Random(0));

/// Birleşme olmadan yalnızca kayan tahta.
Game2048Logic _slideOnlyLogic() => Game2048Logic.fromGrid([
  [0, 0, 0, 2],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
], random: Random(0));

Future<void> _pumpBoard(
  WidgetTester tester,
  Game2048Logic logic, {
  bool enabled = true,
  void Function({required bool merged})? onMoved,
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox.square(
            dimension: 400,
            child: Game2048Board(
              logic: logic,
              enabled: enabled,
              onMoved: onMoved,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
}

Future<void> _swipe(WidgetTester tester, Offset offset) async {
  await tester.drag(find.byType(Game2048Board), offset);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('swipeDirection', () {
    test('eşiğin altındaki hareket yön üretmez', () {
      expect(swipeDirection(const Offset(10, 5)), isNull);
    });

    test('baskın eksen yönü belirler', () {
      expect(swipeDirection(const Offset(60, 10)), MoveDirection.right);
      expect(swipeDirection(const Offset(-60, 10)), MoveDirection.left);
      expect(swipeDirection(const Offset(10, 60)), MoveDirection.down);
      expect(swipeDirection(const Offset(-10, -60)), MoveDirection.up);
    });

    test('eşik ayarlanabilir', () {
      expect(swipeDirection(const Offset(30, 0), threshold: 40), isNull);
      expect(
        swipeDirection(const Offset(50, 0), threshold: 40),
        MoveDirection.right,
      );
    });
  });

  group('TilePalette', () {
    test('her taşın rengi farklı, büyük taşlar ortak renk alır', () {
      final values = [for (var v = 2; v <= 2048; v *= 2) v];
      expect(values.map(TilePalette.background).toSet(), hasLength(11));
      expect(TilePalette.background(4096), TilePalette.beyond);
    });

    test('2–8 taşlarında koyu yazı, 16 ve üzerinde beyaz; 2048 parlar', () {
      expect(TilePalette.foreground(2), TilePalette.darkText);
      expect(TilePalette.foreground(8), TilePalette.darkText);
      expect(TilePalette.foreground(16), TilePalette.lightText);
      expect(TilePalette.glow(1024), isNull);
      expect(TilePalette.glow(2048), isNotNull);
    });
  });

  group('Game2048Board', () {
    testWidgets('tahtadaki taşları çizer', (tester) async {
      await _pumpBoard(tester, _mergeableLogic());
      expect(find.text('2'), findsNWidgets(2));
      expect(find.bySemanticsLabel(RegExp('^2048 tahtası')), findsOneWidget);
    });

    testWidgets('sola kaydırma birleştirir, onMoved(merged: true) gelir', (
      tester,
    ) async {
      final logic = _mergeableLogic();
      final calls = <bool>[];
      await _pumpBoard(
        tester,
        logic,
        onMoved: ({required merged}) => calls.add(merged),
      );

      await _swipe(tester, const Offset(-200, 0));

      expect(calls, [true]);
      expect(logic.grid[0][0], 4);
      expect(logic.score, 4);
      expect(logic.moves, 1);
    });

    testWidgets('birleşmesiz hamlede merged false', (tester) async {
      final logic = _slideOnlyLogic();
      final calls = <bool>[];
      await _pumpBoard(
        tester,
        logic,
        onMoved: ({required merged}) => calls.add(merged),
      );

      await _swipe(tester, const Offset(0, 200));

      expect(calls, [false]);
      expect(logic.grid[3][3], 2);
    });

    testWidgets('tek uzun harekette yalnızca bir hamle yapılır', (
      tester,
    ) async {
      final logic = _slideOnlyLogic();
      await _pumpBoard(tester, logic);

      // Önce sola, sonra aşağı giden tek parmak hareketi.
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Game2048Board)),
      );
      await gesture.moveBy(const Offset(-150, 0));
      await gesture.moveBy(const Offset(0, 150));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(logic.moves, 1);
      expect(logic.grid[0][0], 2);
    });

    testWidgets('geçersiz hamle onMoved çağırmaz', (tester) async {
      final logic = _slideOnlyLogic();
      var calls = 0;
      await _pumpBoard(tester, logic, onMoved: ({required merged}) => calls++);

      await _swipe(tester, const Offset(200, 0)); // zaten en sağda
      await _swipe(tester, const Offset(0, -200)); // zaten en üstte

      expect(calls, 0);
      expect(logic.moves, 0);
    });

    testWidgets('enabled false iken girdi yok sayılır', (tester) async {
      final logic = _mergeableLogic();
      await _pumpBoard(tester, logic, enabled: false);

      await _swipe(tester, const Offset(-200, 0));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();

      expect(logic.moves, 0);
    });

    testWidgets('ok tuşlarıyla oynanabilir', (tester) async {
      final logic = _mergeableLogic();
      await _pumpBoard(tester, logic);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();

      expect(logic.grid[0][0], 4);
    });

    testWidgets('mantık değişince yeniden çizilir (geri al)', (tester) async {
      final logic = _mergeableLogic();
      await _pumpBoard(tester, logic);
      await _swipe(tester, const Offset(-200, 0));
      expect(find.text('4'), findsWidgets);

      logic.undo();
      await tester.pumpAndSettle();

      expect(find.text('2'), findsNWidgets(2));
      expect(find.text('4'), findsNothing);
    });

    testWidgets('koyu temada ve küçük ekranda taşma olmadan çizilir', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final logic = Game2048Logic.fromGrid([
        [2, 4, 8, 16],
        [32, 64, 128, 256],
        [512, 1024, 2048, 4096],
        [0, 0, 0, 0],
      ]);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: Game2048Board(logic: logic)),
        ),
      );
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('4096'), findsOneWidget);
      final size = tester.getSize(
        find.bySemanticsLabel(RegExp('^2048 tahtası')),
      );
      expect(size.width, 320);
      expect(size.height, 320);
    });
  });
}
