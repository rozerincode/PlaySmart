import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/data/game_guides.dart';
import 'package:playsmart/logic/math_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/models/word_pair.dart';
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/screens/home_screen.dart';
import 'package:playsmart/screens/math_screen.dart';
import 'package:playsmart/widgets/game_detail_sheet.dart';

import '../helpers/fake_score_repository.dart';
import '../helpers/pump_app.dart';

Future<void> _openSheet(WidgetTester tester, GameId game) async {
  await tester.tap(find.byKey(ValueKey(game)));
  await tester.pumpAndSettle();
}

void main() {
  test('her oyun için dört kural tanımlı', () {
    for (final game in GameId.values) {
      expect(gameRules[game], hasLength(4), reason: game.title);
    }
  });

  testWidgets('oynanmamış oyunda kurallar ve "Henüz oynanmadı" görünür', (
    tester,
  ) async {
    await pumpApp(tester, home: const HomeScreen());
    await _openSheet(tester, GameId.game2048);

    final sheet = find.byType(GameDetailSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Henüz oynanmadı')),
      findsOneWidget,
    );
    for (final rule in gameRules[GameId.game2048]!) {
      expect(find.text(rule), findsOneWidget);
    }
    expect(find.text('Kategori'), findsNothing);
    expect(find.text('Zorluk'), findsNothing);
  });

  testWidgets('rekor ve oynanma sayısı gösterilir', (tester) async {
    final repo = FakeScoreRepository();
    for (final score in [120, 1250]) {
      await repo.saveScore(
        GameScore(
          gameId: GameId.game2048.key,
          score: score,
          playedAt: DateTime(2026, 11, 30),
          durationSeconds: 60,
        ),
      );
    }
    await pumpApp(tester, home: const HomeScreen(), repository: repo);
    await _openSheet(tester, GameId.game2048);

    expect(find.text('Rekor 1.250 · 2 kez oynandı'), findsOneWidget);
  });

  testWidgets('oynanma sayısı binlik ayraçla gösterilir', (tester) async {
    final repo = FakeScoreRepository();
    for (var i = 0; i < 1000; i++) {
      await repo.saveScore(
        GameScore(
          gameId: GameId.game2048.key,
          score: 10,
          playedAt: DateTime(2026, 11, 30),
          durationSeconds: 60,
        ),
      );
    }
    await pumpApp(tester, home: const HomeScreen(), repository: repo);
    await _openSheet(tester, GameId.game2048);

    expect(find.text('Rekor 10 · 1.000 kez oynandı'), findsOneWidget);
  });

  testWidgets('İngilizce Kelime: seçilen kategori oyuna aktarılır', (
    tester,
  ) async {
    await pumpApp(tester, home: const HomeScreen());
    await _openSheet(tester, GameId.english);

    expect(find.text('Kategori'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Karışık'))
          .selected,
      isTrue,
    );

    await tester.tap(find.text(WordCategory.colors.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oyna'));
    await tester.pumpAndSettle();

    final screen = tester.widget<EnglishScreen>(find.byType(EnglishScreen));
    expect(screen.category, WordCategory.colors);
    // Bekleyen soru zamanlayıcısını kapatmak için ekrandan çık.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Hızlı Matematik: seçilen zorluk oyuna aktarılır', (
    tester,
  ) async {
    await pumpApp(tester, home: const HomeScreen());
    await _openSheet(tester, GameId.math);

    expect(find.text('Zorluk'), findsOneWidget);
    expect(find.text('Kategori'), findsNothing);
    bool selected(String label) => tester
        .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label))
        .selected;
    // Varsayılan Orta.
    expect(selected(MathDifficulty.medium.label), isTrue);
    expect(find.text(MathDifficulty.medium.description), findsOneWidget);

    await tester.tap(find.text(MathDifficulty.hard.label));
    await tester.pumpAndSettle();
    expect(selected(MathDifficulty.hard.label), isTrue);
    expect(selected(MathDifficulty.medium.label), isFalse);
    expect(find.text(MathDifficulty.hard.description), findsOneWidget);

    await tester.tap(find.text('Oyna'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final screen = tester.widget<MathScreen>(find.byType(MathScreen));
    expect(screen.difficulty, MathDifficulty.hard);
    // Geri sayım ve soru süresi zamanlayıcılarını kapatmak için ekrandan çık.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Hızlı Matematik: zorluk seçilmezse Orta ile açılır', (
    tester,
  ) async {
    await pumpApp(tester, home: const HomeScreen());
    await _openSheet(tester, GameId.math);
    await tester.tap(find.text('Oyna'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final screen = tester.widget<MathScreen>(find.byType(MathScreen));
    expect(screen.difficulty, MathDifficulty.medium);
    await tester.pumpWidget(const SizedBox());
  });
}
