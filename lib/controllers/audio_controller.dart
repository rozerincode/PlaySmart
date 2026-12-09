import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../audio/audio_backend.dart';
import '../audio/sounds.dart';
import 'settings_controller.dart';

/// Ses efektlerini ve arka plan müziğini yöneten sınıf.
///
/// Kullanıcının ses/müzik tercihlerini [SettingsController]'dan okur.
/// Uygulama arka plana geçince müziği duraklatır, öne gelince devam ettirir
/// (FG-5). Hangi müziğin çalacağı açık ekranlara göre belirlenir: her
/// [BackgroundMusic] widget'ı bir parça ister, en son açılan ekranınki çalar.
///
/// ```dart
/// context.playSfx(Sfx.correct);
/// ```
class AudioController with WidgetsBindingObserver {
  /// Somut ses paketine değil [AudioBackend] arayüzüne bağımlıdır.
  AudioController({required this._backend, required this._settings}) {
    _settings.addListener(_syncMusic);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_backend.preload());
  }

  final AudioBackend _backend;
  final SettingsController _settings;

  // İstenen parçalar, açılış sırasıyla; sonuncusu çalar.
  final List<MusicTrack> _requested = [];
  MusicTrack? _playing;
  // Bir sonraki çalışta parça baştan başlasın mı?
  bool _restartPending = false;
  bool _inForeground = true;

  /// Ağaçta [AudioController] varsa onu, yoksa null döner.
  ///
  /// Ortak widget'lar ses denetleyicisi olmadan da (ör. tek başına widget
  /// testlerinde) çalışabilsin diye kullanılır.
  static AudioController? maybeOf(BuildContext context) {
    try {
      return Provider.of<AudioController>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Şu anda çalması gereken parça (müzik kapalıysa da döner).
  MusicTrack? get currentTrack => _requested.lastOrNull;

  /// Ses efektleri açıksa [sfx] efektini çalar.
  void play(Sfx sfx) {
    if (!_settings.soundEnabled || !_inForeground) return;
    unawaited(_backend.playSfx(sfx));
  }

  /// [track] parçasını ister ve baştan başlatır; önceki istekler korunur.
  void requestMusic(MusicTrack track) {
    _requested.add(track);
    restartMusic();
  }

  /// Çalan parçayı baştan başlatır (ör. oyun yeniden başlatılınca).
  ///
  /// Müzik kapalıysa ya da uygulama arka plandaysa, müzik bir sonraki
  /// açılışında baştan çalar.
  void restartMusic() {
    _restartPending = true;
    _syncMusic();
  }

  /// [requestMusic] ile yapılan isteği geri alır; bir önceki parça döner.
  void releaseMusic(MusicTrack track) {
    final index = _requested.lastIndexOf(track);
    if (index < 0) return;
    _requested.removeAt(index);
    _syncMusic();
  }

  void _syncMusic() {
    final wanted = _settings.musicEnabled && _inForeground
        ? currentTrack
        : null;
    if (wanted == _playing && (wanted == null || !_restartPending)) return;
    _playing = wanted;
    if (wanted == null) {
      unawaited(_backend.pauseMusic());
      return;
    }
    final fromStart = _restartPending;
    _restartPending = false;
    unawaited(_backend.playMusic(wanted, fromStart: fromStart));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    _syncMusic();
  }

  /// Dinleyicileri ve oynatıcıları serbest bırakır (FOG-3).
  void dispose() {
    _settings.removeListener(_syncMusic);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_backend.dispose());
  }
}

/// Ses efekti çalmak için kısayol.
extension PlaySfx on BuildContext {
  /// Ağaçta bir [AudioController] varsa [sfx] efektini çalar.
  void playSfx(Sfx sfx) => AudioController.maybeOf(this)?.play(sfx);
}

/// Altındaki ekran açık kaldığı sürece [track] müziğini çaldırır.
///
/// Ekran kapanınca bir önceki ekranın müziği geri döner (ör. oyundan ana
/// menüye dönünce menü müziği).
class BackgroundMusic extends StatefulWidget {
  /// Yeni bir müzik kapsamı oluşturur.
  const BackgroundMusic({required this.track, required this.child, super.key});

  /// Çalınacak parça.
  final MusicTrack track;

  /// Kapsanan ekran.
  final Widget child;

  @override
  State<BackgroundMusic> createState() => _BackgroundMusicState();
}

class _BackgroundMusicState extends State<BackgroundMusic> {
  AudioController? _audio;

  @override
  void initState() {
    super.initState();
    _audio = AudioController.maybeOf(context)?..requestMusic(widget.track);
  }

  @override
  void didUpdateWidget(BackgroundMusic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track != widget.track) {
      _audio
        ?..releaseMusic(oldWidget.track)
        ..requestMusic(widget.track);
    }
  }

  @override
  void dispose() {
    _audio?.releaseMusic(widget.track);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
