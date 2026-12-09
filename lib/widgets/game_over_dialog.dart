import 'package:confetti/confetti.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/sounds.dart';
import '../controllers/audio_controller.dart';
import '../core/format.dart';
import '../core/responsive.dart';
import '../models/game_id.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Oyun sonu ekranında oyuncunun seçebileceği eylemler.
enum GameOverAction {
  /// Aynı oyunu yeniden başlat.
  playAgain,

  /// Ana menüye dön.
  home,
}

/// Oyun sonu ekranındaki küçük istatistik kartı (ör. "Doğru · 12/14").
@immutable
class GameOverStat {
  /// Yeni bir istatistik kartı tanımı oluşturur.
  const GameOverStat({required this.label, required this.value, this.icon});

  /// Kartın başlığı, ör. "En uzun seri".
  final String label;

  /// Gösterilecek değer, ör. "7".
  final String value;

  /// Opsiyonel simge.
  final IconData? icon;
}

/// Tam ekran oyun sonu penceresini gösterir ve oyuncunun seçimini döner (FG-6).
///
/// Skor bu pencereden önce kaydedilmelidir; [previousBest] kayıttan önceki
/// rekor, [isNewRecord] ise `StatsController.record` sonucudur. Rekor
/// kırıldıysa konfeti patlar. Geri tuşuyla kapatılırsa [GameOverAction.home]
/// döner. [details] verilirse istatistik kartlarının altında oyuna özgü ek
/// içerik gösterilir (ör. İngilizce Kelime'de yanlış kelimelerin tekrarı).
///
/// ```dart
/// final stats = context.read<StatsController>();
/// final previousBest = stats.statsFor(GameId.math).highScore;
/// final isRecord = await stats.record(GameScore(...));
/// if (!mounted) return;
/// final action = await showGameOverDialog(
///   context,
///   game: GameId.math,
///   score: _logic.score,
///   previousBest: previousBest,
///   isNewRecord: isRecord,
///   stats: [GameOverStat(label: 'Doğru', value: '12/14')],
/// );
/// ```
Future<GameOverAction> showGameOverDialog(
  BuildContext context, {
  required GameId game,
  required int score,
  required int previousBest,
  required bool isNewRecord,
  List<GameOverStat> stats = const [],
  Widget? details,
}) async {
  final action = await showDialog<GameOverAction>(
    context: context,
    barrierDismissible: false,
    builder: (_) => GameOverDialog(
      game: game,
      score: score,
      previousBest: previousBest,
      isNewRecord: isNewRecord,
      stats: stats,
      details: details,
    ),
  );
  if (action == GameOverAction.playAgain && context.mounted) {
    AudioController.maybeOf(context)?.restartMusic();
  }
  return action ?? GameOverAction.home;
}

/// "Oyun Bitti" / "Yeni Rekor!" tam ekran penceresi (Figma §8.3).
///
/// Doğrudan kullanmak yerine [showGameOverDialog] tercih edilmelidir.
class GameOverDialog extends StatefulWidget {
  /// Yeni bir oyun sonu penceresi oluşturur.
  const GameOverDialog({
    required this.game,
    required this.score,
    required this.previousBest,
    required this.isNewRecord,
    this.stats = const [],
    this.details,
    super.key,
  });

  /// Biten oyun.
  final GameId game;

  /// Bu oturumda kazanılan skor.
  final int score;

  /// Bu oturumdan önceki en yüksek skor.
  final int previousBest;

  /// Bu oturumda rekor kırıldıysa true.
  final bool isNewRecord;

  /// Skorun altında gösterilen istatistik kartları (en fazla 3 önerilir).
  final List<GameOverStat> stats;

  /// İstatistik kartlarının altında gösterilen, oyuna özgü ek içerik.
  ///
  /// Kaydırılabilir alanın içinde çizilir; bu yüzden kendi içinde kaydırma
  /// (ör. [ListView]) kullanmamalı, uzun içerik [Column] ile verilmelidir.
  final Widget? details;

  @override
  State<GameOverDialog> createState() => _GameOverDialogState();
}

class _GameOverDialogState extends State<GameOverDialog> {
  late final ConfettiController _confetti = ConfettiController(
    duration: const Duration(seconds: 2),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isNewRecord) _confetti.play();
    context.playSfx(widget.isNewRecord ? Sfx.newRecord : Sfx.gameOver);
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final game = widget.game;
    final gap = context.sp(16);
    final caption = widget.isNewRecord
        ? (widget.previousBest > 0
              ? 'Eski rekor: ${Format.score(widget.previousBest)}'
              : 'İlk rekorun!')
        : 'Rekor: ${Format.score(widget.previousBest)}';

    return Dialog.fullscreen(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: EdgeInsets.all(gap * 1.5),
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                _Illustration(
                                  game: game,
                                  isNewRecord: widget.isNewRecord,
                                ),
                                SizedBox(height: gap * 1.5),
                                Text(
                                  widget.isNewRecord
                                      ? 'Yeni Rekor! 🎉'
                                      : 'Oyun Bitti',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium,
                                ),
                                SizedBox(height: gap / 2),
                                _AnimatedScore(
                                  score: widget.score,
                                  color: widget.isNewRecord
                                      ? AppColors.accent
                                      : game.color,
                                ),
                                Text(
                                  caption,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (widget.stats.isNotEmpty) ...[
                                  SizedBox(height: gap * 1.5),
                                  Row(
                                    children: [
                                      for (final (i, stat)
                                          in widget.stats.indexed) ...[
                                        if (i > 0) SizedBox(width: gap * 0.75),
                                        Expanded(
                                          child: _StatCard(
                                            stat: stat,
                                            color: game.color,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                                if (widget.details case final details?) ...[
                                  SizedBox(height: gap * 1.5),
                                  details,
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: gap),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: game.color,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () =>
                            Navigator.pop(context, GameOverAction.playAgain),
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Tekrar Oyna'),
                      ),
                      SizedBox(height: gap * 0.75),
                      OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.pop(context, GameOverAction.home),
                        icon: const Icon(Icons.home_rounded),
                        label: const Text('Ana Menü'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 24,
              gravity: 0.25,
              colors: [
                ...game.gradient,
                AppColors.accent,
                AppColors.brand,
                AppColors.success,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rekorda altın kupa, normal bitişte oyunun simgesi.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.game, required this.isNewRecord});

  final GameId game;
  final bool isNewRecord;

  @override
  Widget build(BuildContext context) {
    final size = context.sp(120);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isNewRecord
            ? const LinearGradient(
                colors: [Color(0xFFFFE08A), AppColors.accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : game.linearGradient,
        boxShadow: [
          BoxShadow(
            color: (isNewRecord ? AppColors.accent : game.color).withValues(
              alpha: 0.4,
            ),
            blurRadius: context.sp(32),
            offset: Offset(0, context.sp(8)),
          ),
        ],
      ),
      child: Icon(
        isNewRecord ? Icons.emoji_events_rounded : game.icon,
        color: Colors.white,
        size: size * 0.55,
      ),
    );
  }
}

/// Skoru sıfırdan hedefe sayarak gösterir.
class _AnimatedScore extends StatelessWidget {
  const _AnimatedScore({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
    tween: IntTween(begin: 0, end: score),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    // Büyük skor dar ekranda iki satıra bölünmez, sığacak kadar küçülür.
    builder: (context, value, _) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        Format.score(value),
        maxLines: 1,
        style: Theme.of(context).textTheme.displayLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: context.sp(64),
        ),
      ),
    ),
  );
}

/// Skorun altındaki küçük istatistik kartı.
class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat, required this.color});

  final GameOverStat stat;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: context.sp(12),
        horizontal: context.sp(8),
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          if (stat.icon != null)
            Icon(stat.icon, color: color, size: context.sp(20)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              stat.value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            stat.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
