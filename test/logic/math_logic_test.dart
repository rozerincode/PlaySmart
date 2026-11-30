import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/logic/combo_counter.dart';
import 'package:playsmart/logic/math_logic.dart';

/// Şu anki soruyu doğru ya da yanlış cevaplar.
bool? _answer(MathLogic logic, {required bool correct}) {
  final q = logic.currentQuestion;
  return logic.answer(
    correct ? q.correctIndex : (q.correctIndex + 1) % MathLogic.optionCount,
  );
}

/// Şu anki soruyu cevaplayıp sonraki soruya geçer.
void _answerAndNext(MathLogic logic, {required bool correct}) {
  _answer(logic, correct: correct);
  logic.next();
}

void main() {
  group('MathOperation', () {
    test('işlemleri doğru uygular', () {
      expect(MathOperation.add.apply(12, 7), 19);
      expect(MathOperation.subtract.apply(12, 7), 5);
      expect(MathOperation.multiply.apply(12, 7), 84);
      expect(MathOperation.divide.apply(84, 7), 12);
    });

    test('simgeler matematik karakterleridir', () {
      expect(MathOperation.values.map((o) => o.symbol), ['+', '−', '×', '÷']);
    });
  });

  group('MathDifficulty', () {
    test('Türkçe etiketler', () {
      expect(MathDifficulty.values.map((d) => d.label), [
        'Kolay',
        'Orta',
        'Zor',
      ]);
    });

    test('bölme yalnızca zor seviyede', () {
      expect(
        MathDifficulty.easy.operations,
        isNot(contains(MathOperation.divide)),
      );
      expect(
        MathDifficulty.medium.operations,
        isNot(contains(MathOperation.divide)),
      );
      expect(MathDifficulty.hard.operations, contains(MathOperation.divide));
    });

    test('zorluk arttıkça sayılar ve taban puan büyür', () {
      for (var i = 1; i < MathDifficulty.values.length; i++) {
        final easier = MathDifficulty.values[i - 1];
        final harder = MathDifficulty.values[i];
        expect(harder.addRange.$2, greaterThan(easier.addRange.$2));
        expect(harder.multiplyRange.$2, greaterThan(easier.multiplyRange.$2));
        expect(harder.basePoints, greaterThan(easier.basePoints));
      }
    });
  });

  group('soru üretimi', () {
    for (final difficulty in MathDifficulty.values) {
      test('${difficulty.label}: işlem, aralık ve şıklar kurallara uyar', () {
        final logic = MathLogic(random: Random(7), difficulty: difficulty);
        final (addMin, addMax) = difficulty.addRange;
        final (mulMin, mulMax) = difficulty.multiplyRange;
        final seen = <MathOperation>{};

        for (var i = 0; i < 500; i++) {
          final q = logic.generateQuestion();
          seen.add(q.operation);
          expect(difficulty.operations, contains(q.operation));
          expect(q.answer, q.operation.apply(q.left, q.right), reason: '$q');

          switch (q.operation) {
            case MathOperation.add:
              expect(q.left, inInclusiveRange(addMin, addMax));
              expect(q.right, inInclusiveRange(addMin, addMax));
            case MathOperation.subtract:
              expect(q.left, inInclusiveRange(addMin, addMax));
              expect(q.right, inInclusiveRange(addMin, addMax));
              expect(q.answer, greaterThanOrEqualTo(0), reason: '$q');
            case MathOperation.multiply:
              expect(q.left, inInclusiveRange(mulMin, mulMax));
              expect(q.right, inInclusiveRange(mulMin, mulMax));
            case MathOperation.divide:
              // Tam bölünür; bölen ve bölüm çarpım aralığındadır.
              expect(q.left % q.right, 0, reason: '$q');
              expect(q.right, inInclusiveRange(mulMin, mulMax));
              expect(q.answer, inInclusiveRange(mulMin, mulMax));
          }

          expect(q.options, hasLength(MathLogic.optionCount));
          expect(q.options.toSet(), hasLength(MathLogic.optionCount));
          expect(q.options[q.correctIndex], q.answer);
          expect(q.options.where((o) => o == q.answer), hasLength(1));
          for (final option in q.options) {
            expect(option, greaterThanOrEqualTo(0), reason: '$q');
            // Çeldiriciler doğru cevaba yakındır.
            expect(
              (option - q.answer).abs(),
              lessThanOrEqualTo(max(10, max(q.left, q.right))),
              reason: '$q',
            );
          }
        }
        expect(seen, difficulty.operations.toSet());
      });
    }

    test('doğru cevabın yeri karışıktır', () {
      final logic = MathLogic(random: Random(3));
      final positions = {
        for (var i = 0; i < 200; i++) logic.generateQuestion().correctIndex,
      };
      expect(positions, {0, 1, 2, 3});
    });

    test('aynı tohum aynı soru dizisini üretir', () {
      final a = MathLogic(random: Random(42), difficulty: MathDifficulty.hard);
      final b = MathLogic(random: Random(42), difficulty: MathDifficulty.hard);
      for (var i = 0; i < 20; i++) {
        expect(a.currentQuestion.expression, b.currentQuestion.expression);
        expect(a.currentQuestion.options, b.currentQuestion.options);
        _answerAndNext(a, correct: true);
        _answerAndNext(b, correct: true);
      }
    });

    test('aynı işlem art arda sorulmaz', () {
      final logic = MathLogic(
        random: Random(5),
        difficulty: MathDifficulty.easy,
      );
      for (var i = 0; i < 300; i++) {
        final previous = logic.currentQuestion;
        _answerAndNext(logic, correct: true);
        expect(logic.currentQuestion.sameExpression(previous), isFalse);
      }
    });

    test('ifade metni işlem simgesini içerir', () {
      const q = MathQuestion(
        left: 12,
        operation: MathOperation.multiply,
        right: 7,
        options: [84, 78, 86, 96],
        correctIndex: 0,
      );
      expect(q.expression, '12 × 7');
      expect(q.answer, 84);
    });
  });

  group('başlangıç', () {
    test('varsayılan durum', () {
      final logic = MathLogic(random: Random(1));
      expect(logic.difficulty, MathDifficulty.medium);
      expect(logic.lives, MathLogic.maxLives);
      expect(logic.score, 0);
      expect(logic.questionNumber, 1);
      expect(logic.remaining, MathLogic.questionTime);
      expect(logic.timeFraction, 1.0);
      expect(logic.isAnswered, isFalse);
      expect(logic.isCorrect, isNull);
      expect(logic.lastEvent, isNull);
      expect(logic.isFinished, isFalse);
      expect(logic.averageAnswerTime, isNull);
      expect(logic.accuracy, 0);
    });

    test('rapordaki değerler: 10 sn ve 3 can', () {
      expect(MathLogic.questionTime, const Duration(seconds: 10));
      expect(MathLogic.maxLives, 3);
      expect(MathLogic.optionCount, 4);
    });
  });

  group('cevaplama ve puan', () {
    test('doğru cevap taban puan + kalan saniye kadar puan verir', () {
      final logic = MathLogic(random: Random(1));
      logic.tick(const Duration(milliseconds: 3200));

      expect(_answer(logic, correct: true), isTrue);
      // 6,8 sn kaldı → ekranda "7" → 7 bonus; orta taban 10.
      expect(logic.lastPoints, 17);
      expect(logic.score, 17);
      expect(logic.correctCount, 1);
      expect(logic.isCorrect, isTrue);
      expect(logic.lives, MathLogic.maxLives);
    });

    test('taban puan zorluğa göre değişir', () {
      for (final difficulty in MathDifficulty.values) {
        final logic = MathLogic(random: Random(2), difficulty: difficulty);
        logic.tick(MathLogic.questionTime - const Duration(milliseconds: 1));
        _answer(logic, correct: true);
        // Son milisaniyede ekranda "1" görünür → bonus 1.
        expect(logic.lastPoints, difficulty.basePoints + 1);
      }
    });

    test('Figma örneği: x2 combo ve 7 sn kala orta seviyede +34', () {
      final logic = MathLogic(random: Random(4));
      _answerAndNext(logic, correct: true);
      _answerAndNext(logic, correct: true);
      logic.tick(const Duration(seconds: 3));
      _answer(logic, correct: true);
      expect(logic.multiplier, 2);
      expect(logic.lastPoints, 34);
    });

    test('combo çarpanı 3. doğruda x2, 6. doğruda x3 olur', () {
      final logic = MathLogic(random: Random(5));
      final full = MathDifficulty.medium.basePoints + 10;
      final points = <int>[];
      for (var i = 0; i < 7; i++) {
        _answer(logic, correct: true);
        points.add(logic.lastPoints);
        logic.next();
      }
      expect(points, [
        full,
        full,
        full * 2,
        full * 2,
        full * 2,
        full * 3,
        full * 3,
      ]);
      expect(logic.streak, 7);
      expect(logic.bestStreak, 7);
      expect(logic.multiplier, ComboCounter.multiplierFor(7));
    });

    test('yanlış cevap bir can götürür ve combo\'yu sıfırlar', () {
      final logic = MathLogic(random: Random(6));
      for (var i = 0; i < 4; i++) {
        _answerAndNext(logic, correct: true);
      }
      expect(logic.multiplier, 2);
      final scoreBefore = logic.score;

      expect(_answer(logic, correct: false), isFalse);
      expect(logic.lives, MathLogic.maxLives - 1);
      expect(logic.streak, 0);
      expect(logic.multiplier, 1);
      expect(logic.bestStreak, 4);
      expect(logic.lastPoints, 0);
      expect(logic.score, scoreBefore);
      expect(logic.isCorrect, isFalse);
    });

    test('ikinci dokunuş yok sayılır', () {
      final logic = MathLogic(random: Random(7));
      _answer(logic, correct: true);
      final score = logic.score;
      expect(_answer(logic, correct: false), isNull);
      expect(logic.score, score);
      expect(logic.lives, MathLogic.maxLives);
      expect(logic.answeredCount, 1);
    });

    test('geçersiz şık RangeError fırlatır', () {
      final logic = MathLogic(random: Random(8));
      expect(() => logic.answer(4), throwsRangeError);
      expect(() => logic.answer(-1), throwsRangeError);
    });
  });

  group('cevap olayı', () {
    test('doğru cevapta puan ve çarpanla olay üretilir', () {
      final logic = MathLogic(random: Random(9));
      _answer(logic, correct: true);
      final event = logic.lastEvent!;
      expect(event.isCorrect, isTrue);
      expect(event.isTimeout, isFalse);
      expect(event.points, logic.lastPoints);
      expect(event.multiplier, 1);
      expect(event.livesLeft, MathLogic.maxLives);
    });

    test('yanlış cevapta ve süre dolmasında olay kalan canı verir', () {
      final logic = MathLogic(random: Random(10));
      _answer(logic, correct: false);
      final wrong = logic.lastEvent!;
      expect(wrong.isCorrect, isFalse);
      expect(wrong.isTimeout, isFalse);
      expect(wrong.points, 0);
      expect(wrong.livesLeft, 2);
      logic.next();

      logic.timeUp();
      final timeout = logic.lastEvent!;
      expect(timeout.isTimeout, isTrue);
      expect(timeout.isCorrect, isFalse);
      expect(timeout.livesLeft, 1);
      expect(timeout.id, greaterThan(wrong.id));
    });

    test('yeni soruya geçince olay korunur, yeniden başlatınca silinir', () {
      final logic = MathLogic(random: Random(11));
      _answerAndNext(logic, correct: true);
      expect(logic.lastEvent, isNotNull);
      logic.restart();
      expect(logic.lastEvent, isNull);
    });
  });

  group('soru süresi', () {
    test('kalan saniye yukarı yuvarlanır', () {
      final logic = MathLogic(random: Random(27));
      expect(logic.remainingSeconds, 10);
      logic.tick(const Duration(milliseconds: 800));
      expect(logic.remainingSeconds, 10);
      logic.tick(const Duration(milliseconds: 200));
      expect(logic.remainingSeconds, 9);
      logic.tick(const Duration(milliseconds: 8600));
      expect(logic.remainingSeconds, 1);
      logic.tick(const Duration(seconds: 1));
      expect(logic.remainingSeconds, 0);
    });

    test('tick kalan süreyi azaltır ve süre değerini bildirir', () {
      final logic = MathLogic(random: Random(12));
      var timeChanges = 0;
      var stateChanges = 0;
      logic.remainingListenable.addListener(() => timeChanges++);
      logic.addListener(() => stateChanges++);

      logic.tick(const Duration(milliseconds: 2500));
      expect(logic.remaining, const Duration(milliseconds: 7500));
      expect(logic.timeFraction, closeTo(0.75, 1e-9));
      expect(timeChanges, 1);
      // Her karede tüm ekran yeniden çizilmesin.
      expect(stateChanges, 0);
    });

    test('süre dolunca soru yanlış sayılır, bir can gider', () {
      final logic = MathLogic(random: Random(13));
      _answerAndNext(logic, correct: true);
      _answerAndNext(logic, correct: true);
      _answerAndNext(logic, correct: true);
      expect(logic.multiplier, 2);
      var stateChanges = 0;
      logic.addListener(() => stateChanges++);

      logic.tick(const Duration(seconds: 6));
      expect(logic.isTimedOut, isFalse);
      logic.tick(const Duration(seconds: 5));

      expect(logic.isTimedOut, isTrue);
      expect(logic.isAnswered, isTrue);
      expect(logic.isCorrect, isFalse);
      expect(logic.selectedIndex, isNull);
      expect(logic.remaining, Duration.zero);
      expect(logic.lives, MathLogic.maxLives - 1);
      expect(logic.multiplier, 1);
      expect(stateChanges, 1);
    });

    test('tam süre kadar tick süreyi doldurur', () {
      final logic = MathLogic(random: Random(14));
      logic.tick(MathLogic.questionTime);
      expect(logic.isTimedOut, isTrue);
    });

    test('cevaplandıktan sonra süre işlemez', () {
      final logic = MathLogic(random: Random(15));
      logic.tick(const Duration(seconds: 4));
      _answer(logic, correct: true);
      logic.tick(const Duration(seconds: 20));
      expect(logic.remaining, const Duration(seconds: 6));
      expect(logic.isTimedOut, isFalse);
      expect(logic.lives, MathLogic.maxLives);
    });

    test('sıfır ya da negatif tick yok sayılır', () {
      final logic = MathLogic(random: Random(16));
      logic.tick(Duration.zero);
      logic.tick(const Duration(seconds: -3));
      expect(logic.remaining, MathLogic.questionTime);
    });

    test('timeUp cevaplanmış soruda bir şey yapmaz', () {
      final logic = MathLogic(random: Random(17));
      _answer(logic, correct: true);
      logic.timeUp();
      expect(logic.isTimedOut, isFalse);
      expect(logic.lives, MathLogic.maxLives);
    });

    test('yeni soruda süre baştan başlar', () {
      final logic = MathLogic(random: Random(18));
      logic.tick(const Duration(seconds: 8));
      _answerAndNext(logic, correct: false);
      expect(logic.remaining, MathLogic.questionTime);
      expect(logic.isAnswered, isFalse);
    });
  });

  group('akış', () {
    test('next cevaplanmamış soruda bir şey yapmaz', () {
      final logic = MathLogic(random: Random(19));
      final question = logic.currentQuestion;
      logic.next();
      expect(logic.questionNumber, 1);
      expect(logic.currentQuestion, same(question));
    });

    test('next sonraki soruya geçer ve soru durumunu sıfırlar', () {
      final logic = MathLogic(random: Random(20));
      _answer(logic, correct: true);
      logic.next();
      expect(logic.questionNumber, 2);
      expect(logic.selectedIndex, isNull);
      expect(logic.isAnswered, isFalse);
      expect(logic.lastPoints, 0);
    });

    test('üç can gidince oyun biter; geri bildirim için next beklenir', () {
      final logic = MathLogic(random: Random(21));
      _answerAndNext(logic, correct: false);
      _answerAndNext(logic, correct: true);
      logic.timeUp();
      logic.next();
      _answer(logic, correct: false);

      expect(logic.lives, 0);
      expect(logic.isOutOfLives, isTrue);
      // Son cevabın rengi gösterilirken oyun henüz bitmemiştir.
      expect(logic.isFinished, isFalse);

      logic.next();
      expect(logic.isFinished, isTrue);
      expect(logic.questionNumber, 4);
      expect(logic.answeredCount, 4);
      expect(logic.correctCount, 1);
    });

    test('oyun bitince cevap, süre ve next etkisizdir', () {
      final logic = MathLogic(random: Random(22));
      for (var i = 0; i < MathLogic.maxLives; i++) {
        _answerAndNext(logic, correct: false);
      }
      expect(logic.isFinished, isTrue);
      final score = logic.score;

      expect(_answer(logic, correct: true), isNull);
      logic.tick(const Duration(seconds: 30));
      logic.timeUp();
      logic.next();
      expect(logic.score, score);
      expect(logic.lives, 0);
      expect(logic.isTimedOut, isFalse);
      expect(logic.isFinished, isTrue);
    });

    test('can sıfırın altına inmez', () {
      final logic = MathLogic(random: Random(23));
      for (var i = 0; i < MathLogic.maxLives + 2; i++) {
        _answerAndNext(logic, correct: false);
      }
      expect(logic.lives, 0);
    });

    test('restart her şeyi sıfırlar, zorluk korunur', () {
      final logic = MathLogic(
        random: Random(24),
        difficulty: MathDifficulty.hard,
      );
      for (var i = 0; i < 4; i++) {
        _answerAndNext(logic, correct: true);
      }
      for (var i = 0; i < MathLogic.maxLives; i++) {
        _answerAndNext(logic, correct: false);
      }
      expect(logic.isFinished, isTrue);
      var notified = 0;
      logic.addListener(() => notified++);

      logic.restart();

      expect(notified, 1);
      expect(logic.difficulty, MathDifficulty.hard);
      expect(logic.isFinished, isFalse);
      expect(logic.score, 0);
      expect(logic.lives, MathLogic.maxLives);
      expect(logic.questionNumber, 1);
      expect(logic.correctCount, 0);
      expect(logic.answeredCount, 0);
      expect(logic.streak, 0);
      expect(logic.bestStreak, 0);
      expect(logic.remaining, MathLogic.questionTime);
      expect(logic.isAnswered, isFalse);
      expect(logic.averageAnswerTime, isNull);
    });
  });

  group('istatistikler', () {
    test('doğruluk, en uzun seri ve ortalama cevap süresi', () {
      final logic = MathLogic(random: Random(25));
      logic.tick(const Duration(seconds: 2));
      _answerAndNext(logic, correct: true);
      logic.tick(const Duration(seconds: 4));
      _answerAndNext(logic, correct: true);
      _answerAndNext(logic, correct: false);
      logic.tick(const Duration(seconds: 3));
      _answerAndNext(logic, correct: true);

      expect(logic.correctCount, 3);
      expect(logic.answeredCount, 4);
      expect(logic.accuracy, 0.75);
      expect(logic.bestStreak, 2);
      expect(logic.streak, 1);
      expect(logic.averageAnswerTime, const Duration(seconds: 3));
    });
  });

  test('dispose sonrası süre dinleyicisi kapatılır', () {
    final logic = MathLogic(random: Random(26));
    final listenable = logic.remainingListenable;
    logic.dispose();
    expect(() => listenable.addListener(() {}), throwsA(anything));
  });
}
