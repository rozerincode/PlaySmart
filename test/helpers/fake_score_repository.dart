import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/models/game_stats.dart';
import 'package:playsmart/repository/score_repository.dart';

/// Testler için bellekte çalışan sahte skor deposu.
class FakeScoreRepository implements ScoreRepository {
  /// Kaydedilen tüm skorlar.
  final List<GameScore> saved = [];

  @override
  Future<GameStats> getStats(String gameId) async {
    final scores = saved.where((s) => s.gameId == gameId).toList();
    if (scores.isEmpty) return GameStats.empty;
    return GameStats(
      highScore: scores.map((s) => s.score).reduce((a, b) => a > b ? a : b),
      lastScore: scores.last.score,
      playCount: scores.length,
    );
  }

  @override
  Future<bool> saveScore(GameScore score) async {
    final before = await getStats(score.gameId);
    saved.add(score);
    return score.score > before.highScore;
  }

  @override
  Future<List<GameScore>> getHistory(String gameId) async =>
      saved.where((s) => s.gameId == gameId).toList().reversed.toList();

  @override
  Future<void> clearAll() async => saved.clear();
}
