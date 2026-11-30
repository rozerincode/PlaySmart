import 'package:flutter/widgets.dart';

/// Uygulama arka plana alındığında oyunu otomatik duraklatan karışım (FG-5).
///
/// [WidgetsBindingObserver] ile uygulama yaşam döngüsünü dinler. Uygulama
/// ön plandan çıktığında (gelen arama, ana ekrana dönme, uygulama değiştirici)
/// [onAppBackgrounded] bir kez çağrılır; uygulama yeniden öne gelene kadar
/// tekrar çağrılmaz. Gözlemci [dispose] içinde kaldırılır (FOG-3).
///
/// Oyuna kendiliğinden devam edilmez; oyuncu duraklatma penceresinden
/// "Devam Et" seçmelidir.
///
/// ```dart
/// class _MathScreenState extends State<MathScreen> with AutoPauseMixin {
///   @override
///   void onAppBackgrounded() {
///     if (_logic.isRunning) _pause(fromBackground: true);
///   }
/// }
/// ```
mixin AutoPauseMixin<T extends StatefulWidget> on State<T> {
  late final _LifecycleObserver _observer = _LifecycleObserver(_handle);
  bool _inBackground = false;

  /// Uygulama ön plandan çıktığında çağrılır.
  ///
  /// Oyun zaten duraklatılmışsa ya da bitmişse uygulama bir şey yapmamalıdır.
  void onAppBackgrounded();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_observer);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_observer);
    super.dispose();
  }

  void _handle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _inBackground = false;
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        // Arka plana geçişte sırayla inactive → hidden → paused gelir;
        // oyun yalnızca ilkinde duraklatılır.
        if (_inBackground || !mounted) return;
        _inBackground = true;
        onAppBackgrounded();
      case AppLifecycleState.detached:
        break;
    }
  }
}

/// Yaşam döngüsü olaylarını karışıma ileten gözlemci.
class _LifecycleObserver with WidgetsBindingObserver {
  _LifecycleObserver(this._onChange);

  final void Function(AppLifecycleState state) _onChange;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _onChange(state);
}
