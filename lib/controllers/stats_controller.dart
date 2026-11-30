import 'package:flutter/foundation.dart';

import '../models/game_id.dart';
import '../models/game_score.dart';
import '../models/game_stats.dart';
import '../repository/score_repository.dart';

/// Tüm oyunların istatistiklerini bellekte tutan ve arayüze yayınlayan sınıf.
///
/// Ana menüdeki kartlar bu sınıfı dinler; bir oyun bittiğinde [record]
/// çağrılır ve menü otomatik olarak güncellenir (Observer deseni).
///
/// ```dart
/// final isRecord = await context.read<StatsController>().record(
///   GameScore(gameId: GameId.math.key, score: 120, ...),
/// );
/// ```
class StatsController extends ChangeNotifier {
  /// Somut sınıfa değil [ScoreRepository] arayüzüne bağımlıdır.
  StatsController(this._repository);

  final ScoreRepository _repository;
  final Map<GameId, GameStats> _stats = {
    for (final id in GameId.values) id: GameStats.empty,
  };
  bool _loaded = false;

  /// İstatistikler depodan yüklendiyse true.
  bool get isLoaded => _loaded;

  /// [id] oyununun istatistikleri.
  GameStats statsFor(GameId id) => _stats[id] ?? GameStats.empty;

  /// Tüm oyunlardaki toplam oynanma sayısı.
  int get totalPlays => _stats.values.fold(0, (sum, s) => sum + s.playCount);

  /// Tüm oyunların istatistiklerini depodan yükler.
  Future<void> load() async {
    for (final id in GameId.values) {
      _stats[id] = await _repository.getStats(id.key);
    }
    _loaded = true;
    notifyListeners();
  }

  /// Biten bir oturumu kaydeder; rekor kırıldıysa true döner (FG-6).
  ///
  /// [GameScore.gameId] tanınan bir [GameId] anahtarı değilse skor
  /// kaydedilmez ve false döner; uygulama çökmez (FOG-4).
  Future<bool> record(GameScore score) async {
    final id = GameId.fromKey(score.gameId);
    if (id == null) {
      debugPrint(
        'StatsController.record: bilinmeyen oyun kimliği '
        '"${score.gameId}", skor kaydedilmedi.',
      );
      return false;
    }
    final isRecord = await _repository.saveScore(score);
    _stats[id] = await _repository.getStats(id.key);
    notifyListeners();
    return isRecord;
  }

  /// Tüm skorları sıfırlar.
  Future<void> resetAll() async {
    await _repository.clearAll();
    await load();
  }
}
