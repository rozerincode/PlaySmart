import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_score.dart';
import '../models/game_stats.dart';
import 'score_repository.dart';

/// [ScoreRepository] arayüzünün SharedPreferences tabanlı gerçekleştirimi.
///
/// Anahtar şeması: `score.<gameId>.high`, `.last`, `.plays`, `.history`.
/// Okunan veri beklenen türde değilse varsayılan değerler kullanılır (FOG-4).
class LocalScoreRepository implements ScoreRepository {
  /// [SharedPreferences] örneği dışarıdan verilir (bağımlılık enjeksiyonu).
  LocalScoreRepository(this._prefs);

  final SharedPreferences _prefs;

  /// Oyun başına saklanan en fazla geçmiş oturum sayısı.
  static const int maxHistory = 20;

  static const String _prefix = 'score.';

  static String _key(String gameId, String field) => '$_prefix$gameId.$field';

  @override
  Future<GameStats> getStats(String gameId) async => GameStats(
    highScore: _readInt(_key(gameId, 'high')),
    lastScore: _readInt(_key(gameId, 'last')),
    playCount: _readInt(_key(gameId, 'plays')),
  );

  @override
  Future<bool> saveScore(GameScore score) async {
    final current = await getStats(score.gameId);
    final isRecord = score.score > current.highScore;

    await Future.wait([
      _prefs.setInt(_key(score.gameId, 'last'), score.score),
      _prefs.setInt(_key(score.gameId, 'plays'), current.playCount + 1),
      if (isRecord) _prefs.setInt(_key(score.gameId, 'high'), score.score),
    ]);

    final history = [
      score,
      ...await getHistory(score.gameId),
    ].take(maxHistory).map((s) => jsonEncode(s.toJson())).toList();
    await _prefs.setStringList(_key(score.gameId, 'history'), history);

    return isRecord;
  }

  @override
  Future<List<GameScore>> getHistory(String gameId) async {
    final Object? raw = _prefs.get(_key(gameId, 'history'));
    if (raw is! List) return const [];

    final result = <GameScore>[];
    for (final item in raw) {
      if (item is! String) continue;
      try {
        final Object? decoded = jsonDecode(item);
        if (decoded is Map<String, Object?>) {
          result.add(GameScore.fromJson(decoded));
        }
      } on FormatException {
        // Bozuk tek bir kayıt tüm geçmişi düşürmemeli; atlanır.
        continue;
      }
    }
    return result;
  }

  @override
  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    await Future.wait(keys.map(_prefs.remove));
  }

  /// Anahtardaki değeri güvenle okur; tür hatalı ya da negatifse 0 döner.
  int _readInt(String key) {
    final Object? value = _prefs.get(key);
    return value is int && value >= 0 ? value : 0;
  }
}
