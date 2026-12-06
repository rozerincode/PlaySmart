import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/bird_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/screens/bird_screen.dart';
import 'package:playsmart/screens/game_routes.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/bird_scene_painter.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';
import 'package:playsmart/widgets/pause_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_score_repository.dart';

class _Harness {
  _Harness(this.repository, this.stats);

  final FakeScoreRepository repository;
  final StatsController stats;
}

/// Ekranı sahte depo ile kurar. Geri sayımsız açılışta oyun döngüsü hemen
/// başlar; döngü sürekli kare istediği için `pumpAndSettle` yalnızca oyun
/// durmuşken (duraklatma, oyun sonu) kullanılır.
Future<_Harness> _pumpScreen(
  WidgetTester tester, {
  BirdLogic? logic,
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
  final screen = BirdScreen(logic: logic, showCountdown: countdown);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: stats),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        home: pushed ? _MenuStub(screen: screen) : screen,
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump();
  if (pushed) await _advance(tester, const Duration(milliseconds: 400));
  return _Harness(repository, stats);
}

/// Oyun döngüsünü ~60 fps karelerle [duration] kadar ilerletir.
Future<void> _advance(WidgetTester tester, Duration duration) async {
  const frame = Duration(microseconds: 16667);
  var left = duration;
  while (left > Duration.zero) {
    final step = left < frame ? left : frame;
    await tester.pump(step);
    left -= step;
  }
}

/// Oyunun çizildiği, ortalanmış sahne.
final _scene = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is BirdScenePainter,
);

/// Testte rastgele nesnelerin sonucu bozmaması için tohumlu mantık.
BirdLogic _logic() => BirdLogic(random: Random(1));

/// Kuşun hemen üstüne [kind] türünde bir nesne bırakır.
void _dropOnBird(BirdLogic logic, FoodKind kind) =>
    logic.spawn(kind, x: logic.birdX, y: BirdLogic.birdY - 0.12);

/// Oyun sonu beklemesini, skor sayacını ve konfetiyi geçirir.
Future<void> _waitGameOver(WidgetTester tester) async {
  await tester.pump(BirdScreen.gameOverDelay);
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

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('menüden Kuş Oyunu ekranı açılır', (tester) async {
    expect(gameScreenFor(GameId.bird), isA<BirdScreen>());
  });

  testWidgets('göstergeler ve sürükleme ipucu görünür', (tester) async {
    await _pumpScreen(tester, logic: _logic());
    expect(find.text('SKOR'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
    expect(find.byTooltip('Duraklat'), findsOneWidget);
    expect(find.text(BirdScreen.dragHint), findsOneWidget);
  });

  testWidgets('geri sayım sırasında oyun ilerlemez, sonra nesneler düşer '
      '(FG-3, FOG-2)', (tester) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic, countdown: true);

    expect(find.text('3'), findsOneWidget);
    await tester.drag(
      find.byKey(BirdScreen.playfieldKey),
      const Offset(120, 0),
      warnIfMissed: false,
    );
    await _advance(tester, const Duration(seconds: 2));
    expect(logic.elapsed, Duration.zero);
    expect(logic.items, isEmpty);
    expect(logic.birdX, 0.5);

    // Geri sayım (3-2-1-Başla! = 3,2 sn) biter, döngü başlar.
    await _advance(tester, const Duration(milliseconds: 1400));
    expect(find.text(CountdownOverlay.startLabel), findsNothing);
    await _advance(tester, const Duration(seconds: 1));
    expect(logic.elapsed, greaterThan(const Duration(milliseconds: 800)));
    expect(logic.items, isNotEmpty);

    final before = logic.items.first.y;
    await _advance(tester, const Duration(milliseconds: 300));
    expect(logic.items.first.y, greaterThan(before));
  });

  testWidgets('sürükleme kuşu yatayda hareket ettirir', (tester) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic);
    // Sürükleme, ortalanmış sahnenin genişliğine göre ölçeklenir.
    final width = tester.getSize(_scene).width;

    await tester.drag(
      find.byKey(BirdScreen.playfieldKey),
      Offset(width * 0.2, 0),
      touchSlopX: 0,
    );
    await tester.pump();
    expect(logic.birdX, closeTo(0.7, 0.03));

    await tester.drag(
      find.byKey(BirdScreen.playfieldKey),
      Offset(-width * 2, 0),
      touchSlopX: 0,
    );
    await tester.pump();
    // Kenardan taşmaz.
    expect(logic.birdX, closeTo(BirdLogic.birdWidth / 2, 1e-9));

    // İlk sürüklemeden sonra ipucu söner.
    await _advance(tester, const Duration(milliseconds: 500));
    final hint = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text(BirdScreen.dragHint),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(hint.opacity, 0);
  });

  testWidgets('iyi yiyecek skoru artırır, "+N" gösterir ve titreşir', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final logic = _logic();
    await _pumpScreen(tester, logic: logic);
    _dropOnBird(logic, FoodKind.worm);
    await _advance(tester, const Duration(milliseconds: 300));

    expect(logic.score, FoodKind.worm.points);
    expect(logic.lives, BirdLogic.maxLives);
    expect(logic.mood, BirdMood.happy);
    expect(find.byKey(const ValueKey('bird-score')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('bird-score'))).data,
      '10',
    );
    expect(find.text('+10'), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.lightImpact']);

    // Yazı kısa süre sonra kaybolur.
    await _advance(tester, const Duration(seconds: 1));
    expect(find.text('+10'), findsNothing);
  });

  testWidgets('titreşim ayarı kapalıysa titreşim verilmez', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final logic = _logic();
    await _pumpScreen(tester, logic: logic, haptics: false);
    _dropOnBird(logic, FoodKind.fruit);
    await _advance(tester, const Duration(milliseconds: 300));

    expect(logic.score, FoodKind.fruit.points);
    expect(haptics, isEmpty);
  });

  testWidgets('kötü nesne bir can götürür ve kalp boşalır', (tester) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic);
    _dropOnBird(logic, FoodKind.stone);
    await _advance(tester, const Duration(milliseconds: 300));

    expect(logic.lives, BirdLogic.maxLives - 1);
    expect(logic.score, 0);
    expect(logic.mood, BirdMood.sad);
    expect(find.text('−1'), findsOneWidget);
    await _advance(tester, const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
  });

  testWidgets('3 can bitince skor bir kez kaydedilir ve oyun sonu açılır '
      '(FG-6)', (tester) async {
    final logic = _logic();
    final h = await _pumpScreen(tester, logic: logic);

    _dropOnBird(logic, FoodKind.worm);
    await _advance(tester, const Duration(milliseconds: 300));
    for (var i = 0; i < BirdLogic.maxLives; i++) {
      _dropOnBird(logic, FoodKind.trash);
    }
    await _advance(tester, const Duration(milliseconds: 300));

    expect(logic.isGameOver, isTrue);
    expect(find.text('Canların bitti!'), findsOneWidget);
    expect(h.repository.saved, hasLength(1));
    final saved = h.repository.saved.single;
    expect(saved.gameId, GameId.bird.key);
    expect(saved.score, 10);
    expect(saved.durationSeconds, logic.elapsed.inSeconds);
    expect(h.stats.statsFor(GameId.bird).highScore, 10);

    // Oyun bitince döngü durur: süre ilerlemez, duraklat kapalı.
    final elapsed = logic.elapsed;
    await _advance(tester, const Duration(milliseconds: 300));
    expect(logic.elapsed, elapsed);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.pause_rounded),
          )
          .onPressed,
      isNull,
    );

    expect(find.byType(GameOverDialog), findsNothing);
    await _waitGameOver(tester);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('Yakalanan yem'), findsOneWidget);
    expect(find.text('Süre'), findsOneWidget);

    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameOverDialog), findsNothing);
    expect(logic.score, 0);
    expect(logic.lives, BirdLogic.maxLives);
    expect(find.text('Canların bitti!'), findsNothing);
    expect(h.repository.saved, hasLength(1));

    // Yeni oyun çalışır.
    await _advance(tester, const Duration(milliseconds: 300));
    expect(logic.elapsed, greaterThan(Duration.zero));
  });

  testWidgets('rekor kırılmazsa "Oyun Bitti"; Ana Menü ekranı kapatır', (
    tester,
  ) async {
    final logic = _logic();
    final h = await _pumpScreen(tester, logic: logic, pushed: true);
    await h.stats.record(
      GameScore(
        gameId: GameId.bird.key,
        score: 500,
        playedAt: DateTime(2026),
        durationSeconds: 60,
      ),
    );

    for (var i = 0; i < BirdLogic.maxLives; i++) {
      _dropOnBird(logic, FoodKind.stone);
    }
    await _advance(tester, const Duration(milliseconds: 300));
    await _waitGameOver(tester);

    expect(find.text('Oyun Bitti'), findsOneWidget);
    expect(find.text('Rekor: 500'), findsOneWidget);

    await tester.tap(find.text('Ana Menü'));
    await tester.pumpAndSettle();
    expect(find.byType(BirdScreen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
  });

  testWidgets('duraklatmada zaman ilerlemez; devam edince sürer (FG-4)', (
    tester,
  ) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic);
    _dropOnBird(logic, FoodKind.seed);
    logic.spawn(FoodKind.worm, x: 0.1, y: 0.2);
    await _advance(tester, const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text('Skorun: 5'), findsOneWidget);

    final elapsed = logic.elapsed;
    final y = logic.items.first.y;
    await _advance(tester, const Duration(seconds: 2));
    expect(logic.elapsed, elapsed);
    expect(logic.items.first.y, y);

    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    await _advance(tester, const Duration(milliseconds: 400));
    expect(find.text('Oyun Duraklatıldı'), findsNothing);
    expect(logic.score, FoodKind.seed.points);
    expect(logic.elapsed, greaterThan(elapsed));
  });

  testWidgets('duraklat → yeniden başlat: oyun sıfırlanır', (tester) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic);
    _dropOnBird(logic, FoodKind.worm);
    await _advance(tester, const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeniden Başlat'));
    await tester.pump();

    expect(logic.score, 0);
    expect(logic.elapsed, Duration.zero);
    expect(logic.items, isEmpty);
  });

  testWidgets('duraklat → ana menüye dön: ekran kapanır, skor kaydedilmez', (
    tester,
  ) async {
    final h = await _pumpScreen(tester, logic: _logic(), pushed: true);
    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();

    expect(find.byType(BirdScreen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
    expect(h.repository.saved, isEmpty);
  });

  testWidgets('geri tuşu oyunu kapatmaz, duraklatır', (tester) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic, pushed: true);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(BirdScreen), findsOneWidget);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);

    final elapsed = logic.elapsed;
    await _advance(tester, const Duration(seconds: 1));
    expect(logic.elapsed, elapsed);
  });

  testWidgets('uygulama arka plana alınınca oyun duraklar (FG-5)', (
    tester,
  ) async {
    final logic = _logic();
    await _pumpScreen(tester, logic: logic);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsOneWidget);
  });

  group('geniş ekranda oyun alanı', () {
    for (final size in const [
      Size(390, 844),
      Size(1024, 1366),
      Size(1920, 1080),
      Size(2560, 1080),
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()}: çarpışma '
          'kutusu kuş görseliyle örtüşür', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await _pumpScreen(tester, logic: _logic());
        final field = tester.getSize(_scene);
        expect(field, BirdScreen.fieldSizeFor(size));
        expect(
          field.width / field.height,
          lessThanOrEqualTo(BirdScreen.maxFieldAspect + 1e-9),
        );
        // Sahne ekranda ortalanır.
        expect(tester.getCenter(_scene).dx, closeTo(size.width / 2, 1e-6));

        // Kuş görseli yüksekliğe göre çizilir (bkz. BirdScenePainter); en/boy
        // oranı ~0.76–0.9. Kutu genişliği görsel genişliğini aşmamalı.
        final boxWidth = BirdLogic.birdWidth * field.width;
        final spriteHeight = BirdLogic.birdHeight * field.height * 1.45;
        expect(boxWidth / spriteHeight, inInclusiveRange(0.3, 0.85));
      });
    }

    testWidgets('sürükleme oyun alanı genişliğine göre ölçeklenir', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final logic = _logic();
      await _pumpScreen(tester, logic: logic);
      final field = tester.getSize(_scene);

      await tester.drag(
        find.byKey(BirdScreen.playfieldKey),
        Offset(field.width * 0.2, 0),
        touchSlopX: 0,
      );
      await tester.pump();
      expect(logic.birdX, closeTo(0.7, 0.03));
    });

    testWidgets('kuşun üstüne düşen yem yakalanır, yanından geçen yakalanmaz', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final logic = _logic();
      await _pumpScreen(tester, logic: logic);
      _dropOnBird(logic, FoodKind.worm);
      // Kutunun dışında, kuşun yanından düşen yem.
      logic.spawn(
        FoodKind.seed,
        x: logic.birdX + BirdLogic.birdWidth,
        y: BirdLogic.birdY - 0.12,
      );
      await _advance(tester, const Duration(milliseconds: 600));

      expect(logic.score, FoodKind.worm.points);
    });
  });

  for (final size in const [Size(320, 568), Size(1024, 1366)]) {
    testWidgets('koyu temada ${size.width.toInt()}x${size.height.toInt()} '
        'ekranda taşma olmadan oynanır', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final logic = _logic();
      await _pumpScreen(tester, logic: logic, theme: AppTheme.dark);
      for (final kind in FoodKind.values) {
        logic.spawn(kind, x: 0.1 + kind.index * 0.2, y: 0.4);
      }
      _dropOnBird(logic, FoodKind.worm);
      await _advance(tester, const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.byKey(BirdScreen.playfieldKey), findsOneWidget);
      expect(logic.score, greaterThan(0));
    });
  }
}
