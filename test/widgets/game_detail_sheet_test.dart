import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/data/game_guides.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/models/word_pair.dart';
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/screens/home_screen.dart';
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
}
