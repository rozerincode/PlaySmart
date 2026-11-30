import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/controllers/stats_controller.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/models/game_stats.dart';

import '../helpers/fake_score_repository.dart';

GameScore _score(GameId id, int value) => GameScore(
  gameId: id.key,
  score: value,
  playedAt: DateTime(2026, 11, 28),
  durationSeconds: 30,
);

void main() {
  late FakeScoreRepository repository;
  late StatsController stats;

  setUp(() {
    repository = FakeScoreRepository();
    stats = StatsController(repository);
  });

  group('StatsController', () {
    test('yüklenmeden önce tüm oyunlar boş istatistik döner', () {
      for (final id in GameId.values) {
        expect(stats.statsFor(id), GameStats.empty);
      }
      expect(stats.isLoaded, isFalse);
    });

    test('load depodaki istatistikleri getirir', () async {
      await repository.saveScore(_score(GameId.bird, 40));
      await stats.load();
      expect(stats.isLoaded, isTrue);
      expect(stats.statsFor(GameId.bird).highScore, 40);
    });

    test('record rekor kırılınca true döner, istatistiği günceller', () async {
      expect(await stats.record(_score(GameId.math, 50)), isTrue);
      expect(await stats.record(_score(GameId.math, 30)), isFalse);
      expect(await stats.record(_score(GameId.math, 80)), isTrue);

      final s = stats.statsFor(GameId.math);
      expect(s.highScore, 80);
      expect(s.lastScore, 80);
      expect(s.playCount, 3);
      expect(stats.totalPlays, 3);
    });

    test('record bilinmeyen oyun kimliğinde çökmez, kaydetmez', () async {
      var notified = false;
      stats.addListener(() => notified = true);

      final unknown = GameScore(
        gameId: 'olmayan-oyun',
        score: 999,
        playedAt: DateTime(2026, 11, 28),
        durationSeconds: 10,
      );

      expect(await stats.record(unknown), isFalse);
      expect(stats.totalPlays, 0);
      expect(notified, isFalse);
      expect((await repository.getStats('olmayan-oyun')).playCount, 0);
    });

    test('resetAll tüm skorları sıfırlar', () async {
      await stats.record(_score(GameId.alien, 10));
      await stats.resetAll();
      expect(stats.statsFor(GameId.alien), GameStats.empty);
    });
  });

  test('GameId anahtarları benzersizdir', () {
    final keys = GameId.values.map((g) => g.key).toSet();
    expect(keys.length, GameId.values.length);
  });

  test('GameId.fromKey tanınan anahtarı çözer, bilinmeyende null döner', () {
    for (final id in GameId.values) {
      expect(GameId.fromKey(id.key), id);
    }
    expect(GameId.fromKey('olmayan-oyun'), isNull);
    expect(GameId.fromKey(''), isNull);
  });
}
