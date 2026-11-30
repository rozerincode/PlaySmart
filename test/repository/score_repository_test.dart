import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/models/game_score.dart';
import 'package:playsmart/models/game_stats.dart';
import 'package:playsmart/repository/local_score_repository.dart';
import 'package:playsmart/repository/score_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [values] ile başlatılmış SharedPreferences üzerinde yeni bir depo açar.
Future<(LocalScoreRepository, SharedPreferences)> _repo([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  return (LocalScoreRepository(prefs), prefs);
}

GameScore _score(
  int value, {
  GameId game = GameId.math,
  int minute = 0,
  int duration = 30,
}) => GameScore(
  gameId: game.key,
  score: value,
  playedAt: DateTime(2026, 11, 30, 12, minute),
  durationSeconds: duration,
);

String _json(GameScore score) => jsonEncode(score.toJson());

void main() {
  final math = GameId.math.key;

  group('LocalScoreRepository — kaydet/oku', () {
    test('ScoreRepository arayüzünü gerçekleştirir', () async {
      final (repo, _) = await _repo();
      expect(repo, isA<ScoreRepository>());
    });

    test('hiç oynanmamış oyun için boş istatistik ve geçmiş döner', () async {
      final (repo, _) = await _repo();
      expect(await repo.getStats(math), GameStats.empty);
      expect(await repo.getHistory(math), isEmpty);
    });

    test('ilk kayıt en yüksek, son ve oynanma sayısını yazar', () async {
      final (repo, prefs) = await _repo();

      expect(await repo.saveScore(_score(120)), isTrue);

      expect(
        await repo.getStats(math),
        const GameStats(highScore: 120, lastScore: 120, playCount: 1),
      );
      // Anahtar şeması belgelendiği gibidir.
      expect(prefs.getInt('score.math.high'), 120);
      expect(prefs.getInt('score.math.last'), 120);
      expect(prefs.getInt('score.math.plays'), 1);
    });

    test('düşük skor rekoru değiştirmez ama son skoru günceller', () async {
      final (repo, _) = await _repo();
      await repo.saveScore(_score(300));

      expect(await repo.saveScore(_score(80)), isFalse);

      expect(
        await repo.getStats(math),
        const GameStats(highScore: 300, lastScore: 80, playCount: 2),
      );
    });

    test('rekora eşit skor rekor sayılmaz; daha yüksek skor sayılır', () async {
      final (repo, _) = await _repo();
      await repo.saveScore(_score(300));

      expect(await repo.saveScore(_score(300)), isFalse);
      expect(await repo.saveScore(_score(301)), isTrue);
      expect((await repo.getStats(math)).highScore, 301);
    });

    test('ilk oyunda 0 puan rekor sayılmaz ama oynanma sayılır', () async {
      final (repo, _) = await _repo();

      expect(await repo.saveScore(_score(0)), isFalse);

      expect(await repo.getStats(math), const GameStats(playCount: 1));
    });

    test('her kayıt oynanma sayısını bir artırır', () async {
      final (repo, _) = await _repo();
      for (var i = 0; i < 5; i++) {
        await repo.saveScore(_score(i * 10));
      }
      expect((await repo.getStats(math)).playCount, 5);
    });

    test('veriler yeni bir depo örneğinde de okunur (kalıcılık)', () async {
      final (repo, prefs) = await _repo();
      await repo.saveScore(_score(42, duration: 75));

      final reopened = LocalScoreRepository(prefs);
      expect((await reopened.getStats(math)).highScore, 42);
      expect(await reopened.getHistory(math), [_score(42, duration: 75)]);
    });
  });

  group('LocalScoreRepository — geçmiş', () {
    test('geçmiş yeniden eskiye sıralıdır ve tüm alanları korur', () async {
      final (repo, _) = await _repo();
      final first = _score(10, minute: 1, duration: 12);
      final second = _score(20, minute: 2, duration: 34);
      await repo.saveScore(first);
      await repo.saveScore(second);

      expect(await repo.getHistory(math), [second, first]);
    });

    test('geçmiş en fazla maxHistory kayıt tutar, en eskiler düşer', () async {
      final (repo, _) = await _repo();
      const total = LocalScoreRepository.maxHistory + 5;
      for (var i = 0; i < total; i++) {
        await repo.saveScore(_score(i, minute: i));
      }

      final history = await repo.getHistory(math);
      expect(history, hasLength(LocalScoreRepository.maxHistory));
      expect(history.first.score, total - 1);
      expect(history.last.score, 5);
      // Oynanma sayısı geçmiş sınırından etkilenmez.
      expect((await repo.getStats(math)).playCount, total);
    });
  });

  group('LocalScoreRepository — oyunlar birbirinden bağımsız', () {
    test('bir oyunun skoru diğerlerini etkilemez', () async {
      final (repo, _) = await _repo();
      await repo.saveScore(_score(500, game: GameId.alien));
      await repo.saveScore(_score(40, game: GameId.bird));

      expect((await repo.getStats(GameId.alien.key)).highScore, 500);
      expect((await repo.getStats(GameId.bird.key)).highScore, 40);
      expect(await repo.getStats(math), GameStats.empty);
      expect(await repo.getHistory(GameId.bird.key), [
        _score(40, game: GameId.bird),
      ]);
    });

    test('rekor her oyun için ayrı hesaplanır', () async {
      final (repo, _) = await _repo();
      await repo.saveScore(_score(500, game: GameId.alien));

      // Uzaylı Avı'ndaki 500 puan, Kuş Oyunu'ndaki 10 puanın rekor olmasını
      // engellemez.
      expect(await repo.saveScore(_score(10, game: GameId.bird)), isTrue);
    });

    test('beş oyunun hepsi kendi anahtarlarıyla saklanır', () async {
      final (repo, prefs) = await _repo();
      for (final (i, game) in GameId.values.indexed) {
        await repo.saveScore(_score((i + 1) * 100, game: game));
      }
      for (final (i, game) in GameId.values.indexed) {
        expect(prefs.getInt('score.${game.key}.high'), (i + 1) * 100);
        expect((await repo.getStats(game.key)).playCount, 1);
      }
    });
  });

  group('LocalScoreRepository — sıfırlama', () {
    test('clearAll tüm oyunların skorlarını ve geçmişini siler', () async {
      final (repo, _) = await _repo();
      for (final game in GameId.values) {
        await repo.saveScore(_score(100, game: game));
      }

      await repo.clearAll();

      for (final game in GameId.values) {
        expect(await repo.getStats(game.key), GameStats.empty);
        expect(await repo.getHistory(game.key), isEmpty);
      }
    });

    test('clearAll skor dışındaki ayarlara dokunmaz', () async {
      final (repo, prefs) = await _repo({
        'settings.themeMode': 'dark',
        'settings.haptics': false,
      });
      await repo.saveScore(_score(100));

      await repo.clearAll();

      expect(prefs.getString('settings.themeMode'), 'dark');
      expect(prefs.getBool('settings.haptics'), isFalse);
      expect(prefs.getKeys().where((k) => k.startsWith('score.')), isEmpty);
    });

    test('sıfırlamadan sonra ilk skor yeniden rekor olur', () async {
      final (repo, _) = await _repo();
      await repo.saveScore(_score(900));
      await repo.clearAll();

      expect(await repo.saveScore(_score(5)), isTrue);
      expect(
        await repo.getStats(math),
        const GameStats(highScore: 5, lastScore: 5, playCount: 1),
      );
    });

    test('boş depoda clearAll hata vermez', () async {
      final (repo, _) = await _repo();
      await expectLater(repo.clearAll(), completes);
    });
  });

  group('LocalScoreRepository — bozuk/eksik veri çökmez (FOG-4)', () {
    test('yanlış türdeki sayılar 0 olarak okunur', () async {
      final (repo, _) = await _repo({
        'score.math.high': 'çok yüksek',
        'score.math.last': 12.5,
        'score.math.plays': true,
      });

      expect(await repo.getStats(math), GameStats.empty);
    });

    test('negatif sayılar 0 olarak okunur', () async {
      final (repo, _) = await _repo({
        'score.math.high': -50,
        'score.math.plays': -3,
      });

      expect(await repo.getStats(math), GameStats.empty);
    });

    test(
      'eksik alanlar varsayılanla, sağlam alanlar olduğu gibi okunur',
      () async {
        final (repo, _) = await _repo({'score.math.high': 250});

        expect(await repo.getStats(math), const GameStats(highScore: 250));
      },
    );

    test('bozuk sayaçların üstüne kayıt yapılabilir', () async {
      final (repo, _) = await _repo({
        'score.math.high': 'x',
        'score.math.plays': 'y',
      });

      expect(await repo.saveScore(_score(30)), isTrue);
      expect(
        await repo.getStats(math),
        const GameStats(highScore: 30, lastScore: 30, playCount: 1),
      );
    });

    test('geçmiş liste değilse boş geçmiş döner', () async {
      final (repo, _) = await _repo({'score.math.history': 'bozuk'});
      expect(await repo.getHistory(math), isEmpty);
    });

    test('geçmişteki bozuk kayıtlar atlanır, sağlamlar korunur', () async {
      final good = _score(70, minute: 5);
      final (repo, _) = await _repo({
        'score.math.history': [
          'json değil {',
          _json(good),
          '[1, 2, 3]',
          '{"gameId": "math", "score": "yüz"}',
          '{"gameId": "math", "score": 1, "playedAt": "dün", '
              '"durationSeconds": 3}',
          '{"gameId": "math"}',
          'null',
        ],
      });

      expect(await repo.getHistory(math), [good]);
    });

    test('bozuk geçmiş yeni kayıtla temizlenir', () async {
      final old = _score(70, minute: 5);
      final (repo, prefs) = await _repo({
        'score.math.history': ['bozuk', _json(old)],
      });

      await repo.saveScore(_score(90, minute: 6));

      expect(await repo.getHistory(math), [_score(90, minute: 6), old]);
      expect(prefs.getStringList('score.math.history'), hasLength(2));
    });

    test('bilinmeyen oyun anahtarı hata vermez', () async {
      final (repo, _) = await _repo();
      expect(await repo.getStats('olmayan-oyun'), GameStats.empty);
      expect(await repo.getHistory('olmayan-oyun'), isEmpty);
    });
  });
}
