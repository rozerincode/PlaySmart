// README için ekran görüntülerini üretir (açık + koyu tema).
//
// Çalıştırma:
//   flutter test --update-goldens tool/screenshots/generate_screenshots_test.dart
//
// Görüntüler `docs/screenshots/` altına yazılır. Bu dosya normal test
// paketine (test/) dahil değildir; yalnızca görüntüler yenileneceğinde
// çalıştırılır.

// Ekranlar testlerdeki gibi hazır durumlardan kurulur (sahte tahta, sahte
// kayıtlar); bu yüzden test amaçlı API'ler burada da kullanılır.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/app.dart';
import 'package:playsmart/audio/audio_backend.dart';
import 'package:playsmart/data/words.dart';
import 'package:playsmart/logic/alien_logic.dart';
import 'package:playsmart/logic/bird_logic.dart';
import 'package:playsmart/logic/game_2048_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/repository/local_score_repository.dart';
import 'package:playsmart/screens/alien_screen.dart';
import 'package:playsmart/screens/bird_screen.dart';
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/screens/game_2048_screen.dart';
import 'package:playsmart/screens/home_screen.dart';
import 'package:playsmart/screens/math_screen.dart';
import 'package:playsmart/widgets/bird_sprites.dart';
import 'package:playsmart/widgets/game_detail_sheet.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';
import 'package:playsmart/widgets/mascot.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Figma çerçevesi (390 x 844), 2x çözünürlükte.
const Size _logicalSize = Size(390, 844);
const double _pixelRatio = 2;

/// Menüde dolu görünsün diye örnek rekorlar.
const Map<GameId, (int, int)> _sampleStats = {
  GameId.game2048: (2480, 12),
  GameId.math: (1250, 9),
  GameId.english: (230, 7),
  GameId.bird: (640, 5),
  GameId.alien: (420, 6),
};

/// Önceden yüklenen bütün illüstrasyonlar.
final List<String> _illustrations = [
  for (final game in GameId.values) game.illustration,
  BirdSprites.backdrop(dark: false),
  BirdSprites.backdrop(dark: true),
  for (final kind in ['blob', 'antenna', 'golden', 'space'])
    'assets/images/alien/$kind.webp',
  for (final character in MascotCharacter.values)
    for (final mood in MascotMood.values) Mascot.asset(character, mood),
  for (final word in words) word.imageAsset,
];

/// FontManifest'teki bütün fontları (Nunito + Material simgeleri) yükler;
/// aksi halde test ortamında simgeler kutu olarak çizilir.
Future<void> _loadFonts() async {
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List<dynamic>)) {
      final asset = (font as Map<String, dynamic>)['asset'] as String;
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required Widget home,
  required ThemeMode theme,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view
    ..physicalSize = _logicalSize * _pixelRatio
    ..devicePixelRatio = _pixelRatio;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({
    'settings.themeMode': theme.name,
    for (final MapEntry(key: game, value: (high, plays))
        in _sampleStats.entries) ...{
      'score.${game.key}.high': high,
      'score.${game.key}.last': high ~/ 2,
      'score.${game.key}.plays': plays,
    },
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.runAsync(_loadFonts);
  await tester.pumpWidget(
    PlaySmartApp(
      prefs: prefs,
      repository: LocalScoreRepository(prefs),
      home: home,
      audioBackend: const SilentAudioBackend(),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  // İllüstrasyonlar test ortamında kendiliğinden çözülmez; önceden yüklenir
  // ki görüntüde boş kart ya da boş sahne çıkmasın.
  final context = tester.element(find.byType(PlaySmartApp));
  await tester.runAsync(
    () => Future.wait([
      for (final path in _illustrations)
        precacheImage(AssetImage(path), context),
    ]),
  );
  await tester.pump();
}

/// Sürekli kare üreten oyunlarda zamanı kare kare ilerletir.
Future<void> _advance(WidgetTester tester, Duration duration) async {
  const frame = Duration(milliseconds: 16);
  for (var t = Duration.zero; t < duration; t += frame) {
    await tester.pump(frame);
  }
}

Future<void> _capture(String name) => expectLater(
  find.byType(PlaySmartApp),
  matchesGoldenFile('../../docs/screenshots/$name.png'),
);

void main() {
  for (final theme in const [ThemeMode.light, ThemeMode.dark]) {
    final suffix = theme.name;

    testWidgets('ana menü ($suffix)', (tester) async {
      await _pump(tester, home: const HomeScreen(), theme: theme);
      await tester.pumpAndSettle();
      await _capture('home_$suffix');
    });

    testWidgets('oyun detayı ($suffix)', (tester) async {
      await _pump(tester, home: const HomeScreen(), theme: theme);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey(GameId.math)));
      await tester.pumpAndSettle();
      expect(find.byType(GameDetailSheet), findsOneWidget);
      await _capture('detail_$suffix');
    });

    testWidgets('2048 ($suffix)', (tester) async {
      final logic = Game2048Logic.fromGrid(const [
        [2, 4, 8, 16],
        [0, 2, 32, 64],
        [0, 0, 128, 256],
        [2, 0, 512, 1024],
      ]);
      addTearDown(logic.dispose);
      await _pump(
        tester,
        home: Game2048Screen(logic: logic, showCountdown: false),
        theme: theme,
      );
      await tester.pumpAndSettle();
      await _capture('game_2048_$suffix');
    });

    testWidgets('Hızlı Matematik ($suffix)', (tester) async {
      await _pump(
        tester,
        home: const MathScreen(showCountdown: false),
        theme: theme,
      );
      await _advance(tester, const Duration(milliseconds: 2500));
      await _capture('math_$suffix');
    });

    testWidgets('İngilizce Kelime ($suffix)', (tester) async {
      await _pump(
        tester,
        home: const EnglishScreen(showCountdown: false),
        theme: theme,
      );
      await _advance(tester, const Duration(milliseconds: 2500));
      await _capture('english_$suffix');
    });

    testWidgets('Kuş Oyunu ($suffix)', (tester) async {
      final logic = BirdLogic();
      addTearDown(logic.dispose);
      final sprites = await tester.runAsync(() => BirdSprites.load(rootBundle));
      addTearDown(sprites!.dispose);
      await _pump(
        tester,
        home: BirdScreen(logic: logic, showCountdown: false, sprites: sprites),
        theme: theme,
      );
      await _advance(tester, const Duration(seconds: 4));
      await _capture('bird_$suffix');
    });

    testWidgets('Uzaylı Avı ($suffix)', (tester) async {
      final logic = AlienLogic()
        ..spawn(x: 0.28, y: 0.3)
        ..spawn(x: 0.7, y: 0.55, isGolden: true);
      addTearDown(logic.dispose);
      await _pump(
        tester,
        home: AlienScreen(logic: logic, showCountdown: false),
        theme: theme,
      );
      await _advance(tester, const Duration(milliseconds: 600));
      await _capture('alien_$suffix');
    });
  }

  // Ortak katmanlar (rapor §8): yalnızca açık temada.
  testWidgets('geri sayım', (tester) async {
    await _pump(tester, home: const MathScreen(), theme: ThemeMode.light);
    await _advance(tester, const Duration(milliseconds: 350));
    await _capture('countdown_light');
  });

  testWidgets('duraklatma', (tester) async {
    final logic = Game2048Logic.fromGrid(const [
      [2, 4, 8, 16],
      [0, 2, 32, 64],
      [0, 0, 128, 256],
      [2, 0, 512, 1024],
    ]);
    addTearDown(logic.dispose);
    await _pump(
      tester,
      home: Game2048Screen(logic: logic, showCountdown: false),
      theme: ThemeMode.light,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Duraklat'));
    await tester.pumpAndSettle();
    await _capture('pause_light');
  });

  testWidgets('oyun sonu (rekor)', (tester) async {
    await _pump(
      tester,
      home: const Scaffold(body: SizedBox.expand()),
      theme: ThemeMode.light,
    );
    unawaited(
      showGameOverDialog(
        tester.element(find.byType(Scaffold)),
        game: GameId.math,
        score: 1480,
        previousBest: 1250,
        isNewRecord: true,
        stats: const [
          GameOverStat(label: 'Doğru', value: '23', icon: Icons.check_rounded),
          GameOverStat(
            label: 'En uzun seri',
            value: '9',
            icon: Icons.bolt_rounded,
          ),
        ],
      ),
    );
    // Konfeti parçacıkları ekrana yayılsın.
    await _advance(tester, const Duration(milliseconds: 1800));
    await _capture('gameover_light');
  });
}
