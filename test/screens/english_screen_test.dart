import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/logic/english_logic.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/word_pair.dart';
import 'package:playsmart/screens/english_screen.dart';
import 'package:playsmart/theme/app_theme.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';
import 'package:playsmart/widgets/game_over_dialog.dart';
import 'package:playsmart/widgets/pause_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_score_repository.dart';

Future<FakeScoreRepository> _pumpScreen(
  WidgetTester tester,
  EnglishLogic logic, {
  ThemeData? theme,
  bool countdown = false,
  bool pushed = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final repository = FakeScoreRepository();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        ChangeNotifierProvider(create: (_) => StatsController(repository)),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        // pushed: ekran bir "menü" sahnesinin üstüne açılır; böylece
        // ekranın kendini kapatması (pop) test edilebilir.
        home: pushed
            ? _MenuStub(
                screen: EnglishScreen(logic: logic, showCountdown: countdown),
              )
            : EnglishScreen(logic: logic, showCountdown: countdown),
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

/// Şu anki soruda [correct] ise doğru, değilse yanlış şıkka dokunur.
Future<void> _tapAnswer(
  WidgetTester tester,
  EnglishLogic logic, {
  required bool correct,
}) async {
  final q = logic.currentQuestion;
  final index = correct ? q.correctIndex : (q.correctIndex + 1) % 4;
  await tester.tap(find.text(q.options[index]));
  await tester.pump();
}

/// Geri bildirim beklemesini geçirip sonraki soruya ilerletir.
Future<void> _waitNext(WidgetTester tester) async {
  await tester.pump(EnglishScreen.feedbackDelay);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('ilk soru, kelime, kategori ve dört şık görünür', (tester) async {
    final logic = EnglishLogic(random: Random(1));
    await _pumpScreen(tester, logic);

    final q = logic.currentQuestion;
    expect(find.text('Soru 1 / 10'), findsOneWidget);
    expect(find.text('SKOR 0'), findsOneWidget);
    expect(find.text(q.word.turkish), findsOneWidget);
    expect(find.text(q.word.category.label), findsOneWidget);
    for (final option in q.options) {
      expect(find.text(option), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Kalan süre'), findsOneWidget);
  });

  testWidgets('doğru cevap yeşil işaret, puan ve titreşim verir', (
    tester,
  ) async {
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
    final logic = EnglishLogic(random: Random(2));
    await _pumpScreen(tester, logic);

    await _tapAnswer(tester, logic, correct: true);

    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text('SKOR 10'), findsOneWidget);
    expect(haptics, hasLength(1));

    await _waitNext(tester);
    expect(find.text('Soru 2 / 10'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
  });

  testWidgets('yanlış cevap kırmızı işaret verir, doğru şık gösterilir', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(3));
    await _pumpScreen(tester, logic);

    await _tapAnswer(tester, logic, correct: false);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
    expect(logic.isCorrect, isFalse);
    expect(find.text('SKOR 0'), findsOneWidget);
    await _waitNext(tester);
    expect(find.text('Soru 2 / 10'), findsOneWidget);
  });

  testWidgets('geri bildirim sırasında ikinci dokunuş yok sayılır', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(4));
    await _pumpScreen(tester, logic);

    await _tapAnswer(tester, logic, correct: true);
    final q = logic.currentQuestion;
    await tester.tap(find.text(q.options[(q.correctIndex + 1) % 4]));
    await tester.pump();

    expect(logic.isCorrect, isTrue);
    expect(logic.score, 10);
    await _waitNext(tester);
  });

  testWidgets('süre dolunca soru yanlış sayılır ve geçilir', (tester) async {
    final logic = EnglishLogic(random: Random(5));
    await _pumpScreen(tester, logic);

    // Zamanlayıcı ilk karede başlar; süreyi tamamen doldurmak için bir kare
    // daha ilerletilir.
    await tester.pump(EnglishLogic.questionTime);
    await tester.pump(const Duration(milliseconds: 50));

    expect(logic.isTimedOut, isTrue);
    expect(logic.mistakes, hasLength(1));
    await _waitNext(tester);
    expect(find.text('Soru 2 / 10'), findsOneWidget);
    expect(logic.isTimedOut, isFalse);
  });

  testWidgets('üç art arda doğruda combo rozeti çıkar', (tester) async {
    final logic = EnglishLogic(random: Random(6));
    await _pumpScreen(tester, logic);

    for (var i = 0; i < 3; i++) {
      await _tapAnswer(tester, logic, correct: true);
      await _waitNext(tester);
    }

    expect(find.text('🔥 x2'), findsOneWidget);
    expect(find.text('SKOR 40'), findsOneWidget);
  });

  testWidgets('oyun sonunda skor bir kez kaydedilir, oyun sonu açılır', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(7));
    final repository = await _pumpScreen(tester, logic);
    final wrongWord = logic.questions.first.word;

    for (var i = 0; i < 10; i++) {
      await _tapAnswer(tester, logic, correct: i != 0);
      await _waitNext(tester);
    }
    await _waitGameOver(tester);

    expect(logic.isFinished, isTrue);
    expect(find.byType(GameOverDialog), findsOneWidget);
    expect(find.text('Yeni Rekor! 🎉'), findsOneWidget);
    expect(find.text('${logic.score}'), findsOneWidget);
    expect(find.text('9/10'), findsOneWidget);
    expect(find.text('En uzun seri'), findsOneWidget);
    // Yanlış bilinen kelime doğru karşılığıyla tekrar edilir.
    expect(find.text('Tekrar et'), findsOneWidget);
    expect(find.text(wrongWord.turkish), findsOneWidget);
    expect(find.text(wrongWord.english), findsOneWidget);
    expect(find.text('Hepsi doğru, harika! 🎉'), findsNothing);
    expect(repository.saved, hasLength(1));
    expect(repository.saved.single.gameId, GameId.english.key);
    expect(repository.saved.single.score, logic.score);

    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GameOverDialog), findsNothing);
    expect(find.text('Soru 1 / 10'), findsOneWidget);
    expect(logic.score, 0);
    expect(repository.saved, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('oyun sonunda "Ana Menü" ekranı kapatır', (tester) async {
    final logic = EnglishLogic(random: Random(8));
    await _pumpScreen(tester, logic, pushed: true);

    for (var i = 0; i < 10; i++) {
      await _tapAnswer(tester, logic, correct: true);
      await _waitNext(tester);
    }
    await _waitGameOver(tester);
    expect(find.text('10/10'), findsOneWidget);
    expect(find.text('Hepsi doğru, harika! 🎉'), findsOneWidget);
    expect(find.text('Tekrar et'), findsNothing);

    await tester.tap(find.text('Ana Menü'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(EnglishScreen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
  });

  testWidgets('geri sayım bitene kadar soru süresi işlemez (FG-3)', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(11));
    await _pumpScreen(tester, logic, countdown: true);

    expect(find.text('3'), findsOneWidget);
    // Geri sayım (~3.2 sn) bitince süre yeni başlar; toplam geçen süre soru
    // süresini aşsa da soru zaman aşımına uğramaz.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(EnglishLogic.questionTime - const Duration(seconds: 2));
    expect(find.text(CountdownOverlay.startLabel), findsNothing);
    expect(logic.isTimedOut, isFalse);

    await _tapAnswer(tester, logic, correct: true);
    expect(logic.score, 10);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duraklatınca süre durur, devam edince kaldığı yerden sürer', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(12));
    await _pumpScreen(tester, logic);
    await tester.pump(const Duration(seconds: 2));

    await _tapPause(tester);
    expect(find.text('Oyun Duraklatıldı'), findsOneWidget);
    await tester.pump(EnglishLogic.questionTime * 2);
    expect(logic.isTimedOut, isFalse);

    await _choose(tester, 'Devam Et');
    expect(find.text('Oyun Duraklatıldı'), findsNothing);
    await tester.pump(EnglishLogic.questionTime);
    await tester.pump(const Duration(milliseconds: 50));
    expect(logic.isTimedOut, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('geri bildirimde duraklatınca sonraki soruya geçilmez', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(13));
    await _pumpScreen(tester, logic);
    await _tapAnswer(tester, logic, correct: true);

    await _tapPause(tester);
    await tester.pump(EnglishScreen.feedbackDelay * 3);
    expect(logic.questionIndex, 0);

    await _choose(tester, 'Devam Et');
    await _waitNext(tester);
    expect(logic.questionIndex, 1);
    expect(find.text('Soru 2 / 10'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duraklat → yeniden başlat ilk soruya döner', (tester) async {
    final logic = EnglishLogic(random: Random(14));
    final repository = await _pumpScreen(tester, logic);
    await _tapAnswer(tester, logic, correct: true);
    await _waitNext(tester);

    await _tapPause(tester);
    await _choose(tester, 'Yeniden Başlat');

    expect(find.text('Soru 1 / 10'), findsOneWidget);
    expect(logic.score, 0);
    expect(repository.saved, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('duraklat → ana menüye dön ekranı kapatır, skor kaydedilmez', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(15));
    final repository = await _pumpScreen(tester, logic, pushed: true);

    await _tapPause(tester);
    await _choose(tester, 'Ana Menüye Dön');
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(EnglishScreen), findsNothing);
    expect(find.text('menü'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('geri tuşu ve arka plana geçiş oyunu duraklatır (FG-5)', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(16));
    await _pumpScreen(tester, logic, pushed: true);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(EnglishScreen), findsOneWidget);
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

  testWidgets('kategori verilirse yalnızca o kategoriden sorulur', (
    tester,
  ) async {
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
          home: const EnglishScreen(
            category: WordCategory.colors,
            showCountdown: false,
          ),
        ),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump();

    expect(find.text(WordCategory.colors.label), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ekran kapanınca zamanlayıcılar serbest bırakılır (FOG-3)', (
    tester,
  ) async {
    final logic = EnglishLogic(random: Random(9));
    await _pumpScreen(tester, logic);
    await _tapAnswer(tester, logic, correct: true);

    // Bekleyen geçiş Timer'ı iptal edilmezse test "Timer is still pending"
    // hatasıyla düşer.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(EnglishScreen.feedbackDelay);
    expect(logic.questionIndex, 0);
  });

  testWidgets('koyu temada küçük ekranda taşma olmadan çizilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final logic = EnglishLogic(random: Random(10));
    await _pumpScreen(tester, logic, theme: AppTheme.dark);
    await _tapAnswer(tester, logic, correct: false);
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('çok yanlışta oyun sonu küçük ekranda taşmaz, liste kayar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final logic = EnglishLogic(random: Random(17));
    await _pumpScreen(tester, logic, theme: AppTheme.dark);
    for (var i = 0; i < 10; i++) {
      await _tapAnswer(tester, logic, correct: false);
      await _waitNext(tester);
    }
    await _waitGameOver(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('0/10'), findsOneWidget);
    final last = find.text(logic.mistakes.last.english);
    await tester.scrollUntilVisible(last, 100);
    expect(last, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
