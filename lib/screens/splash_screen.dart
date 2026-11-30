import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_info.dart';
import '../core/responsive.dart';
import '../models/game_id.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Uygulama açılış ekranı.
///
/// Logo ölçeklenip belirginleşirken alttaki yükleme çubuğu dolar; animasyon
/// bitince [next] ekranına yumuşak bir geçişle gidilir. Sistemde animasyonlar
/// kapalıysa (erişilebilirlik) bekleme süresi kısaltılır.
class SplashScreen extends StatefulWidget {
  /// Açılış ekranını oluşturur.
  const SplashScreen({
    required this.next,
    this.duration = const Duration(milliseconds: 1800),
    super.key,
  });

  /// Açılıştan sonra gösterilecek ekranı oluşturur.
  final WidgetBuilder next;

  /// Açılış animasyonunun süresi.
  final Duration duration;

  /// Animasyonlar kapalıyken kullanılan kısa bekleme süresi.
  static const Duration reducedMotionDuration = Duration(milliseconds: 400);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener(_onStatus);

  late final Animation<double> _logo = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.55, curve: Curves.easeOutBack),
  );

  late final Animation<double> _text = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.25, 0.7, curve: Curves.easeOut),
  );

  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.duration = SplashScreen.reducedMotionDuration;
    }
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (context, _, _) => widget.next(context),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final logoSize = context.sp(120);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.brand, AppColors.brandDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ..._FloatingShape.all.map(
                (shape) => _FloatingShapeView(shape: shape, animation: _logo),
              ),
              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 5),
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.8, end: 1).animate(_logo),
                      child: FadeTransition(
                        opacity: _logo,
                        child: _Logo(size: logoSize),
                      ),
                    ),
                    SizedBox(height: context.sp(24)),
                    FadeTransition(
                      opacity: _text,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.3),
                          end: Offset.zero,
                        ).animate(_text),
                        child: Column(
                          children: [
                            Text(
                              AppInfo.name,
                              style: textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                                fontSize: context.sp(40),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: context.sp(6)),
                            Text(
                              AppInfo.tagline,
                              style: textTheme.titleMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 6),
                    _LoadingBar(progress: _progress, width: context.wp(0.4)),
                    SizedBox(height: context.sp(16)),
                    Text(
                      AppInfo.course,
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: context.sp(24)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uygulama logosu: beyaz, yuvarlak köşeli karo üzerinde oyun kumandası.
class _Logo extends StatelessWidget {
  const _Logo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          colors: [AppColors.brand, AppColors.brandDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
        child: Icon(
          Icons.sports_esports_rounded,
          color: Colors.white,
          size: size * 0.6,
        ),
      ),
    );
  }
}

/// Altta dolan ince, yuvarlak yükleme çubuğu.
class _LoadingBar extends StatelessWidget {
  const _LoadingBar({required this.progress, required this.width});

  final Animation<double> progress;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: AnimatedBuilder(
          animation: progress,
          builder: (context, _) => LinearProgressIndicator(
            value: progress.value,
            minHeight: 5,
            color: AppColors.accent,
            backgroundColor: Colors.white.withValues(alpha: 0.18),
          ),
        ),
      ),
    );
  }
}

/// Arka planda süzülen, bulanık oyun simgelerinin tanımı.
class _FloatingShape {
  const _FloatingShape({
    required this.game,
    required this.alignment,
    required this.size,
    required this.angle,
  });

  final GameId game;

  /// Ekrandaki konumu (-1..1 hizalama koordinatları).
  final Alignment alignment;

  /// Tasarım pikseli cinsinden boyutu.
  final double size;

  /// Radyan cinsinden eğim.
  final double angle;

  static const List<_FloatingShape> all = [
    _FloatingShape(
      game: GameId.game2048,
      alignment: Alignment(-0.85, -0.78),
      size: 64,
      angle: -0.3,
    ),
    _FloatingShape(
      game: GameId.math,
      alignment: Alignment(0.9, -0.55),
      size: 52,
      angle: 0.25,
    ),
    _FloatingShape(
      game: GameId.english,
      alignment: Alignment(-0.9, 0.35),
      size: 56,
      angle: 0.2,
    ),
    _FloatingShape(
      game: GameId.bird,
      alignment: Alignment(0.82, 0.55),
      size: 60,
      angle: -0.2,
    ),
    _FloatingShape(
      game: GameId.alien,
      alignment: Alignment(0.1, -0.92),
      size: 44,
      angle: 0.4,
    ),
  ];
}

/// Bir [_FloatingShape]'i açılış animasyonuyla hafifçe yükselerek çizer.
class _FloatingShapeView extends StatelessWidget {
  const _FloatingShapeView({required this.shape, required this.animation});

  final _FloatingShape shape;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final size = context.sp(shape.size);
    return ExcludeSemantics(
      child: Align(
        alignment: shape.alignment,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, (1 - animation.value) * size * 0.5),
            child: Opacity(
              opacity: (animation.value * 0.35).clamp(0, 1),
              child: child,
            ),
          ),
          child: Transform.rotate(
            angle: shape.angle,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
              child: Icon(
                shape.game.icon,
                size: size,
                color: shape.game.gradient.first,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
