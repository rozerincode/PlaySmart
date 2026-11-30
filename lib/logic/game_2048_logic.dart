import 'dart:math';

import 'package:flutter/foundation.dart';

/// Taşların kaydırılabileceği dört yön.
enum MoveDirection {
  /// Yukarı kaydırma.
  up,

  /// Aşağı kaydırma.
  down,

  /// Sola kaydırma.
  left,

  /// Sağa kaydırma.
  right,
}

/// Tahtadaki tek bir taş.
///
/// [id] taşın ömrü boyunca sabittir; arayüz bu sayede taşı eski konumundan
/// yenisine kaydırarak canlandırabilir.
@immutable
class Tile {
  /// Yeni bir taş oluşturur.
  const Tile({
    required this.id,
    required this.value,
    required this.row,
    required this.col,
    this.isNew = false,
    this.isMerged = false,
  });

  /// Taşın kalıcı kimliği.
  final int id;

  /// Taşın değeri (2, 4, 8, ...).
  final int value;

  /// Satır (0 = en üst).
  final int row;

  /// Sütun (0 = en sol).
  final int col;

  /// Son hamlede yeni eklendiyse true (belirme animasyonu için).
  final bool isNew;

  /// Son hamlede birleşerek oluştuysa true (büyüme animasyonu için).
  final bool isMerged;

  /// Belirtilen alanları değiştirilmiş bir kopya döner.
  Tile copyWith({
    int? value,
    int? row,
    int? col,
    bool? isNew,
    bool? isMerged,
  }) => Tile(
    id: id,
    value: value ?? this.value,
    row: row ?? this.row,
    col: col ?? this.col,
    isNew: isNew ?? this.isNew,
    isMerged: isMerged ?? this.isMerged,
  );

  @override
  bool operator ==(Object other) =>
      other is Tile &&
      other.id == id &&
      other.value == value &&
      other.row == row &&
      other.col == col &&
      other.isNew == isNew &&
      other.isMerged == isMerged;

  @override
  int get hashCode => Object.hash(id, value, row, col, isNew, isMerged);

  @override
  String toString() => 'Tile#$id($value @ $row,$col)';
}

/// 2048 oyununun kuralları (rapor §5.1).
///
/// - 4x4 tahtada taşlar dört yönden birine kaydırılır.
/// - Aynı değerli iki taş çarpışınca birleşir; bir taş aynı hamlede
///   **yalnızca bir kez** birleşebilir.
/// - Skor, birleşmeyle oluşan taşların değerleri toplamıdır.
/// - Geçerli her hamleden sonra boş bir hücreye 2 (%90) ya da 4 (%10) eklenir.
/// - Boş hücre ve birleşebilecek komşu kalmadığında oyun biter.
///
/// Flutter widget'larına bağımlı değildir; testte sabit sonuç için
/// constructor'a tohumlu bir [Random] verilebilir.
class Game2048Logic extends ChangeNotifier {
  /// Yeni bir oyun başlatır (iki başlangıç taşıyla).
  Game2048Logic({Random? random}) : _random = random ?? Random() {
    _reset();
  }

  /// Verilen değer matrisinden oyun oluşturur (0 = boş hücre).
  ///
  /// Yalnızca testlerde belirli tahta durumlarını kurmak için kullanılır.
  @visibleForTesting
  Game2048Logic.fromGrid(
    List<List<int>> grid, {
    Random? random,
    this._score = 0,
  }) : assert(grid.length == size && grid.every((r) => r.length == size)),
       _random = random ?? Random() {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] != 0) {
          _tiles.add(Tile(id: _nextId++, value: grid[r][c], row: r, col: c));
        }
      }
    }
    _hasWon = _tiles.any((t) => t.value >= winValue);
  }

  /// Tahtanın kenar uzunluğu.
  static const int size = 4;

  /// Kazanmak için ulaşılması gereken taş değeri.
  static const int winValue = 2048;

  /// Yeni taşın 4 olma olasılığı.
  static const double fourProbability = 0.1;

  final Random _random;
  final List<Tile> _tiles = [];
  List<Tile> _vanished = const [];
  int _nextId = 0;
  int _score = 0;
  int _moves = 0;
  bool _hasWon = false;
  bool _keepPlaying = false;
  _Snapshot? _undo;

  /// Tahtadaki taşlar.
  List<Tile> get tiles => List.unmodifiable(_tiles);

  /// Son hamlede başka bir taşla birleşip yok olan taşlar, birleştikleri
  /// konumda. Arayüz bunları kaydırıp altta söndürmek için kullanır.
  List<Tile> get vanishedTiles => _vanished;

  /// Toplam skor.
  int get score => _score;

  /// Yapılan geçerli hamle sayısı.
  int get moves => _moves;

  /// Tahtadaki en büyük taş değeri.
  int get highestTile => _tiles.fold(0, (m, t) => max(m, t.value));

  /// 2048 taşına ulaşıldıysa true.
  bool get hasWon => _hasWon;

  /// Kazanma ekranı gösterilmeli mi? [keepPlaying] çağrılınca false olur.
  bool get shouldShowWin => _hasWon && !_keepPlaying;

  /// Son hamle geri alınabiliyorsa true (tek adım).
  bool get canUndo => _undo != null;

  /// Değer matrisi; boş hücreler 0'dır.
  List<List<int>> get grid {
    final result = List.generate(size, (_) => List.filled(size, 0));
    for (final t in _tiles) {
      result[t.row][t.col] = t.value;
    }
    return result;
  }

  /// Boş hücre ya da birleşebilecek komşu taş kalmadıysa true.
  bool isGameOver() {
    if (_tiles.length < size * size) return false;
    final g = grid;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (c + 1 < size && g[r][c] == g[r][c + 1]) return false;
        if (r + 1 < size && g[r][c] == g[r + 1][c]) return false;
      }
    }
    return true;
  }

  /// Taşları [direction] yönüne kaydırır.
  ///
  /// Tahtada bir değişiklik olduysa yeni taş ekler ve true döner; hiçbir taş
  /// hareket etmediyse (geçersiz hamle) durum değişmez ve false döner.
  bool move(MoveDirection direction) {
    if (isGameOver()) return false;

    final byPosition = {for (final t in _tiles) (t.row, t.col): t};
    final next = <Tile>[];
    final vanished = <Tile>[];
    var gained = 0;
    var changed = false;

    for (var i = 0; i < size; i++) {
      final line = _line(direction, i);
      var target = 0;
      var lastCanMerge = false;

      for (final position in line) {
        final tile = byPosition[position];
        if (tile == null) continue;

        final last = next.isEmpty ? null : next.last;
        if (lastCanMerge && last != null && last.value == tile.value) {
          // Önceki taşla birleş; bu satırda bir daha birleşemez.
          final merged = last.copyWith(value: last.value * 2, isMerged: true);
          next[next.length - 1] = merged;
          vanished.add(tile.copyWith(row: merged.row, col: merged.col));
          gained += merged.value;
          lastCanMerge = false;
          changed = true;
        } else {
          final (row, col) = line[target++];
          if (row != tile.row || col != tile.col) changed = true;
          next.add(
            tile.copyWith(row: row, col: col, isNew: false, isMerged: false),
          );
          lastCanMerge = true;
        }
      }
    }

    if (!changed) return false;

    _undo = _Snapshot(
      tiles: List.of(_tiles),
      score: _score,
      moves: _moves,
      hasWon: _hasWon,
    );
    _tiles
      ..clear()
      ..addAll(next);
    _vanished = List.unmodifiable(vanished);
    _score += gained;
    _moves++;
    if (!_hasWon && _tiles.any((t) => t.value >= winValue)) _hasWon = true;
    _spawn();
    notifyListeners();
    return true;
  }

  /// Son hamleyi geri alır; geri alınacak hamle yoksa false döner.
  bool undo() {
    final snapshot = _undo;
    if (snapshot == null) return false;
    _tiles
      ..clear()
      ..addAll(
        snapshot.tiles.map((t) => t.copyWith(isNew: false, isMerged: false)),
      );
    _score = snapshot.score;
    _moves = snapshot.moves;
    _hasWon = snapshot.hasWon;
    _vanished = const [];
    _undo = null;
    notifyListeners();
    return true;
  }

  /// 2048'e ulaşıldıktan sonra oyuna devam edilmesini sağlar.
  void keepPlaying() {
    if (_keepPlaying) return;
    _keepPlaying = true;
    notifyListeners();
  }

  /// Oyunu sıfırlayıp yeniden başlatır.
  void restart() {
    _reset();
    notifyListeners();
  }

  void _reset() {
    _tiles.clear();
    _vanished = const [];
    _score = 0;
    _moves = 0;
    _hasWon = false;
    _keepPlaying = false;
    _undo = null;
    _spawn();
    _spawn();
  }

  /// Rastgele boş bir hücreye 2 ya da 4 ekler.
  void _spawn() {
    final occupied = {for (final t in _tiles) (t.row, t.col)};
    final empty = [
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++)
          if (!occupied.contains((r, c))) (r, c),
    ];
    if (empty.isEmpty) return;
    final (row, col) = empty[_random.nextInt(empty.length)];
    final value = _random.nextDouble() < fourProbability ? 4 : 2;
    _tiles.add(
      Tile(id: _nextId++, value: value, row: row, col: col, isNew: true),
    );
  }

  /// [direction] yönündeki [index]. satır/sütunun hücreleri; ilk eleman
  /// taşların yığılacağı kenardır.
  static List<(int, int)> _line(MoveDirection direction, int index) {
    final ascending = List<int>.generate(size, (i) => i);
    final descending = ascending.reversed.toList();
    return switch (direction) {
      MoveDirection.left => [for (final c in ascending) (index, c)],
      MoveDirection.right => [for (final c in descending) (index, c)],
      MoveDirection.up => [for (final r in ascending) (r, index)],
      MoveDirection.down => [for (final r in descending) (r, index)],
    };
  }
}

/// Geri alma için hamle öncesi durum.
class _Snapshot {
  const _Snapshot({
    required this.tiles,
    required this.score,
    required this.moves,
    required this.hasWon,
  });

  final List<Tile> tiles;
  final int score;
  final int moves;
  final bool hasWon;
}
