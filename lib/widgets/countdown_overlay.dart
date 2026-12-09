import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../audio/sounds.dart';
import '../controllers/audio_controller.dart';
import '../core/responsive.dart';
import '../theme/app_colors.dart';

/// Oyun başlamadan önce gösterilen "3-2-1-Başla!" geri sayım katmanı (FG-3).
///
/// Oyun ekranının üstüne, bir [Stack] içinde yerleştirilir. Arkadaki oyun
/// bulanıklaştırılıp karartılır ve dokunuşlar oyuna ulaşmaz. Her adımda sayı
/// 1.4 kat büyüklükten normale küçülerek belirir (Figma §8.1). Geri sayım
/// bitince [onFinished] bir kez çağrılır; oyun zamanlayıcısı orada başlatılır.
///
/// Uygulama ön plandan çıkarsa (gelen arama, bildirim paneli, ana ekran)
/// geri sayım durur ve uygulama geri geldiğinde baştan başlar. Böylece oyun
/// oyuncu yokken başlamaz ve uzun bir aradan sonra geri sayım atlanmaz
/// (FG-3, FG-5).
///
/// ```dart
/// Stack(
///   children: [
///     gameBody,
///     if (_counting)
///       Positioned.fill(
///         child: CountdownOverlay(
///           color: GameId.math.color,
///           onFinished: _startGame,
///         ),
///       ),
///   ],
/// )
/// ```
class CountdownOverlay extends StatefulWidget {
  /// Yeni bir geri sayım katmanı oluşturur.
  const CountdownOverlay({
    required this.color,
    required this.onFinished,
    this.from = 3,
    this.stepDuration = const Duration(milliseconds: 800),
    super.key,
  }) : assert(from > 0, 'Geri sayım en az 1 olmalı.');

  /// Sayının arkasındaki parıltı halkasının rengi (oyunun rengi).
  final Color color;

  /// Geri sayım ve "Başla!" adımı bitince çağrılır.
  final VoidCallback onFinished;

  /// Geri sayımın başladığı sayı.
  final int from;

  /// Her adımın ekranda kalma süresi.
  final Duration stepDuration;

  /// Son adımda gösterilen metin.
  static const String startLabel = 'Başla!';

  @override
  State<CountdownOverlay> createState() => _CountdownOverlayState();
}

class _CountdownOverlayState extends State<CountdownOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Adım sayısı: from, from-1, ..., 1 ve "Başla!".
  late final int _steps = widget.from + 1;

  // Tüm geri sayım tek denetleyiciyle yürür; adımlar arasında kayma olmaz.
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.stepDuration * _steps)
        ..addListener(_onTick)
        ..addStatusListener(_onStatus);

  /// Gösterilen değer; 0 "Başla!" adımıdır.
  late int _current = widget.from;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    // Uygulama arka plandayken açılırsa geri sayım öne gelince başlar.
    if (state == null || state == AppLifecycleState.resumed) _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller.isCompleted) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (!_controller.isAnimating) _start();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        // Durdur ve başa sar; dönüşte 3'ten yeniden sayılır.
        _controller.reset();
        if (_current != widget.from) setState(() => _current = widget.from);
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Geri sayımı baştan başlatır ve ilk sayının sesini çalar.
  void _start() {
    context.playSfx(Sfx.countdownTick);
    _controller.forward(from: 0);
  }

  /// Denetleyicinin değerinden şu anki adımın sırası (0..from).
  int get _stepIndex =>
      (_controller.value * _steps).floor().clamp(0, _steps - 1);

  /// Şu anki adımın içindeki ilerleme (0..1).
  double get _stepProgress =>
      (_controller.value * _steps - _stepIndex).clamp(0.0, 1.0);

  void _onTick() {
    final current = widget.from - _stepIndex;
    if (current == _current) return;
    setState(() => _current = current);
    context.playSfx(current == 0 ? Sfx.countdownGo : Sfx.countdownTick);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final label = _current == 0 ? CountdownOverlay.startLabel : '$_current';
    final isStart = _current == 0;
    final ringSize = context.sp(220);

    return Semantics(
      liveRegion: true,
      label: label,
      child: AbsorbPointer(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: ColoredBox(
              color: AppColors.darkBackground.withValues(alpha: 0.6),
              child: Center(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final t = _stepProgress;
                    // İlk %40'ta 1.4 → 1.0 küçülme, son %20'de sönme.
                    final grow = Curves.easeOutBack.transform(
                      (t / 0.4).clamp(0.0, 1.0),
                    );
                    final fadeIn = (t / 0.2).clamp(0.0, 1.0);
                    final fadeOut = ((1 - t) / 0.2).clamp(0.0, 1.0);
                    return Opacity(
                      opacity: fadeIn < fadeOut ? fadeIn : fadeOut,
                      child: Transform.scale(
                        scale: 1.4 - 0.4 * grow,
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    key: ValueKey(_current),
                    width: ringSize,
                    height: ringSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color.withValues(alpha: 0.35),
                      border: Border.all(
                        color: widget.color.withValues(alpha: 0.7),
                        width: context.sp(4),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withValues(alpha: 0.55),
                          blurRadius: context.sp(48),
                          spreadRadius: context.sp(4),
                        ),
                      ],
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: EdgeInsets.all(context.sp(16)),
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.displayLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: context.sp(isStart ? 64 : 140),
                                height: 1,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
