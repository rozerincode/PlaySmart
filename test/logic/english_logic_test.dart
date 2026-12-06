import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/data/words.dart';
import 'package:playsmart/logic/english_logic.dart';
import 'package:playsmart/models/word_pair.dart';

/// Şu anki soruyu doğru cevaplar.
bool? _answerCorrect(EnglishLogic logic) =>
    logic.answer(logic.currentQuestion.correctIndex);

/// Şu anki soruyu yanlış cevaplar.
bool? _answerWrong(EnglishLogic logic) =>
    logic.answer((logic.currentQuestion.correctIndex + 1) % 4);

void main() {
  group('kelime havuzu (data/words.dart)', () {
    test('100+ kelime ve her kategoride en az 20 kelime var', () {
      expect(words.length, greaterThanOrEqualTo(100));
      for (final category in WordCategory.values) {
        expect(
          words.where((w) => w.category == category).length,
          greaterThanOrEqualTo(20),
          reason: category.label,
        );
      }
    });

    test('Türkçe ve İngilizce kelimeler benzersiz', () {
      expect(words.map((w) => w.turkish).toSet().length, words.length);
      expect(words.map((w) => w.english).toSet().length, words.length);
    });

    test('kelimeler boş değil, küçük harfli ve boşluksuz', () {
      for (final w in words) {
        expect(w.turkish.trim(), isNotEmpty);
        expect(w.english, matches(RegExp(r'^[a-z]+$')), reason: '$w');
        expect(w.turkish, w.turkish.toLowerCase(), reason: '$w');
      }
    });

    test('her kelimenin elle çizim görseli var', () {
      for (final w in words) {
        expect(File(w.imageAsset).existsSync(), isTrue, reason: '$w');
      }
      // Havuzda olmayan, unutulmuş görsel de kalmasın.
      final files = Directory('assets/images/words').listSync().length;
      expect(files, words.length);
    });
  });

  group('EnglishLogic — soru üretimi', () {
    test('varsayılan 10 soru, hepsi farklı kelime', () {
      final logic = EnglishLogic(random: Random(1));
      expect(logic.questions, hasLength(10));
      expect(logic.questions.map((q) => q.word).toSet(), hasLength(10));
    });

    test('her soruda 4 benzersiz şık ve doğru cevap şıklarda', () {
      for (var seed = 0; seed < 20; seed++) {
        final logic = EnglishLogic(random: Random(seed));
        for (final q in logic.questions) {
          expect(q.options, hasLength(EnglishLogic.optionCount));
          expect(q.options.toSet(), hasLength(EnglishLogic.optionCount));
          expect(q.answer, q.word.english);
        }
      }
    });

    test('anlamca yakın renkler aynı soruda şık olarak çıkmaz', () {
      for (var seed = 0; seed < 200; seed++) {
        final logic = EnglishLogic(
          random: Random(seed),
          category: WordCategory.colors,
        );
        for (final q in logic.questions) {
          final excluded = EnglishLogic.confusableWith(q.answer);
          expect(
            q.options.where(excluded.contains),
            isEmpty,
            reason: '${q.word.turkish} sorusunda yakın anlamlı şık var',
          );
        }
      }
    });

    test('yakın anlam grupları kelime listesinde var ve kendini dışlamaz', () {
      final english = {for (final w in words) w.english};
      for (final group in EnglishLogic.confusableGroups) {
        expect(english.containsAll(group), isTrue, reason: '$group');
      }
      expect(EnglishLogic.confusableWith('scarlet'), {'red'});
      expect(EnglishLogic.confusableWith('purple'), {'violet', 'lilac'});
      expect(EnglishLogic.confusableWith('blue'), isEmpty);
    });

    test('yanlış şıklar aynı kategoriden seçilir', () {
      final logic = EnglishLogic(random: Random(3));
      final categoryOf = {for (final w in words) w.english: w.category};
      for (final q in logic.questions) {
        for (final option in q.options) {
          expect(categoryOf[option], q.word.category);
        }
      }
    });

    test('kategori yetersizse diğer kategorilerden tamamlanır', () {
      const pool = [
        WordPair(
          turkish: 'kedi',
          english: 'cat',
          category: WordCategory.animals,
        ),
        WordPair(
          turkish: 'köpek',
          english: 'dog',
          category: WordCategory.animals,
        ),
        WordPair(
          turkish: 'kırmızı',
          english: 'red',
          category: WordCategory.colors,
        ),
        WordPair(
          turkish: 'mavi',
          english: 'blue',
          category: WordCategory.colors,
        ),
      ];
      final logic = EnglishLogic(
        random: Random(0),
        pool: pool,
        questionCount: 4,
      );
      for (final q in logic.questions) {
        expect(q.options.toSet(), {'cat', 'dog', 'red', 'blue'});
      }
    });

    test('doğru şıkkın yeri karışır (hep aynı sırada değil)', () {
      final logic = EnglishLogic(random: Random(7));
      final positions = logic.questions.map((q) => q.correctIndex).toSet();
      expect(positions.length, greaterThan(1));
    });

    test('aynı tohum aynı soruları üretir', () {
      final a = EnglishLogic(random: Random(42));
      final b = EnglishLogic(random: Random(42));
      expect(
        a.questions.map((q) => q.options),
        b.questions.map((q) => q.options),
      );
    });

    test('kategori seçilirse yalnızca o kategoriden sorulur', () {
      final logic = EnglishLogic(
        random: Random(5),
        category: WordCategory.colors,
      );
      expect(
        logic.questions.every((q) => q.word.category == WordCategory.colors),
        isTrue,
      );
    });

    test('yetersiz havuz ArgumentError fırlatır', () {
      expect(
        () => EnglishLogic(pool: words.take(5).toList()),
        throwsArgumentError,
      );
      const sameEnglish = [
        WordPair(turkish: 'a', english: 'x', category: WordCategory.verbs),
        WordPair(turkish: 'b', english: 'x', category: WordCategory.verbs),
        WordPair(turkish: 'c', english: 'y', category: WordCategory.verbs),
        WordPair(turkish: 'd', english: 'z', category: WordCategory.verbs),
      ];
      expect(
        () => EnglishLogic(pool: sameEnglish, questionCount: 2),
        throwsArgumentError,
      );
    });
  });

  group('EnglishLogic — cevaplama ve puan', () {
    late EnglishLogic logic;
    setUp(() => logic = EnglishLogic(random: Random(11)));

    test('başlangıç durumu', () {
      expect(logic.questionIndex, 0);
      expect(logic.score, 0);
      expect(logic.isAnswered, isFalse);
      expect(logic.isCorrect, isNull);
      expect(logic.isFinished, isFalse);
      expect(logic.progress, 0);
    });

    test('doğru cevap puan verir ve durumu günceller', () {
      expect(_answerCorrect(logic), isTrue);
      expect(logic.isAnswered, isTrue);
      expect(logic.isCorrect, isTrue);
      expect(logic.score, EnglishLogic.basePoints);
      expect(logic.lastPoints, EnglishLogic.basePoints);
      expect(logic.correctCount, 1);
      expect(logic.streak, 1);
      expect(logic.progress, closeTo(0.1, 1e-9));
    });

    test('yanlış cevap puan vermez, seriyi sıfırlar ve hatalara eklenir', () {
      _answerCorrect(logic);
      logic.next();
      final word = logic.currentQuestion.word;
      expect(_answerWrong(logic), isFalse);
      expect(logic.isCorrect, isFalse);
      expect(logic.score, EnglishLogic.basePoints);
      expect(logic.lastPoints, 0);
      expect(logic.streak, 0);
      expect(logic.mistakes, [word]);
    });

    test('aynı soruya ikinci cevap yok sayılır (çift dokunma)', () {
      _answerCorrect(logic);
      expect(_answerWrong(logic), isNull);
      expect(logic.isCorrect, isTrue);
      expect(logic.score, EnglishLogic.basePoints);
    });

    test('geçersiz şık indeksi RangeError fırlatır', () {
      expect(() => logic.answer(4), throwsRangeError);
      expect(() => logic.answer(-1), throwsRangeError);
    });

    test('combo: art arda doğrular x2 ve x3 kazandırır (FG-10)', () {
      final gained = <int>[];
      for (var i = 0; i < 10; i++) {
        _answerCorrect(logic);
        gained.add(logic.lastPoints);
        logic.next();
      }
      expect(gained, [10, 10, 20, 20, 20, 30, 30, 30, 30, 30]);
      expect(logic.score, 230);
      expect(logic.bestStreak, 10);
    });

    test('yanlış cevap sonrası çarpan x1\'e döner', () {
      for (var i = 0; i < 3; i++) {
        _answerCorrect(logic);
        logic.next();
      }
      expect(logic.multiplier, 2);
      _answerWrong(logic);
      expect(logic.multiplier, 1);
      logic.next();
      _answerCorrect(logic);
      expect(logic.lastPoints, EnglishLogic.basePoints);
      expect(logic.bestStreak, 3);
    });
  });

  group('EnglishLogic — süre', () {
    late EnglishLogic logic;
    setUp(() => logic = EnglishLogic(random: Random(13)));

    test('soru süresi 12 saniye', () {
      expect(EnglishLogic.questionTime, const Duration(seconds: 12));
    });

    test('süre dolunca yanlış sayılır ve seri sıfırlanır', () {
      _answerCorrect(logic);
      logic.next();
      final word = logic.currentQuestion.word;
      logic.timeUp();
      expect(logic.isTimedOut, isTrue);
      expect(logic.isAnswered, isTrue);
      expect(logic.isCorrect, isFalse);
      expect(logic.selectedIndex, isNull);
      expect(logic.streak, 0);
      expect(logic.lastPoints, 0);
      expect(logic.mistakes, [word]);
    });

    test('süre dolduktan sonra cevap yok sayılır', () {
      logic.timeUp();
      expect(_answerCorrect(logic), isNull);
      expect(logic.score, 0);
    });

    test('cevaplanmış soruda timeUp etkisizdir', () {
      _answerCorrect(logic);
      logic.timeUp();
      expect(logic.isTimedOut, isFalse);
      expect(logic.isCorrect, isTrue);
      expect(logic.mistakes, isEmpty);
    });

    test('next ve restart süre durumunu temizler', () {
      logic
        ..timeUp()
        ..next();
      expect(logic.isTimedOut, isFalse);
      expect(logic.isAnswered, isFalse);
      logic
        ..timeUp()
        ..restart();
      expect(logic.isTimedOut, isFalse);
    });
  });

  group('EnglishLogic — akış', () {
    test('cevaplanmadan next çağrılırsa ilerlemez', () {
      final logic = EnglishLogic(random: Random(2))..next();
      expect(logic.questionIndex, 0);
    });

    test('10 sorudan sonra oyun biter', () {
      final logic = EnglishLogic(random: Random(2));
      for (var i = 0; i < 10; i++) {
        expect(logic.isFinished, isFalse);
        expect(logic.isLastQuestion, i == 9);
        _answerWrong(logic);
        logic.next();
      }
      expect(logic.isFinished, isTrue);
      expect(logic.progress, 1);
      expect(logic.score, 0);
      expect(logic.mistakes, hasLength(10));
      expect(_answerCorrect(logic), isNull);
    });

    test('next yeni soruda seçimi temizler', () {
      final logic = EnglishLogic(random: Random(2));
      _answerCorrect(logic);
      logic.next();
      expect(logic.questionIndex, 1);
      expect(logic.selectedIndex, isNull);
      expect(logic.lastPoints, 0);
    });

    test('restart her şeyi sıfırlar', () {
      final logic = EnglishLogic(random: Random(2));
      for (var i = 0; i < 10; i++) {
        _answerCorrect(logic);
        logic.next();
      }
      logic.restart();
      expect(logic.isFinished, isFalse);
      expect(logic.questionIndex, 0);
      expect(logic.score, 0);
      expect(logic.correctCount, 0);
      expect(logic.bestStreak, 0);
      expect(logic.mistakes, isEmpty);
      expect(logic.questions, hasLength(10));
    });

    test('durum değişiminde dinleyiciler bilgilendirilir', () {
      final logic = EnglishLogic(random: Random(2));
      var calls = 0;
      logic.addListener(() => calls++);
      _answerCorrect(logic);
      _answerCorrect(logic); // yok sayılır, bildirim yok
      logic
        ..next()
        ..restart();
      expect(calls, 3);
    });
  });
}
