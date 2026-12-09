import 'sounds.dart';

/// Sesi gerçekten çalan katmanın soyut arayüzü.
///
/// [AudioController] somut bir ses paketine değil bu arayüze bağımlıdır;
/// böylece testlerde ses çıkarmayan [SilentAudioBackend] kullanılabilir.
abstract interface class AudioBackend {
  /// Efektleri önceden yükler; ilk çalışta gecikme olmaz.
  Future<void> preload();

  /// [sfx] efektini bir kez çalar. Aynı efekt üst üste binebilir.
  Future<void> playSfx(Sfx sfx);

  /// [track] müziğini döngüde çalar. Aynı parça duraklatılmışsa kaldığı
  /// yerden devam eder; başka bir parça çalıyorsa onun yerine geçer.
  /// [fromStart] true ise parça her durumda baştan başlar.
  Future<void> playMusic(MusicTrack track, {bool fromStart = false});

  /// Müziği duraklatır (konum korunur).
  Future<void> pauseMusic();

  /// Tüm oynatıcıları serbest bırakır (FOG-3).
  Future<void> dispose();
}

/// Hiç ses çıkarmayan arka uç; widget testlerinde kullanılır.
class SilentAudioBackend implements AudioBackend {
  /// Sessiz arka uç oluşturur.
  const SilentAudioBackend();

  @override
  Future<void> preload() async {}

  @override
  Future<void> playSfx(Sfx sfx) async {}

  @override
  Future<void> playMusic(MusicTrack track, {bool fromStart = false}) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> dispose() async {}
}
