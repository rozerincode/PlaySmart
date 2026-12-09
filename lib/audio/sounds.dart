/// Uygulamadaki kısa ses efektleri.
///
/// Her efekt `assets/audio/sfx/<file>.mp3` dosyasına karşılık gelir. Kaynak ve
/// lisans bilgisi `assets/audio/CREDITS.md` içindedir.
enum Sfx {
  /// Menüde bir karta ya da düğmeye dokunma.
  tap('tap', volume: 0.6),

  /// Geri sayımdaki her sayı (3, 2, 1).
  countdownTick('countdown_tick', volume: 0.7),

  /// Geri sayımın "Başla!" adımı.
  countdownGo('countdown_go'),

  /// Duraklatma penceresinin açılması.
  pause('pause', volume: 0.7),

  /// 2048'de taşların kayması.
  swipe('swipe', volume: 0.8),

  /// 2048'de iki taşın birleşmesi.
  merge('merge'),

  /// Doğru cevap (Matematik, Kelime).
  correct('correct'),

  /// Yanlış cevap ya da süre dolması (Matematik, Kelime).
  wrong('wrong', volume: 0.8),

  /// Kuşun iyi bir yiyecek yakalaması.
  catchGood('catch_good', volume: 0.8),

  /// Kuşun taş ya da çöp yakalaması.
  catchBad('catch_bad'),

  /// Uzaylının vurulup patlaması.
  alienHit('alien_hit', volume: 0.7),

  /// Bir uzaylının kaçması.
  alienMiss('alien_miss', volume: 0.8),

  /// Oyunun bitmesi (rekor yok).
  gameOver('game_over', volume: 0.8),

  /// Yeni rekor.
  newRecord('new_record');

  const Sfx(this.file, {this.volume = 1});

  /// Uzantısız dosya adı.
  final String file;

  /// Efektin kendi ses seviyesi (0–1); efektler arası dengeyi sağlar.
  final double volume;

  /// `assets/` önekinden sonraki varlık yolu.
  String get asset => 'audio/sfx/$file.mp3';
}

/// Arka plan müzikleri; döngü halinde çalınır.
enum MusicTrack {
  /// Açılış ve ana menü müziği.
  menu,

  /// Oyunların arka plan müziği.
  game;

  /// `assets/` önekinden sonraki varlık yolu.
  String get asset => 'audio/music/$name.mp3';
}
