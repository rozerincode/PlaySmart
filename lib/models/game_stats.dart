import 'package:flutter/foundation.dart';

/// Bir oyun için cihazda saklanan özet istatistikler (FG-7).
@immutable
class GameStats {
  /// Yeni bir istatistik nesnesi oluşturur.
  const GameStats({this.highScore = 0, this.lastScore = 0, this.playCount = 0});

  /// Hiç oynanmamış bir oyunun varsayılan istatistikleri.
  static const GameStats empty = GameStats();

  /// Ulaşılan en yüksek skor.
  final int highScore;

  /// Son oynanan oturumun skoru.
  final int lastScore;

  /// Toplam oynanma sayısı.
  final int playCount;

  /// Oyun en az bir kez oynandıysa true.
  bool get hasPlayed => playCount > 0;

  @override
  bool operator ==(Object other) =>
      other is GameStats &&
      other.highScore == highScore &&
      other.lastScore == lastScore &&
      other.playCount == playCount;

  @override
  int get hashCode => Object.hash(highScore, lastScore, playCount);

  @override
  String toString() =>
      'GameStats(high: $highScore, last: $lastScore, plays: $playCount)';
}
