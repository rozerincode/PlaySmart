import 'dart:async';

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
import '../logic/game_2048_logic.dart';
import '../models/game_id.dart';
import '../models/game_score.dart';
import '../theme/app_theme.dart';
import '../widgets/countdown_overlay.dart';
import '../widgets/game_2048_board.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/mascot.dart';
import '../widgets/pause_dialog.dart';

/// 2048 oyun ekranı (rapor §5.1).
///
/// Ekran yalnızca arayüzü kurar; kurallar [Game2048Logic] içindedir.
/// Oyun akışı ortak bileşenlerle yönetilir: başta 3-2-1 geri sayım (FG-3),
/// duraklat/devam penceresi (FG-4), uygulama arka plana alınınca otomatik
/// duraklatma (FG-5) ve hamle kalmayınca skor kaydı + oyun sonu ekranı (FG-6).
/// Oyun uzun sürebildiği için duraklatma penceresinden yeniden başlatınca ya
/// da ana menüye dönünce de (en az bir hamle yapıldıysa) skor kaydedilir.
class Game2048Screen extends StatefulWidget {
  /// Yeni bir 2048 ekranı oluşturur.
  ///
  /// [logic] verilmezse yeni bir oyun başlatılır; testlerde belirli bir
  /// tahta durumu vermek için kullanılır. Verilen mantık nesnesinin ömrünü
  /// çağıran yönetir. [showCountdown] false ise oyun geri sayımsız başlar
  /// (testlerde kullanılır).
  const Game2048Screen({super.key, this.logic, this.showCountdown = true});

  /// Dışarıdan verilen oyun mantığı (opsiyonel).
  final Game2048Logic? logic;

  /// Oyun (ve her yeniden başlatma) öncesi geri sayım gösterilsin mi.
  final bool showCountdown;

  /// Son hamleden sonra oyun sonu ekranı açılmadan önceki bekleme; oyuncu
  /// tahtanın son hâlini görebilsin diye.
  static const Duration gameOverDelay = Duration(milliseconds: 900);

  @override
  State<Game2048Screen> createState() => _Game2048ScreenState();
}

class _Game2048ScreenState extends State<Game2048Screen> with AutoPauseMixin {
  late final Game2048Logic _logic = widget.logic ?? Game2048Logic();
  final Stopwatch _stopwatch = Stopwatch();
  late bool _counting = widget.showCountdown;
  bool _paused = false;
  int _lastGain = 0;
  int _gainKey = 0;

  /// Son hamlede oluşan en az [_cheerTile] değerindeki en büyük taş; yoksa 0.
  /// Civciv bu taşı görünce sevinir.
  int _bigTile = 0;
  static const int _cheerTile = 64;
  bool _recorded = false;
  bool _winShown = false;
  Timer? _gameOverTimer;

  bool get _isOver => _logic.isGameOver();

  /// Oyuncu şu an hamle yapabiliyor mu (geri sayım, duraklatma ya da oyun
  /// sonu değil).
  bool get _isPlaying => !_counting && !_paused && !_isOver;

  @override
  void initState() {
    super.initState();
    _logic.addListener(_onLogicChanged);
    if (!_counting) _stopwatch.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(Mascot.precache(context, MascotCharacter.chick));
  }

  @override
  void dispose() {
    _gameOverTimer?.cancel();
    _logic.removeListener(_onLogicChanged);
    if (widget.logic == null) _logic.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  void onAppBackgrounded() {
    if (_isPlaying) unawaited(_pause(fromBackground: true));
  }

  void _onCountdownFinished() {
    _stopwatch.start();
    setState(() => _counting = false);
  }

  void _onLogicChanged() {
    if (_logic.shouldShowWin && !_winShown) {
      _winShown = true;
      _logic.keepPlaying();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🎉 2048'e ulaştın! Devam edebilirsin.")),
      );
    }
    if (_isOver && !_recorded) {
      _recorded = true;
      _stopwatch.stop();
      unawaited(_finish());
    }
    setState(() {});
  }

  /// Bu oturumun skorunu kaydeder; kayıttan önceki rekoru ve rekorun kırılıp
  /// kırılmadığını döner.
  Future<(int, bool)> _saveScore() async {
    final stats = context.read<StatsController>();
    final previousBest = stats.statsFor(GameId.game2048).highScore;
    final isNewRecord = await stats.record(
      GameScore(
        gameId: GameId.game2048.key,
        score: _logic.score,
        playedAt: DateTime.now(),
        durationSeconds: _stopwatch.elapsed.inSeconds,
      ),
    );
    return (previousBest, isNewRecord);
  }

  /// Oyun bitmeden bırakılırken (yeniden başlat / ana menü) puan
  /// kazanıldıysa skoru kaydeder; böylece uzun bir 2048 oyunu kaybolmaz.
  /// Puansız (hiç birleştirme yapılmamış) oyun oynanma sayısını artırmaz.
  Future<void> _saveIfAbandoned() async {
    if (_recorded || _logic.score == 0) return;
    _recorded = true;
    _stopwatch.stop();
    await _saveScore();
  }

  /// Skoru kaydeder ve kısa bir beklemeden sonra oyun sonu ekranını açar.
  Future<void> _finish() async {
    final (previousBest, isNewRecord) = await _saveScore();
    if (!mounted) return;
    _gameOverTimer = Timer(
      Game2048Screen.gameOverDelay,
      () => unawaited(_showGameOver(previousBest, isNewRecord)),
    );
  }

  Future<void> _showGameOver(int previousBest, bool isNewRecord) async {
    final action = await showGameOverDialog(
      context,
      game: GameId.game2048,
      score: _logic.score,
      previousBest: previousBest,
      isNewRecord: isNewRecord,
      stats: [
        GameOverStat(
          label: 'En büyük taş',
          value: '${_logic.highestTile}',
          icon: Icons.star_rounded,
        ),
        GameOverStat(
          label: 'Hamle',
          value: Format.score(_logic.moves),
          icon: Icons.swipe_rounded,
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

  void _onMoved({required bool merged}) {
    final gain = _logic.vanishedTiles.fold(0, (sum, t) => sum + t.value * 2);
    final biggest = _logic.vanishedTiles.fold(
      0,
      (m, t) => t.value * 2 > m ? t.value * 2 : m,
    );
    _bigTile = biggest >= _cheerTile ? biggest : 0;
    if (gain > 0) {
      _lastGain = gain;
      _gainKey++;
    }
    context.playSfx(merged ? Sfx.merge : Sfx.swipe);
    if (merged && context.read<SettingsController>().hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  /// Oyunu durdurur ve duraklatma penceresindeki seçimi uygular (FG-4, FG-5).
  Future<void> _pause({bool fromBackground = false}) async {
    if (!_isPlaying) return;
    _stopwatch.stop();
    setState(() => _paused = true);
    final action = await showPauseDialog(
      context,
      game: GameId.game2048,
      score: _logic.score,
      fromBackground: fromBackground,
    );
    if (!mounted) return;
    switch (action) {
      case PauseAction.resume:
        setState(() => _paused = false);
        _stopwatch.start();
      // Skor kaydedilirken oyun duraklatılmış kalır; böylece bu arada ikinci
      // bir duraklatma penceresi açılamaz.
      case PauseAction.restart:
        await _saveIfAbandoned();
        if (!mounted) return;
        setState(() => _paused = false);
        _restart();
      case PauseAction.exit:
        await _saveIfAbandoned();
        if (!mounted) return;
        Navigator.of(context).pop();
    }
  }

  void _restart() {
    _gameOverTimer?.cancel();
    _recorded = false;
    _winShown = false;
    _lastGain = 0;
    _bigTile = 0;
    _counting = widget.showCountdown;
    _stopwatch.reset();
    if (!_counting) _stopwatch.start();
    _logic.restart();
  }

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatsController>().statsFor(GameId.game2048);
    final best = stats.highScore > _logic.score
        ? stats.highScore
        : _logic.score;
    final gap = context.sp(16);

    final scaffold = Scaffold(
      appBar: AppBar(
        title: const Text('2048'),
        actions: [
          IconButton(
            tooltip: 'Geri al',
            icon: const Icon(Icons.undo_rounded),
            onPressed: _logic.canUndo && _isPlaying ? _logic.undo : null,
          ),
          IconButton(
            tooltip: 'Duraklat',
            icon: const Icon(Icons.pause_rounded),
            onPressed: _isPlaying ? _pause : null,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gap),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ScoreCard(
                          label: 'SKOR',
                          value: _logic.score,
                          gain: _lastGain,
                          gainKey: _gainKey,
                        ),
                      ),
                      SizedBox(width: gap * 0.75),
                      Expanded(
                        child: _ScoreCard(label: 'REKOR', value: best),
                      ),
                    ],
                  ),
                  SizedBox(height: gap),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // Civciv satırına yer bırakarak en büyük kare tahta.
                        final mascotSize = context.sp(76);
                        final hintSpace = gap + mascotSize;
                        final side = (constraints.maxHeight - hintSpace).clamp(
                          0.0,
                          constraints.maxWidth,
                        );
                        return Column(
                          children: [
                            SizedBox.square(
                              dimension: side,
                              child: Game2048Board(
                                logic: _logic,
                                enabled: _isPlaying,
                                onMoved: _onMoved,
                              ),
                            ),
                            SizedBox(height: gap),
                            Mascot(
                              character: MascotCharacter.chick,
                              mood: _isOver
                                  ? MascotMood.sad
                                  : _bigTile > 0
                                  ? MascotMood.happy
                                  : MascotMood.neutral,
                              reactionKey: _bigTile > 0 ? _gainKey : null,
                              size: mascotSize,
                              message: _isOver
                                  ? 'Hamle kalmadı'
                                  : _bigTile > 0
                                  ? '$_bigTile! Süpersin!'
                                  : 'Taşları kaydırmak için ekranı sürükle',
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  SizedBox(height: gap),
                ],
              ),
            ),
          ),
        ),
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
                color: GameId.game2048.color,
                onFinished: _onCountdownFinished,
              ),
            ),
        ],
      ),
    );
  }
}

// "SKOR" / "REKOR" kartı; skor artınca üstünde "+N" yükselir.
class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.label,
    required this.value,
    this.gain = 0,
    this.gainKey = 0,
  });

  final String label;
  final int value;
  final int gain;
  final int gainKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: context.sp(10),
        horizontal: context.sp(14),
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Column(
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                Format.score(value),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (gain > 0)
            Positioned(
              right: 0,
              top: 0,
              child: _FloatingGain(key: ValueKey(gainKey), gain: gain),
            ),
        ],
      ),
    );
  }
}

/// Birleşmede kazanılan puanı yukarı süzülüp sönerek gösterir.
class _FloatingGain extends StatelessWidget {
  const _FloatingGain({super.key, required this.gain});

  final int gain;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 700),
    curve: Curves.easeOut,
    builder: (context, t, child) => Opacity(
      opacity: 1 - t,
      child: Transform.translate(
        offset: Offset(0, -context.sp(18) * t),
        child: child,
      ),
    ),
    child: Text(
      '+${Format.score(gain)}',
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: GameId.game2048.color, fontWeight: FontWeight.w900),
    ),
  );
}
