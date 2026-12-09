import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/screens/alien_screen.dart';
import 'package:playsmart/screens/bird_screen.dart';
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/screens/game_2048_screen.dart';
import 'package:playsmart/screens/game_routes.dart';
import 'package:playsmart/screens/home_screen.dart';
import 'package:playsmart/screens/math_screen.dart';
import 'package:playsmart/widgets/game_card.dart';
import 'package:playsmart/widgets/game_detail_sheet.dart';
import 'package:playsmart/widgets/settings_sheet.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_score_repository.dart';
import '../helpers/pump_app.dart';

GameScore _score(GameId id, int value) => GameScore(
  gameId: id.key,
  score: value,
  playedAt: DateTime(2026, 11, 28),
  durationSeconds: 30,
);

MaterialApp _app(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp));

void main() {
  group('HomeScreen', () {
    testWidgets('beş oyunun kartını ve özet istatistikleri gösterir', (
      tester,
    ) async {
      await pumpApp(tester, home: const HomeScreen());

      expect(find.text('Bugün ne oynuyoruz?'), findsOneWidget);
      expect(find.text('Toplam Oyun'), findsOneWidget);
      expect(find.text('0/5'), findsOneWidget);

      for (final game in GameId.values) {
        await tester.scrollUntilVisible(
          find.byKey(ValueKey(game)),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(game.title), findsOneWidget);
      }
      expect(find.text('Henüz oynanmadı'), findsWidgets);
    });

    testWidgets('kayıtlı rekorları ve oynanan oyun sayısını gösterir', (
      tester,
    ) async {
      final repo = FakeScoreRepository();
      await repo.saveScore(_score(GameId.game2048, 1250));
      await repo.saveScore(_score(GameId.game2048, 300));
      await repo.saveScore(_score(GameId.math, 80));

      await pumpApp(tester, home: const HomeScreen(), repository: repo);

      expect(find.text('3'), findsOneWidget); // toplam oyun
      expect(find.text('2/5'), findsOneWidget); // oynanan
      expect(find.text('Rekor 1.250'), findsOneWidget);
      expect(find.text('Rekor 80'), findsOneWidget);
    });

    testWidgets('karta dokununca detay sayfası, "Oyna" ile oyun açılır', (
      tester,
    ) async {
      await pumpApp(tester, home: const HomeScreen());

      await tester.tap(find.byKey(const ValueKey(GameId.game2048)));
      await tester.pumpAndSettle();
      expect(find.byType(GameDetailSheet), findsOneWidget);
      expect(find.text('Nasıl oynanır?'), findsOneWidget);

      await tester.tap(find.text('Oyna'));
      await tester.pumpAndSettle();
      expect(find.byType(Game2048Screen), findsOneWidget);
      expect(find.byType(GameDetailSheet), findsNothing);

      // Geri sayım bitti, oyun sürüyor: geri tuşu önce duraklatır.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
      await tester.tap(find.text('Ana Menüye Dön'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    test('her oyun menüden kendi ekranıyla açılır', () {
      expect(gameScreenFor(GameId.game2048), isA<Game2048Screen>());
      expect(gameScreenFor(GameId.math), isA<MathScreen>());
      expect(gameScreenFor(GameId.english), isA<EnglishScreen>());
      expect(gameScreenFor(GameId.bird), isA<BirdScreen>());
      expect(gameScreenFor(GameId.alien), isA<AlienScreen>());
    });

    testWidgets('tema düğmesi temayı değiştirir', (tester) async {
      await pumpApp(tester, home: const HomeScreen());
      expect(_app(tester).themeMode, ThemeMode.system);

      await tester.tap(find.byTooltip('Temayı değiştir'));
      await tester.pumpAndSettle();
      expect(_app(tester).themeMode, isNot(ThemeMode.system));
    });

    testWidgets('telefonda tek, tablette iki sütun kullanır', (tester) async {
      await pumpApp(tester, home: const HomeScreen());
      final phoneA = tester.getTopLeft(find.byType(GameCard).at(0));
      final phoneB = tester.getTopLeft(find.byType(GameCard).at(1));
      expect(phoneA.dx, phoneB.dx);
      expect(phoneB.dy, greaterThan(phoneA.dy));

      await pumpApp(tester, home: const HomeScreen(), size: tabletSize);
      final tabletA = tester.getTopLeft(find.byType(GameCard).at(0));
      final tabletB = tester.getTopLeft(find.byType(GameCard).at(1));
      expect(tabletA.dy, tabletB.dy);
      expect(tabletB.dx, greaterThan(tabletA.dx));
    });

    testWidgets('küçük telefonda taşma olmaz', (tester) async {
      await pumpApp(
        tester,
        home: const HomeScreen(),
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('büyük yazı boyutunda taşma olmaz', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpApp(tester, home: const HomeScreen());
      expect(tester.takeException(), isNull);
    });
  });

  group('Ayarlar alt sayfası', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
    }

    testWidgets('tema modu seçilebilir ve titreşim kapatılabilir', (
      tester,
    ) async {
      await pumpApp(tester, home: const HomeScreen());
      await openSettings(tester);

      expect(find.text('Ayarlar'), findsWidgets);
      await tester.tap(find.text('Koyu'));
      await tester.pumpAndSettle();
      expect(_app(tester).themeMode, ThemeMode.dark);

      await tester.tap(find.text('Açık'));
      await tester.pumpAndSettle();
      expect(_app(tester).themeMode, ThemeMode.light);

      final switchFinder = find.byType(Switch).first;
      expect(tester.widget<Switch>(switchFinder).value, isTrue);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
    });

    testWidgets('ses efektleri ve müzik ayrı ayrı kapatılabilir', (
      tester,
    ) async {
      await pumpApp(tester, home: const HomeScreen());
      await openSettings(tester);
      final settings = Provider.of<SettingsController>(
        tester.element(find.byType(SettingsSheet)),
        listen: false,
      );

      for (final label in ['Ses efektleri', 'Müzik']) {
        final tile = find.widgetWithText(SwitchListTile, label);
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }
      expect(settings.soundEnabled, isFalse);
      expect(settings.musicEnabled, isFalse);
      expect(settings.hapticsEnabled, isTrue);
    });

    testWidgets('skor sıfırlama onay ister; Vazgeç skorları korur', (
      tester,
    ) async {
      final repo = FakeScoreRepository();
      await repo.saveScore(_score(GameId.bird, 40));
      await pumpApp(tester, home: const HomeScreen(), repository: repo);
      await openSettings(tester);

      await tester.tap(find.text('Skorları Sıfırla'));
      await tester.pumpAndSettle();
      expect(find.text('Tüm skorlar silinecek. Emin misin?'), findsOneWidget);

      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(repo.saved, hasLength(1));
    });

    testWidgets('onaylanınca tüm skorlar silinir ve menü güncellenir', (
      tester,
    ) async {
      final repo = FakeScoreRepository();
      await repo.saveScore(_score(GameId.bird, 40));
      await pumpApp(tester, home: const HomeScreen(), repository: repo);
      expect(find.text('1/5'), findsOneWidget);

      await openSettings(tester);
      await tester.tap(find.text('Skorları Sıfırla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sıfırla'));
      await tester.pumpAndSettle();

      expect(repo.saved, isEmpty);
      // Alt sayfa kapanır; böylece bildirim onun arkasında kalmaz.
      expect(find.text('Skorları Sıfırla'), findsNothing);
      expect(find.text('Tüm skorlar sıfırlandı.'), findsOneWidget);
      expect(find.text('0/5'), findsOneWidget);
    });
  });
}
