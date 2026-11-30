import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/math_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/screens/math_screen.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';
import 'package:playsmart/widgets/pause_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_score_repository.dart';

Future<FakeScoreRepository> _pumpScreen(
  WidgetTester tester,
  MathLogic logic, {
  ThemeData? theme,
  bool countdown = false,
  bool pushed = false,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();
  final repository = FakeScoreRepository();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController(sharedPrefs)),
        ChangeNotifierProvider(create: (_) => StatsController(repository)),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        // pushed: ekran bir "menü" sahnesinin üstüne açılır; böylece
        // ekranın kendini kapatması (pop) test edilebilir.
        home: pushed
            ? _MenuStub(
                screen: MathScreen(logic: logic, showCountdown: countdown),
              )
            : MathScreen(logic: logic, showCountdown: countdown),
      ),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump();
  if (pushed) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return repository;
}

/// Açılınca [screen] ekranını üstüne push eden basit menü yerine geçen.
class _MenuStub extends StatefulWidget {
  const _MenuStub({required this.screen});

  final Widget screen;

  @override
  State<_MenuStub> createState() => _MenuStubState();
}

class _MenuStubState extends State<_MenuStub> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => widget.screen)),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('menü'));
}

/// Titreşim çağrılarını kaydeder.
List<MethodCall> _recordHaptics(WidgetTester tester) {
  final haptics = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return haptics;
}

/// Şu anki sorunun [index] numaralı şık düğmesi.
///
/// Şıklar sayı olduğu için metinle aramak süre halkasındaki sayıyla
/// karışabilir; düğmeler `(soru no, şık)` anahtarıyla bulunur.
Finder _option(MathLogic logic, int index) =>
    find.byKey(ValueKey((logic.questionNumber, index)));

/// Şu anki soruda [correct] ise doğru, değilse yanlış şıkka dokunur.
Future<void> _tapAnswer(
  WidgetTester tester,
  MathLogic logic, {
  required bool correct,
}) async {
  final q = logic.currentQuestion;
  final index = correct ? q.correctIndex : (q.correctIndex + 1) % 4;
  await tester.tap(_option(logic, index));
  await tester.pump();
}

/// Geri bildirim beklemesini geçirip sonraki soruya ilerletir.
Future<void> _waitNext(WidgetTester tester) async {
  await tester.pump(MathScreen.feedbackDelay);
  await tester.pump(const Duration(milliseconds: 400));
}

/// Oyun sonu ekranının skor sayacını ve konfetisini geçirir.
Future<void> _waitGameOver(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 5));
}

/// Duraklat düğmesine basıp pencerenin açılmasını bekler.
Future<void> _tapPause(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Duraklat'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Duraklatma penceresinde [label] seçeneğine basar.
Future<void> _choose(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Üç canı da yanlış cevaplarla bitirip oyun sonu ekranını bekler.
Future<void> _loseAllLives(WidgetTester tester, MathLogic logic) async {
  for (var i = 0; i < MathLogic.maxLives; i++) {
    await _tapAnswer(tester, logic, correct: false);
    await _waitNext(tester);
  }
  await _waitGameOver(tester);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('soru, dört şık, canlar, skor, zorluk ve süre görünür', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(1));
    await _pumpScreen(tester, logic);

    final q = logic.currentQuestion;
    expect(find.text('${q.expression} = ?'), findsOneWidget);
    expect(find.text('Soru 1'), findsOneWidget);
    expect(find.text('SKOR 0'), findsOneWidget);
    expect(find.text('Orta'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      expect(
        find.descendant(
          of: _option(logic, i),
          matching: find.text('${q.options[i]}'),
        ),
        findsOneWidget,
      );
    }
    expect(find.bySemanticsLabel('Can 3 / 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Kalan süre'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
    expect(find.textContaining('⚡'), findsNothing);
  });

  testWidgets('süre halkası her saniye azalır', (tester) async {
    final logic = MathLogic(random: Random(2));
    await _pumpScreen(tester, logic);

    final ring = find.bySemanticsLabel('Kalan süre');
    expect(tester.getSemantics(ring).value, '10 saniye');
    await tester.pump(const Duration(milliseconds: 3500));
    expect(tester.getSemantics(ring).value, '7 saniye');
    expect(logic.remaining, const Duration(milliseconds: 6500));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('doğru cevap yeşil işaret, puan ve titreşim verir', (
    tester,
  ) async {
    final haptics = _recordHaptics(tester);
    final logic = MathLogic(random: Random(3));
    await _pumpScreen(tester, logic);
    final q = logic.currentQuestion;

    await _tapAnswer(tester, logic, correct: true);

    // Taban 10 + 10 saniye bonus.
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.text('+20'), findsOneWidget);
    expect(find.text('SKOR 20'), findsOneWidget);
    expect(find.text('${q.expression} = ${q.answer}'), findsOneWidget);
    expect(haptics, hasLength(1));

    await _waitNext(tester);
    expect(find.text('Soru 2'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(
      find.text('${logic.currentQuestion.expression} = ?'),
      findsOneWidget,
    );
  });

  testWidgets('yanlış cevap can götürür, doğru şık gösterilir', (tester) async {
    final haptics = _recordHaptics(tester);
    final logic = MathLogic(random: Random(4));
    await _pumpScreen(tester, logic);

    await _tapAnswer(tester, logic, correct: false);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
    expect(find.bySemanticsLabel('Can 2 / 3'), findsOneWidget);
    expect(find.byIcon(Icons.heart_broken_rounded), findsOneWidget);
    expect(find.text('SKOR 0'), findsOneWidget);
    expect(logic.isCorrect, isFalse);
    expect(haptics, hasLength(1));

    await _waitNext(tester);
    expect(find.text('Soru 2'), findsOneWidget);
    expect(find.byIcon(Icons.cancel_rounded), findsNothing);
  });

  testWidgets('titreşim kapalıysa titreşim verilmez', (tester) async {
    final haptics = _recordHaptics(tester);
    final logic = MathLogic(random: Random(5));
    await _pumpScreen(tester, logic, prefs: {'settings.haptics': false});

    await _tapAnswer(tester, logic, correct: true);
    expect(logic.score, greaterThan(0));
    expect(haptics, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('geri bildirim sırasında ikinci dokunuş yok sayılır', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(6));
    await _pumpScreen(tester, logic);

    await _tapAnswer(tester, logic, correct: true);
    final q = logic.currentQuestion;
    await tester.tap(_option(logic, (q.correctIndex + 1) % 4));
    await tester.pump();

    expect(logic.isCorrect, isTrue);
    expect(logic.lives, MathLogic.maxLives);
    expect(logic.answeredCount, 1);
    await _waitNext(tester);
  });

  testWidgets('süre dolunca "Süre doldu!" görünür, can gider, soru geçilir', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(7));
    await _pumpScreen(tester, logic);
    final q = logic.currentQuestion;

    // Ticker ilk karede başlar; süreyi tamamen doldurmak için bir kare daha.
    await tester.pump(MathLogic.questionTime);
    await tester.pump(const Duration(milliseconds: 50));

    expect(logic.isTimedOut, isTrue);
    expect(find.text('Süre doldu!'), findsOneWidget);
    expect(find.text('${q.expression} = ${q.answer}'), findsOneWidget);
    expect(find.bySemanticsLabel('Can 2 / 3'), findsOneWidget);

    await _waitNext(tester);
    expect(find.text('Soru 2'), findsOneWidget);
    expect(find.text('Süre doldu!'), findsNothing);
    expect(logic.remaining, lessThanOrEqualTo(MathLogic.questionTime));
    expect(logic.isTimedOut, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('üç art arda doğruda combo rozeti çıkar (FG-10)', (tester) async {
    final logic = MathLogic(random: Random(8));
    await _pumpScreen(tester, logic);

    for (var i = 0; i < 3; i++) {
      await _tapAnswer(tester, logic, correct: true);
      await _waitNext(tester);
    }

    expect(find.text('⚡ x2'), findsOneWidget);
    expect(logic.multiplier, 2);
    expect(find.text('SKOR ${logic.score}'), findsOneWidget);

    await _tapAnswer(tester, logic, correct: false);
    await _waitNext(tester);
    expect(find.textContaining('⚡'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('skor binlik ayırıcıyla gösterilir', (tester) async {
    final logic = MathLogic(random: Random(9), difficulty: MathDifficulty.hard);
    await _pumpScreen(tester, logic);

    while (logic.score < 1000) {
      await _tapAnswer(tester, logic, correct: true);
      await _waitNext(tester);
    }
    final digits = logic.score.toString();
    final formatted =
        '${digits.substring(0, digits.length - 3)}.'
        '${digits.substring(digits.length - 3)}';
    expect(find.text('SKOR $formatted'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('geri sayım bitene kadar soru süresi işlemez (FG-3)', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(10));
    await _pumpScreen(tester, logic, countdown: true);

    expect(find.byType(CountdownOverlay), findsOneWidget);
    // Geri sayım (~3.2 sn) bitince süre yeni başlar; toplam geçen süre soru
    // süresini aşsa da soru zaman aşımına uğramaz.
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(CountdownOverlay), findsNothing);
    await tester.pump(MathLogic.questionTime - const Duration(seconds: 2));
    expect(logic.isTimedOut, isFalse);
    expect(logic.remaining, greaterThan(Duration.zero));

    await _tapAnswer(tester, logic, correct: true);
    expect(logic.correctCount, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duraklatınca süre durur, devam edince kaldığı yerden sürer', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(11));
    await _pumpScreen(tester, logic);
    await tester.pump(const Duration(seconds: 2));

    await _tapPause(tester);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    final frozen = logic.remaining;
    await tester.pump(MathLogic.questionTime * 2);
    expect(logic.isTimedOut, isFalse);
    expect(logic.remaining, frozen);

    await _choose(tester, 'Devam Et');
    expect(find.text('Oyun Duraklatıldı'), findsNothing);
    expect(logic.isTimedOut, isFalse);
    await tester.pump(frozen);
    await tester.pump(const Duration(milliseconds: 50));
    expect(logic.isTimedOut, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('geri bildirimde duraklatınca sonraki soruya geçilmez', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(12));
    await _pumpScreen(tester, logic);
    await _tapAnswer(tester, logic, correct: true);

    await _tapPause(tester);
    await tester.pump(MathScreen.feedbackDelay * 3);
    expect(logic.questionNumber, 1);

    await _choose(tester, 'Devam Et');
    await _waitNext(tester);
    expect(logic.questionNumber, 2);
    expect(find.text('Soru 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duraklat → yeniden başlat ilk soruya döner', (tester) async {
    final logic = MathLogic(random: Random(13));
    final repository = await _pumpScreen(tester, logic);
    await _tapAnswer(tester, logic, correct: false);
    await _waitNext(tester);

    await _tapPause(tester);
    await _choose(tester, 'Yeniden Başlat');

    expect(find.text('Soru 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Can 3 / 3'), findsOneWidget);
    expect(logic.score, 0);
    expect(repository.saved, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duraklat → ana menüye dön ekranı kapatır, skor kaydedilmez', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(14));
    final repository = await _pumpScreen(tester, logic, pushed: true);

    await _tapPause(tester);
    await _choose(tester, 'Ana Menüye Dön');
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(MathScreen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('geri tuşu ve arka plana geçiş oyunu duraklatır (FG-4, FG-5)', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(15));
    await _pumpScreen(tester, logic, pushed: true);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MathScreen), findsOneWidget);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsNothing);
    await _choose(tester, 'Devam Et');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    expect(find.text(PauseDialog.backgroundNote), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('can bitince skor bir kez kaydedilir, oyun sonu açılır (FG-6)', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(16));
    final repository = await _pumpScreen(tester, logic);

    await _tapAnswer(tester, logic, correct: true);
    await _waitNext(tester);
    await _loseAllLives(tester, logic);

    expect(logic.isFinished, isTrue);
    expect(find.byType(GameOverDialog), findsOneWidget);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);
    expect(find.text('En uzun seri'), findsOneWidget);
    expect(find.text('Ort. süre'), findsOneWidget);
    expect(find.text('Zorluk: Orta · Doğruluk %25'), findsOneWidget);
    expect(repository.saved, hasLength(1));
    expect(repository.saved.single.gameId, GameId.math.key);
    expect(repository.saved.single.score, logic.score);

    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GameOverDialog), findsNothing);
    expect(find.text('Soru 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Can 3 / 3'), findsOneWidget);
    expect(logic.score, 0);
    expect(repository.saved, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('oyun sonunda "Ana Menü" ekranı kapatır', (tester) async {
    final logic = MathLogic(random: Random(17));
    await _pumpScreen(tester, logic, pushed: true);

    await _loseAllLives(tester, logic);
    expect(find.text('0/3'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);

    await tester.tap(find.text('Ana Menü'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MathScreen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
  });

  testWidgets('seçilen zorluk ekranda gösterilir', (tester) async {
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
          home: const MathScreen(
            difficulty: MathDifficulty.hard,
            showCountdown: false,
          ),
        ),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump();

    expect(find.text('Zor'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ekran kapanınca zamanlayıcılar serbest bırakılır (FOG-3)', (
    tester,
  ) async {
    final logic = MathLogic(random: Random(18));
    await _pumpScreen(tester, logic);
    await _tapAnswer(tester, logic, correct: true);

    // Bekleyen geçiş Timer'ı ya da Ticker kapatılmazsa test "Timer is still
    // pending" hatasıyla düşer.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(MathScreen.feedbackDelay);
    expect(logic.questionNumber, 1);
  });

  testWidgets('koyu temada küçük ekranda taşma olmadan çizilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final logic = MathLogic(
      random: Random(19),
      difficulty: MathDifficulty.hard,
    );
    await _pumpScreen(tester, logic, theme: AppTheme.dark);
    for (var i = 0; i < 3; i++) {
      await _tapAnswer(tester, logic, correct: true);
      await _waitNext(tester);
    }
    await _tapAnswer(tester, logic, correct: false);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await _waitNext(tester);
    await tester.pump(MathLogic.questionTime);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Süre doldu!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('ortalama süre Türkçe ondalıkla biçimlenir', () {
    expect(formatSeconds(const Duration(milliseconds: 2430)), '2,4 sn');
    expect(formatSeconds(Duration.zero), '0,0 sn');
  });
}
