import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/game_2048_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/screens/game_2048_screen.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';
import 'package:playsmart/widgets/game_2048_board.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';
import 'package:playsmart/widgets/pause_dialog.dart';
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
  bool countdown = false,
  bool pushed = false,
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
        // pushed: ekran bir "menü" sahnesinin üstüne açılır; böylece
        // ekranın kendini kapatması (pop) test edilebilir.
        home: pushed
            ? _MenuStub(
                screen: Game2048Screen(logic: logic, showCountdown: countdown),
              )
            : Game2048Screen(logic: logic, showCountdown: countdown),
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  if (!countdown) await tester.pumpAndSettle();
  return _Harness(repository, settings, stats);
}

/// Geri sayımın tamamını (3-2-1-Başla!) geçirir.
Future<void> _finishCountdown(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

/// Oyun sonu beklemesini, skor sayacını ve konfetiyi geçirir.
Future<void> _waitGameOver(WidgetTester tester) async {
  await tester.pump(Game2048Screen.gameOverDelay);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 5));
}

/// Açılınca [screen] ekranını üstüne push eden basit menü yerine geçen.
class _MenuStub extends StatefulWidget {
  const _MenuStub({required this.screen});

  final Widget screen;

  @override
  State<_MenuStub> createState() => _MenuStubState();
}

class _MenuStubState extends State<_MenuStub> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => widget.screen)),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('menü'));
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

  testWidgets('geri sayım bitene kadar tahta kaydırılamaz (FG-3)', (
    tester,
  ) async {
    final logic = _simpleLogic();
    await _pumpScreen(tester, logic: logic, countdown: true);
    await tester.pump();

    expect(find.text('3'), findsOneWidget);
    await tester.drag(find.byType(Game2048Board), const Offset(-250, 0));
    await tester.pump();
    expect(logic.moves, 0);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.pause_rounded),
          )
          .onPressed,
      isNull,
    );

    await _finishCountdown(tester);
    expect(find.text(CountdownOverlay.startLabel), findsNothing);
    await _swipeLeft(tester);
    expect(logic.moves, 1);
  });

  testWidgets('duraklat → devam et: oyun kaldığı yerden sürer (FG-4)', (
    tester,
  ) async {
    final logic = _simpleLogic();
    await _pumpScreen(tester, logic: logic);
    await _swipeLeft(tester);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text('Skorun: 4'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsNothing);

    await tester.tap(find.text('Devam Et'));
    await tester.pumpAndSettle();
    expect(find.text('Oyun Duraklatıldı'), findsNothing);
    expect(logic.score, 4);
    expect(logic.moves, 1);
  });

  testWidgets('duraklat → yeniden başlat: tahta ve skor sıfırlanır', (
    tester,
  ) async {
    final logic = _simpleLogic();
    await _pumpScreen(tester, logic: logic);
    await _swipeLeft(tester);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeniden Başlat'));
    await tester.pumpAndSettle();

    expect(logic.score, 0);
    expect(logic.moves, 0);
    expect(logic.tiles, hasLength(2));
  });

  testWidgets(
    'duraklat → yeniden başlat: yarım kalan oyunun skoru kaydedilir',
    (tester) async {
      final h = await _pumpScreen(tester, logic: _simpleLogic());
      await _swipeLeft(tester);

      await tester.tap(find.byTooltip('Duraklat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeniden Başlat'));
      await tester.pumpAndSettle();

      expect(h.repository.saved, hasLength(1));
      expect(h.repository.saved.single.gameId, GameId.game2048.key);
      expect(h.repository.saved.single.score, 4);
    },
  );

  testWidgets('duraklat → ana menüye dön: hamle yapıldıysa skor kaydedilir', (
    tester,
  ) async {
    final h = await _pumpScreen(tester, logic: _simpleLogic(), pushed: true);
    await _swipeLeft(tester);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();

    expect(find.byType(Game2048Screen), findsNothing);
    expect(h.repository.saved, hasLength(1));
    expect(h.repository.saved.single.score, 4);
  });

  testWidgets('duraklat → ana menüye dön: hamle yoksa skor kaydedilmez', (
    tester,
  ) async {
    final h = await _pumpScreen(tester, logic: _simpleLogic(), pushed: true);
    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();

    expect(find.byType(Game2048Screen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
    expect(h.repository.saved, isEmpty);
  });

  testWidgets('duraklat → ana menüye dön: hamle var ama puan yoksa skor '
      'kaydedilmez', (tester) async {
    // Tek taş sola kayar; birleştirme olmadığı için puan 0 kalır.
    final logic = Game2048Logic.fromGrid([
      [0, 2, 0, 0],
      [0, 0, 0, 0],
      [0, 0, 0, 0],
      [0, 0, 0, 0],
    ], random: Random(0));
    final h = await _pumpScreen(tester, logic: logic, pushed: true);
    await _swipeLeft(tester);
    expect(logic.moves, 1);
    expect(logic.score, 0);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();

    expect(find.byType(Game2048Screen), findsNothing);
    expect(h.repository.saved, isEmpty);
  });

  testWidgets('geri tuşu oyunu kapatmaz, duraklatır', (tester) async {
    await _pumpScreen(tester, logic: _simpleLogic(), pushed: true);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(Game2048Screen), findsOneWidget);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
  });

  testWidgets('uygulama arka plana alınınca oyun duraklar (FG-5)', (
    tester,
  ) async {
    await _pumpScreen(tester, logic: _simpleLogic());

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    // Tek bir pencere açılır ve arka plan notu görünür.
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsOneWidget);
  });

  testWidgets('2048 taşında bildirim gösterilir ve oyun sürer', (tester) async {
    final logic = _winLogic();
    await _pumpScreen(tester, logic: logic);

    await _swipeLeft(tester);

    expect(find.text("🎉 2048'e ulaştın! Devam edebilirsin."), findsOneWidget);
    expect(logic.shouldShowWin, isFalse);
    expect(logic.hasWon, isTrue);
  });

  testWidgets('hamle kalmayınca skor bir kez kaydedilir, oyun sonu açılır', (
    tester,
  ) async {
    final logic = _lastMoveLogic();
    final h = await _pumpScreen(tester, logic: logic);

    // pumpAndSettle kullanılmaz: oyun sonu beklemesini de geçip konfetide
    // takılırdı.
    await tester.drag(find.byType(Game2048Board), const Offset(-250, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(logic.isGameOver(), isTrue);
    expect(find.text('Hamle kalmadı'), findsOneWidget);
    expect(h.repository.saved, hasLength(1));
    expect(h.repository.saved.single.gameId, GameId.game2048.key);
    expect(h.repository.saved.single.score, 4);
    expect(h.stats.statsFor(GameId.game2048).highScore, 4);

    // Oyun bitince girdi kapalı, ikinci kayıt oluşmaz.
    await tester.drag(find.byType(Game2048Board), const Offset(0, 250));
    await tester.pump();
    expect(h.repository.saved, hasLength(1));

    // Kısa beklemeden sonra oyun sonu ekranı: ilk skor = ilk rekor.
    expect(find.byType(GameOverDialog), findsNothing);
    await _waitGameOver(tester);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('İlk rekorun!'), findsOneWidget);
    expect(find.text('En büyük taş'), findsOneWidget);
    // Taş değeri skor değildir; tahtadaki gibi ayraçsız yazılır.
    expect(
      find.descendant(
        of: find.byType(GameOverDialog),
        matching: find.text('1024'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pumpAndSettle();
    expect(find.byType(GameOverDialog), findsNothing);
    expect(find.text('Hamle kalmadı'), findsNothing);
    expect(logic.score, 0);
    expect(logic.tiles, hasLength(2));
    expect(h.repository.saved, hasLength(1));
  });

  testWidgets('skor, rekor ve "+N" binlik ayraçla gösterilir', (tester) async {
    final logic = Game2048Logic.fromGrid(
      [
        [1024, 1024, 0, 0],
        [2, 4, 8, 16],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ],
      random: Random(0),
      score: 12340,
    );
    final h = await _pumpScreen(tester, logic: logic);
    await h.stats.record(
      GameScore(
        gameId: GameId.game2048.key,
        score: 24800,
        playedAt: DateTime(2026),
        durationSeconds: 60,
      ),
    );
    await tester.pump();

    expect(find.text('12.340'), findsOneWidget);
    expect(find.text('24.800'), findsOneWidget);

    await _swipeLeft(tester);
    await tester.pump();
    expect(find.text('14.388'), findsOneWidget);
    expect(find.text('+2.048'), findsOneWidget);
  });

  testWidgets('rekor kırılmazsa "Oyun Bitti"; Ana Menü ekranı kapatır', (
    tester,
  ) async {
    final logic = _lastMoveLogic();
    final h = await _pumpScreen(tester, logic: logic, pushed: true);
    await h.stats.record(
      GameScore(
        gameId: GameId.game2048.key,
        score: 500,
        playedAt: DateTime(2026),
        durationSeconds: 60,
      ),
    );

    await _swipeLeft(tester);
    await _waitGameOver(tester);

    expect(find.text('Oyun Bitti'), findsOneWidget);
    expect(find.text('Rekor: 500'), findsOneWidget);

    await tester.tap(find.text('Ana Menü'));
    await tester.pumpAndSettle();
    expect(find.byType(Game2048Screen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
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
