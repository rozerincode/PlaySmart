import 'dart:math';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';

/// Kuş Oyunu'nda gökten düşen nesne türleri.
enum FoodKind {
  /// Solucan: iyi yiyecek.
  worm(points: 10, label: 'Solucan'),

  /// Tohum: iyi yiyecek.
  seed(points: 5, label: 'Tohum'),

  /// Meyve: en değerli iyi yiyecek.
  fruit(points: 15, label: 'Meyve'),

  /// Taş: yakalanırsa bir can gider.
  stone(points: 0, label: 'Taş'),

  /// Çöp: yakalanırsa bir can gider.
  trash(points: 0, label: 'Çöp');

  const FoodKind({required this.points, required this.label});

  /// Yakalanınca kazanılan puan (zararlı nesnelerde 0).
  final int points;

  /// Arayüzde gösterilen Türkçe ad.
  final String label;

  /// İyi yiyecekse true; zararlıysa false.
  bool get isGood => points > 0;

  /// İyi yiyecek türleri.
  static const List<FoodKind> good = [worm, seed, fruit];

  /// Zararlı nesne türleri.
  static const List<FoodKind> bad = [stone, trash];
}

/// Kuşun yüz ifadesi; son yakalanan nesneye göre kısa süre değişir.
enum BirdMood {
  /// Varsayılan ifade.
  neutral,

  /// İyi yiyecek yakaladı.
  happy,

  /// Zararlı nesne yakaladı.
  sad,
}

/// Düşmekte olan tek bir nesne.
///
/// Konum oyun alanına oranlıdır: `x` ve `y` 0..1 aralığında nesnenin
/// merkezidir (0,0 sol üst köşe).
class FallingItem {
  /// Yeni bir nesne oluşturur.
  FallingItem({
    required this.id,
    required this.kind,
    required this.x,
    required this.y,
  });

  /// Nesneyi ayırt eden benzersiz sayı (arayüzde `Key` için).
  final int id;

  /// Nesnenin türü.
  final FoodKind kind;

  /// Yatay merkez (0..1).
  final double x;

  /// Dikey merkez (0..1); düştükçe artar.
  double y;

  /// Çarpışma kutusu (oranlı koordinatlarda).
  Rect get rect => Rect.fromCenter(
    center: Offset(x, y),
    width: BirdLogic.itemSize,
    height: BirdLogic.itemSize,
  );
}

/// Bir yakalama olayı; arayüz "+10" yazısı ve titreşim için kullanır.
@immutable
class CatchEvent {
  /// Yeni bir olay oluşturur.
  const CatchEvent({required this.id, required this.kind, required this.x});

  /// Olayı ayırt eden artan sayı.
  final int id;

  /// Yakalanan nesnenin türü.
  final FoodKind kind;

  /// Yakalandığı yatay konum (0..1).
  final double x;
}

/// Kuş Oyunu'nun kuralları (rapor §5.4).
///
/// - Kuş oyun alanının altındadır ve yalnızca yatay hareket eder
///   ([moveBirdTo], [moveBirdBy]).
/// - Yukarıdan rastgele nesneler düşer. Solucan, tohum ve meyve puan
///   kazandırır; taş ve çöp yakalanırsa bir can gider. [maxLives] can bitince
///   oyun biter. Yere düşen nesneler cezasızdır.
/// - Oyun ilerledikçe nesneler daha hızlı düşer ve daha sık belirir.
/// - Çarpışma, kuşun ve nesnenin kutuları arasında [Rect.overlaps] ile
///   bulunur.
///
/// Oyun döngüsünü arayüz tutar: ekran bir `Ticker` ile her karede
/// [update] çağırır (FOG-2). Bütün ölçüler oyun alanına oranlıdır (0..1), bu
/// yüzden mantık ekran boyutundan bağımsızdır ve widget içermez. Testte
/// sabit sonuç için constructor'a tohumlu bir [Random] verilebilir.
class BirdLogic extends ChangeNotifier {
  /// Yeni bir oyun başlatır.
  BirdLogic({Random? random}) : _random = random ?? Random();

  /// Başlangıç can sayısı.
  static const int maxLives = 3;

  /// Kuşun genişliği (oyun alanı genişliğine oranla).
  static const double birdWidth = 0.18;

  /// Kuşun yüksekliği (oyun alanı yüksekliğine oranla).
  static const double birdHeight = 0.09;

  /// Kuşun merkezinin dikey konumu.
  static const double birdY = 0.86;

  /// Düşen nesnelerin boyutu.
  static const double itemSize = 0.08;

  /// Başlangıç düşme hızı (saniyede oyun alanı yüksekliği).
  static const double startSpeed = 0.28;

  /// Ulaşılabilecek en yüksek düşme hızı.
  static const double maxSpeed = 0.75;

  /// İlk nesneler arasındaki süre (saniye).
  static const double startSpawnInterval = 1.1;

  /// Nesneler arasındaki en kısa süre (saniye).
  static const double minSpawnInterval = 0.4;

  /// Kuşun mutlu/üzgün ifadesinin sürdüğü süre (saniye).
  static const double moodDuration = 0.6;

  /// Tek karede işlenecek en uzun süre; takılmalarda nesnelerin
  /// kuşun içinden "ışınlanmasını" önler.
  static const double maxFrameSeconds = 0.1;

  final Random _random;
  final List<FallingItem> _items = [];
  double _birdX = 0.5;
  double _elapsed = 0;
  double _untilSpawn = 0.6;
  double _moodLeft = 0;
  BirdMood _mood = BirdMood.neutral;
  int _score = 0;
  int _lives = maxLives;
  int _caught = 0;
  int _nextId = 0;
  int _eventId = 0;
  CatchEvent? _lastCatch;

  /// Kuşun yatay merkezi (0..1).
  double get birdX => _birdX;

  /// Kuşun çarpışma kutusu.
  Rect get birdRect => Rect.fromCenter(
    center: Offset(_birdX, birdY),
    width: birdWidth,
    height: birdHeight,
  );

  /// Ekranda düşmekte olan nesneler.
  List<FallingItem> get items => List.unmodifiable(_items);

  /// Toplam skor.
  int get score => _score;

  /// Kalan can.
  int get lives => _lives;

  /// Yakalanan iyi yiyecek sayısı.
  int get caughtCount => _caught;

  /// Oyunun başından beri geçen süre.
  Duration get elapsed => Duration(microseconds: (_elapsed * 1e6).round());

  /// Kuşun o anki ifadesi.
  BirdMood get mood => _mood;

  /// Son yakalama olayı; hiç yakalama olmadıysa null.
  CatchEvent? get lastCatch => _lastCatch;

  /// Canlar bittiyse true.
  bool get isGameOver => _lives <= 0;

  /// O anki düşme hızı (saniyede oyun alanı yüksekliği).
  double get fallSpeed => min(startSpeed + _elapsed * 0.012, maxSpeed);

  /// O anki iki nesne arasındaki süre (saniye).
  double get spawnInterval =>
      max(startSpawnInterval - _elapsed * 0.012, minSpawnInterval);

  /// Zararlı nesne çıkma olasılığı; zamanla %25'ten %40'a çıkar.
  double get badChance => min(0.25 + _elapsed * 0.003, 0.4);

  /// Kuşu [x] konumuna taşır; kenarlardan taşmaz.
  void moveBirdTo(double x) {
    if (isGameOver) return;
    final clamped = x.clamp(birdWidth / 2, 1 - birdWidth / 2);
    if (clamped == _birdX) return;
    _birdX = clamped;
    notifyListeners();
  }

  /// Kuşu [dx] kadar kaydırır (sürükleme için).
  void moveBirdBy(double dx) => moveBirdTo(_birdX + dx);

  /// Oyunu [dt] kadar ilerletir: yeni nesne çıkarır, nesneleri düşürür ve
  /// çarpışmaları işler. Oyun bittiyse bir şey yapmaz.
  void update(Duration dt) {
    if (isGameOver) return;
    final seconds = min(dt.inMicroseconds / 1e6, maxFrameSeconds);
    if (seconds <= 0) return;

    _elapsed += seconds;
    _untilSpawn -= seconds;
    if (_untilSpawn <= 0) {
      _spawnRandom();
      _untilSpawn += spawnInterval;
    }

    if (_moodLeft > 0) {
      _moodLeft -= seconds;
      if (_moodLeft <= 0) _mood = BirdMood.neutral;
    }

    final dy = fallSpeed * seconds;
    final bird = birdRect;
    _items.removeWhere((item) {
      item.y += dy;
      if (item.rect.overlaps(bird)) {
        _catch(item);
        return true;
      }
      // Alttan tamamen çıktı: cezasız kaybolur.
      return item.y - itemSize / 2 > 1;
    });
    // Oyun bittiyse ekranda kalan nesneler temizlenir.
    if (isGameOver) _items.clear();
    notifyListeners();
  }

  /// Oyunu baştan başlatır.
  void restart() {
    _items.clear();
    _birdX = 0.5;
    _elapsed = 0;
    _untilSpawn = 0.6;
    _moodLeft = 0;
    _mood = BirdMood.neutral;
    _score = 0;
    _lives = maxLives;
    _caught = 0;
    _lastCatch = null;
    notifyListeners();
  }

  /// Testlerde belirli bir nesneyi belirli bir konuma koymak için.
  @visibleForTesting
  FallingItem spawn(FoodKind kind, {required double x, double y = 0}) {
    final item = FallingItem(id: _nextId++, kind: kind, x: x, y: y);
    _items.add(item);
    return item;
  }

  void _spawnRandom() {
    final kinds = _random.nextDouble() < badChance
        ? FoodKind.bad
        : FoodKind.good;
    final kind = kinds[_random.nextInt(kinds.length)];
    const margin = itemSize / 2;
    final x = margin + _random.nextDouble() * (1 - 2 * margin);
    spawn(kind, x: x, y: -itemSize / 2);
  }

  void _catch(FallingItem item) {
    // Aynı karede son can gittiyse sonraki çarpışmalar sayılmaz.
    if (isGameOver) return;
    if (item.kind.isGood) {
      _score += item.kind.points;
      _caught++;
      _mood = BirdMood.happy;
    } else {
      _lives--;
      _mood = BirdMood.sad;
    }
    _moodLeft = moodDuration;
    _lastCatch = CatchEvent(id: _eventId++, kind: item.kind, x: item.x);
  }
}
