// Uçtan uca akış testi: açılış → ana menü → oyun detayı → oyun → skor kaydı.
// Beş oyunun her biri menüden açılıp oynanır.
//
// Gerçek SharedPreferences ve LocalScoreRepository ile çalışır; böylece
// skorun kalıcı depoya yazılıp ana menüye yansıdığı da doğrulanır.
//
// Çalıştırma (bağlı cihaz/emülatör gerekir):
//   flutter test integration_test

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/app.dart';
import 'package:playsmart/data/words.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/repository/local_score_repository.dart';
import 'package:playsmart/screens/alien_screen.dart';
import 'package:playsmart/screens/bird_screen.dart';
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/screens/game_2048_screen.dart';
import 'package:playsmart/screens/home_screen.dart';
import 'package:playsmart/screens/math_screen.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';
import 'package:playsmart/widgets/game_2048_board.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _startApp(WidgetTester tester) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    PlaySmartApp(prefs: prefs, repository: LocalScoreRepository(prefs)),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  // Açılış ekranı kendiliğinden ana menüye geçer.
  await tester.pumpAndSettle();
}

/// [option] verilirse detay sayfasında önce o seçenek (ör. zorluk) seçilir.
Future<void> _openFromMenu(
  WidgetTester tester,
  GameId game, {
  String? option,
}) async {
  final card = find.byKey(ValueKey(game));
  await tester.scrollUntilVisible(card, 200);
  // Kart kısmen görünüyor olabilir; ortasına dokunabilmek için tamamen
  // ekrana getirilir.
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
  if (option != null) {
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Oyna'));
  // pumpAndSettle kullanılmaz: oyun ekranındaki süre animasyonu sürekli
  // kare ürettiği için zamanı soru süresi dolana kadar ileri sarar.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  // 3-2-1-Başla! geri sayımı: canlı test bağlamında süre gerçek saatle
  // aktığı için sabit bir süre yerine katman kaybolana kadar beklenir.
  expect(find.byType(CountdownOverlay), findsOneWidget);
  for (
    var i = 0;
    i < 100 && find.byType(CountdownOverlay).evaluate().isNotEmpty;
    i++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.byType(CountdownOverlay), findsNothing);
}

/// Ekrandaki Türkçe kelimeyi bulup doğru İngilizce şıkka dokunur.
Future<void> _answerCorrectly(WidgetTester tester) async {
  final word = words.firstWhere(
    (w) => find.text(w.turkish).evaluate().isNotEmpty,
  );
  await tester.tap(find.text(word.english));
  await tester.pump();
  await tester.pump(EnglishScreen.feedbackDelay);
  await tester.pump(const Duration(milliseconds: 400));
}

/// Gerçek saatle akan oyunlarda [finder] bulunana kadar kare kare bekler.
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  const step = Duration(milliseconds: 50);
  for (var waited = Duration.zero; waited < timeout; waited += step) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(step);
  }
  expect(finder, findsWidgets);
}

/// Hızlı Matematik'te ekrandaki işlemi okuyup doğru ya da yanlış şıkka
/// dokunur. Şıklar `(soru no, şık)` anahtarlı düğmelerdir.
Future<void> _answerMath(WidgetTester tester, {required bool correct}) async {
  final question = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data)
      .whereType<String>()
      .firstWhere((text) => text.endsWith(' = ?'));
  final parts = question.split(' ');
  final left = int.parse(parts[0]);
  final right = int.parse(parts[2]);
  final answer = switch (parts[1]) {
    '+' => left + right,
    '−' => left - right,
    '×' => left * right,
    _ => left ~/ right,
  };

  final options = find.byWidgetPredicate((w) => w.key is ValueKey<(int, int)>);
  final target = options.evaluate().firstWhere((element) {
    final label = find.descendant(
      of: find.byWidget(element.widget),
      matching: find.byType(Text),
    );
    final value = tester.widget<Text>(label.first).data;
    return (value == '$answer') == correct;
  });
  await tester.tap(find.byWidget(target.widget));
  await tester.pump();
  await tester.pump(MathScreen.feedbackDelay);
  await tester.pump(const Duration(milliseconds: 400));
}

/// Oyun sonu ekranının skor sayacını ve konfetisini geçirir.
Future<void> _waitGameOver(WidgetTester tester) async {
  await _pumpUntil(tester, find.text('Tekrar Oyna'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 5));
}

/// [game] için kalıcı depodaki istatistikleri okur.
Future<({int highScore, int playCount})> _storedStats(GameId game) async {
  final prefs = await SharedPreferences.getInstance();
  final stats = await LocalScoreRepository(prefs).getStats(game.key);
  return (highScore: stats.highScore, playCount: stats.playCount);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('menüden 2048 açılır, kaydırılır ve menüye dönülür', (
    tester,
  ) async {
    await _startApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await _openFromMenu(tester, GameId.game2048);
    expect(find.byType(Game2048Screen), findsOneWidget);

    for (final offset in const [
      Offset(-250, 0),
      Offset(0, 250),
      Offset(250, 0),
      Offset(0, -250),
    ]) {
      await tester.drag(find.byType(Game2048Board), offset);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);

    // Oyun sürerken geri tuşu oyunu kapatmaz, duraklatır.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);

    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets(
    'İngilizce Kelime oynanır, skor kalıcı kaydedilip menüde görünür',
    (tester) async {
      await _startApp(tester);
      await _openFromMenu(tester, GameId.english);
      expect(find.byType(EnglishScreen), findsOneWidget);

      for (var i = 0; i < 10; i++) {
        await _answerCorrectly(tester);
      }

      // Skor sayacı ve konfeti bitsin.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 5));

      // Hepsi doğru: 10+10+20+20+20+30+30+30+30+30 = 230; ilk oyun = rekor.
      expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
      expect(find.text('230'), findsOneWidget);
      expect(find.text('10/10'), findsOneWidget);
      expect(find.text('Hepsi doğru, harika! 🎉'), findsOneWidget);

      await tester.tap(find.text('Ana Menü'));
      await tester.pumpAndSettle();
      expect(find.text('Rekor 230'), findsOneWidget);

      // Kalıcı depoya yazıldı mı?
      final prefs = await SharedPreferences.getInstance();
      final stats = await LocalScoreRepository(prefs)
          .getStats(GameId.english.key);
      expect(stats.highScore, 230);
      expect(stats.playCount, 1);
    },
  );

  testWidgets('Hızlı Matematik zorluk seçilerek oynanır ve skor kaydedilir', (
    tester,
  ) async {
    await _startApp(tester);
    await _openFromMenu(tester, GameId.math, option: 'Kolay');
    expect(find.byType(MathScreen), findsOneWidget);
    expect(find.text('Kolay'), findsOneWidget);

    await _answerMath(tester, correct: true);
    expect(find.text('SKOR 0'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await _answerMath(tester, correct: false);
    }

    await _waitGameOver(tester);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);

    await tester.tap(find.text('Ana Menü'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    final stats = await _storedStats(GameId.math);
    expect(stats.highScore, greaterThan(0));
    expect(stats.playCount, 1);
  });

  testWidgets('Kuş Oyunu açılır, kuş sürüklenir, geri tuşu duraklatır', (
    tester,
  ) async {
    await _startApp(tester);
    await _openFromMenu(tester, GameId.bird);
    expect(find.byType(BirdScreen), findsOneWidget);

    final field = find.byKey(BirdScreen.playfieldKey);
    await tester.drag(field, const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.drag(field, const Offset(200, 0));
    await tester.pump(const Duration(seconds: 1));
    // İlk sürüklemede ipucu söner.
    final hint = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text(BirdScreen.dragHint),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(hint.opacity, 0);
    expect(tester.takeException(), isNull);

    // Tam ekran sahnede AppBar yok; Android geri tuşu gönderilir.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);

    await tester.tap(find.text('Ana Menüye Dön'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Uzaylı Avı: uzaylı vurulur, üç kaçırmada oyun biter', (
    tester,
  ) async {
    await _startApp(tester);
    await _openFromMenu(tester, GameId.alien);
    expect(find.byType(AlienScreen), findsOneWidget);

    final alien = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('alien-'),
    );
    await _pumpUntil(tester, alien);
    await tester.tap(alien.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text('+10').evaluate().isNotEmpty ||
          find.text('+30').evaluate().isNotEmpty,
      isTrue,
    );

    // Sonrakiler kaçar; üçüncü kaçışta oyun biter.
    await _waitGameOver(tester);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);

    await tester.tap(find.text('Ana Menü'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    final stats = await _storedStats(GameId.alien);
    expect(stats.highScore, greaterThanOrEqualTo(10));
    expect(stats.playCount, 1);
  });
}
