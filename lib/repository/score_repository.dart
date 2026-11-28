import '../models/game_score.dart';
import '../models/game_stats.dart';

/// Skor verisine erişim için soyut arayüz (Repository deseni, rapor §3.2).
///
/// Mantık ve arayüz katmanları yalnızca bu arayüze bağımlıdır; böylece
/// testlerde sahte (fake) bir depo kullanılabilir ve ileride farklı bir
/// depolama yöntemine geçmek kolaylaşır.
abstract interface class ScoreRepository {
  /// [gameId] oyununun istatistiklerini döndürür.
  ///
  /// Kayıt yoksa ya da bozuksa [GameStats.empty] (veya bozuk alan için 0)
  /// döner; hata fırlatmaz.
  Future<GameStats> getStats(String gameId);

  /// [score] sonucunu kaydeder; en yüksek skor, son skor ve oynanma sayısını
  /// günceller. Yeni bir rekor kırıldıysa true döner.
  Future<bool> saveScore(GameScore score);

  /// [gameId] oyununun son oturumlarını yeniden eskiye sıralı döndürür.
  Future<List<GameScore>> getHistory(String gameId);

  /// Tüm skor verilerini siler.
  Future<void> clearAll();
}
