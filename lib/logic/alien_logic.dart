import 'dart:math';

import 'package:flutter/foundation.dart';

/// Ekranda beliren tek bir uzaylı.
///
/// Konum oyun alanına oranlıdır: `x` ve `y` 0..1 aralığında uzaylının
/// merkezidir (0,0 sol üst köşe).
@immutable
class Alien {
  /// Yeni bir uzaylı oluşturur.
  const Alien({
    required this.id,
    required this.x,
    required this.y,
    required this.bornAt,
    required this.lifetime,
    this.isGolden = false,
  });

  /// Uzaylıyı ayırt eden benzersiz sayı (dokunma ve `Key` için).
  final int id;

  /// Yatay merkez (0..1).
  final double x;

  /// Dikey merkez (0..1).
  final double y;

  /// Belirdiği an (oyun başından beri geçen saniye).
  final double bornAt;

  /// Kaçmadan önce ekranda kalacağı süre (saniye).
  final double lifetime;

  /// Nadir altın uzaylı; [AlienLogic.goldenPoints] puan verir.
  final bool isGolden;

  /// Vurulunca kazanılan puan.
  int get points => isGolden ? AlienLogic.goldenPoints : AlienLogic.points;

  /// [now] anında kalan ömrün oranı (1 = yeni belirdi, 0 = kaçıyor).
  /// Arayüz uzaylının etrafındaki halkayı bununla çizer.
  double lifeLeft(double now) =>
      (1 - (now - bornAt) / lifetime).clamp(0.0, 1.0);
}

/// Uzaylı Avı'nın kuralları (rapor §5.5).
///
/// - Oyun alanında rastgele konumlarda uzaylılar belirir; oyuncu dokunarak
///   vurur ([hit]). Normal uzaylı [points], nadir altın uzaylı
///   [goldenPoints] puan verir.
/// - Süresi içinde vurulmayan uzaylı kaçar. [maxMisses] kaçırmada oyun biter.
///   Boşluğa dokunmak ceza getirmez.
/// - Oyun ilerledikçe uzaylılar daha kısa süre kalır, daha sık ve aynı anda
///   daha çok belirir.
/// - Her vuruşun tepki süresi ölçülür; ortalaması [averageReaction].
///
/// Zamanı arayüz tutar: ekran bir `Ticker` ile her karede [update] çağırır.
/// Bütün konumlar oyun alanına oranlıdır, mantık widget içermez. Testte sabit
/// sonuç için constructor'a tohumlu bir [Random] verilebilir.
class AlienLogic extends ChangeNotifier {
  /// Yeni bir oyun başlatır.
  AlienLogic({Random? random}) : _random = random ?? Random();

  /// Oyunu bitiren kaçırma sayısı.
  static const int maxMisses = 3;

  /// Normal uzaylının puanı.
  static const int points = 10;

  /// Altın uzaylının puanı.
  static const int goldenPoints = 30;

  /// Altın uzaylı çıkma olasılığı.
  static const double goldenChance = 0.08;

  /// Uzaylının oyun alanına oranla çapı (yerleşim ve çakışma için).
  static const double alienSize = 0.18;

  /// Başlangıçta bir uzaylının ekranda kalma süresi (saniye).
  static const double startLifetime = 1.8;

  /// En kısa kalma süresi (saniye).
  static const double minLifetime = 0.7;

  /// Altın uzaylının kalma süresi çarpanı (daha kısa kalır).
  static const double goldenLifetimeFactor = 0.7;

  /// Başlangıçta iki uzaylı arasındaki süre (saniye).
  static const double startSpawnInterval = 1.0;

  /// İki uzaylı arasındaki en kısa süre (saniye).
  static const double minSpawnInterval = 0.4;

  /// Aynı anda ekranda olabilecek en fazla uzaylı.
  static const int maxAliensCap = 4;

  /// Tek karede işlenecek en uzun süre (saniye).
  static const double maxFrameSeconds = 0.1;

  final Random _random;
  final List<Alien> _aliens = [];
  final List<double> _reactions = [];
  double _now = 0;
  double _untilSpawn = 0.3;
  int _score = 0;
  int _misses = 0;
  int _hits = 0;
  int _nextId = 0;
  int _eventId = 0;
  AlienHitEvent? _lastHit;
  AlienEscapeEvent? _lastEscape;

  /// Ekrandaki uzaylılar.
  List<Alien> get aliens => List.unmodifiable(_aliens);

  /// Toplam skor.
  int get score => _score;

  /// Kaçırılan uzaylı sayısı.
  int get misses => _misses;

  /// Vurulan uzaylı sayısı.
  int get hits => _hits;

  /// Oyun başından beri geçen süre (saniye).
  double get now => _now;

  /// Oyun başından beri geçen süre.
  Duration get elapsed => Duration(microseconds: (_now * 1e6).round());

  /// [maxMisses] kaçırmaya ulaşıldıysa true.
  bool get isGameOver => _misses >= maxMisses;

  /// Son vuruş olayı (patlama animasyonu ve titreşim için).
  AlienHitEvent? get lastHit => _lastHit;

  /// Son kaçış olayı ("kaçtı!" yazısı için).
  AlienEscapeEvent? get lastEscape => _lastEscape;

  /// Son vuruşun tepki süresi; vuruş yoksa null.
  Duration? get lastReaction =>
      _reactions.isEmpty ? null : _ms(_reactions.last);

  /// Ortalama tepki süresi; vuruş yoksa null.
  Duration? get averageReaction => _reactions.isEmpty
      ? null
      : _ms(_reactions.reduce((a, b) => a + b) / _reactions.length);

  /// O anki uzaylı kalma süresi (saniye); zamanla kısalır.
  double get lifetime => max(startLifetime - _now * 0.02, minLifetime);

  /// O anki iki uzaylı arasındaki süre (saniye); zamanla kısalır.
  double get spawnInterval =>
      max(startSpawnInterval - _now * 0.012, minSpawnInterval);

  /// Aynı anda ekranda olabilecek uzaylı sayısı; her 15 saniyede bir artar.
  int get maxAliens => min(1 + (_now ~/ 15), maxAliensCap);

  /// Oyunu [dt] kadar ilerletir: süresi dolan uzaylıları kaçırır ve yenilerini
  /// çıkarır. Oyun bittiyse bir şey yapmaz.
  void update(Duration dt) {
    if (isGameOver) return;
    final seconds = min(dt.inMicroseconds / 1e6, maxFrameSeconds);
    if (seconds <= 0) return;
    _now += seconds;

    _aliens.removeWhere((alien) {
      if (_now - alien.bornAt < alien.lifetime) return false;
      if (!isGameOver) {
        _misses++;
        _lastEscape = AlienEscapeEvent(id: _eventId++, alien: alien);
      }
      return true;
    });
    if (isGameOver) {
      _aliens.clear();
      notifyListeners();
      return;
    }

    _untilSpawn -= seconds;
    if (_untilSpawn <= 0) {
      if (_aliens.length < maxAliens) _spawnRandom();
      _untilSpawn = spawnInterval;
    }
    notifyListeners();
  }

  /// [id] uzaylısına dokunulduğunu bildirir; vurulduysa true döner.
  ///
  /// Uzaylı zaten kaçtıysa ya da oyun bittiyse false döner.
  bool hit(int id) {
    if (isGameOver) return false;
    final index = _aliens.indexWhere((a) => a.id == id);
    if (index < 0) return false;
    final alien = _aliens.removeAt(index);
    _score += alien.points;
    _hits++;
    _reactions.add(_now - alien.bornAt);
    _lastHit = AlienHitEvent(id: _eventId++, alien: alien);
    // Bir uzaylı vurulunca sıradaki daha çabuk gelsin; ekran boş kalmasın.
    if (_aliens.isEmpty) _untilSpawn = min(_untilSpawn, 0.25);
    notifyListeners();
    return true;
  }

  /// Oyunu baştan başlatır.
  void restart() {
    _aliens.clear();
    _reactions.clear();
    _now = 0;
    _untilSpawn = 0.3;
    _score = 0;
    _misses = 0;
    _hits = 0;
    _lastHit = null;
    _lastEscape = null;
    notifyListeners();
  }

  /// Testlerde belirli bir uzaylıyı belirli bir konuma koymak için.
  @visibleForTesting
  Alien spawn({
    double x = 0.5,
    double y = 0.5,
    bool isGolden = false,
    double? lifetime,
  }) {
    final alien = Alien(
      id: _nextId++,
      x: x,
      y: y,
      bornAt: _now,
      lifetime:
          lifetime ??
          (isGolden ? this.lifetime * goldenLifetimeFactor : this.lifetime),
      isGolden: isGolden,
    );
    _aliens.add(alien);
    return alien;
  }

  void _spawnRandom() {
    const margin = alienSize / 2;
    double randomCoord() => margin + _random.nextDouble() * (1 - 2 * margin);

    // Diğer uzaylılarla üst üste binmeyen bir yer aranır; bulunamazsa
    // son denenen konum kullanılır.
    var x = randomCoord();
    var y = randomCoord();
    for (var attempt = 0; attempt < 8 && _overlapsAny(x, y); attempt++) {
      x = randomCoord();
      y = randomCoord();
    }
    spawn(x: x, y: y, isGolden: _random.nextDouble() < goldenChance);
  }

  bool _overlapsAny(double x, double y) => _aliens.any(
    (a) => (a.x - x).abs() < alienSize && (a.y - y).abs() < alienSize,
  );

  static Duration _ms(double seconds) =>
      Duration(milliseconds: (seconds * 1000).round());
}

/// Bir uzaylının vurulma olayı.
@immutable
class AlienHitEvent {
  /// Yeni bir olay oluşturur.
  const AlienHitEvent({required this.id, required this.alien});

  /// Olayı ayırt eden artan sayı.
  final int id;

  /// Vurulan uzaylı (konumu patlama animasyonu için).
  final Alien alien;
}

/// Bir uzaylının kaçma olayı.
@immutable
class AlienEscapeEvent {
  /// Yeni bir olay oluşturur.
  const AlienEscapeEvent({required this.id, required this.alien});

  /// Olayı ayırt eden artan sayı.
  final int id;

  /// Kaçan uzaylı.
  final Alien alien;
}
