import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/logic/alien_logic.dart';

/// Bir karelik (60 FPS) süre.
const Duration frame = Duration(microseconds: 16667);

/// [logic] oyununu [seconds] saniye boyunca kare kare ilerletir.
void run(AlienLogic logic, double seconds) {
  final frames = (seconds * 60).round();
  for (var i = 0; i < frames; i++) {
    logic.update(frame);
  }
}

void main() {
  late AlienLogic logic;

  setUp(() => logic = AlienLogic(random: Random(3)));
  tearDown(() => logic.dispose());

  group('başlangıç', () {
    test('skor ve kaçırma sıfır, uzaylı yok', () {
      expect(logic.score, 0);
      expect(logic.misses, 0);
      expect(logic.hits, 0);
      expect(logic.aliens, isEmpty);
      expect(logic.isGameOver, isFalse);
      expect(logic.averageReaction, isNull);
      expect(logic.lastReaction, isNull);
    });

    test('kısa süre sonra ilk uzaylı belirir', () {
      run(logic, 0.5);
      expect(logic.aliens, hasLength(1));
      final alien = logic.aliens.single;
      expect(alien.x, inInclusiveRange(0, 1));
      expect(alien.y, inInclusiveRange(0, 1));
    });
  });

  group('vurma', () {
    test('normal uzaylı 10, altın uzaylı 30 puan verir', () {
      final normal = logic.spawn();
      final golden = logic.spawn(isGolden: true, x: 0.1);

      expect(logic.hit(normal.id), isTrue);
      expect(logic.hit(golden.id), isTrue);
      expect(logic.score, AlienLogic.points + AlienLogic.goldenPoints);
      expect(logic.hits, 2);
      expect(logic.aliens, isEmpty);
    });

    test('aynı uzaylı iki kez vurulamaz, olmayan uzaylı false döner', () {
      final alien = logic.spawn();
      expect(logic.hit(alien.id), isTrue);
      expect(logic.hit(alien.id), isFalse);
      expect(logic.hit(999), isFalse);
      expect(logic.score, AlienLogic.points);
    });

    test('vuruş olayı ve tepki süresi kaydedilir', () {
      final alien = logic.spawn(lifetime: 5);
      run(logic, 0.4);
      logic.hit(alien.id);

      expect(logic.lastHit?.alien.id, alien.id);
      expect(logic.lastReaction!.inMilliseconds, closeTo(400, 20));
    });

    test('ortalama tepki süresi hesaplanır', () {
      final a = logic.spawn(lifetime: 5);
      run(logic, 0.2);
      logic.hit(a.id);
      final b = logic.spawn(lifetime: 5, x: 0.2);
      run(logic, 0.6);
      logic.hit(b.id);

      expect(logic.averageReaction!.inMilliseconds, closeTo(400, 20));
    });
  });

  group('kaçırma ve oyun sonu', () {
    test('süresi dolan uzaylı kaçar ve kaçırma sayılır', () {
      final alien = logic.spawn(lifetime: 0.5);
      run(logic, 0.6);

      expect(logic.aliens.where((a) => a.id == alien.id), isEmpty);
      expect(logic.misses, greaterThanOrEqualTo(1));
      expect(logic.lastEscape?.alien.id, alien.id);
    });

    test('lifeLeft 1\'den 0\'a iner', () {
      final alien = logic.spawn(lifetime: 1);
      expect(alien.lifeLeft(logic.now), 1);
      run(logic, 0.5);
      expect(alien.lifeLeft(logic.now), closeTo(0.5, 0.02));
      expect(alien.lifeLeft(logic.now + 5), 0);
    });

    test('3 kaçırmada oyun biter, ekran temizlenir', () {
      // Hiçbir uzaylıya dokunmadan bekle.
      for (var i = 0; i < 60 * 20 && !logic.isGameOver; i++) {
        logic.update(frame);
      }
      expect(logic.isGameOver, isTrue);
      expect(logic.misses, AlienLogic.maxMisses);
      expect(logic.aliens, isEmpty);
    });

    test('aynı karede çok sayıda kaçış sınırı aşmaz', () {
      for (var i = 0; i < 5; i++) {
        logic.spawn(lifetime: 0.1, x: i / 5);
      }
      run(logic, 0.2);
      expect(logic.misses, AlienLogic.maxMisses);
    });

    test('oyun bitince update ve hit etkisizdir', () {
      for (var i = 0; i < AlienLogic.maxMisses; i++) {
        logic.spawn(lifetime: 0.05, x: i / 4);
      }
      run(logic, 0.1);
      expect(logic.isGameOver, isTrue);

      final time = logic.now;
      run(logic, 1);
      expect(logic.now, time);
      expect(logic.aliens, isEmpty);
      expect(logic.hit(0), isFalse);
    });

    test('restart her şeyi sıfırlar', () {
      final alien = logic.spawn(lifetime: 5);
      run(logic, 0.3);
      logic
        ..hit(alien.id)
        ..spawn(lifetime: 0.01);
      run(logic, 0.1);
      logic.restart();

      expect(logic.score, 0);
      expect(logic.misses, 0);
      expect(logic.hits, 0);
      expect(logic.aliens, isEmpty);
      expect(logic.now, 0);
      expect(logic.averageReaction, isNull);
      expect(logic.lastHit, isNull);
      expect(logic.lastEscape, isNull);
    });
  });

  group('zorluk', () {
    test('zamanla kısalır, sıklaşır ve çoğalır; sınırlar korunur', () {
      expect(logic.lifetime, AlienLogic.startLifetime);
      expect(logic.spawnInterval, AlienLogic.startSpawnInterval);
      expect(logic.maxAliens, 1);

      // Oyunu bitirmeden zamanı ilerletmek için her uzaylı hemen vurulur.
      for (var i = 0; i < 60 * 120; i++) {
        logic.update(frame);
        for (final alien in logic.aliens) {
          logic.hit(alien.id);
        }
      }
      expect(logic.isGameOver, isFalse);
      expect(logic.lifetime, AlienLogic.minLifetime);
      expect(logic.spawnInterval, AlienLogic.minSpawnInterval);
      expect(logic.maxAliens, AlienLogic.maxAliensCap);
      expect(logic.hits, greaterThan(100));
    });

    test('ekrandaki uzaylı sayısı maxAliens\'i aşmaz', () {
      for (var i = 0; i < 60 * 40; i++) {
        logic.update(frame);
        expect(logic.aliens.length, lessThanOrEqualTo(logic.maxAliens));
        // Kaçırma sayısı oyunu bitirmesin diye en eski uzaylı vurulur.
        if (logic.aliens.length == logic.maxAliens && logic.maxAliens == 1) {
          logic.hit(logic.aliens.first.id);
        }
        if (logic.isGameOver) logic.restart();
      }
    });

    test('altın uzaylı daha kısa kalır', () {
      final normal = logic.spawn();
      final golden = logic.spawn(isGolden: true, x: 0.1);
      expect(golden.lifetime, lessThan(normal.lifetime));
    });

    test('uzun takılmalar tek karede en fazla maxFrameSeconds sayılır', () {
      logic.update(const Duration(seconds: 5));
      expect(logic.now, closeTo(AlienLogic.maxFrameSeconds, 1e-9));
    });

    test('aynı tohum aynı oyunu üretir', () {
      final a = AlienLogic(random: Random(9));
      final b = AlienLogic(random: Random(9));
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      run(a, 3);
      run(b, 3);

      expect(
        a.aliens.map((e) => (e.x, e.y, e.isGolden)).toList(),
        b.aliens.map((e) => (e.x, e.y, e.isGolden)).toList(),
      );
      expect(a.misses, b.misses);
    });
  });
}
