import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/game_2048_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/screens/game_2048_screen.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/game_2048_board.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_score_repository.dart';

/// Sola kaydırınca birleşip hamlesiz kalan tahta.
Game2048Logic _lastMoveLogic() => Game2048Logic.fromGrid([
  [2, 2, 8, 16],
  [32, 64, 128, 256],
  [512, 1024, 32, 64],
  [2, 4, 8, 16],
], random: Random(0));

/// Sola kaydırınca 2048 taşı oluşan tahta.
Game2048Logic _winLogic() => Game2048Logic.fromGrid([
  [1024, 1024, 0, 0],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
], random: Random(0));

/// Sola kaydırınca birleşen basit tahta.
Game2048Logic _simpleLogic() => Game2048Logic.fromGrid([
  [2, 2, 0, 0],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
  [0, 0, 0, 0],
], random: Random(0));

class _Harness {
  _Harness(this.repository, this.settings, this.stats);

  final FakeScoreRepository repository;
  final SettingsController settings;
  final StatsController stats;
}

Future<_Harness> _pumpScreen(
  WidgetTester tester, {
  Game2048Logic? logic,
  bool haptics = true,
  ThemeData? theme,
}) async {
  SharedPreferences.setMockInitialValues({'settings.haptics': haptics});
  final prefs = await SharedPreferences.getInstance();
  final repository = FakeScoreRepository();
  final settings = SettingsController(prefs);
  final stats = StatsController(repository);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: stats),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        home: Game2048Screen(logic: logic),
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
  return _Harness(repository, settings, stats);
}

Future<void> _swipeLeft(WidgetTester tester) async {
  await tester.drag(find.byType(Game2048Board), const Offset(-250, 0));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('başlık, skor kartları ve ipucu görünür', (tester) async {
    await _pumpScreen(tester);
    expect(find.text('2048'), findsOneWidget);
    expect(find.text('SKOR'), findsOneWidget);
    expect(find.text('REKOR'), findsOneWidget);
    expect(find.text('Taşları kaydırmak için ekranı sürükle'), findsOneWidget);
  });

  testWidgets('birleşme skoru artırır ve "+N" gösterir', (tester) async {
    final logic = _simpleLogic();
    await _pumpScreen(tester, logic: logic);

    await _swipeLeft(tester);

    expect(logic.score, 4);
    // Skor ve rekor kartı aynı değeri gösterir (rekor henüz 0).
    expect(find.text('4'), findsWidgets);
    expect(find.text('+4'), findsOneWidget);
  });

  testWidgets('birleşmede titreşim verilir, ayar kapalıysa verilmez', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add('$call');
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pumpScreen(tester, logic: _simpleLogic());
    await _swipeLeft(tester);
    expect(calls, hasLength(1));

    calls.clear();
    await _pumpScreen(tester, logic: _simpleLogic(), haptics: false);
    await _swipeLeft(tester);
    expect(calls, isEmpty);
  });

  testWidgets('geri al son hamleyi geri alır', (tester) async {
    final logic = _simpleLogic();
    await _pumpScreen(tester, logic: logic);
    final undo = find.byTooltip('Geri al');
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.undo_rounded),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );

    await _swipeLeft(tester);
    await tester.tap(undo);
    await tester.pumpAndSettle();

    expect(logic.score, 0);
    expect(logic.grid[0], [2, 2, 0, 0]);
  });

  testWidgets('hamle varken yeni oyun onay ister', (tester) async {
    final logic = _simpleLogic();
    await _pumpScreen(tester, logic: logic);
    await _swipeLeft(tester);

    await tester.tap(find.byTooltip('Yeni oyun'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bu oyundaki ilerlemen kaybolacak. Emin misin?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(logic.score, 4);

    await tester.tap(find.byTooltip('Yeni oyun'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Yeni oyun'));
    await tester.pumpAndSettle();
    expect(logic.score, 0);
    expect(logic.moves, 0);
  });

  testWidgets('2048 taşında bildirim gösterilir ve oyun sürer', (tester) async {
    final logic = _winLogic();
    await _pumpScreen(tester, logic: logic);

    await _swipeLeft(tester);

    expect(find.text("🎉 2048'e ulaştın! Devam edebilirsin."), findsOneWidget);
    expect(logic.shouldShowWin, isFalse);
    expect(logic.hasWon, isTrue);
  });

  testWidgets('hamle kalmayınca skor bir kez kaydedilir, tekrar oynanabilir', (
    tester,
  ) async {
    final logic = _lastMoveLogic();
    final h = await _pumpScreen(tester, logic: logic);

    await _swipeLeft(tester);

    expect(logic.isGameOver(), isTrue);
    expect(find.text('Hamle kalmadı'), findsOneWidget);
    expect(h.repository.saved, hasLength(1));
    expect(h.repository.saved.single.gameId, GameId.game2048.key);
    expect(h.repository.saved.single.score, 4);
    expect(h.stats.statsFor(GameId.game2048).highScore, 4);

    // Oyun bitince girdi kapalı, ikinci kayıt oluşmaz.
    await tester.drag(find.byType(Game2048Board), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(h.repository.saved, hasLength(1));

    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pumpAndSettle();
    expect(find.text('Hamle kalmadı'), findsNothing);
    expect(logic.score, 0);
    expect(logic.tiles, hasLength(2));
  });

  testWidgets('koyu temada küçük ekranda taşma olmadan çizilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pumpScreen(tester, theme: AppTheme.dark);

    expect(tester.takeException(), isNull);
    expect(find.byType(Game2048Board), findsOneWidget);
  });
}
