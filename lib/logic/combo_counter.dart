/// Art arda doğru cevaplara puan çarpanı veren combo sayacı (FG-10).
///
/// Hızlı Matematik ve İngilizce Kelime oyunları aynı kuralı kullanır:
/// - 1–2 art arda doğru: x1
/// - 3–5 art arda doğru: x2
/// - 6 ve üzeri art arda doğru: x3
///
/// Yanlış cevap ya da süre dolması seriyi sıfırlar.
///
/// ```dart
/// final combo = ComboCounter();
/// score += combo.hit(10); // doğru cevap
/// combo.miss();           // yanlış cevap
/// ```
class ComboCounter {
  /// x2 çarpanı için gereken art arda doğru sayısı.
  static const int doubleThreshold = 3;

  /// x3 çarpanı için gereken art arda doğru sayısı.
  static const int tripleThreshold = 6;

  int _streak = 0;
  int _bestStreak = 0;

  /// Şu anki art arda doğru sayısı.
  int get streak => _streak;

  /// Oyun boyunca ulaşılan en uzun seri.
  int get bestStreak => _bestStreak;

  /// Şu anki seriye göre puan çarpanı (1, 2 ya da 3).
  int get multiplier => multiplierFor(_streak);

  /// [streak] uzunluğundaki bir seri için çarpan.
  static int multiplierFor(int streak) {
    if (streak >= tripleThreshold) return 3;
    if (streak >= doubleThreshold) return 2;
    return 1;
  }

  /// Doğru cevabı kaydeder ve [basePoints] puanın çarpanlı hâlini döner.
  ///
  /// Çarpan, bu cevap seriye eklendikten sonraki değerdir; yani üçüncü
  /// art arda doğru cevap x2 puan getirir.
  int hit(int basePoints) {
    _streak++;
    if (_streak > _bestStreak) _bestStreak = _streak;
    return basePoints * multiplier;
  }

  /// Yanlış cevabı kaydeder; seri sıfırlanır.
  void miss() => _streak = 0;

  /// Sayacı yeni oyun için sıfırlar.
  void reset() {
    _streak = 0;
    _bestStreak = 0;
  }
}
