import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import '../controllers/stats_controller.dart';
import '../core/responsive.dart';
import '../logic/english_logic.dart';
import '../models/game_id.dart';
import '../models/game_score.dart';
import '../models/word_pair.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// İngilizce Kelime oyun ekranı (rapor §5.3).
///
/// Ekran yalnızca arayüzü kurar; kurallar [EnglishLogic] içindedir. Soru
/// süresi çubuğu, doğru/yanlış renk animasyonu, otomatik sonraki soruya
/// geçiş ve oyun bitince skor kaydı burada yönetilir.
class EnglishScreen extends StatefulWidget {
  /// Yeni bir İngilizce Kelime ekranı oluşturur.
  ///
  /// [category] verilirse yalnızca o kategoriden sorulur. [logic] testlerde
  /// belirli soru dizisi vermek için kullanılır; ömrünü çağıran yönetir.
  const EnglishScreen({super.key, this.category, this.logic});

  /// Seçili kategori; null ise karışık.
  final WordCategory? category;

  /// Dışarıdan verilen oyun mantığı (opsiyonel).
  final EnglishLogic? logic;

  /// Cevaptan sonra sonraki soruya geçmeden önceki bekleme.
  static const Duration feedbackDelay = Duration(milliseconds: 1100);

  @override
  State<EnglishScreen> createState() => _EnglishScreenState();
}

class _EnglishScreenState extends State<EnglishScreen>
    with SingleTickerProviderStateMixin {
  late final EnglishLogic _logic =
      widget.logic ?? EnglishLogic(category: widget.category);
  late final AnimationController _timer = AnimationController(
    vsync: this,
    duration: EnglishLogic.questionTime,
  )..addStatusListener(_onTimerStatus);
  final Stopwatch _stopwatch = Stopwatch()..start();
  Timer? _advance;
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    _logic.addListener(_onLogicChanged);
    _timer.forward();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _timer.dispose();
    _logic.removeListener(_onLogicChanged);
    if (widget.logic == null) _logic.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  void _onTimerStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _logic.timeUp();
  }

  void _onLogicChanged() {
    if (_logic.isFinished) {
      _record();
    } else if (_logic.isAnswered) {
      _timer.stop();
      _advance?.cancel();
      _advance = Timer(EnglishScreen.feedbackDelay, _logic.next);
    } else {
      // Yeni soru.
      _timer.forward(from: 0);
    }
    setState(() {});
  }

  void _record() {
    if (_recorded) return;
    _recorded = true;
    _stopwatch.stop();
    unawaited(
      context.read<StatsController>().record(
        GameScore(
          gameId: GameId.english.key,
          score: _logic.score,
          playedAt: DateTime.now(),
          durationSeconds: _stopwatch.elapsed.inSeconds,
        ),
      ),
    );
  }

  void _answer(int index) {
    final correct = _logic.answer(index);
    if (correct == true && context.read<SettingsController>().hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void _restart() {
    _advance?.cancel();
    _recorded = false;
    _stopwatch
      ..reset()
      ..start();
    _logic.restart();
  }

  @override
  Widget build(BuildContext context) {
    final gap = context.sp(16);
    return Scaffold(
      appBar: AppBar(title: Text(GameId.english.title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gap),
              child: _logic.isFinished
                  ? _ResultView(logic: _logic, onRestart: _restart)
                  : _QuestionView(
                      logic: _logic,
                      timer: _timer,
                      onAnswer: _answer,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soru sırasında gösterilen düzen.
class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.logic,
    required this.timer,
    required this.onAnswer,
  });

  final EnglishLogic logic;
  final Animation<double> timer;
  final ValueChanged<int> onAnswer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = context.sp(16);
    final question = logic.currentQuestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Soru ${logic.questionIndex + 1} / ${logic.questions.length}',
              style: theme.textTheme.titleMedium,
            ),
            const Spacer(),
            if (logic.multiplier > 1) ...[
              _Chip(
                key: ValueKey(logic.multiplier),
                text: '🔥 x${logic.multiplier}',
                color: AppColors.warning,
              ),
              SizedBox(width: gap * 0.5),
            ],
            _Chip(text: 'SKOR ${logic.score}', color: GameId.english.color),
          ],
        ),
        SizedBox(height: gap * 0.75),
        _SegmentedProgress(logic: logic),
        SizedBox(height: gap * 0.75),
        _TimeBar(timer: timer),
        SizedBox(height: gap * 1.25),
        Expanded(
          flex: 4,
          child: _WordCard(
            word: question.word,
            gain: logic.isCorrect == true ? logic.lastPoints : 0,
          ),
        ),
        SizedBox(height: gap * 1.25),
        Expanded(
          flex: 5,
          child: _AnswerGrid(
            question: question,
            selectedIndex: logic.selectedIndex,
            revealed: logic.isAnswered,
            onAnswer: onAnswer,
          ),
        ),
        SizedBox(height: gap),
      ],
    );
  }
}

/// Küçük yuvarlak bilgi etiketi (skor, combo).
class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.6, end: 1),
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutBack,
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    child: Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sp(12),
        vertical: context.sp(6),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
      ),
    ),
  );
}

/// 10 parçalı ilerleme çubuğu: doğru yeşil, yanlış kırmızı, şu anki mavi.
class _SegmentedProgress extends StatelessWidget {
  const _SegmentedProgress({required this.logic});

  final EnglishLogic logic;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mistakes = logic.mistakes.toSet();
    final count = logic.questions.length;
    Color colorFor(int i) {
      final done =
          i < logic.questionIndex ||
          (i == logic.questionIndex && logic.isAnswered);
      if (done) {
        return mistakes.contains(logic.questions[i].word)
            ? AppColors.error
            : AppColors.success;
      }
      if (i == logic.questionIndex) return GameId.english.color;
      return scheme.surfaceContainerHighest;
    }

    return Semantics(
      label: 'İlerleme ${logic.questionIndex + 1} / $count',
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) SizedBox(width: context.sp(4)),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: context.sp(6),
                decoration: BoxDecoration(
                  color: colorFor(i),
                  borderRadius: BorderRadius.circular(context.sp(3)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kalan süreyi gösteren ince çubuk; süre azaldıkça maviden kırmızıya döner.
class _TimeBar extends StatelessWidget {
  const _TimeBar({required this.timer});

  final Animation<double> timer;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: timer,
    builder: (context, _) {
      final remaining = 1 - timer.value;
      return ClipRRect(
        borderRadius: BorderRadius.circular(context.sp(2)),
        child: LinearProgressIndicator(
          value: remaining,
          minHeight: context.sp(4),
          color: Color.lerp(AppColors.error, GameId.english.color, remaining),
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          semanticsLabel: 'Kalan süre',
        ),
      );
    },
  );
}

/// Türkçe kelimenin gösterildiği büyük kart.
class _WordCard extends StatelessWidget {
  const _WordCard({required this.word, required this.gain});

  final WordPair word;
  final int gain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: GameId.english.gradient,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
      ),
      padding: EdgeInsets.all(context.sp(20)),
      child: Stack(
        children: [
          Center(
            // Kısa ekranlarda (yatay telefon) içerik taşmak yerine küçülür.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Column(
                  key: ValueKey(word),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Türkçesi',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    SizedBox(height: context.sp(6)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        word.turkish,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontSize: context.sp(40),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(height: context.sp(10)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.sp(12),
                        vertical: context.sp(4),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                      ),
                      child: Text(
                        word.category.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (gain > 0)
            Align(
              alignment: Alignment.topRight,
              child: _FloatingText(key: ValueKey(word), text: '+$gain'),
            ),
        ],
      ),
    );
  }
}

/// Yukarı süzülüp sönen kısa metin ("+20").
class _FloatingText extends StatelessWidget {
  const _FloatingText({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOut,
    builder: (context, t, child) => Opacity(
      opacity: 1 - t,
      child: Transform.translate(
        offset: Offset(0, -context.sp(24) * t),
        child: child,
      ),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(color: Colors.white, fontWeight: FontWeight.w900),
    ),
  );
}

/// 2x2 cevap düğmeleri.
class _AnswerGrid extends StatelessWidget {
  const _AnswerGrid({
    required this.question,
    required this.selectedIndex,
    required this.revealed,
    required this.onAnswer,
  });

  final EnglishQuestion question;
  final int? selectedIndex;
  final bool revealed;
  final ValueChanged<int> onAnswer;

  @override
  Widget build(BuildContext context) {
    final gap = context.sp(12);
    Widget button(int i) => Expanded(
      child: _AnswerButton(
        key: ValueKey((question.word, i)),
        text: question.options[i],
        state: !revealed
            ? _AnswerState.idle
            : i == selectedIndex
            ? (i == question.correctIndex
                  ? _AnswerState.correct
                  : _AnswerState.wrong)
            : i == question.correctIndex
            ? _AnswerState.reveal
            : _AnswerState.dimmed,
        onTap: revealed ? null : () => onAnswer(i),
      ),
    );

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              button(0),
              SizedBox(width: gap),
              button(1),
            ],
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          child: Row(
            children: [
              button(2),
              SizedBox(width: gap),
              button(3),
            ],
          ),
        ),
      ],
    );
  }
}

enum _AnswerState { idle, correct, wrong, reveal, dimmed }

/// Tek bir cevap düğmesi; doğruda yeşil, yanlışta kırmızı ve sallanır.
class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    super.key,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String text;
  final _AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (background, foreground, border) = switch (state) {
      _AnswerState.idle => (scheme.surface, scheme.onSurface, null),
      _AnswerState.correct => (AppColors.success, Colors.white, null),
      _AnswerState.wrong => (AppColors.error, Colors.white, null),
      _AnswerState.reveal => (
        scheme.surface,
        AppColors.success,
        AppColors.success,
      ),
      _AnswerState.dimmed => (
        scheme.surface,
        scheme.onSurfaceVariant.withValues(alpha: 0.6),
        null,
      ),
    };
    final icon = switch (state) {
      _AnswerState.correct => Icons.check_circle_rounded,
      _AnswerState.wrong => Icons.cancel_rounded,
      _ => null,
    };
    final radius = BorderRadius.circular(AppTheme.radiusM);

    final button = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: Border.all(
          color: border ?? Colors.transparent,
          width: context.sp(2.5),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(context.sp(8)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: foreground, size: context.sp(22)),
                    SizedBox(width: context.sp(6)),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (state != _AnswerState.wrong) return button;
    // Yanlış cevapta kısa bir yatay sallanma.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(math.sin(t * math.pi * 6) * (1 - t) * context.sp(8), 0),
        child: child,
      ),
      child: button,
    );
  }
}

/// Oyun bitince gösterilen özet ve yanlış kelimelerin tekrarı.
class _ResultView extends StatelessWidget {
  const _ResultView({required this.logic, required this.onRestart});

  final EnglishLogic logic;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = context.sp(16);
    final mistakes = logic.mistakes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: gap),
        Text(
          'Skorun',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          '${logic.score}',
          textAlign: TextAlign.center,
          style: theme.textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: GameId.english.color,
          ),
        ),
        SizedBox(height: gap),
        Row(
          children: [
            _StatTile(
              label: 'Doğru',
              value: '${logic.correctCount}/${logic.questions.length}',
            ),
            SizedBox(width: gap * 0.75),
            _StatTile(label: 'En uzun seri', value: '${logic.bestStreak}'),
          ],
        ),
        SizedBox(height: gap * 1.25),
        Text(
          mistakes.isEmpty ? 'Hepsi doğru, harika! 🎉' : 'Tekrar et',
          style: theme.textTheme.titleLarge,
        ),
        SizedBox(height: gap * 0.5),
        Expanded(
          child: ListView.separated(
            itemCount: mistakes.length,
            separatorBuilder: (_, _) => SizedBox(height: gap * 0.5),
            itemBuilder: (context, i) => Container(
              padding: EdgeInsets.symmetric(
                horizontal: gap,
                vertical: gap * 0.75,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      mistakes[i].turkish,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  Expanded(
                    child: Text(
                      mistakes[i].english,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: gap),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: GameId.english.color),
          onPressed: onRestart,
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Tekrar Oyna'),
        ),
        SizedBox(height: gap),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(context.sp(12)),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Column(
          children: [
            Text(value, style: theme.textTheme.headlineSmall),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
