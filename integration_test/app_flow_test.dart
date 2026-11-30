// Uçtan uca akış testi: açılış → ana menü → oyun detayı → oyun → skor kaydı.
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
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/screens/game_2048_screen.dart';
import 'package:playsmart/screens/home_screen.dart';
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

Future<void> _openFromMenu(WidgetTester tester, GameId game) async {
  final card = find.byKey(ValueKey(game));
  await tester.scrollUntilVisible(card, 200);
  await tester.tap(card);
  await tester.pumpAndSettle();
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
}
