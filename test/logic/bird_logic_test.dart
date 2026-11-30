import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/logic/bird_logic.dart';

/// Bir karelik (60 FPS) süre.
const Duration frame = Duration(microseconds: 16667);

/// [logic] oyununu [seconds] saniye boyunca kare kare ilerletir.
void run(BirdLogic logic, double seconds) {
  final frames = (seconds * 60).round();
  for (var i = 0; i < frames; i++) {
    logic.update(frame);
  }
}

/// Kuşun hemen üstüne [kind] nesnesi koyup bir an ilerletir.
void dropOnBird(BirdLogic logic, FoodKind kind) {
  logic.spawn(kind, x: logic.birdX, y: BirdLogic.birdY - 0.1);
  run(logic, 0.5);
}

void main() {
  late BirdLogic logic;

  setUp(() => logic = BirdLogic(random: Random(7)));
  tearDown(() => logic.dispose());

  group('başlangıç', () {
    test('3 can, 0 skor, ortada kuş, nesne yok', () {
      expect(logic.lives, BirdLogic.maxLives);
      expect(logic.score, 0);
      expect(logic.birdX, 0.5);
      expect(logic.items, isEmpty);
      expect(logic.mood, BirdMood.neutral);
      expect(logic.isGameOver, isFalse);
      expect(logic.lastCatch, isNull);
    });

    test('iyi ve kötü türler doğru ayrılır', () {
      expect(FoodKind.good.every((k) => k.isGood), isTrue);
      expect(FoodKind.bad.every((k) => !k.isGood), isTrue);
      expect({...FoodKind.good, ...FoodKind.bad}, FoodKind.values.toSet());
    });
  });

  group('kuş hareketi', () {
    test('moveBirdTo kenarlardan taşmaz', () {
      logic.moveBirdTo(-1);
      expect(logic.birdX, BirdLogic.birdWidth / 2);
      logic.moveBirdTo(2);
      expect(logic.birdX, 1 - BirdLogic.birdWidth / 2);
    });

    test('moveBirdBy göreli kaydırır ve dinleyicileri uyarır', () {
      var notified = 0;
      logic
        ..addListener(() => notified++)
        ..moveBirdBy(0.1);
      expect(logic.birdX, closeTo(0.6, 1e-9));
      expect(notified, 1);

      // Konum değişmezse bildirim yapılmaz.
      logic.moveBirdTo(0.6);
      expect(notified, 1);
    });
  });

  group('yakalama (Rect.overlaps)', () {
    test('iyi yiyecek puan kazandırır ve kuşu mutlu eder', () {
      dropOnBird(logic, FoodKind.fruit);

      expect(logic.score, FoodKind.fruit.points);
      expect(logic.caughtCount, 1);
      expect(logic.lives, BirdLogic.maxLives);
      expect(logic.lastCatch?.kind, FoodKind.fruit);
    });

    test('her iyi tür kendi puanını verir', () {
      for (final kind in FoodKind.good) {
        dropOnBird(logic, kind);
      }
      expect(logic.score, 10 + 5 + 15);
      expect(logic.caughtCount, 3);
    });

    test('zararlı nesne can götürür ve kuşu üzer', () {
      logic.spawn(FoodKind.stone, x: logic.birdX, y: BirdLogic.birdY - 0.1);
      run(logic, 0.3);

      expect(logic.lives, BirdLogic.maxLives - 1);
      expect(logic.score, 0);
      expect(logic.mood, BirdMood.sad);
    });

    test('ifade bir süre sonra normale döner', () {
      logic.spawn(FoodKind.worm, x: logic.birdX, y: BirdLogic.birdY - 0.1);
      run(logic, 0.3);
      expect(logic.mood, BirdMood.happy);

      run(logic, BirdLogic.moodDuration + 0.1);
      expect(logic.mood, BirdMood.neutral);
    });

    test('kuşun yanından geçen nesne yakalanmaz ve yere düşüp kaybolur', () {
      logic.moveBirdTo(0.2);
      final stone = logic.spawn(FoodKind.stone, x: 0.8, y: 0.5);
      run(logic, 3);

      expect(logic.lives, BirdLogic.maxLives);
      expect(logic.items.where((i) => i.id == stone.id), isEmpty);
    });

    test('kenara değen nesne yakalanır', () {
      // Kuşun sağ kenarına nesnenin yarısından azı değiyor.
      final edge = logic.birdX + BirdLogic.birdWidth / 2;
      logic.spawn(
        FoodKind.seed,
        x: edge + BirdLogic.itemSize / 2 - 0.01,
        y: BirdLogic.birdY - 0.1,
      );
      run(logic, 0.3);
      expect(logic.caughtCount, 1);
    });

    test('her yakalamada olay kimliği artar', () {
      dropOnBird(logic, FoodKind.worm);
      final first = logic.lastCatch!.id;
      dropOnBird(logic, FoodKind.worm);
      expect(logic.lastCatch!.id, greaterThan(first));
    });
  });

  group('oyun sonu', () {
    test('3 zararlı nesneden sonra oyun biter, ekran temizlenir', () {
      for (var i = 0; i < BirdLogic.maxLives; i++) {
        dropOnBird(logic, FoodKind.trash);
      }
      expect(logic.lives, 0);
      expect(logic.isGameOver, isTrue);
      expect(logic.items, isEmpty);
    });

    test('aynı karede çok sayıda çarpışma canı eksiye düşürmez', () {
      for (var i = 0; i < 5; i++) {
        logic.spawn(FoodKind.stone, x: logic.birdX, y: BirdLogic.birdY - 0.1);
      }
      run(logic, 0.5);
      expect(logic.lives, 0);
    });

    test('oyun bitince update ve hareket etkisizdir', () {
      for (var i = 0; i < BirdLogic.maxLives; i++) {
        dropOnBird(logic, FoodKind.stone);
      }
      final x = logic.birdX;
      final time = logic.elapsed;
      run(logic, 2);
      logic.moveBirdBy(0.2);

      expect(logic.items, isEmpty);
      expect(logic.elapsed, time);
      expect(logic.birdX, x);
    });

    test('restart her şeyi sıfırlar', () {
      dropOnBird(logic, FoodKind.fruit);
      dropOnBird(logic, FoodKind.stone);
      logic
        ..moveBirdTo(0.9)
        ..restart();

      expect(logic.score, 0);
      expect(logic.lives, BirdLogic.maxLives);
      expect(logic.caughtCount, 0);
      expect(logic.birdX, 0.5);
      expect(logic.items, isEmpty);
      expect(logic.elapsed, Duration.zero);
      expect(logic.mood, BirdMood.neutral);
      expect(logic.lastCatch, isNull);
    });
  });

  group('döngü ve zorluk', () {
    test('zamanla rastgele nesneler belirir ve düşer', () {
      // Kuşu köşeye çek ki nesneler yakalanmasın.
      logic.moveBirdTo(0);
      run(logic, 1);
      expect(logic.items, isNotEmpty);

      final item = logic.items.first;
      final y = item.y;
      run(logic, 0.2);
      expect(item.y, greaterThan(y));
      expect(item.x, inInclusiveRange(0, 1));
    });

    test('zamanla hızlanır ve sıklaşır, ama sınırları aşmaz', () {
      final speed = logic.fallSpeed;
      final interval = logic.spawnInterval;
      final bad = logic.badChance;
      logic.moveBirdTo(0);
      run(logic, 20);

      expect(logic.fallSpeed, greaterThan(speed));
      expect(logic.spawnInterval, lessThan(interval));
      expect(logic.badChance, greaterThan(bad));

      // Çok uzun oyunda sınırlar korunur (kuş zararlıları yakalamasın).
      final far = BirdLogic(random: Random(1));
      addTearDown(far.dispose);
      for (var i = 0; i < 600 * 10; i++) {
        far.moveBirdTo(far.birdX < 0.5 ? 0 : 1);
        far.update(const Duration(milliseconds: 100));
        if (far.isGameOver) break;
      }
      expect(far.fallSpeed, lessThanOrEqualTo(BirdLogic.maxSpeed));
      expect(
        far.spawnInterval,
        greaterThanOrEqualTo(BirdLogic.minSpawnInterval),
      );
      expect(far.badChance, lessThanOrEqualTo(0.4));
    });

    test('uzun takılmalar tek karede en fazla maxFrameSeconds sayılır', () {
      logic.update(const Duration(seconds: 5));
      expect(
        logic.elapsed.inMicroseconds / 1e6,
        closeTo(BirdLogic.maxFrameSeconds, 1e-6),
      );
    });

    test('sıfır ya da negatif süre bir şey değiştirmez', () {
      var notified = 0;
      logic
        ..addListener(() => notified++)
        ..update(Duration.zero)
        ..update(const Duration(milliseconds: -5));
      expect(notified, 0);
      expect(logic.elapsed, Duration.zero);
    });

    test('aynı tohum aynı oyunu üretir', () {
      final a = BirdLogic(random: Random(42))..moveBirdTo(0);
      final b = BirdLogic(random: Random(42))..moveBirdTo(0);
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      run(a, 5);
      run(b, 5);

      expect(
        a.items.map((i) => (i.kind, i.x, i.y)).toList(),
        b.items.map((i) => (i.kind, i.x, i.y)).toList(),
      );
    });
  });
}
