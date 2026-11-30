import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import '../controllers/stats_controller.dart';
import '../core/responsive.dart';
import '../logic/game_2048_logic.dart';
import '../models/game_id.dart';
import '../models/game_score.dart';
import '../theme/app_theme.dart';
import '../widgets/game_2048_board.dart';

/// 2048 oyun ekranı (rapor §5.1).
///
/// Ekran yalnızca arayüzü kurar; kurallar [Game2048Logic] içindedir.
/// Skor/rekor kartları, geri alma ve yeni oyun düğmeleri, kazanma bildirimi
/// ve hamle kalmadığında skor kaydı burada yönetilir.
class Game2048Screen extends StatefulWidget {
  /// Yeni bir 2048 ekranı oluşturur.
  ///
  /// [logic] verilmezse yeni bir oyun başlatılır; testlerde belirli bir
  /// tahta durumu vermek için kullanılır. Verilen mantık nesnesinin ömrünü
  /// çağıran yönetir.
  const Game2048Screen({super.key, this.logic});

  /// Dışarıdan verilen oyun mantığı (opsiyonel).
  final Game2048Logic? logic;

  @override
  State<Game2048Screen> createState() => _Game2048ScreenState();
}

class _Game2048ScreenState extends State<Game2048Screen> {
  late final Game2048Logic _logic = widget.logic ?? Game2048Logic();
  final Stopwatch _stopwatch = Stopwatch()..start();
  int _lastGain = 0;
  int _gainKey = 0;
  bool _recorded = false;
  bool _winShown = false;

  bool get _isOver => _logic.isGameOver();

  @override
  void initState() {
    super.initState();
    _logic.addListener(_onLogicChanged);
  }

  @override
  void dispose() {
    _logic.removeListener(_onLogicChanged);
    if (widget.logic == null) _logic.dispose();
    _stopwatch.stop();
    super.dispose();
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
      unawaited(
        context.read<StatsController>().record(
          GameScore(
            gameId: GameId.game2048.key,
            score: _logic.score,
            playedAt: DateTime.now(),
            durationSeconds: _stopwatch.elapsed.inSeconds,
          ),
        ),
      );
    }
    setState(() {});
  }

  void _onMoved({required bool merged}) {
    final gain = _logic.vanishedTiles.fold(0, (sum, t) => sum + t.value * 2);
    if (gain > 0) {
      _lastGain = gain;
      _gainKey++;
    }
    if (merged && context.read<SettingsController>().hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _confirmRestart() async {
    if (_logic.moves > 0 && !_isOver) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Yeni oyun'),
          content: const Text('Bu oyundaki ilerlemen kaybolacak. Emin misin?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Yeni oyun'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    _restart();
  }

  void _restart() {
    _recorded = false;
    _winShown = false;
    _lastGain = 0;
    _stopwatch
      ..reset()
      ..start();
    _logic.restart();
  }

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatsController>().statsFor(GameId.game2048);
    final best = stats.highScore > _logic.score
        ? stats.highScore
        : _logic.score;
    final gap = context.sp(16);

    return Scaffold(
      appBar: AppBar(
        title: const Text('2048'),
        actions: [
          IconButton(
            tooltip: 'Geri al',
            icon: const Icon(Icons.undo_rounded),
            onPressed: _logic.canUndo && !_isOver ? _logic.undo : null,
          ),
          IconButton(
            tooltip: 'Yeni oyun',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _confirmRestart,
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
                        // İpucu satırına yer bırakarak en büyük kare tahta.
                        final hintSpace = gap + context.sp(40);
                        final side = (constraints.maxHeight - hintSpace).clamp(
                          0.0,
                          constraints.maxWidth,
                        );
                        return Column(
                          children: [
                            SizedBox.square(
                              dimension: side,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Game2048Board(
                                    logic: _logic,
                                    enabled: !_isOver,
                                    onMoved: _onMoved,
                                  ),
                                  if (_isOver)
                                    _NoMovesOverlay(onRestart: _restart),
                                ],
                              ),
                            ),
                            SizedBox(height: gap),
                            Text(
                              'Taşları kaydırmak için ekranı sürükle',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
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
  }
}

/// "SKOR" / "REKOR" kartı; skor artınca üstünde "+N" yükselir.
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
                '$value',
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
      '+$gain',
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: GameId.game2048.color, fontWeight: FontWeight.w900),
    ),
  );
}

/// Hamle kalmadığında tahtanın üstünde beliren katman.
class _NoMovesOverlay extends StatelessWidget {
  const _NoMovesOverlay({required this.onRestart});

  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Hamle kalmadı', style: theme.textTheme.headlineMedium),
          SizedBox(height: context.sp(16)),
          FilledButton.icon(
            onPressed: onRestart,
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Tekrar Oyna'),
          ),
        ],
      ),
    );
  }
}
