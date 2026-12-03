import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/alien_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/screens/alien_screen.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';
import 'package:playsmart/widgets/pause_dialog.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_score_repository.dart';
import '../helpers/pump_app.dart';

/// Bir karenin süresi (60 fps).
const Duration _frame = Duration(milliseconds: 16);

/// Oyun döngüsü sürekli kare istediği için `pumpAndSettle` kullanılamaz;
/// zaman kare kare ilerletilir. Mantık tek karede en fazla 0,1 sn işler.
Future<void> _advance(WidgetTester tester, Duration duration) async {
  var left = duration;
  while (left > Duration.zero) {
    final step = left < _frame ? left : _frame;
    await tester.pump(step);
    left -= step;
  }
}

/// Uygulamayı sahte depoyla açar ve "Başlat"a basınca Uzaylı Avı ekranını
/// menünün üstüne push eder; böylece ekranın kapanması da test edilebilir.
///
/// Döngü çalışırken `pumpApp`'in `pumpAndSettle`'ı bitmeyeceği için ekran,
/// uygulama yerleştikten sonra açılır.
Future<FakeScoreRepository> _open(
  WidgetTester tester,
  AlienLogic logic, {
  bool countdown = false,
  bool haptics = true,
  Size size = phoneSize,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  final repository = await pumpApp(
    tester,
    size: size,
    prefs: {'settings.haptics': haptics, 'settings.themeMode': themeMode.name},
    home: _Launcher(logic: logic, countdown: countdown),
  );
  await tester.tap(find.text('Başlat'));
  await tester.pump();
  // Sayfa geçişi: geri sayımsız oyunda döngü de bu sürede ilerler.
  await _advance(tester, const Duration(milliseconds: 400));
  return repository;
}

class _Launcher extends StatelessWidget {
  const _Launcher({required this.logic, required this.countdown});

  final AlienLogic logic;
  final bool countdown;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AlienScreen(logic: logic, showCountdown: countdown),
          ),
        ),
        child: const Text('Başlat'),
      ),
    ),
  );
}

/// Kendiliğinden uzaylı çıkarmayan, tohumlu mantık: testteki tüm uzaylılar
/// `spawn` ile elle konur.
AlienLogic _quietLogic() => _NoSpawnLogic(random: Random(1));

class _NoSpawnLogic extends AlienLogic {
  _NoSpawnLogic({super.random});

  @override
  int get maxAliens => 0;
}

Finder _alien(Alien alien) => find.byKey(AlienScreen.alienKey(alien.id));

String _scoreText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('score'))).data!;

void main() {
  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') haptics.add('$call');
          return null;
        });
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );

  testWidgets('uzaylı ve arka plan görselleri açılışta önceden yüklenir', (
    tester,
  ) async {
    final cache = PaintingBinding.instance.imageCache..clear();
    // Geri sayım sürerken hiçbir uzaylı belirmez; altın uzaylının görseli
    // yalnızca önceden yükleme sayesinde önbellekte olabilir.
    await _open(tester, _quietLogic(), countdown: true);

    expect(AlienScreen.imageAssets, hasLength(4));
    for (final asset in AlienScreen.imageAssets) {
      final key = await tester.runAsync(
        () => AssetImage(asset).obtainKey(ImageConfiguration.empty),
      );
      expect(cache.containsKey(key!), isTrue, reason: asset);
    }
  });

  testWidgets('başlık, skor, kaçan göstergesi ve ipucu görünür', (
    tester,
  ) async {
    await _open(tester, _quietLogic());

    expect(find.text(GameId.alien.title), findsOneWidget);
    expect(find.text('SKOR'), findsOneWidget);
    expect(_scoreText(tester), '0');
    expect(find.text('Kaçan'), findsOneWidget);
    expect(find.text('Tepki: —'), findsOneWidget);
    expect(find.text('Uzaylılar kaçmadan onlara dokun'), findsOneWidget);
  });

  testWidgets('geri sayım bitene kadar zaman durur, sonra uzaylı belirir '
      '(FG-3, FOG-2)', (tester) async {
    final logic = AlienLogic(random: Random(3));
    await _open(tester, logic, countdown: true);

    expect(find.text('3'), findsOneWidget);
    await _advance(tester, const Duration(seconds: 1));
    expect(logic.now, 0);
    expect(logic.aliens, isEmpty);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.pause_rounded),
          )
          .onPressed,
      isNull,
    );

    // 3-2-1-Başla! toplam 3,2 sn sürer; ardından ilk uzaylı 0,3 sn'de gelir.
    await _advance(tester, const Duration(milliseconds: 2600));
    expect(find.byType(CountdownOverlay), findsNothing);
    await _advance(tester, const Duration(milliseconds: 500));

    expect(logic.now, greaterThan(0));
    expect(logic.aliens, hasLength(1));
    expect(_alien(logic.aliens.single), findsOneWidget);
  });

  testWidgets('uzaylıya dokununca vurulur, skor artar ve patlama oynar', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic);
    final alien = logic.spawn(lifetime: 10);
    await tester.pump(_frame);

    await tester.tap(_alien(alien));
    await tester.pump(_frame);

    expect(logic.hits, 1);
    expect(logic.score, AlienLogic.points);
    expect(_scoreText(tester), '${AlienLogic.points}');
    expect(_alien(alien), findsNothing);
    expect(find.text('+${AlienLogic.points}'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Tepki: \d+ ms$')), findsOneWidget);
    expect(haptics, hasLength(1));

    // Patlama bitince ekrandan kalkar.
    await _advance(tester, const Duration(milliseconds: 800));
    expect(find.text('+${AlienLogic.points}'), findsNothing);
  });

  testWidgets('art arda vuruşlarda önceki patlamalar baştan oynamaz, '
      'her biri kendi süresinde kalkar', (tester) async {
    final logic = _quietLogic();
    await _open(tester, logic);
    final first = logic.spawn(x: 0.25, y: 0.3, lifetime: 30);
    final second = logic.spawn(x: 0.75, y: 0.7, lifetime: 30);
    await tester.pump(_frame);

    await tester.tap(_alien(first));
    await _advance(tester, const Duration(milliseconds: 400));
    await tester.tap(_alien(second));
    await tester.pump(_frame);
    expect(find.text('+${AlienLogic.points}'), findsNWidgets(2));

    // İlk patlama kendi süresinde biter; ikinci vuruş onu baştan başlatmaz.
    await _advance(tester, const Duration(milliseconds: 350));
    expect(find.text('+${AlienLogic.points}'), findsOneWidget);

    // İlkinin listeden çıkması da ikinciyi baştan başlatmaz.
    await _advance(tester, const Duration(milliseconds: 350));
    expect(find.text('+${AlienLogic.points}'), findsNothing);
  });

  testWidgets('altın uzaylı "x3" rozetiyle görünür ve 30 puan verir', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic);
    final golden = logic.spawn(x: 0.3, y: 0.3, isGolden: true, lifetime: 10);
    await tester.pump(_frame);

    expect(find.text('x3'), findsOneWidget);
    expect(find.bySemanticsLabel('Altın uzaylı'), findsOneWidget);
    await tester.tap(_alien(golden));
    await tester.pump(_frame);

    expect(logic.score, AlienLogic.goldenPoints);
    expect(find.text('+${AlienLogic.goldenPoints}'), findsOneWidget);
  });

  testWidgets('titreşim ayarı kapalıysa vuruşta titreşim verilmez', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic, haptics: false);
    final alien = logic.spawn(lifetime: 10);
    await tester.pump(_frame);

    await tester.tap(_alien(alien));
    await tester.pump(_frame);

    expect(logic.hits, 1);
    expect(haptics, isEmpty);
  });

  testWidgets('süresi dolan uzaylı kaçar: "kaçtı!" ve kaçan sayacı', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic);
    final alien = logic.spawn(y: 0.4, lifetime: 0.3);
    await tester.pump(_frame);
    expect(_alien(alien), findsOneWidget);

    await _advance(tester, const Duration(milliseconds: 400));

    expect(logic.misses, 1);
    expect(_alien(alien), findsNothing);
    expect(find.text('kaçtı!'), findsOneWidget);
    expect(find.bySemanticsLabel('Kaçan: 1 / 3'), findsOneWidget);

    await _advance(tester, const Duration(seconds: 1));
    expect(find.text('kaçtı!'), findsNothing);
    // Oyun sürüyor.
    expect(find.byType(GameOverDialog), findsNothing);
  });

  testWidgets('üç kaçırmada skor bir kez kaydedilir ve oyun sonu açılır '
      '(FG-6)', (tester) async {
    final logic = _quietLogic();
    final repository = await _open(tester, logic);

    final first = logic.spawn(x: 0.2, y: 0.2, lifetime: 10);
    await tester.pump(_frame);
    await tester.tap(_alien(first));
    for (final (x, y) in [(0.2, 0.8), (0.5, 0.5), (0.8, 0.2)]) {
      logic.spawn(x: x, y: y, lifetime: 0.2);
    }
    await _advance(tester, const Duration(milliseconds: 300));

    expect(logic.isGameOver, isTrue);
    expect(find.text('Üç uzaylı kaçtı!'), findsOneWidget);
    expect(repository.saved, hasLength(1));
    final saved = repository.saved.single;
    expect(saved.gameId, GameId.alien.key);
    expect(saved.score, AlienLogic.points);
    expect(saved.durationSeconds, logic.elapsed.inSeconds);

    // Oyun bitince döngü durur: zaman ilerlemez, ikinci kayıt oluşmaz.
    final frozen = logic.now;
    await tester.pump(AlienScreen.gameOverDelay);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    expect(logic.now, frozen);
    expect(repository.saved, hasLength(1));

    expect(find.byType(GameOverDialog), findsOneWidget);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('Vurulan'), findsOneWidget);
    expect(find.text('Ort. tepki'), findsOneWidget);
    expect(find.text('Süre'), findsOneWidget);

    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pump();
    await _advance(tester, const Duration(milliseconds: 400));
    expect(find.byType(GameOverDialog), findsNothing);
    expect(logic.score, 0);
    expect(logic.misses, 0);
    expect(logic.now, greaterThan(0));
    expect(repository.saved, hasLength(1));
  });

  testWidgets('rekor kırılmazsa "Oyun Bitti"; Ana Menü ekranı kapatır', (
    tester,
  ) async {
    final logic = _quietLogic();
    final repository = await _open(tester, logic);
    final context = tester.element(find.byType(AlienScreen));
    await context.read<StatsController>().record(
      GameScore(
        gameId: GameId.alien.key,
        score: 500,
        playedAt: DateTime(2026),
        durationSeconds: 60,
      ),
    );

    for (final (x, y) in [(0.2, 0.2), (0.5, 0.5), (0.8, 0.8)]) {
      logic.spawn(x: x, y: y, lifetime: 0.1);
    }
    await _advance(tester, const Duration(milliseconds: 200));
    await tester.pump(AlienScreen.gameOverDelay);
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Oyun Bitti'), findsOneWidget);
    expect(find.text('Rekor: 500'), findsOneWidget);
    expect(repository.saved.last.score, 0);

    await tester.tap(find.text('Ana Menü'));
    await tester.pumpAndSettle();
    expect(find.byType(AlienScreen), findsNothing);
    expect(find.text('Başlat'), findsOneWidget);
  });

  testWidgets('duraklatmada zaman ilerlemez, devam edince sürer (FG-4)', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic);
    final alien = logic.spawn(x: 0.2, y: 0.9, lifetime: 0.5);
    await tester.pump(_frame);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);

    final paused = logic.now;
    await tester.pump(const Duration(seconds: 5));
    expect(logic.now, paused);
    expect(logic.misses, 0);
    // Duraklatma penceresinin arkasındaki uzaylıya dokunulamaz.
    await tester.tap(_alien(alien), warnIfMissed: false);
    await tester.pump();
    expect(logic.hits, 0);
    expect(logic.aliens, hasLength(1));

    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    await _advance(tester, const Duration(milliseconds: 300));
    expect(find.text('Oyun Duraklatıldı'), findsNothing);
    // Duraklatmada geçen 5 sn sayılmaz; uzaylı hâlâ ekranda.
    expect(logic.now - paused, lessThan(0.5));
    expect(_alien(alien), findsOneWidget);

    await _advance(tester, const Duration(milliseconds: 500));
    expect(logic.misses, 1);
  });

  testWidgets('duraklat → yeniden başlat: skor ve kaçanlar sıfırlanır', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic);
    final alien = logic.spawn(lifetime: 10);
    logic.spawn(x: 0.2, y: 0.2, lifetime: 0.1);
    await tester.pump(_frame);
    await tester.tap(_alien(alien));
    await _advance(tester, const Duration(milliseconds: 200));
    expect(logic.score, AlienLogic.points);
    expect(logic.misses, 1);

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeniden Başlat'));
    await tester.pump();
    await _advance(tester, const Duration(milliseconds: 300));

    expect(logic.score, 0);
    expect(logic.misses, 0);
    expect(_scoreText(tester), '0');
    expect(find.bySemanticsLabel('Kaçan: 0 / 3'), findsOneWidget);
  });

  testWidgets('duraklat → ana menüye dön: ekran kapanır, skor kaydedilmez', (
    tester,
  ) async {
    final repository = await _open(tester, _quietLogic());

    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();

    expect(find.byType(AlienScreen), findsNothing);
    expect(repository.saved, isEmpty);
  });

  testWidgets('geri tuşu oyunu kapatmaz, duraklatır', (tester) async {
    await _open(tester, _quietLogic());

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(AlienScreen), findsOneWidget);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
  });

  testWidgets('uygulama arka plana alınınca oyun duraklar (FG-5)', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(tester, logic);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsOneWidget);
    final paused = logic.now;
    await tester.pump(const Duration(seconds: 3));
    expect(logic.now, paused);
  });

  testWidgets('koyu temada küçük ekranda taşma olmadan çizilir', (
    tester,
  ) async {
    final logic = _quietLogic();
    await _open(
      tester,
      logic,
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
    );
    final context = tester.element(find.byType(AlienScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(context.read<SettingsController>().themeMode, ThemeMode.dark);

    // Kenarlara yakın uzaylılar ve efektler de taşma üretmemeli.
    logic
      ..spawn(x: 0.09, y: 0.09, lifetime: 10, isGolden: true)
      ..spawn(x: 0.91, y: 0.91, lifetime: 0.1);
    await _advance(tester, const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('kaçtı!'), findsOneWidget);
    expect(find.text('x3'), findsOneWidget);
  });
}
