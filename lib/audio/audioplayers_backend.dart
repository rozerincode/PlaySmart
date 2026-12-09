import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'audio_backend.dart';
import 'sounds.dart';

/// `audioplayers` paketiyle çalışan gerçek ses arka ucu.
///
/// Müzik tek bir döngülü oynatıcıda çalar. Her efekt için küçük bir
/// [AudioPool] tutulur; hızlı art arda dokunuşlarda sesler kesilmeden üst
/// üste binebilir. Efektler ses odağını almaz (`mixWithOthers`), bu yüzden
/// müziği durdurmaz.
///
/// Ses hataları (eksik dosya, desteklenmeyen cihaz) oyunu asla çökertmez;
/// yalnızca hata ayıklama günlüğüne yazılır.
class AudioPlayersBackend implements AudioBackend {
  /// Gerçek ses arka ucunu oluşturur.
  AudioPlayersBackend({this.musicVolume = 0.45});

  /// Müziğin ses seviyesi; efektlerin önüne geçmesin diye düşük tutulur.
  final double musicVolume;

  final AudioPlayer _music = AudioPlayer(playerId: 'music');
  final Map<Sfx, Future<AudioPool>> _pools = {};
  MusicTrack? _loadedTrack;
  Future<void>? _musicSetup;

  // Müzik komutları sırayla uygulanır; hızlı ekran geçişlerinde eski bir
  // "çal" komutu yenisinin ardından çalışıp yanlış parçayı başlatmaz.
  Future<void> _musicQueue = Future.value();

  static final AudioContext _sfxContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  Future<AudioPool> _pool(Sfx sfx) => _pools.putIfAbsent(
    sfx,
    () => AudioPool.create(
      source: AssetSource(sfx.asset),
      maxPlayers: 4,
      audioContext: _sfxContext,
    ),
  );

  Future<void> _setupMusic() => _musicSetup ??= Future.wait([
    _music.setReleaseMode(ReleaseMode.loop),
    _music.setVolume(musicVolume),
  ]);

  @override
  Future<void> preload() =>
      _guard(() => Future.wait([for (final sfx in Sfx.values) _pool(sfx)]));

  @override
  Future<void> playSfx(Sfx sfx) => _guard(() async {
    final pool = await _pool(sfx);
    await pool.start(volume: sfx.volume);
  });

  @override
  Future<void> playMusic(MusicTrack track, {bool fromStart = false}) =>
      _enqueue(() async {
        await _setupMusic();
        if (_loadedTrack != track) {
          _loadedTrack = track;
          await _music.setSource(AssetSource(track.asset));
        }
        if (fromStart) await _music.seek(Duration.zero);
        await _music.resume();
      });

  @override
  Future<void> pauseMusic() => _enqueue(_music.pause);

  @override
  Future<void> dispose() => _guard(() async {
    await _music.dispose();
    final pools = await Future.wait(_pools.values);
    await Future.wait([for (final pool in pools) pool.dispose()]);
    _pools.clear();
  });

  Future<void> _enqueue(Future<void> Function() action) =>
      _musicQueue = _musicQueue.then((_) => _guard(action));

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      debugPrint('Ses hatası: $error');
    }
  }
}
