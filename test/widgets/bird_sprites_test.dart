import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/bird_logic.dart';
import 'package:playsmart/screens/bird_screen.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/bird_scene_painter.dart';
import 'package:playsmart/widgets/bird_sprites.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_score_repository.dart';

/// Kuş Oyunu ve Uzaylı Avı'nın elle çizilmiş görselleri.
final List<String> _allAssets = [
  BirdSprites.backdrop(dark: false),
  BirdSprites.backdrop(dark: true),
  for (final mood in BirdMood.values) BirdSprites.birdAsset(mood),
  for (final kind in FoodKind.values) BirdSprites.foodAsset(kind),
  for (final name in ['blob', 'antenna', 'golden', 'space'])
    'assets/images/alien/$name.webp',
];

void main() {
  test('her görsel pubspec ile paketlenmiş klasördedir', () {
    for (final path in _allAssets) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  testWidgets('her ifade ve nesne için görsel çözülür', (tester) async {
    final sprites = (await tester.runAsync(
      () => BirdSprites.load(rootBundle),
    ))!;
    addTearDown(sprites.dispose);
    for (final mood in BirdMood.values) {
      expect(sprites.bird(mood).width, greaterThan(0), reason: mood.name);
    }
    for (final kind in FoodKind.values) {
      expect(sprites.food(kind).width, greaterThan(0), reason: kind.name);
    }
  });

  testWidgets('görseller verilince sahne onlarla çizilir', (tester) async {
    final sprites = (await tester.runAsync(
      () => BirdSprites.load(rootBundle),
    ))!;
    addTearDown(sprites.dispose);
    final logic = BirdLogic()
      ..spawn(FoodKind.worm, x: 0.3, y: 0.3)
      ..spawn(FoodKind.stone, x: 0.7, y: 0.5);
    addTearDown(logic.dispose);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
          ChangeNotifierProvider(
            create: (_) => StatsController(FakeScoreRepository()),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: BirdScreen(
            logic: logic,
            showCountdown: false,
            sprites: sprites,
          ),
        ),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump(const Duration(milliseconds: 16));

    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<BirdScenePainter>()
        .single;
    expect(painter.sprites, same(sprites));
    expect(tester.takeException(), isNull);

    // Ekran kapanınca dışarıdan verilen görseller serbest bırakılmaz;
    // ömürlerini çağıran yönetir.
    await tester.pumpWidget(const SizedBox());
    expect(sprites.bird(BirdMood.neutral).debugDisposed, isFalse);
  });
}
