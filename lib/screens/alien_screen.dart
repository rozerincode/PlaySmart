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
import '../logic/alien_logic.dart';
import '../models/game_id.dart';
import '../models/game_score.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/countdown_overlay.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/pause_dialog.dart';

/// Uzaylı Avı oyun ekranı (rapor §5.5).
///
/// Ekran yalnızca arayüzü kurar; kurallar [AlienLogic] içindedir. Oyun
/// döngüsü bir [Ticker] ile yürür ve her karede `logic.update(dt)` çağrılır
/// (FOG-2). Uzaylılar oyun alanına oranlı konumlarda bir [Stack] içinde
/// çizilir; etraflarındaki halka kalan ömrü gösterir. Vuruşta patlama,
/// kaçışta "kaçtı!" geri bildirimi oynatılır.
///
/// Oyun akışı ortak bileşenlerledir: 3-2-1 geri sayım (FG-3), duraklat/devam
/// (FG-4), arka planda otomatik duraklatma (FG-5) ve üç kaçırmada skor kaydı
/// + oyun sonu ekranı (FG-6). Geri sayım ve duraklatma sırasında döngü durur.
class AlienScreen extends StatefulWidget {
  /// Yeni bir Uzaylı Avı ekranı oluşturur.
  ///
  /// [logic] verilmezse yeni bir oyun başlatılır; testlerde tohumlu bir
  /// [AlienLogic] vermek için kullanılır ve ömrünü çağıran yönetir.
  /// [showCountdown] false ise oyun geri sayımsız başlar (testlerde kullanılır).
  const AlienScreen({super.key, this.logic, this.showCountdown = true});

  /// Dışarıdan verilen oyun mantığı (opsiyonel).
  final AlienLogic? logic;

  /// Oyun (ve her yeniden başlatma) öncesi geri sayım gösterilsin mi.
  final bool showCountdown;

  /// Son kaçıştan sonra oyun sonu ekranı açılmadan önceki bekleme; oyuncu
  /// son "kaçtı!" geri bildirimini görebilsin diye.
  static const Duration gameOverDelay = Duration(milliseconds: 900);

  /// [id] uzaylısının ekrandaki widget anahtarı (testlerde bulmak için).
  static Key alienKey(int id) => ValueKey('alien-$id');

  /// Uzay arka planı illüstrasyonu.
  static const String backdropAsset = 'assets/images/alien/space.webp';

  /// Ekran açılırken önceden çözülen görseller: üç uzaylı türü ve arka plan.
  /// Böylece bir türün ilk belirişinde görsel yüklenirken boş daire görünmez.
  static List<String> get imageAssets => [
    for (final kind in _AlienKind.values) kind.asset,
    backdropAsset,
  ];

  @override
  State<AlienScreen> createState() => _AlienScreenState();
}

class _AlienScreenState extends State<AlienScreen>
    with SingleTickerProviderStateMixin, AutoPauseMixin {
  late final AlienLogic _logic = widget.logic ?? AlienLogic();
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  late bool _counting = widget.showCountdown;
  bool _paused = false;
  bool _recorded = false;
  bool _precached = false;
  Timer? _gameOverTimer;

  // Ekranda oynayan patlama ve kaçış efektleri; animasyonları bitince silinir.
  final List<AlienHitEvent> _bursts = [];
  final List<AlienEscapeEvent> _escapes = [];
  int? _seenHitId;
  int? _seenEscapeId;

  /// Oyuncu şu an uzaylı vurabiliyor mu (geri sayım, duraklatma ya da oyun
  /// sonu değil).
  bool get _isPlaying => !_counting && !_paused && !_logic.isGameOver;

  @override
  void initState() {
    super.initState();
    _logic.addListener(_onLogicChanged);
    if (!_counting) _startLoop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // Hata olursa oyun yine açılır; Image.asset görseli kendisi yükler.
    for (final asset in AlienScreen.imageAssets) {
      unawaited(precacheImage(AssetImage(asset), context, onError: (_, _) {}));
    }
  }

  @override
  void dispose() {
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

  /// Oyun döngüsünü (yeniden) başlatır. Ticker her başlatmada sıfırdan
  /// saydığı için önceki kare zamanı da sıfırlanır; böylece duraklatmada
  /// geçen süre oyuna eklenmez.
  void _startLoop() {
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = elapsed - _lastTick;
    _lastTick = elapsed;
    _logic.update(dt);
  }

  void _onCountdownFinished() {
    setState(() => _counting = false);
    _startLoop();
  }

  /// Mantıktaki yeni vuruş/kaçış olaylarını efekt listelerine ekler ve oyun
  /// bitişini yakalar. Kare başına yeniden çizim [ListenableBuilder] ile
  /// yapıldığı için `setState` yalnızca bir olay olduğunda çağrılır.
  void _onLogicChanged() {
    var changed = false;
    final hit = _logic.lastHit;
    if (hit != null && hit.id != _seenHitId) {
      _seenHitId = hit.id;
      _bursts.add(hit);
      context.playSfx(Sfx.alienHit);
      changed = true;
    }
    final escape = _logic.lastEscape;
    if (escape != null && escape.id != _seenEscapeId) {
      _seenEscapeId = escape.id;
      _escapes.add(escape);
      context.playSfx(Sfx.alienMiss);
      changed = true;
    }
    if (_logic.isGameOver && !_recorded) {
      _recorded = true;
      _ticker.stop();
      unawaited(_finish());
      changed = true;
    }
    if (changed) setState(() {});
  }

  /// Skoru kaydeder ve kısa bir beklemeden sonra oyun sonu ekranını açar.
  Future<void> _finish() async {
    final stats = context.read<StatsController>();
    final previousBest = stats.statsFor(GameId.alien).highScore;
    final isNewRecord = await stats.record(
      GameScore(
        gameId: GameId.alien.key,
        score: _logic.score,
        playedAt: DateTime.now(),
        durationSeconds: _logic.elapsed.inSeconds,
      ),
    );
    if (!mounted) return;
    _gameOverTimer = Timer(
      AlienScreen.gameOverDelay,
      () => unawaited(_showGameOver(previousBest, isNewRecord)),
    );
  }

  Future<void> _showGameOver(int previousBest, bool isNewRecord) async {
    final average = _logic.averageReaction;
    final action = await showGameOverDialog(
      context,
      game: GameId.alien,
      score: _logic.score,
      previousBest: previousBest,
      isNewRecord: isNewRecord,
      stats: [
        GameOverStat(
          label: 'Vurulan',
          value: Format.score(_logic.hits),
          icon: Icons.my_location_rounded,
        ),
        GameOverStat(
          label: 'Ort. tepki',
          value: average == null ? '—' : '${average.inMilliseconds} ms',
          icon: Icons.bolt_rounded,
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

  void _onAlienTapped(int id) {
    if (!_isPlaying) return;
    if (_logic.hit(id) && context.read<SettingsController>().hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  /// Döngüyü durdurur ve duraklatma penceresindeki seçimi uygular (FG-4, FG-5).
  Future<void> _pause({bool fromBackground = false}) async {
    if (!_isPlaying) return;
    _ticker.stop();
    setState(() => _paused = true);
    final action = await showPauseDialog(
      context,
      game: GameId.alien,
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
    _ticker.stop();
    _recorded = false;
    _bursts.clear();
    _escapes.clear();
    _counting = widget.showCountdown;
    _logic.restart();
    if (!_counting) _startLoop();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final record = context
        .watch<StatsController>()
        .statsFor(GameId.alien)
        .highScore;
    final gap = context.sp(16);

    final scaffold = Scaffold(
      backgroundColor: AppColors.darkBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(GameId.alien.title),
        foregroundColor: Colors.white,
        // Uzay arka planı iki temada da koyudur; başlık her zaman beyaz.
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle
            ?.copyWith(color: Colors.white),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: [
          IconButton(
            tooltip: 'Duraklat',
            icon: const Icon(Icons.pause_rounded),
            onPressed: _isPlaying ? _pause : null,
            disabledColor: Colors.white38,
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: _SpaceBackground(
              logic: _logic,
              light: Theme.of(context).brightness == Brightness.light,
            ),
          ),
          if (_escapes.isNotEmpty)
            Positioned.fill(
              child: _MissFlash(key: ValueKey('flash-${_escapes.last.id}')),
            ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gap),
                  child: ListenableBuilder(
                    listenable: _logic,
                    builder: (context, _) => Column(
                      children: [
                        _Hud(logic: _logic, record: record),
                        SizedBox(height: gap * 0.75),
                        Expanded(child: _buildPlayfield()),
                        SizedBox(height: gap * 0.5),
                        Text(
                          _logic.isGameOver
                              ? 'Üç uzaylı kaçtı!'
                              : 'Uzaylılar kaçmadan onlara dokun',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.white70),
                        ),
                        SizedBox(height: gap * 0.75),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return PopScope(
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
                color: GameId.alien.color,
                onFinished: _onCountdownFinished,
              ),
            ),
        ],
      ),
    );
  }

  /// Uzaylıları ve efektleri oyun alanına oranlı konumlarda çizer (FOG-1).
  Widget _buildPlayfield() => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      // Konumlar iki eksende de alana oranlıdır; çap kısa kenara göre
      // alınır ki uzaylı her yönde alanın içinde kalsın.
      final diameter = AlienLogic.alienSize * math.min(width, height);
      final now = _logic.now;

      // Anahtar Stack'in doğrudan çocuğuna verilir: bir uzaylı ya da efekt
      // listeden çıkınca diğerleri sıra kaysa da kendi öğesiyle eşleşir ve
      // animasyonları baştan başlamaz.
      Positioned place(Key key, Alien alien, double scale, Widget child) {
        final side = diameter * scale;
        return Positioned(
          key: key,
          left: alien.x * width - side / 2,
          top: alien.y * height - side / 2,
          width: side,
          height: side,
          child: child,
        );
      }

      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusXL),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          color: Colors.white.withValues(alpha: 0.03),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final escape in _escapes)
              place(
                ValueKey('escape-${escape.id}'),
                escape.alien,
                1.6,
                _EscapeEffect(
                  alien: escape.alien,
                  onDone: () => setState(() => _escapes.remove(escape)),
                ),
              ),
            for (final alien in _logic.aliens)
              place(
                ValueKey('slot-${alien.id}'),
                alien,
                1,
                _AlienSprite(
                  key: AlienScreen.alienKey(alien.id),
                  alien: alien,
                  lifeLeft: alien.lifeLeft(now),
                  onTap: () => _onAlienTapped(alien.id),
                ),
              ),
            for (final burst in _bursts)
              place(
                ValueKey('burst-${burst.id}'),
                burst.alien,
                2.4,
                IgnorePointer(
                  child: _HitBurst(
                    alien: burst.alien,
                    onDone: () => setState(() => _bursts.remove(burst)),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

String _formatDuration(Duration d) {
  final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '${d.inMinutes}:$seconds';
}

// ---------------------------------------------------------------- HUD --

/// Üst bilgi şeridi: skor, kaçan göstergesi, tepki süresi ve rekor.
class _Hud extends StatelessWidget {
  const _Hud({required this.logic, required this.record});

  final AlienLogic logic;
  final int record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reaction = logic.lastReaction;
    final best = math.max(record, logic.score);
    final caption = theme.textTheme.labelLarge?.copyWith(
      color: Colors.white70,
      fontWeight: FontWeight.w700,
    );
    return Column(
      children: [
        Row(
          children: [
            Flexible(child: _ScorePill(score: logic.score)),
            SizedBox(width: context.sp(12)),
            const Spacer(),
            _MissIndicator(misses: logic.misses),
          ],
        ),
        SizedBox(height: context.sp(8)),
        Row(
          children: [
            Icon(
              Icons.bolt_rounded,
              color: AppColors.accent,
              size: context.sp(18),
            ),
            SizedBox(width: context.sp(4)),
            Expanded(
              child: Text(
                reaction == null
                    ? 'Tepki: —'
                    : 'Tepki: ${reaction.inMilliseconds} ms',
                key: const ValueKey('reaction'),
                style: caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text('Rekor ${Format.score(best)}', style: caption),
          ],
        ),
      ],
    );
  }
}

/// "SKOR 240" yazan, oyunun gradyanıyla parlayan hap.
class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sp(16),
        vertical: context.sp(8),
      ),
      decoration: BoxDecoration(
        gradient: GameId.alien.linearGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: GameId.alien.color.withValues(alpha: 0.5),
            blurRadius: context.sp(16),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'SKOR',
              style: theme.textTheme.labelLarge?.copyWith(
                color: Colors.white70,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(width: context.sp(8)),
            Text(
              Format.score(score),
              key: const ValueKey('score'),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Kaçan: ●●○" göstergesi; her kaçışta yeni dolan yuva büyüyüp oturur.
class _MissIndicator extends StatelessWidget {
  const _MissIndicator({required this.misses});

  final int misses;

  @override
  Widget build(BuildContext context) {
    final dot = context.sp(14);
    return Semantics(
      label: 'Kaçan: $misses / ${AlienLogic.maxMisses}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.sp(12),
          vertical: context.sp(9),
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusXL),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Kaçan',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: Colors.white70),
            ),
            for (var i = 0; i < AlienLogic.maxMisses; i++) ...[
              SizedBox(width: context.sp(6)),
              AnimatedScale(
                key: ValueKey('miss-$i'),
                scale: i < misses ? 1 : 0.8,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < misses
                        ? AppColors.error
                        : Colors.white.withValues(alpha: 0.15),
                    border: Border.all(
                      color: i < misses
                          ? Colors.white.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      if (i < misses)
                        BoxShadow(
                          color: AppColors.error.withValues(alpha: 0.6),
                          blurRadius: dot * 0.6,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ Uzaylılar --

/// Uzaylının görünüş türü.
enum _AlienKind {
  /// Yeşil, tek gözlü yumuşak yaratık.
  blob,

  /// Mor, antenli uzaylı.
  antenna,

  /// Nadir altın uzaylı.
  golden;

  static _AlienKind of(Alien alien) => alien.isGolden
      ? golden
      : alien.id.isEven
      ? blob
      : antenna;

  /// Gövde gradyanı.
  List<Color> get colors => switch (this) {
    blob => AppColors.bird,
    antenna => AppColors.alien,
    golden => [
      Color.lerp(AppColors.accent, Colors.white, 0.5)!,
      AppColors.accent,
      AppColors.warning,
    ],
  };

  /// Elle çizilmiş görselin asset yolu (bkz. `tool/illustrations/README.md`).
  String get asset => 'assets/images/alien/$name.webp';

  /// Halka ve parçacıklarda kullanılan ana renk.
  Color get glow => switch (this) {
    blob => AppColors.bird.first,
    antenna => AppColors.alien.first,
    golden => AppColors.accent,
  };
}

/// Ekrandaki tek uzaylı: ömür halkası, belirme animasyonu ve dokunma alanı.
class _AlienSprite extends StatefulWidget {
  const _AlienSprite({
    super.key,
    required this.alien,
    required this.lifeLeft,
    required this.onTap,
  });

  final Alien alien;

  /// Kalan ömür oranı (1 → 0).
  final double lifeLeft;

  final VoidCallback onTap;

  @override
  State<_AlienSprite> createState() => _AlienSpriteState();
}

class _AlienSpriteState extends State<_AlienSprite> {
  // İlk karede görünmez başlar, sonraki karede ölçeklenerek belirir.
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final kind = _AlienKind.of(widget.alien);
    final life = widget.lifeLeft;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        // Son anlarda uzaylı titreyerek kaçmak üzere olduğunu belli eder.
        final shake = life < 0.3 ? math.sin(life * 90) * side * 0.03 : 0.0;
        return Semantics(
          button: true,
          label: kind == _AlienKind.golden ? 'Altın uzaylı' : 'Uzaylı',
          onTap: widget.onTap,
          // Tepki oyunu: dokunuş, parmak kalkmadan anında sayılır.
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => widget.onTap(),
            child: AnimatedOpacity(
              opacity: _shown ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: AnimatedScale(
                scale: _shown ? 1 : 0.3,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                child: CustomPaint(
                  painter: _LifeRingPainter(life: life, color: kind.glow),
                  child: Padding(
                    padding: EdgeInsets.all(side * 0.1),
                    child: Transform.translate(
                      offset: Offset(shake, 0),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Hareketli arka planda seçilsin diye koyu bir zemin.
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    kind.glow.withValues(alpha: 0.35),
                                    AppColors.darkBackground.withValues(
                                      alpha: 0.55,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Görsel zeminden biraz taşar; uzaylı halkayı doldurur.
                          Positioned.fill(
                            child: Transform.scale(
                              scale: 1.25,
                              child: Image.asset(
                                kind.asset,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                          if (kind == _AlienKind.golden)
                            Positioned(
                              right: -side * 0.08,
                              top: -side * 0.04,
                              child: _Badge(side: side),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Altın uzaylının üstündeki "x3" rozeti.
class _Badge extends StatelessWidget {
  const _Badge({required this.side});

  final double side;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: side * 0.07,
      vertical: side * 0.02,
    ),
    decoration: BoxDecoration(
      color: AppColors.brandDeep,
      borderRadius: BorderRadius.circular(side),
      border: Border.all(color: AppColors.accent, width: 1.5),
    ),
    child: Text(
      'x${AlienLogic.goldenPoints ~/ AlienLogic.points}',
      style: TextStyle(
        color: AppColors.accent,
        fontWeight: FontWeight.w900,
        fontSize: side * 0.16,
        height: 1.1,
      ),
    ),
  );
}

/// Uzaylının etrafındaki ince ömür halkası; ömür azaldıkça kısalır ve
/// kırmızıya döner.
class _LifeRingPainter extends CustomPainter {
  _LifeRingPainter({required this.life, required this.color});

  final double life;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.045;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.12),
    );
    final ringColor = Color.lerp(
      AppColors.error,
      color,
      (life / 0.5).clamp(0.0, 1.0),
    )!;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * life,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = ringColor,
    );
  }

  @override
  bool shouldRepaint(_LifeRingPainter old) =>
      old.life != life || old.color != color;
}

// -------------------------------------------------------------- Efektler --

/// Vuruş patlaması: parlama, şok dalgası, saçılan parçacıklar ve "+N".
class _HitBurst extends StatelessWidget {
  const _HitBurst({required this.alien, required this.onDone});

  final Alien alien;
  final VoidCallback onDone;

  static const Duration duration = Duration(milliseconds: 650);

  @override
  Widget build(BuildContext context) {
    final kind = _AlienKind.of(alien);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      onEnd: onDone,
      builder: (context, t, _) => LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final rise = Curves.easeOut.transform(t);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _BurstPainter(t: t, kind: kind, seed: alien.id),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -side * 0.12 - side * 0.22 * rise),
                child: Opacity(
                  opacity: (1 - t * t).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale:
                        0.8 +
                        0.4 *
                            Curves.elasticOut.transform(
                              (t * 1.6).clamp(0.0, 1.0),
                            ),
                    child: Text(
                      '+${alien.points}',
                      style: TextStyle(
                        color: kind == _AlienKind.golden
                            ? AppColors.accent
                            : Colors.white,
                        fontSize: side * 0.17,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(color: kind.glow, blurRadius: side * 0.06),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.t, required this.kind, required this.seed});

  final double t;
  final _AlienKind kind;
  final int seed;

  static const int particles = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;
    final fade = 1 - t;
    final out = Curves.easeOutCubic.transform(t);

    // Parlak çekirdek.
    if (t < 0.35) {
      final k = 1 - t / 0.35;
      canvas.drawCircle(
        c,
        maxR * (0.25 + 0.2 * (1 - k)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9 * k)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, maxR * 0.08),
      );
    }

    // Şok dalgası.
    canvas.drawCircle(
      c,
      maxR * (0.3 + 0.6 * out),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = maxR * 0.08 * fade
        ..color = kind.glow.withValues(alpha: fade * 0.8),
    );

    // Parçacıklar; her patlama kendi tohumuyla biraz farklı saçılır.
    final random = math.Random(seed);
    final palette = [...kind.colors, AppColors.accent, Colors.white];
    for (var i = 0; i < particles; i++) {
      final angle = i * math.pi * 2 / particles + random.nextDouble() * 0.4;
      final reach = maxR * (0.55 + random.nextDouble() * 0.4);
      final r = maxR * (0.05 + random.nextDouble() * 0.05) * (1 - t * 0.7);
      final p = c + Offset(math.cos(angle), math.sin(angle)) * reach * out;
      canvas.drawCircle(
        p,
        r,
        Paint()..color = palette[i % palette.length].withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.kind != kind;
}

/// Kaçan uzaylı: soluklaşarak yukarı süzülür, altında "kaçtı!" yazar.
class _EscapeEffect extends StatelessWidget {
  const _EscapeEffect({required this.alien, required this.onDone});

  final Alien alien;
  final VoidCallback onDone;

  static const Duration duration = Duration(milliseconds: 900);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      onEnd: onDone,
      builder: (context, t, _) => LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          final ghost = side / 1.6 * (1 - 0.35 * t);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: Offset(0, -side * 0.3 * Curves.easeIn.transform(t)),
                child: SizedBox.square(
                  dimension: ghost * 0.8,
                  child: Opacity(
                    opacity: 0.6 * (1 - t),
                    child: Image.asset(
                      _AlienKind.of(alien).asset,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, side * 0.22 - side * 0.08 * t),
                child: Opacity(
                  opacity: t < 0.75 ? 1 : (1 - t) / 0.25,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: side * 0.07,
                      vertical: side * 0.02,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(side),
                    ),
                    child: Text(
                      'kaçtı!',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: side * 0.1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Kaçışta ekran kenarlarında beliren kısa kırmızı parlama.
class _MissFlash extends StatelessWidget {
  const _MissFlash({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (context, t, _) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.1,
            colors: [
              Colors.transparent,
              AppColors.error.withValues(alpha: 0.35 * t),
            ],
            stops: const [0.6, 1],
          ),
        ),
      ),
    ),
  );
}

// --------------------------------------------------------- Arka plan --

/// Derin uzay arka planı: elle çizilmiş uzay illüstrasyonu ve üstünde göz
/// kırpan yıldızlar.
///
/// Yıldızlar oyun zamanına bağlı kıpırdar; oyun durunca onlar da durur.
/// Açık temada illüstrasyonun üstündeki karartma hafifler (Figma §7).
class _SpaceBackground extends StatelessWidget {
  const _SpaceBackground({required this.logic, required this.light});

  final AlienLogic logic;
  final bool light;

  @override
  Widget build(BuildContext context) {
    // Yazıların ve uzaylıların okunması için illüstrasyon hafifçe karartılır.
    final scrim = AppColors.darkBackground.withValues(alpha: light ? 0.3 : 0.5);
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.brandDeep),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AlienScreen.backdropAsset,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
          ColoredBox(color: scrim),
          RepaintBoundary(
            child: CustomPaint(painter: _StarfieldPainter(logic)),
          ),
        ],
      ),
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter(this.logic) : super(repaint: logic);

  final AlienLogic logic;

  // Yıldızlar her çizimde aynı tohumla üretilir; yer değiştirmezler.
  static final List<(double, double, double, double)> _stars = () {
    final random = math.Random(7);
    return [
      for (var i = 0; i < 70; i++)
        (
          random.nextDouble(),
          random.nextDouble(),
          0.4 + random.nextDouble() * 1.4,
          random.nextDouble() * math.pi * 2,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final time = logic.now;
    final unit = size.shortestSide / 390;
    final paint = Paint();
    for (final (x, y, r, phase) in _stars) {
      final twinkle = 0.55 + 0.45 * math.sin(time * (1.5 + r) + phase);
      paint.color = Colors.white.withValues(alpha: 0.25 + 0.6 * twinkle);
      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        r * unit,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => old.logic != logic;
}
