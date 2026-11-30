import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_stats.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/game_card.dart';

import '../helpers/pump_app.dart';

Future<void> _pumpCard(
  WidgetTester tester, {
  required GameId game,
  GameStats stats = GameStats.empty,
  VoidCallback? onTap,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view
    ..physicalSize = phoneSize
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            height: 196,
            child: GameCard(game: game, stats: stats, onTap: onTap ?? () {}),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
}

void main() {
  group('GameCard.recordLabel', () {
    test('hiç oynanmadıysa bilgilendirme metni döner', () {
      expect(GameCard.recordLabel(GameStats.empty), 'Henüz oynanmadı');
    });

    test('oynandıysa rekoru Türkçe biçimde gösterir', () {
      const stats = GameStats(highScore: 1250, lastScore: 300, playCount: 4);
      expect(GameCard.recordLabel(stats), 'Rekor 1.250');
    });

    test('rekoru 0 olan ama oynanmış oyun için de rekor gösterir', () {
      const stats = GameStats(playCount: 1);
      expect(GameCard.recordLabel(stats), 'Rekor 0');
    });
  });

  group('GameCard', () {
    testWidgets('oyun adını, açıklamasını ve boş durumu gösterir', (
      tester,
    ) async {
      await _pumpCard(tester, game: GameId.english);

      expect(find.text(GameId.english.title), findsOneWidget);
      expect(find.text(GameId.english.tagline), findsOneWidget);
      expect(find.text('Henüz oynanmadı'), findsOneWidget);
      // Kartın zemininde oyunun illüstrasyonu vardır.
      final ink = tester.widget<Ink>(find.byType(Ink));
      final image = (ink.decoration! as BoxDecoration).image!.image;
      expect(image, AssetImage(GameId.english.illustration));
    });

    testWidgets('rekoru gösterir', (tester) async {
      await _pumpCard(
        tester,
        game: GameId.game2048,
        stats: const GameStats(highScore: 4096, lastScore: 512, playCount: 9),
      );

      expect(find.text('Rekor 4.096'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
    });

    testWidgets('dokununca onTap çağrılır', (tester) async {
      var taps = 0;
      await _pumpCard(tester, game: GameId.math, onTap: () => taps++);

      await tester.tap(find.byType(GameCard));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('basılıyken gölgesine iner, bırakınca yerine döner', (
      tester,
    ) async {
      await _pumpCard(tester, game: GameId.bird);
      double offset() => tester
          .widget<AnimatedContainer>(find.byType(AnimatedContainer))
          .transform!
          .getTranslation()
          .y;

      expect(offset(), 0);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(GameCard)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(offset(), greaterThan(0));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(offset(), 0);
    });

    test('her oyunun illüstrasyonu pubspec ile paketlenmiş klasördedir', () {
      for (final game in GameId.values) {
        expect(
          File(game.illustration).existsSync(),
          isTrue,
          reason: game.illustration,
        );
      }
    });

    testWidgets('erişilebilirlik etiketi ad, açıklama ve rekoru içerir', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpCard(
        tester,
        game: GameId.alien,
        stats: const GameStats(highScore: 42, lastScore: 42, playCount: 1),
      );

      expect(
        find.bySemanticsLabel(
          '${GameId.alien.title}. ${GameId.alien.tagline}. Rekor 42',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
