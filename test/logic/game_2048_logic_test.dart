import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/logic/game_2048_logic.dart';

/// Hamle sonrası eklenen rastgele taşı yok sayarak tahtayı karşılaştırmak
/// için, yeni eklenen taşın hücresini 0 yapar.
List<List<int>> _withoutSpawn(Game2048Logic game) {
  final g = game.grid;
  for (final t in game.tiles.where((t) => t.isNew)) {
    g[t.row][t.col] = 0;
  }
  return g;
}

/// Tek satırlık bir tahtayı sola kaydırıp ilk satırı döner.
List<int> _slideRowLeft(List<int> row) {
  final game = Game2048Logic.fromGrid([
    row,
    [0, 0, 0, 0],
    [0, 0, 0, 0],
    [0, 0, 0, 0],
  ], random: Random(1));
  game.move(MoveDirection.left);
  return _withoutSpawn(game)[0];
}

const _fullNoMoves = [
  [2, 4, 2, 4],
  [4, 2, 4, 2],
  [2, 4, 2, 4],
  [4, 2, 4, 2],
];

void main() {
  group('başlangıç', () {
    test('yeni oyun iki taşla, sıfır skorla başlar', () {
      final game = Game2048Logic(random: Random(42));
      expect(game.tiles, hasLength(2));
      expect(game.score, 0);
      expect(game.moves, 0);
      expect(game.canUndo, isFalse);
      expect(game.hasWon, isFalse);
      expect(game.isGameOver(), isFalse);
      for (final t in game.tiles) {
        expect(t.value, anyOf(2, 4));
        expect(t.isNew, isTrue);
      }
    });

    test('başlangıç taşları farklı hücrelerdedir', () {
      for (var seed = 0; seed < 50; seed++) {
        final tiles = Game2048Logic(random: Random(seed)).tiles;
        expect((
          tiles[0].row,
          tiles[0].col,
        ), isNot((tiles[1].row, tiles[1].col)));
      }
    });

    test('aynı tohum aynı tahtayı üretir', () {
      expect(
        Game2048Logic(random: Random(7)).grid,
        Game2048Logic(random: Random(7)).grid,
      );
    });
  });

  group('kaydırma ve birleştirme kuralları', () {
    test('taşlar boşluk bırakmadan kenara kayar', () {
      expect(_slideRowLeft([0, 0, 0, 2]), [2, 0, 0, 0]);
      expect(_slideRowLeft([0, 2, 0, 4]), [2, 4, 0, 0]);
    });

    test('aynı değerli iki taş birleşir', () {
      expect(_slideRowLeft([2, 2, 0, 0]), [4, 0, 0, 0]);
      expect(_slideRowLeft([2, 0, 0, 2]), [4, 0, 0, 0]);
      expect(_slideRowLeft([0, 8, 0, 8]), [16, 0, 0, 0]);
    });

    test('farklı değerli taşlar birleşmez', () {
      expect(_slideRowLeft([2, 4, 0, 0]), [2, 4, 0, 0]);
      expect(_slideRowLeft([0, 2, 4, 8]), [2, 4, 8, 0]);
    });

    test('bir taş aynı hamlede yalnızca bir kez birleşir', () {
      expect(_slideRowLeft([2, 2, 2, 2]), [4, 4, 0, 0]);
      expect(_slideRowLeft([2, 2, 4, 0]), [4, 4, 0, 0]);
      expect(_slideRowLeft([4, 4, 8, 0]), [8, 8, 0, 0]);
      expect(_slideRowLeft([4, 2, 2, 0]), [4, 4, 0, 0]);
    });

    test('birleşme kaydırma yönündeki kenardan başlar', () {
      expect(_slideRowLeft([2, 2, 2, 0]), [4, 2, 0, 0]);

      final game = Game2048Logic.fromGrid([
        [2, 2, 2, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      game.move(MoveDirection.right);
      expect(_withoutSpawn(game)[0], [0, 0, 2, 4]);
    });

    test('dört yönde de doğru çalışır', () {
      const start = [
        [2, 0, 0, 2],
        [0, 4, 0, 0],
        [2, 0, 4, 0],
        [0, 0, 0, 2],
      ];
      final expected = {
        MoveDirection.left: [
          [4, 0, 0, 0],
          [4, 0, 0, 0],
          [2, 4, 0, 0],
          [2, 0, 0, 0],
        ],
        MoveDirection.right: [
          [0, 0, 0, 4],
          [0, 0, 0, 4],
          [0, 0, 2, 4],
          [0, 0, 0, 2],
        ],
        MoveDirection.up: [
          [4, 4, 4, 4],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
        ],
        MoveDirection.down: [
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [4, 4, 4, 4],
        ],
      };

      for (final MapEntry(key: direction, value: grid) in expected.entries) {
        final game = Game2048Logic.fromGrid(start, random: Random(1));
        expect(game.move(direction), isTrue, reason: '$direction');
        expect(_withoutSpawn(game), grid, reason: '$direction');
      }
    });

    test('taşların kimliği hamle boyunca korunur', () {
      final game = Game2048Logic.fromGrid([
        [0, 0, 0, 2],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      final id = game.tiles.single.id;

      game.move(MoveDirection.left);
      final moved = game.tiles.firstWhere((t) => t.id == id);
      expect((moved.row, moved.col), (0, 0));
      expect(moved.isNew, isFalse);
    });

    test('birleşen taş işaretlenir, yutulan taş vanishedTiles içindedir', () {
      final game = Game2048Logic.fromGrid([
        [2, 0, 2, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      final ids = game.tiles.map((t) => t.id).toList();

      game.move(MoveDirection.left);

      final merged = game.tiles.firstWhere((t) => t.isMerged);
      expect(merged.value, 4);
      expect((merged.row, merged.col), (0, 0));
      expect(ids, contains(merged.id));

      final vanished = game.vanishedTiles.single;
      expect(vanished.value, 2);
      expect((vanished.row, vanished.col), (0, 0));
      expect(vanished.id, isNot(merged.id));
    });
  });

  group('skor', () {
    test('skor oluşan taşların değeri kadar artar', () {
      final game = Game2048Logic.fromGrid([
        [2, 2, 4, 4],
        [8, 8, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      game.move(MoveDirection.left);
      expect(game.score, 4 + 8 + 16);
    });

    test('birleşme olmayan hamle skoru değiştirmez', () {
      final game = Game2048Logic.fromGrid(
        [
          [0, 2, 0, 4],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
        ],
        random: Random(1),
        score: 100,
      );
      game.move(MoveDirection.left);
      expect(game.score, 100);
    });

    test('highestTile en büyük taşı döner', () {
      final game = Game2048Logic.fromGrid([
        [2, 128, 0, 0],
        [0, 0, 64, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ]);
      expect(game.highestTile, 128);
    });
  });

  group('hamle sonrası yeni taş', () {
    test('geçerli hamleden sonra tam bir yeni taş eklenir', () {
      final game = Game2048Logic.fromGrid([
        [0, 0, 0, 2],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(3));

      expect(game.move(MoveDirection.left), isTrue);
      expect(game.tiles, hasLength(2));
      final spawned = game.tiles.where((t) => t.isNew).toList();
      expect(spawned, hasLength(1));
      expect(spawned.single.value, anyOf(2, 4));
      expect((spawned.single.row, spawned.single.col), isNot((0, 0)));
      expect(game.moves, 1);
    });

    test('hiçbir taş hareket etmezse hamle geçersizdir, durum değişmez', () {
      final game = Game2048Logic.fromGrid([
        [2, 4, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      final before = game.grid;
      var notified = 0;
      game.addListener(() => notified++);

      expect(game.move(MoveDirection.left), isFalse);
      expect(game.move(MoveDirection.up), isFalse);
      expect(game.grid, before);
      expect(game.moves, 0);
      expect(game.canUndo, isFalse);
      expect(notified, 0);
    });

    test('yeni taşların yaklaşık %10\'u 4 olur', () {
      final random = Random(2048);
      var fours = 0;
      const rounds = 2000;
      for (var i = 0; i < rounds; i++) {
        final game = Game2048Logic.fromGrid([
          [0, 0, 0, 2],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
        ], random: random);
        game.move(MoveDirection.left);
        if (game.tiles.firstWhere((t) => t.isNew).value == 4) fours++;
      }
      expect(fours / rounds, closeTo(Game2048Logic.fourProbability, 0.03));
    });
  });

  group('oyun sonu', () {
    test('dolu ve birleşemeyen tahtada oyun biter', () {
      final game = Game2048Logic.fromGrid(_fullNoMoves);
      expect(game.isGameOver(), isTrue);
      for (final d in MoveDirection.values) {
        expect(game.move(d), isFalse);
      }
    });

    test('tahta dolu ama yatay birleşme varsa oyun bitmez', () {
      final game = Game2048Logic.fromGrid([
        [2, 2, 4, 8],
        [4, 8, 2, 4],
        [2, 4, 8, 2],
        [4, 2, 4, 8],
      ]);
      expect(game.isGameOver(), isFalse);
    });

    test('tahta dolu ama dikey birleşme varsa oyun bitmez', () {
      final game = Game2048Logic.fromGrid([
        [2, 4, 2, 4],
        [4, 2, 4, 2],
        [2, 4, 2, 8],
        [4, 2, 4, 8],
      ]);
      expect(game.isGameOver(), isFalse);
    });

    test('boş hücre varsa oyun bitmez', () {
      final grid = _fullNoMoves.map(List.of).toList();
      grid[3][3] = 0;
      expect(Game2048Logic.fromGrid(grid).isGameOver(), isFalse);
    });
  });

  group('kazanma', () {
    test('2048 taşı oluşunca hasWon ve shouldShowWin true olur', () {
      final game = Game2048Logic.fromGrid([
        [1024, 1024, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      expect(game.hasWon, isFalse);

      game.move(MoveDirection.left);
      expect(game.hasWon, isTrue);
      expect(game.shouldShowWin, isTrue);
      expect(game.highestTile, 2048);
    });

    test('keepPlaying sonrası kazanma ekranı tekrar gösterilmez', () {
      final game = Game2048Logic.fromGrid([
        [1024, 1024, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      game
        ..move(MoveDirection.left)
        ..keepPlaying();

      expect(game.hasWon, isTrue);
      expect(game.shouldShowWin, isFalse);
      expect(game.move(MoveDirection.right), isTrue);
    });
  });

  group('geri alma', () {
    test('son hamle geri alınır: tahta, skor ve hamle sayısı', () {
      final game = Game2048Logic.fromGrid([
        [2, 2, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      final before = game.grid;

      game.move(MoveDirection.left);
      expect(game.canUndo, isTrue);

      expect(game.undo(), isTrue);
      expect(game.grid, before);
      expect(game.score, 0);
      expect(game.moves, 0);
      expect(game.vanishedTiles, isEmpty);
    });

    test('yalnızca tek adım geri alınabilir', () {
      final game = Game2048Logic.fromGrid([
        [2, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      game
        ..move(MoveDirection.right)
        ..move(MoveDirection.left);

      expect(game.undo(), isTrue);
      expect(game.canUndo, isFalse);
      expect(game.undo(), isFalse);
    });

    test('kazanma hamlesi geri alınınca hasWon da geri döner', () {
      final game = Game2048Logic.fromGrid([
        [1024, 1024, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      game
        ..move(MoveDirection.left)
        ..undo();
      expect(game.hasWon, isFalse);
    });
  });

  group('yeniden başlatma ve bildirimler', () {
    test('restart tahtayı, skoru ve durumu sıfırlar', () {
      final game = Game2048Logic.fromGrid(
        [
          [1024, 1024, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
        ],
        random: Random(1),
        score: 500,
      );
      game
        ..move(MoveDirection.left)
        ..restart();

      expect(game.tiles, hasLength(2));
      expect(game.score, 0);
      expect(game.moves, 0);
      expect(game.hasWon, isFalse);
      expect(game.canUndo, isFalse);
    });

    test('move, undo, keepPlaying ve restart dinleyicileri tetikler', () {
      final game = Game2048Logic.fromGrid([
        [1024, 1024, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ], random: Random(1));
      var notified = 0;
      game.addListener(() => notified++);

      game.move(MoveDirection.left);
      expect(notified, 1);
      game.undo();
      expect(notified, 2);
      game
        ..move(MoveDirection.left)
        ..keepPlaying();
      expect(notified, 4);
      game.restart();
      expect(notified, 5);
    });

    test('tiles listesi dışarıdan değiştirilemez', () {
      final game = Game2048Logic(random: Random(1));
      expect(() => game.tiles.clear(), throwsUnsupportedError);
    });
  });

  group('Tile', () {
    test('değer eşitliği, hashCode ve copyWith', () {
      const a = Tile(id: 1, value: 2, row: 0, col: 3);
      const b = Tile(id: 1, value: 2, row: 0, col: 3);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.copyWith(value: 4), isNot(a));
      expect(a.copyWith(isMerged: true).id, a.id);
      expect(a.toString(), 'Tile#1(2 @ 0,3)');
    });
  });

  group('rastgele oyun (dayanıklılık)', () {
    test('rastgele hamlelerle oyun sonuna kadar kurallar bozulmaz', () {
      for (var seed = 0; seed < 20; seed++) {
        final random = Random(seed);
        final game = Game2048Logic(random: random);
        var safety = 0;

        while (!game.isGameOver() && safety++ < 5000) {
          final before = game.score;
          final total = game.tiles.fold(0, (s, t) => s + t.value);
          final moved = game.move(
            MoveDirection.values[random.nextInt(MoveDirection.values.length)],
          );
          if (!moved) continue;

          // Taş değerleri toplamı yalnızca yeni taş kadar artar.
          final spawned = game.tiles.singleWhere((t) => t.isNew).value;
          expect(game.tiles.fold(0, (s, t) => s + t.value), total + spawned);
          expect(game.score, greaterThanOrEqualTo(before));
          // Her hücrede en fazla bir taş, değerler 2'nin kuvveti.
          final cells = game.tiles.map((t) => (t.row, t.col)).toSet();
          expect(cells.length, game.tiles.length);
          for (final t in game.tiles) {
            expect(t.value & (t.value - 1), 0);
            expect(t.value, greaterThanOrEqualTo(2));
          }
        }
        expect(game.isGameOver(), isTrue, reason: 'seed $seed');
        expect(game.tiles, hasLength(16));
      }
    });
  });
}
