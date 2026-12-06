import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/words.dart';
import '../models/word_pair.dart';
import 'combo_counter.dart';

/// İngilizce Kelime oyunundaki tek bir soru.
@immutable
class EnglishQuestion {
  /// Yeni bir soru oluşturur.
  const EnglishQuestion({
    required this.word,
    required this.options,
    required this.correctIndex,
  });

  /// Sorulan kelime çifti; [WordPair.turkish] ekranda gösterilir.
  final WordPair word;

  /// Karışık sırada dört İngilizce şık.
  final List<String> options;

  /// [options] içinde doğru cevabın sırası.
  final int correctIndex;

  /// Doğru İngilizce cevap.
  String get answer => options[correctIndex];
}

/// İngilizce Kelime oyununun kuralları (rapor §5.3).
///
/// - Oyun [questionCount] (varsayılan 10) sorudan oluşur; bir kelime aynı
///   oyunda iki kez sorulmaz.
/// - Her soruda bir Türkçe kelime ve dört İngilizce şık gösterilir. Yanlış
///   şıklar mümkünse aynı kategoriden seçilir; böylece tahmin zorlaşır.
/// - Doğru cevap [basePoints] puan getirir; art arda doğrular [ComboCounter]
///   ile x2/x3 çarpan kazandırır (FG-10). Yanlış cevap seriyi sıfırlar.
/// - Her sorunun süresi [questionTime]'dır. Süreyi arayüz tutar ve dolunca
///   [timeUp] çağırır; süre dolması yanlış cevap sayılır.
///
/// Akış: [answer] ile cevap verilir (arayüz renk animasyonunu gösterir),
/// ardından [next] ile sonraki soruya geçilir. Son sorudan sonra
/// [isFinished] true olur.
///
/// Flutter widget'larına bağımlı değildir; testte sabit sonuç için
/// constructor'a tohumlu bir [Random] ve küçük bir kelime havuzu verilebilir.
class EnglishLogic extends ChangeNotifier {
  /// Yeni bir oyun başlatır.
  ///
  /// [category] verilirse yalnızca o kategoriden sorulur. Havuzda en az
  /// [questionCount] kelime ve [optionCount] farklı İngilizce karşılık
  /// bulunmalıdır.
  EnglishLogic({
    Random? random,
    List<WordPair> pool = words,
    this.questionCount = defaultQuestionCount,
    this.category,
  }) : _random = random ?? Random(),
       _pool = category == null
           ? List.unmodifiable(pool)
           : List.unmodifiable(pool.where((w) => w.category == category)) {
    if (_pool.length < questionCount) {
      throw ArgumentError.value(
        pool,
        'pool',
        'En az $questionCount kelime gerekli, ${_pool.length} var',
      );
    }
    if (_pool.map((w) => w.english).toSet().length < optionCount) {
      throw ArgumentError.value(
        pool,
        'pool',
        'En az $optionCount farklı İngilizce kelime gerekli',
      );
    }
    _start();
  }

  /// Varsayılan soru sayısı.
  static const int defaultQuestionCount = 10;

  /// Her sorudaki şık sayısı.
  static const int optionCount = 4;

  /// Bir doğru cevabın çarpansız puanı.
  static const int basePoints = 10;

  /// Her soru için verilen süre.
  static const Duration questionTime = Duration(seconds: 12);

  /// Bir oyundaki soru sayısı.
  final int questionCount;

  /// Seçili kategori; null ise tüm kategorilerden karışık sorulur.
  final WordCategory? category;

  final Random _random;
  final List<WordPair> _pool;
  final ComboCounter _combo = ComboCounter();
  final List<WordPair> _mistakes = [];
  List<EnglishQuestion> _questions = const [];
  int _index = 0;
  int _score = 0;
  int _correctCount = 0;
  int _lastPoints = 0;
  int? _selectedIndex;
  bool _timedOut = false;
  bool _finished = false;

  /// Oyunun tüm soruları (sırasıyla).
  List<EnglishQuestion> get questions => _questions;

  /// Şu anki soru.
  EnglishQuestion get currentQuestion => _questions[_index];

  /// Şu anki sorunun sırası (0'dan başlar).
  int get questionIndex => _index;

  /// Toplam skor.
  int get score => _score;

  /// Doğru cevap sayısı.
  int get correctCount => _correctCount;

  /// Yanlış cevaplanan kelimeler (oyun sonunda tekrar için).
  List<WordPair> get mistakes => List.unmodifiable(_mistakes);

  /// Son doğru cevapla kazanılan puan; yanlışta 0.
  int get lastPoints => _lastPoints;

  /// Şu anki art arda doğru sayısı.
  int get streak => _combo.streak;

  /// Oyundaki en uzun doğru serisi.
  int get bestStreak => _combo.bestStreak;

  /// Şu anki puan çarpanı (1, 2 ya da 3).
  int get multiplier => _combo.multiplier;

  /// Şu anki soruda seçilen şık; henüz cevaplanmadıysa null.
  int? get selectedIndex => _selectedIndex;

  /// Şu anki sorunun süresi dolduysa true.
  bool get isTimedOut => _timedOut;

  /// Şu anki soru cevaplandıysa ya da süresi dolduysa true.
  bool get isAnswered => _selectedIndex != null || _timedOut;

  /// Şu anki soruya verilen cevap doğruysa true; henüz cevaplanmadıysa null.
  /// Süre dolduysa false.
  bool? get isCorrect =>
      isAnswered ? _selectedIndex == currentQuestion.correctIndex : null;

  /// Şu anki soru son soruysa true.
  bool get isLastQuestion => _index == _questions.length - 1;

  /// Tüm sorular cevaplanıp oyun bittiyse true.
  bool get isFinished => _finished;

  /// Oyunun ilerleme oranı (0.0–1.0); cevaplanan soru sayısına göre.
  double get progress =>
      (_index + (isAnswered ? 1 : 0)) / _questions.length.toDouble();

  /// Şu anki soruyu [optionIndex] şıkkıyla cevaplar.
  ///
  /// Cevap doğruysa true, yanlışsa false döner. Soru zaten cevaplandıysa ya
  /// da oyun bittiyse hiçbir şey değişmez ve null döner (çift dokunmaya
  /// karşı koruma).
  bool? answer(int optionIndex) {
    RangeError.checkValidIndex(optionIndex, currentQuestion.options);
    if (_finished || isAnswered) return null;

    _selectedIndex = optionIndex;
    final correct = optionIndex == currentQuestion.correctIndex;
    if (correct) {
      _lastPoints = _combo.hit(basePoints);
      _score += _lastPoints;
      _correctCount++;
    } else {
      _registerMiss();
    }
    notifyListeners();
    return correct;
  }

  /// Şu anki sorunun süresinin dolduğunu bildirir; yanlış cevap sayılır.
  ///
  /// Soru zaten cevaplandıysa ya da oyun bittiyse hiçbir şey yapmaz.
  void timeUp() {
    if (_finished || isAnswered) return;
    _timedOut = true;
    _registerMiss();
    notifyListeners();
  }

  void _registerMiss() {
    _lastPoints = 0;
    _combo.miss();
    _mistakes.add(currentQuestion.word);
  }

  /// Sonraki soruya geçer; son sorudaysa oyunu bitirir.
  ///
  /// Şu anki soru cevaplanmadan çağrılırsa hiçbir şey yapmaz.
  void next() {
    if (_finished || !isAnswered) return;
    if (isLastQuestion) {
      _finished = true;
    } else {
      _index++;
      _selectedIndex = null;
      _timedOut = false;
      _lastPoints = 0;
    }
    notifyListeners();
  }

  /// Yeni sorularla oyunu baştan başlatır.
  void restart() {
    _start();
    notifyListeners();
  }

  void _start() {
    _combo.reset();
    _mistakes.clear();
    _index = 0;
    _score = 0;
    _correctCount = 0;
    _lastPoints = 0;
    _selectedIndex = null;
    _timedOut = false;
    _finished = false;
    final picked = List.of(_pool)..shuffle(_random);
    _questions = List.unmodifiable(
      picked.take(questionCount).map(_buildQuestion),
    );
  }

  /// Anlamca birbirine çok yakın, aynı soruda yan yana şık olarak çıkınca iki
  /// cevap da savunulabilecek kelime grupları (ör. "kızıl" sorusunda hem
  /// *scarlet* hem *red*). Bir soru bu gruplardan birindeyse grubun diğer
  /// kelimeleri yanlış şık olarak kullanılmaz.
  static const List<Set<String>> confusableGroups = [
    {'red', 'scarlet'},
    {'purple', 'violet', 'lilac'},
  ];

  /// [english] ile aynı soruda şık olmaması gereken kelimeler (kendisi hariç).
  static Set<String> confusableWith(String english) => {
    for (final group in confusableGroups)
      if (group.contains(english)) ...group.where((w) => w != english),
  };

  EnglishQuestion _buildQuestion(WordPair word) {
    // Önce aynı kategoriden, yetmezse diğerlerinden benzersiz yanlış şıklar.
    final excluded = confusableWith(word.english);
    final sameCategory = <String>{};
    final otherCategory = <String>{};
    for (final w in _pool) {
      if (w.english == word.english || excluded.contains(w.english)) continue;
      (w.category == word.category ? sameCategory : otherCategory).add(
        w.english,
      );
    }
    final distractors = sameCategory.toList()..shuffle(_random);
    if (distractors.length < optionCount - 1) {
      distractors.addAll(otherCategory.toList()..shuffle(_random));
    }
    final options = [word.english, ...distractors.take(optionCount - 1)]
      ..shuffle(_random);
    return EnglishQuestion(
      word: word,
      options: List.unmodifiable(options),
      correctIndex: options.indexOf(word.english),
    );
  }
}
