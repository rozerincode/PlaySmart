import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../audio/sounds.dart';
import '../controllers/audio_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/stats_controller.dart';
import '../core/auto_pause.dart';
import '../core/format.dart';
import '../core/responsive.dart';
import '../logic/bird_logic.dart';
import '../models/game_id.dart';
import '../models/game_score.dart';
import '../theme/app_colors.dart';
import '../widgets/bird_scene_painter.dart';
import '../widgets/bird_sprites.dart';
import '../widgets/countdown_overlay.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/pause_dialog.dart';

/// Kuş Oyunu ekranı (rapor §5.4).
///
/// Ekran yalnızca arayüzü ve oyun döngüsünü kurar; kurallar [BirdLogic]
/// içindedir. Döngü `Timer` ile değil, ekranın yenilenmesine bağlı bir
/// [Ticker] ile yürür (FOG-2): her karede geçen süre mantığın `update`
/// metoduna verilir. Sahne tek bir [CustomPaint] katmanında çizilir ve
/// yalnızca o katman her karede yeniden boyanır; skor ve can göstergesi
/// yalnızca değer değişince yeniden kurulur.
///
/// Oyun akışı ortak bileşenlerle yönetilir: başta 3-2-1 geri sayım (FG-3),
/// duraklat/devam penceresi (FG-4), uygulama arka plana alınınca otomatik
/// duraklatma (FG-5), canlar bitince skor kaydı + oyun sonu ekranı (FG-6).
/// Geri sayım ve duraklatma sırasında döngü durur; süre işlemez.
class BirdScreen extends StatefulWidget {
  /// Yeni bir Kuş Oyunu ekranı oluşturur.
  ///
  /// [logic] verilmezse yeni bir oyun başlatılır; testlerde tohumlu bir
  /// [BirdLogic] vermek için kullanılır. Verilen mantık nesnesinin ömrünü
  /// çağıran yönetir. [showCountdown] false ise oyun geri sayımsız başlar
  /// (testlerde kullanılır). [sprites] verilirse görseller yeniden
  /// yüklenmez; ömrünü çağıran yönetir.
  const BirdScreen({
    super.key,
    this.logic,
    this.showCountdown = true,
    this.sprites,
  });

  /// Dışarıdan verilen oyun mantığı (opsiyonel).
  final BirdLogic? logic;

  /// Oyun (ve her yeniden başlatma) öncesi geri sayım gösterilsin mi.
  final bool showCountdown;

  /// Önceden çözülmüş görseller (opsiyonel; testler ve ekran görüntüleri).
  final BirdSprites? sprites;

  /// Son can gittikten sonra oyun sonu ekranı açılmadan önceki bekleme;
  /// oyuncu üzgün kuşu görebilsin diye.
  static const Duration gameOverDelay = Duration(milliseconds: 900);

  /// Oyun alanının (sürükleme yüzeyi) anahtarı.
  static const Key playfieldKey = ValueKey('bird-playfield');

  /// İlk açılışta gösterilen sürükleme ipucu.
  static const String dragHint = 'Kuşu parmağınla sağa sola sürükle';

  /// Klavyede ok tuşlarıyla kuşun hızı (saniyede oyun alanı genişliği).
  static const double keyboardSpeed = 1.1;

  /// Oyun alanının en fazla genişlik / yükseklik oranı (3:5).
  ///
  /// [BirdLogic] kutuları genişlik ve yüksekliğe ayrı ayrı oranlıdır, görseller
  /// ise yüksekliğe göre ölçeklenir. Yatay geniş ekranlarda (web, masaüstü)
  /// alan sınırlanmazsa çarpışma kutusu kuş görselinden çok daha geniş olur.
  static const double maxFieldAspect = 0.6;

  /// [screen] boyutlu ekranda ortalanan oyun alanının boyutu. Dik telefonda
  /// ekranın tamamıdır; geniş ekranda genişlik [maxFieldAspect] ile sınırlanır.
  static Size fieldSizeFor(Size screen) => Size(
    math.min(screen.width, screen.height * maxFieldAspect),
    screen.height,
  );

  @override
  State<BirdScreen> createState() => _BirdScreenState();
}

class _BirdScreenState extends State<BirdScreen>
    with SingleTickerProviderStateMixin, AutoPauseMixin {
  late final BirdLogic _logic = widget.logic ?? BirdLogic();
  late final Ticker _ticker = createTicker(_onTick);
  final BirdMotion _motion = BirdMotion();
  final List<_Popup> _popups = [];
  late bool _counting = widget.showCountdown;
  bool _paused = false;
  bool _recorded = false;
  bool _dragged = false;
  Duration _lastTick = Duration.zero;
  int _lastEventId = -1;
  int _shownScore = 0;
  int _shownLives = BirdLogic.maxLives;
  int _hitKey = 0;
  Timer? _gameOverTimer;
  late BirdSprites? _sprites = widget.sprites;
  late bool _spritesRequested = widget.sprites != null;

  bool get _isOver => _logic.isGameOver;

  /// Oyuncu şu an oynuyor mu (geri sayım, duraklatma ya da oyun sonu değil).
  bool get _isPlaying => !_counting && !_paused && !_isOver;

  @override
  void initState() {
    super.initState();
    _motion.reset(_logic.birdX);
    _lastEventId = _logic.lastCatch?.id ?? -1;
    _shownScore = _logic.score;
    _shownLives = _logic.lives;
    _logic.addListener(_onLogicChanged);
    if (!_counting) _startLoop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_spritesRequested) return;
    _spritesRequested = true;
    unawaited(
      BirdSprites.load(DefaultAssetBundle.of(context)).then((sprites) {
        if (!mounted) return sprites.dispose();
        setState(() => _sprites = sprites);
      }),
    );
  }

  @override
  void dispose() {
    if (widget.sprites == null) _sprites?.dispose();
    _gameOverTimer?.cancel();
    _ticker.dispose();
    _logic.removeListener(_onLogicChanged);
    if (widget.logic == null) _logic.dispose();
    super.dispose();
  }

  @override
  void onAppBackgrounded() {
    if (_isPlaying) unawaited(_pause(fromBackground: true));
  }

  // ---------------------------------------------------------- Oyun döngüsü --

  void _startLoop() {
    if (_ticker.isActive || _isOver) return;
    _lastTick = Duration.zero;
    unawaited(_ticker.start());
  }

  void _stopLoop() {
    if (_ticker.isActive) _ticker.stop();
  }

  void _onTick(Duration elapsed) {
    final dt = elapsed - _lastTick;
    _lastTick = elapsed;
    final seconds = dt.inMicroseconds / 1e6;
    _applyKeyboard(seconds);
    _motion.track(_logic.birdX, seconds);
    _logic.update(dt);
  }

  /// Masaüstü/web için: basılı tutulan ok tuşları kuşu kaydırır.
  void _applyKeyboard(double seconds) {
    final keyboard = HardwareKeyboard.instance;
    var direction = 0;
    if (keyboard.isLogicalKeyPressed(LogicalKeyboardKey.arrowLeft)) {
      direction--;
    }
    if (keyboard.isLogicalKeyPressed(LogicalKeyboardKey.arrowRight)) {
      direction++;
    }
    if (direction == 0) return;
    _logic.moveBirdBy(
      direction * BirdScreen.keyboardSpeed * math.min(seconds, 0.1),
    );
    _markDragged();
  }

  void _onCountdownFinished() {
    setState(() => _counting = false);
    _startLoop();
  }

  void _onLogicChanged() {
    final event = _logic.lastCatch;
    if (event != null && event.id != _lastEventId) {
      _lastEventId = event.id;
      _onCatch(event);
    }
    if (_isOver && !_recorded) {
      _recorded = true;
      _stopLoop();
      unawaited(_finish());
    }
    // Sahne her karede painter tarafından boyanır; widget ağacı yalnızca
    // göstergeler değiştiğinde yeniden kurulur.
    if (_shownScore != _logic.score || _shownLives != _logic.lives) {
      setState(() {
        _shownScore = _logic.score;
        _shownLives = _logic.lives;
      });
    }
  }

  void _onCatch(CatchEvent event) {
    context.playSfx(event.kind.isGood ? Sfx.catchGood : Sfx.catchBad);
    if (context.read<SettingsController>().hapticsEnabled) {
      unawaited(HapticFeedback.lightImpact());
    }
    setState(() {
      if (!event.kind.isGood) _hitKey++;
      _popups.add(_Popup(event));
      // Çok hızlı yakalamalarda en eski yazılar atılır.
      if (_popups.length > 6) _popups.removeAt(0);
    });
  }

  void _removePopup(_Popup popup) {
    if (!mounted) return;
    setState(() => _popups.remove(popup));
  }

  void _onDrag(DragUpdateDetails details, double width) {
    if (!_isPlaying || width <= 0) return;
    _logic.moveBirdBy(details.delta.dx / width);
    _markDragged();
  }

  void _markDragged() {
    if (!_dragged) setState(() => _dragged = true);
  }

  // ------------------------------------------------------------ Oyun sonu --

  /// Skoru kaydeder ve kısa bir beklemeden sonra oyun sonu ekranını açar.
  Future<void> _finish() async {
    final stats = context.read<StatsController>();
    final previousBest = stats.statsFor(GameId.bird).highScore;
    final isNewRecord = await stats.record(
      GameScore(
        gameId: GameId.bird.key,
        score: _logic.score,
        playedAt: DateTime.now(),
        // Mantığın süresi yalnızca oyun akarken ilerler; geri sayım ve
        // duraklatma sayılmaz.
        durationSeconds: _logic.elapsed.inSeconds,
      ),
    );
    if (!mounted) return;
    _gameOverTimer = Timer(
      BirdScreen.gameOverDelay,
      () => unawaited(_showGameOver(previousBest, isNewRecord)),
    );
  }

  Future<void> _showGameOver(int previousBest, bool isNewRecord) async {
    final action = await showGameOverDialog(
      context,
      game: GameId.bird,
      score: _logic.score,
      previousBest: previousBest,
      isNewRecord: isNewRecord,
      stats: [
        GameOverStat(
          label: 'Yakalanan yem',
          value: Format.score(_logic.caughtCount),
          icon: Icons.restaurant_rounded,
        ),
        GameOverStat(
          label: 'Süre',
          value: _formatDuration(_logic.elapsed),
          icon: Icons.timer_rounded,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case GameOverAction.playAgain:
        _restart();
      case GameOverAction.home:
        Navigator.of(context).pop();
    }
  }

  // ------------------------------------------------------------ Duraklatma --

  /// Oyunu durdurur ve duraklatma penceresindeki seçimi uygular (FG-4, FG-5).
  Future<void> _pause({bool fromBackground = false}) async {
    if (!_isPlaying) return;
    _stopLoop();
    setState(() => _paused = true);
    final action = await showPauseDialog(
      context,
      game: GameId.bird,
      score: _logic.score,
      fromBackground: fromBackground,
    );
    if (!mounted) return;
    setState(() => _paused = false);
    switch (action) {
      case PauseAction.resume:
        _startLoop();
      case PauseAction.restart:
        _restart();
      case PauseAction.exit:
        Navigator.of(context).pop();
    }
  }

  void _restart() {
    _gameOverTimer?.cancel();
    _stopLoop();
    _logic.restart();
    _motion.reset(_logic.birdX);
    setState(() {
      _recorded = false;
      _popups.clear();
      _counting = widget.showCountdown;
    });
    if (!_counting) _startLoop();
  }

  // ----------------------------------------------------------------- Arayüz --

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    final scaffold = Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final field = BirdScreen.fieldSizeFor(size);
          return Stack(
            children: [
              Positioned.fill(child: _buildPlayfield(field, dark)),
              Center(
                child: SizedBox.fromSize(
                  size: field,
                  child: Stack(
                    children: [
                      for (final popup in _popups)
                        _PopupLabel(
                          key: ObjectKey(popup),
                          popup: popup,
                          fieldSize: field,
                          onDone: () => _removePopup(popup),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: size.height * (1 - BirdScenePainter.groundTop) * 0.2,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: !_dragged && !_isOver ? 1 : 0,
                    duration: const Duration(milliseconds: 400),
                    child: const _DragHint(),
                  ),
                ),
              ),
              if (_isOver)
                const Positioned.fill(
                  child: IgnorePointer(child: _OutOfLivesBanner()),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: SafeArea(
                  bottom: false,
                  child: _Hud(
                    lives: _logic.lives,
                    score: _logic.score,
                    onPause: _isPlaying ? _pause : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: PopScope(
        // Oyun sürerken geri tuşu oyunu kapatmak yerine duraklatır.
        canPop: !_isPlaying,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_pause());
        },
        child: Stack(
          children: [
            scaffold,
            if (_counting)
              Positioned.fill(
                child: CountdownOverlay(
                  color: GameId.bird.color,
                  onFinished: _onCountdownFinished,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Sürüklenebilir oyun alanı; kötü nesnede sarsılır ve kırmızı parlar.
  ///
  /// Arka plan ve sürükleme yüzeyi ekranın tamamını kaplar; sahne [field]
  /// boyutunda ortalanır.
  Widget _buildPlayfield(Size field, bool dark) {
    final scene = RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Çimen şeridi illüstrasyonun alt kenarındadır; kuş ona basar.
          Image.asset(
            BirdSprites.backdrop(dark: dark),
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            gaplessPlayback: true,
          ),
          Center(
            child: CustomPaint(
              size: field,
              painter: BirdScenePainter(
                logic: _logic,
                motion: _motion,
                dark: dark,
                sprites: _sprites,
              ),
            ),
          ),
        ],
      ),
    );
    return GestureDetector(
      key: BirdScreen.playfieldKey,
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (details) => _onDrag(details, field.width),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(_hitKey),
        // İlk kurulumda (hiç çarpma yokken) animasyon oynatılmaz.
        tween: Tween(begin: _hitKey == 0 ? 1.0 : 0.0, end: 1),
        duration: const Duration(milliseconds: 450),
        builder: (context, t, child) {
          final strength = 1 - t;
          final dx = math.sin(t * math.pi * 6) * context.sp(10) * strength;
          return Stack(
            fit: StackFit.expand,
            children: [
              Transform.translate(offset: Offset(dx, 0), child: child),
              if (strength > 0)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 1.1,
                        colors: [
                          Colors.transparent,
                          AppColors.error.withValues(alpha: 0.45 * strength),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        child: scene,
      ),
    );
  }
}

/// "m:ss" biçiminde süre, ör. 65 sn → "1:05".
String _formatDuration(Duration d) {
  final seconds = d.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Ekranda süzülen tek bir "+N" / "−1" yazısı.
class _Popup {
  _Popup(this.event);

  final CatchEvent event;
}

// ------------------------------------------------------------------ Gösterge --

/// Üstteki yarı saydam göstergeler: canlar, skor ve duraklat düğmesi.
class _Hud extends StatelessWidget {
  const _Hud({required this.lives, required this.score, this.onPause});

  final int lives;
  final int score;
  final VoidCallback? onPause;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = context.sp(12);
    return Padding(
      padding: EdgeInsets.fromLTRB(gap * 1.3, gap, gap * 1.3, 0),
      child: Row(
        children: [
          _Pill(
            child: Semantics(
              label: 'Kalan can: $lives',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < BirdLogic.maxLives; i++)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.sp(1.5),
                      ),
                      child: _Heart(filled: i < lives),
                    ),
                ],
              ),
            ),
          ),
          const Spacer(),
          _Pill(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'SKOR',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(width: context.sp(8)),
                Text(
                  Format.score(score),
                  key: const ValueKey('bird-score'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: gap * 0.75),
          Material(
            color: theme.colorScheme.surface.withValues(alpha: 0.85),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              tooltip: 'Duraklat',
              icon: const Icon(Icons.pause_rounded),
              onPressed: onPause,
            ),
          ),
        ],
      ),
    );
  }
}

/// Yarı saydam, yuvarlak köşeli gösterge zemini.
class _Pill extends StatelessWidget {
  const _Pill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sp(14),
        vertical: context.sp(8),
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(context.sp(999)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: context.sp(12),
            offset: Offset(0, context.sp(3)),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Dolu ya da boş kalp; can gidince küçülerek boşalır.
class _Heart extends StatelessWidget {
  const _Heart({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 300),
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: child,
    ),
    child: Icon(
      filled ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      key: ValueKey(filled),
      size: context.sp(24),
      color: filled
          ? AppColors.error
          : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

// -------------------------------------------------------------- Geri bildirim --

/// Yakalanan nesnenin üstünde yükselip sönen "+N" ya da "−1 ♥" yazısı.
class _PopupLabel extends StatelessWidget {
  const _PopupLabel({
    super.key,
    required this.popup,
    required this.fieldSize,
    required this.onDone,
  });

  final _Popup popup;
  final Size fieldSize;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final kind = popup.event.kind;
    final good = kind.isGood;
    final color = good ? GameId.bird.color : AppColors.error;
    final width = context.sp(96);
    final style = Theme.of(context).textTheme.titleLarge?.copyWith(
      color: color,
      fontWeight: FontWeight.w900,
      shadows: [
        Shadow(
          color: Theme.of(context).colorScheme.surface,
          blurRadius: context.sp(6),
        ),
      ],
    );
    final top =
        (BirdLogic.birdY - BirdLogic.birdHeight * 1.2) * fieldSize.height;

    return Positioned(
      left: (popup.event.x * fieldSize.width - width / 2).clamp(
        0.0,
        math.max(0.0, fieldSize.width - width),
      ),
      top: top,
      width: width,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          onEnd: onDone,
          builder: (context, t, child) => Opacity(
            opacity: (1 - t * t).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, -context.sp(48) * Curves.easeOut.transform(t)),
              child: Transform.scale(
                scale:
                    0.7 +
                    0.3 * Curves.easeOutBack.transform((t * 3).clamp(0.0, 1.0)),
                child: child,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(good ? '+${kind.points}' : '−1', style: style),
              if (!good) ...[
                SizedBox(width: context.sp(2)),
                Icon(
                  Icons.favorite_rounded,
                  color: color,
                  size: context.sp(20),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// İlk açılışta çimenin üstünde duran sürükleme ipucu.
class _DragHint extends StatelessWidget {
  const _DragHint();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sp(14),
        vertical: context.sp(6),
      ),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(context.sp(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.swipe_rounded, color: Colors.white, size: context.sp(18)),
          SizedBox(width: context.sp(6)),
          Flexible(
            child: Text(
              BirdScreen.dragHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Canlar bitince ekranın ortasında beliren kısa bildirim.
class _OutOfLivesBanner extends StatelessWidget {
  const _OutOfLivesBanner();

  @override
  Widget build(BuildContext context) => Center(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.sp(22),
          vertical: context.sp(12),
        ),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(context.sp(999)),
        ),
        child: Text(
          'Canların bitti!',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
        ),
      ),
    ),
  );
}
