import 'package:flutter/foundation.dart';

/// Tamamlanmış tek bir oyun oturumunun sonucu (rapor §3.3).
@immutable
class GameScore {
  /// Yeni bir skor kaydı oluşturur.
  const GameScore({
    required this.gameId,
    required this.score,
    required this.playedAt,
    required this.durationSeconds,
  });

  /// JSON'dan nesne üretir.
  ///
  /// Alanlar eksik ya da hatalı türdeyse [FormatException] fırlatır; çağıran
  /// taraf bunu yakalayıp kaydı atlamalıdır (FOG-4).
  factory GameScore.fromJson(Map<String, Object?> json) {
    final gameId = json['gameId'];
    final score = json['score'];
    final playedAt = json['playedAt'];
    final duration = json['durationSeconds'];
    if (gameId is! String ||
        score is! int ||
        playedAt is! String ||
        duration is! int) {
      throw const FormatException('Geçersiz GameScore verisi');
    }
    return GameScore(
      gameId: gameId,
      score: score,
      playedAt: DateTime.parse(playedAt),
      durationSeconds: duration,
    );
  }

  /// Oyunun kalıcı kimliği (bkz. `GameId.key`).
  final String gameId;

  /// Oturumda elde edilen skor.
  final int score;

  /// Oturumun bittiği an.
  final DateTime playedAt;

  /// Oturumun saniye cinsinden süresi (duraklatmalar hariç).
  final int durationSeconds;

  /// Nesneyi JSON'a dönüştürür.
  Map<String, Object?> toJson() => {
    'gameId': gameId,
    'score': score,
    'playedAt': playedAt.toIso8601String(),
    'durationSeconds': durationSeconds,
  };

  @override
  bool operator ==(Object other) =>
      other is GameScore &&
      other.gameId == gameId &&
      other.score == score &&
      other.playedAt == playedAt &&
      other.durationSeconds == durationSeconds;

  @override
  int get hashCode => Object.hash(gameId, score, playedAt, durationSeconds);

  @override
  String toString() =>
      'GameScore($gameId, score: $score, duration: ${durationSeconds}s)';
}
