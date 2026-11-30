import 'dart:math';

import 'package:flutter/foundation.dart';

import 'combo_counter.dart';

/// Hızlı Matematik'teki dört işlem.
enum MathOperation {
  /// Toplama.
  add('+'),

  /// Çıkarma (sonuç hiçbir zaman negatif olmaz).
  subtract('−'),

  /// Çarpma.
  multiply('×'),

  /// Bölme (yalnızca zor seviyede; her zaman tam bölünür).
  divide('÷');

  const MathOperation(this.symbol);

  /// Ekranda gösterilen işlem simgesi.
  final String symbol;

  /// İşlemi [left] ve [right] sayılarına uygular.
  ///
  /// Bölmede [right] sıfır olmamalı ve [left]'i tam bölmelidir; soru üretimi
  /// bunu garanti eder.
  int apply(int left, int right) => switch (this) {
    MathOperation.add => left + right,
    MathOperation.subtract => left - right,
    MathOperation.multiply => left * right,
    MathOperation.divide => left ~/ right,
  };
}

/// Hızlı Matematik zorluk seviyeleri (rapor §5.2).
///
/// Seviye, kullanılan işlemleri, sayıların büyüklüğünü ve doğru cevabın
/// taban puanını belirler. Toplama/çıkarma işlenenleri [addRange], çarpma
/// çarpanları ile bölmede bölen ve bölüm [multiplyRange] aralığından seçilir
/// (her iki uç dahil).
enum MathDifficulty {
  /// Küçük sayılarla toplama, çıkarma ve çarpma.
  easy(
    label: 'Kolay',
    description: 'Toplama, çıkarma, çarpma · küçük sayılar',
    basePoints: 5,
    addRange: (1, 10),
    multiplyRange: (2, 5),
    operations: [
      MathOperation.add,
      MathOperation.subtract,
      MathOperation.multiply,
    ],
  ),

  /// İki basamaklı toplama/çıkarma ve çarpım tablosu.
  medium(
    label: 'Orta',
    description: 'Toplama, çıkarma, çarpma · iki basamaklı sayılar',
    basePoints: 10,
    addRange: (10, 50),
    multiplyRange: (2, 10),
    operations: [
      MathOperation.add,
      MathOperation.subtract,
      MathOperation.multiply,
    ],
  ),

  /// Büyük sayılar ve tam bölünen bölme soruları.
  hard(
    label: 'Zor',
    description: 'Dört işlem, bölme dahil · büyük sayılar',
    basePoints: 15,
    addRange: (20, 99),
    multiplyRange: (3, 12),
    operations: MathOperation.values,
  );

  const MathDifficulty({
    required this.label,
    required this.description,
    required this.basePoints,
    required this.addRange,
    required this.multiplyRange,
    required this.operations,
  });

  /// Arayüzde gösterilen Türkçe ad.
  final String label;

  /// Zorluk seçiminde gösterilen kısa açıklama.
  final String description;

  /// Doğru cevabın çarpansız taban puanı (hız bonusu hariç).
  final int basePoints;

  /// Toplama ve çıkarma işlenenlerinin aralığı (en küçük, en büyük).
  final (int, int) addRange;

  /// Çarpma çarpanlarının ve bölmede bölen/bölümün aralığı.
  final (int, int) multiplyRange;

  /// Bu seviyede sorulabilecek işlemler.
  final List<MathOperation> operations;
}

/// Hızlı Matematik'teki tek bir soru, ör. `12 × 7 = ?`.
@immutable
class MathQuestion {
  /// Yeni bir soru oluşturur.
  const MathQuestion({
    required this.left,
    required this.operation,
    required this.right,
    required this.options,
    required this.correctIndex,
  });

  /// Soldaki sayı.
  final int left;

  /// İşlem.
  final MathOperation operation;

  /// Sağdaki sayı.
  final int right;

  /// Karışık sırada dört benzersiz şık.
  final List<int> options;

  /// [options] içinde doğru cevabın sırası.
  final int correctIndex;

  /// Doğru cevap.
  int get answer => options[correctIndex];

  /// Ekranda gösterilen işlem metni, ör. `12 × 7`.
  String get expression => '$left ${operation.symbol} $right';

  /// Aynı işlem mi (şıklar ve sıralama hariç).
  bool sameExpression(MathQuestion other) =>
      other.left == left &&
      other.operation == operation &&
      other.right == right;

  @override
  String toString() => 'MathQuestion($expression = $answer, $options)';
}

/// Bir cevabın ya da süre dolmasının sonucu.
///
/// Arayüz doğru/yanlış animasyonunu, uçan puan yazısını ve titreşimi bu
/// olaya göre oynatır. Her olayın [id] değeri benzersizdir; böylece aynı
/// olay iki kez işlenmez.
@immutable
class MathAnswerEvent {
  /// Yeni bir olay oluşturur.
  const MathAnswerEvent({
    required this.id,
    required this.isCorrect,
    required this.isTimeout,
    required this.points,
    required this.multiplier,
    required this.livesLeft,
  });

  /// Olayı ayırt eden artan sayı.
  final int id;

  /// Cevap doğruysa true.
  final bool isCorrect;

  /// Süre dolduğu için oluştuysa true (bu durumda [isCorrect] false'tur).
  final bool isTimeout;

  /// Kazanılan puan; yanlışta 0.
  final int points;

  /// Puan hesaplanırken kullanılan combo çarpanı (yanlışta 1).
  final int multiplier;

  /// Olaydan sonra kalan can.
  final int livesLeft;
}

/// Hızlı Matematik oyununun kuralları (rapor §5.2).
///
/// - Her soruda bir işlem ve dört şık gösterilir; şıklardan biri doğru,
///   diğer üçü doğru cevaba yakın, negatif olmayan çeldiricilerdir.
/// - İşlemler [MathDifficulty] seviyesine göre üretilir; bölme yalnızca zor
///   seviyededir ve her zaman tam bölünür, çıkarma sonucu negatif olmaz.
/// - Her soru için [questionTime] süre vardır. Oyuncunun [maxLives] canı
///   vardır; yanlış cevap ya da süre dolması bir can götürür ve combo'yu
///   sıfırlar. Can bitince oyun biter; soru sayısı sınırsızdır.
/// - Doğru cevap `(taban puan + kalan saniye) × combo çarpanı` puan
///   getirir; combo [ComboCounter] ile x2/x3 olur (FG-10). Örneğin orta
///   seviyede 7 saniye kala verilen doğru cevap, x2 combo'da
///   `(10 + 7) × 2 = 34` puandır.
///
/// Zamanı arayüz sürer, kalan süreyi mantık tutar: ekran her karede
/// [tick] ile geçen süreyi bildirir; süre bitince soru kendiliğinden
/// "süre doldu" sayılır. Akış: [answer] (ya da süre dolması) → arayüz geri
/// bildirimi gösterir → [next]. Son can da gittiyse [next] oyunu bitirir
/// ([isFinished]).
///
/// Flutter widget'larına bağımlı değildir; testte sabit sonuç için
/// constructor'a tohumlu bir [Random] verilebilir.
class MathLogic extends ChangeNotifier {
  /// [difficulty] seviyesinde yeni bir oyun başlatır.
  MathLogic({Random? random, this.difficulty = MathDifficulty.medium})
    : _random = random ?? Random() {
    _start();
  }

  /// Her soru için verilen süre.
  static const Duration questionTime = Duration(seconds: 10);

  /// Oyun başındaki can sayısı.
  static const int maxLives = 3;

  /// Her sorudaki şık sayısı.
  static const int optionCount = 4;

  /// Aynı işlemin art arda sorulmaması için en fazla yeniden deneme.
  static const int _maxRerolls = 8;

  /// Oyunun zorluk seviyesi.
  final MathDifficulty difficulty;

  final Random _random;
  final ComboCounter _combo = ComboCounter();
  final ValueNotifier<Duration> _remaining = ValueNotifier(questionTime);
  late MathQuestion _question;
  int _questionNumber = 1;
  int _score = 0;
  int _lives = maxLives;
  int _correctCount = 0;
  int _answeredCount = 0;
  int _lastPoints = 0;
  int _eventId = 0;
  Duration _correctTime = Duration.zero;
  int? _selectedIndex;
  bool _timedOut = false;
  bool _finished = false;
  MathAnswerEvent? _lastEvent;

  /// Şu anki soru.
  MathQuestion get currentQuestion => _question;

  /// Şu anki sorunun sırası (1'den başlar).
  int get questionNumber => _questionNumber;

  /// Toplam skor.
  int get score => _score;

  /// Kalan can (0–[maxLives]).
  int get lives => _lives;

  /// Doğru cevap sayısı.
  int get correctCount => _correctCount;

  /// Sonuçlanan soru sayısı (doğru, yanlış ya da süresi dolan).
  int get answeredCount => _answeredCount;

  /// Doğru cevapların sonuçlanan sorulara oranı (0.0–1.0).
  double get accuracy =>
      _answeredCount == 0 ? 0 : _correctCount / _answeredCount;

  /// Doğru cevapların ortalama verilme süresi; doğru cevap yoksa null.
  Duration? get averageAnswerTime =>
      _correctCount == 0 ? null : _correctTime ~/ _correctCount;

  /// Şu anki art arda doğru sayısı.
  int get streak => _combo.streak;

  /// Oyundaki en uzun doğru serisi.
  int get bestStreak => _combo.bestStreak;

  /// Şu anki puan çarpanı (1, 2 ya da 3).
  int get multiplier => _combo.multiplier;

  /// Son doğru cevapla kazanılan puan; yanlışta ve yeni soruda 0.
  int get lastPoints => _lastPoints;

  /// Son cevap ya da süre dolması olayı; yeni oyunda null.
  MathAnswerEvent? get lastEvent => _lastEvent;

  /// Şu anki soruda kalan süre.
  Duration get remaining => _remaining.value;

  /// Kalan süre, yukarı yuvarlanmış tam saniye olarak (10…1; süre dolunca 0).
  ///
  /// Halkadaki sayı ve hız bonusu bu değeri kullanır; böylece oyuncu ekranda
  /// gördüğü saniye kadar bonus alır.
  int get remainingSeconds =>
      (_remaining.value.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
      Duration.microsecondsPerSecond;

  /// Kalan süreyi her karede bildiren dinlenebilir değer.
  ///
  /// Süre çubuğu yalnızca bunu dinler; böylece her karede tüm ekran yeniden
  /// çizilmez ([notifyListeners] yalnızca oyun durumu değişince çağrılır).
  ValueListenable<Duration> get remainingListenable => _remaining;

  /// Kalan sürenin toplam süreye oranı (1.0 = yeni soru, 0.0 = süre doldu).
  double get timeFraction =>
      _remaining.value.inMicroseconds / questionTime.inMicroseconds;

  /// Şu anki soruda seçilen şık; henüz cevaplanmadıysa null.
  int? get selectedIndex => _selectedIndex;

  /// Şu anki sorunun süresi dolduysa true.
  bool get isTimedOut => _timedOut;

  /// Şu anki soru cevaplandıysa ya da süresi dolduysa true.
  bool get isAnswered => _selectedIndex != null || _timedOut;

  /// Şu anki soruya verilen cevap doğruysa true; henüz cevaplanmadıysa null.
  /// Süre dolduysa false.
  bool? get isCorrect =>
      isAnswered ? _selectedIndex == _question.correctIndex : null;

  /// Canlar bittiyse true (geri bildirim gösterilirken de true'dur).
  bool get isOutOfLives => _lives == 0;

  /// Oyun bittiyse true; son can gittikten sonra [next] çağrılınca olur.
  bool get isFinished => _finished;

  /// Şu anki soruyu [optionIndex] şıkkıyla cevaplar.
  ///
  /// Cevap doğruysa true, yanlışsa false döner. Soru zaten cevaplandıysa ya
  /// da oyun bittiyse hiçbir şey değişmez ve null döner (çift dokunmaya
  /// karşı koruma).
  bool? answer(int optionIndex) {
    RangeError.checkValidIndex(optionIndex, _question.options);
    if (_finished || isAnswered) return null;

    _selectedIndex = optionIndex;
    final correct = optionIndex == _question.correctIndex;
    if (correct) {
      _lastPoints = _combo.hit(difficulty.basePoints + remainingSeconds);
      _score += _lastPoints;
      _correctCount++;
      _correctTime += questionTime - _remaining.value;
    } else {
      _registerMiss();
    }
    _answeredCount++;
    _emitEvent(isTimeout: false);
    notifyListeners();
    return correct;
  }

  /// Soru süresinden [elapsed] kadar düşer; süre biterse [timeUp] çağırır.
  ///
  /// Arayüz bunu her karede son kareden beri geçen süreyle çağırır. Soru
  /// cevaplandıysa ya da oyun bittiyse hiçbir şey yapmaz.
  void tick(Duration elapsed) {
    if (_finished || isAnswered || elapsed <= Duration.zero) return;
    final left = _remaining.value - elapsed;
    if (left > Duration.zero) {
      _remaining.value = left;
    } else {
      timeUp();
    }
  }

  /// Şu anki sorunun süresini bitirir; yanlış cevap sayılır ve bir can
  /// gider.
  ///
  /// Soru zaten cevaplandıysa ya da oyun bittiyse hiçbir şey yapmaz.
  void timeUp() {
    if (_finished || isAnswered) return;
    _remaining.value = Duration.zero;
    _timedOut = true;
    _registerMiss();
    _answeredCount++;
    _emitEvent(isTimeout: true);
    notifyListeners();
  }

  void _registerMiss() {
    _lastPoints = 0;
    _combo.miss();
    if (_lives > 0) _lives--;
  }

  void _emitEvent({required bool isTimeout}) {
    _lastEvent = MathAnswerEvent(
      id: ++_eventId,
      isCorrect: !isTimeout && _selectedIndex == _question.correctIndex,
      isTimeout: isTimeout,
      points: _lastPoints,
      multiplier: _lastPoints > 0 ? _combo.multiplier : 1,
      livesLeft: _lives,
    );
  }

  /// Sonraki soruya geçer; can kalmadıysa oyunu bitirir.
  ///
  /// Şu anki soru sonuçlanmadan çağrılırsa hiçbir şey yapmaz.
  void next() {
    if (_finished || !isAnswered) return;
    if (isOutOfLives) {
      _finished = true;
    } else {
      _questionNumber++;
      _newQuestion();
    }
    notifyListeners();
  }

  /// Aynı zorlukta oyunu baştan başlatır.
  void restart() {
    _start();
    notifyListeners();
  }

  @override
  void dispose() {
    _remaining.dispose();
    super.dispose();
  }

  void _start() {
    _combo.reset();
    _questionNumber = 1;
    _score = 0;
    _lives = maxLives;
    _correctCount = 0;
    _answeredCount = 0;
    _correctTime = Duration.zero;
    _finished = false;
    _lastEvent = null;
    _question = generateQuestion();
    _resetQuestionState();
  }

  void _newQuestion() {
    var question = generateQuestion();
    // Aynı işlemi art arda sormamaya çalış.
    for (
      var i = 0;
      i < _maxRerolls && question.sameExpression(_question);
      i++
    ) {
      question = generateQuestion();
    }
    _question = question;
    _resetQuestionState();
  }

  void _resetQuestionState() {
    _selectedIndex = null;
    _timedOut = false;
    _lastPoints = 0;
    _remaining.value = questionTime;
  }

  /// [difficulty] seviyesine uygun rastgele yeni bir soru üretir.
  ///
  /// Oyun durumunu değiştirmez; testlerde soru üretimini doğrulamak için
  /// açıktır.
  @visibleForTesting
  MathQuestion generateQuestion() {
    final operation =
        difficulty.operations[_random.nextInt(difficulty.operations.length)];
    final (addMin, addMax) = difficulty.addRange;
    final (mulMin, mulMax) = difficulty.multiplyRange;
    int pick(int min, int max) => min + _random.nextInt(max - min + 1);

    final (int left, int right) = switch (operation) {
      MathOperation.add => (pick(addMin, addMax), pick(addMin, addMax)),
      MathOperation.subtract => _ordered(
        pick(addMin, addMax),
        pick(addMin, addMax),
      ),
      MathOperation.multiply => (pick(mulMin, mulMax), pick(mulMin, mulMax)),
      MathOperation.divide => _division(
        divisor: pick(mulMin, mulMax),
        quotient: pick(mulMin, mulMax),
      ),
    };
    final answer = operation.apply(left, right);
    final options = [answer, ..._distractors(answer, operation, left, right)]
      ..shuffle(_random);
    return MathQuestion(
      left: left,
      operation: operation,
      right: right,
      options: List.unmodifiable(options),
      correctIndex: options.indexOf(answer),
    );
  }

  /// Çıkarmada sonucun negatif olmaması için büyük sayı önce gelir.
  static (int, int) _ordered(int a, int b) => a >= b ? (a, b) : (b, a);

  /// Tam bölünen bir bölme sorusu: `(bölen × bölüm) ÷ bölen`.
  static (int, int) _division({required int divisor, required int quotient}) =>
      (divisor * quotient, divisor);

  /// Doğru cevaba yakın, benzersiz ve negatif olmayan üç yanlış şık.
  ///
  /// Adaylar tipik hatalardan seçilir: ±1, ±2, onlar basamağında ±10 ve
  /// çarpımda bir çarpanı bir eksik/fazla almak (ör. 12 × 7 için 72, 96,
  /// 77, 91). Yetmezse doğru cevabın etrafındaki sayılarla tamamlanır.
  List<int> _distractors(
    int answer,
    MathOperation operation,
    int left,
    int right,
  ) {
    final candidates = <int>{
      answer + 1,
      answer - 1,
      answer + 2,
      answer - 2,
      if (answer >= 10) ...[answer + 10, answer - 10],
      if (operation == MathOperation.multiply) ...[
        answer + left,
        answer - left,
        answer + right,
        answer - right,
      ],
    }..removeWhere((v) => v < 0 || v == answer);

    final picked = (candidates.toList()..shuffle(_random))
        .take(optionCount - 1)
        .toList();
    // Çok küçük cevaplarda (ör. 0) aday yetmeyebilir; yukarı doğru tamamla.
    for (var k = 3; picked.length < optionCount - 1; k++) {
      for (final v in [answer + k, answer - k]) {
        if (picked.length < optionCount - 1 && v >= 0 && !picked.contains(v)) {
          picked.add(v);
        }
      }
    }
    return picked;
  }
}
