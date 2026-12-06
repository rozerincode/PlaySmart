import 'package:confetti/confetti.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';

import '../helpers/themed_harness.dart';

void main() {
  Future<List<GameOverAction>> openDialog(
    WidgetTester tester, {
    int score = 860,
    int previousBest = 1480,
    bool isNewRecord = false,
    List<GameOverStat> stats = const [],
    Widget? details,
    bool dark = false,
    Size size = const Size(390, 844),
  }) async {
    final results = <GameOverAction>[];
    await pumpThemed(
      tester,
      DialogLauncher<GameOverAction>(
        open: (context) => showGameOverDialog(
          context,
          game: GameId.alien,
          score: score,
          previousBest: previousBest,
          isNewRecord: isNewRecord,
          stats: stats,
          details: details,
        ),
        onResult: results.add,
      ),
      dark: dark,
      size: size,
    );
    await tester.tap(find.text('aç'));
    // Skor sayacı ve konfeti bitsin.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    return results;
  }

  ConfettiController confettiOf(WidgetTester tester) => tester
      .widget<ConfettiWidget>(find.byType(ConfettiWidget))
      .confettiController;

  testWidgets('normal bitiş: "Oyun Bitti", skor ve rekor gösterilir', (
    tester,
  ) async {
    await openDialog(tester);

    expect(find.text('Oyun Bitti'), findsOneWidget);
    expect(find.text('860'), findsOneWidget);
    expect(find.text('Rekor: 1.480'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_rounded), findsNothing);
    expect(find.byIcon(GameId.alien.icon), findsOneWidget);
  });

  testWidgets('büyük skor dar ekranda büyük yazıyla tek satırda sığar', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await openDialog(
      tester,
      score: 1024000,
      previousBest: 2048000,
      size: const Size(320, 568),
    );

    expect(tester.takeException(), isNull);
    final score = find.text('1.024.000');
    expect(score, findsOneWidget);
    // FittedBox ölçeklediği için köşeler ekran koordinatına çevrilerek alınır.
    final rect = Rect.fromPoints(
      tester.getTopLeft(score),
      tester.getBottomRight(score),
    );
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(320));
    // Tek satır: yükseklik, genişliğin küçük bir kısmıdır.
    expect(rect.height, lessThan(rect.width / 2));
  });

  testWidgets('normal bitişte konfeti patlamaz', (tester) async {
    await pumpThemed(
      tester,
      const GameOverDialog(
        game: GameId.alien,
        score: 10,
        previousBest: 50,
        isNewRecord: false,
      ),
    );
    expect(confettiOf(tester).state, ConfettiControllerState.stopped);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('yeni rekor: başlık, kupa, eski rekor ve konfeti', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const GameOverDialog(
        game: GameId.alien,
        score: 1480,
        previousBest: 1250,
        isNewRecord: true,
      ),
    );

    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('Eski rekor: 1.250'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
    expect(confettiOf(tester).state, ConfettiControllerState.playing);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('1.480'), findsOneWidget);
  });

  testWidgets('ilk oyunda rekor kırılınca "İlk rekorun!" yazar', (
    tester,
  ) async {
    await openDialog(tester, score: 40, previousBest: 0, isNewRecord: true);
    expect(find.text('İlk rekorun!'), findsOneWidget);
  });

  testWidgets('istatistik kartları gösterilir', (tester) async {
    await openDialog(
      tester,
      stats: const [
        GameOverStat(label: 'Doğru', value: '12/14'),
        GameOverStat(label: 'En uzun seri', value: '7', icon: Icons.bolt),
        GameOverStat(label: 'Süre', value: '1:12'),
      ],
    );

    for (final text in [
      'Doğru',
      '12/14',
      'En uzun seri',
      '7',
      'Süre',
      '1:12',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('ek içerik istatistiklerin altında gösterilir', (tester) async {
    await openDialog(
      tester,
      stats: const [GameOverStat(label: 'Doğru', value: '7/10')],
      details: Column(
        children: [for (var i = 0; i < 12; i++) Text('satır $i')],
      ),
    );

    expect(find.text('satır 0'), findsOneWidget);
    final statY = tester.getTopLeft(find.text('7/10')).dy;
    final detailY = tester.getTopLeft(find.text('satır 0')).dy;
    expect(detailY, greaterThan(statY));

    // Uzun içerik taşmaz, kaydırılarak sona ulaşılır; düğmeler hep görünür.
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('satır 11'), 100);
    expect(find.text('satır 11'), findsOneWidget);
    expect(find.text('Tekrar Oyna'), findsOneWidget);
  });

  testWidgets('"Tekrar Oyna" playAgain döner', (tester) async {
    final results = await openDialog(tester);
    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pumpAndSettle();

    expect(results, [GameOverAction.playAgain]);
    expect(find.byType(GameOverDialog), findsNothing);
  });

  testWidgets('"Ana Menü" home döner', (tester) async {
    final results = await openDialog(tester);
    await tester.tap(find.text('Ana Menü'));
    await tester.pumpAndSettle();

    expect(results, [GameOverAction.home]);
  });

  testWidgets('geri tuşu ana menüye dönmek sayılır', (tester) async {
    final results = await openDialog(tester);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(results, [GameOverAction.home]);
  });

  testWidgets('koyu temada taşma olmadan çizilir', (tester) async {
    await openDialog(
      tester,
      dark: true,
      isNewRecord: true,
      stats: const [GameOverStat(label: 'Kaçan', value: '3')],
    );
    expect(tester.takeException(), isNull);
  });
}
