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
import '../logic/math_logic.dart';
import '../models/game_id.dart';
import '../models/game_score.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/countdown_overlay.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/mascot.dart';
import '../widgets/pause_dialog.dart';

/// Hızlı Matematik oyun ekranı (rapor §5.2, Figma §5).
///
/// Ekran yalnızca arayüzü kurar; kurallar [MathLogic] içindedir. Soru süresi
/// bir [Ticker] ile ekran yenilemesine bağlı akar: her karede geçen süre
/// [MathLogic.tick] ile mantığa bildirilir, kalan süreyi mantık tutar.
/// Oyun akışı ortak bileşenlerledir: 3-2-1 geri sayım (FG-3), duraklat/devam
/// (FG-4), arka planda otomatik duraklatma (FG-5) ve oyun bitince skor kaydı
/// + oyun sonu ekranı (FG-6).
class MathScreen extends StatefulWidget {
  /// Yeni bir Hızlı Matematik ekranı oluşturur.
  ///
  /// [difficulty] oyunun zorluğudur. [logic] testlerde belirli soru dizisi
  /// vermek için kullanılır; verilirse zorluğu onunkidir ve ömrünü çağıran
  /// yönetir. [showCountdown] false ise oyun geri sayımsız başlar (testlerde
  /// kullanılır).
  const MathScreen({
    super.key,
    this.difficulty = MathDifficulty.medium,
    this.logic,
    this.showCountdown = true,
  });

  /// Seçili zorluk seviyesi.
  final MathDifficulty difficulty;

  /// Dışarıdan verilen oyun mantığı (opsiyonel).
  final MathLogic? logic;

  /// Oyun (ve her yeniden başlatma) öncesi geri sayım gösterilsin mi.
  final bool showCountdown;

  /// Cevaptan sonra sonraki soruya geçmeden önceki bekleme.
  static const Duration feedbackDelay = Duration(milliseconds: 900);

  @override
  State<MathScreen> createState() => _MathScreenState();
}

class _MathScreenState extends State<MathScreen>
    with SingleTickerProviderStateMixin, AutoPauseMixin {
  late final MathLogic _logic =
      widget.logic ?? MathLogic(difficulty: widget.difficulty);
  late final Ticker _clock = createTicker(_onClockTick);
  final Stopwatch _stopwatch = Stopwatch();
  Duration _lastElapsed = Duration.zero;
  late bool _counting = widget.showCountdown;
  bool _paused = false;
  Timer? _advance;
  bool _recorded = false;
  int? _handledEventId;

  /// Oyuncu şu an cevap verebiliyor ya da geri bildirimi izliyor mu
  /// (geri sayım, duraklatma ya da oyun sonu değil).
  bool get _isPlaying => !_counting && !_paused && !_logic.isFinished;

  @override
  void initState() {
    super.initState();
    _logic.addListener(_onLogicChanged);
    if (!_counting) _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(Mascot.precache(context, MascotCharacter.owl));
  }

  @override
  void dispose() {
    _advance?.cancel();
    _clock.dispose();
    _logic.removeListener(_onLogicChanged);
    if (widget.logic == null) _logic.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  void onAppBackgrounded() {
    if (_isPlaying) unawaited(_pause(fromBackground: true));
  }

  /// Geri sayım bitince (ya da geri sayımsız açılışta) ilk sorunun süresini
  /// başlatır.
  void _start() {
    _stopwatch.start();
    _startClock();
  }

  /// Soru süresini (kaldığı yerden) akıtmaya başlar.
  void _startClock() {
    if (_clock.isActive) _clock.stop();
    _lastElapsed = Duration.zero;
    unawaited(_clock.start());
  }

  void _stopClock() {
    if (_clock.isActive) _clock.stop();
  }

  void _onClockTick(Duration elapsed) {
    final delta = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    _logic.tick(delta);
  }

  void _onCountdownFinished() {
    setState(() => _counting = false);
    _start();
  }

  void _onLogicChanged() {
    _maybeVibrate();
    if (_logic.isFinished) {
      _stopClock();
      unawaited(_finish());
    } else if (_logic.isAnswered) {
      _stopClock();
      _scheduleNext();
    } else if (!_counting && !_paused) {
      // Yeni soru.
      _startClock();
    }
    setState(() {});
  }

  /// Her cevap olayında (doğru, yanlış ya da süre dolması) bir kez hafif
  /// titreşim verir (FG-9).
  void _maybeVibrate() {
    final event = _logic.lastEvent;
    if (event == null || event.id == _handledEventId) return;
    _handledEventId = event.id;
    context.playSfx(event.isCorrect ? Sfx.correct : Sfx.wrong);
    if (context.read<SettingsController>().hapticsEnabled) {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _scheduleNext() {
    _advance?.cancel();
    _advance = Timer(MathScreen.feedbackDelay, _logic.next);
  }

  /// Skoru bir kez kaydeder ve oyun sonu ekranını açar.
  Future<void> _finish() async {
    if (_recorded) return;
    _recorded = true;
    _stopwatch.stop();
    final stats = context.read<StatsController>();
    final previousBest = stats.statsFor(GameId.math).highScore;
    final isNewRecord = await stats.record(
      GameScore(
        gameId: GameId.math.key,
        score: _logic.score,
        playedAt: DateTime.now(),
        durationSeconds: _stopwatch.elapsed.inSeconds,
      ),
    );
    if (!mounted) return;
    final average = _logic.averageAnswerTime;
    final action = await showGameOverDialog(
      context,
      game: GameId.math,
      score: _logic.score,
      previousBest: previousBest,
      isNewRecord: isNewRecord,
      stats: [
        GameOverStat(
          label: 'Doğru',
          value: '${_logic.correctCount}/${_logic.answeredCount}',
          icon: Icons.check_circle_rounded,
        ),
        GameOverStat(
          label: 'En uzun seri',
          value: '${_logic.bestStreak}',
          icon: Icons.local_fire_department_rounded,
        ),
        GameOverStat(
          label: 'Ort. süre',
          value: average == null ? '—' : formatSeconds(average),
          icon: Icons.timer_rounded,
        ),
      ],
      details: _GameSummary(logic: _logic),
    );
    if (!mounted) return;
    switch (action) {
      case GameOverAction.playAgain:
        _restart();
      case GameOverAction.home:
        Navigator.of(context).pop();
    }
  }

  void _answer(int index) => _logic.answer(index);

  /// Süreyi ve bekleyen soru geçişini durdurur, duraklatma penceresindeki
  /// seçimi uygular (FG-4, FG-5).
  Future<void> _pause({bool fromBackground = false}) async {
    if (!_isPlaying) return;
    _stopClock();
    final wasWaitingNext = _advance?.isActive ?? false;
    _advance?.cancel();
    _stopwatch.stop();
    setState(() => _paused = true);
    final action = await showPauseDialog(
      context,
      game: GameId.math,
      score: _logic.score,
      fromBackground: fromBackground,
    );
    if (!mounted) return;
    setState(() => _paused = false);
    switch (action) {
      case PauseAction.resume:
        _stopwatch.start();
        if (wasWaitingNext) {
          _scheduleNext();
        } else {
          // Kalan süreyi mantık tuttuğu için süre kaldığı yerden devam eder.
          _startClock();
        }
      case PauseAction.restart:
        _restart();
      case PauseAction.exit:
        Navigator.of(context).pop();
    }
  }

  void _restart() {
    _advance?.cancel();
    _stopClock();
    _recorded = false;
    _counting = widget.showCountdown;
    _stopwatch.reset();
    _logic.restart();
    if (!_counting) _start();
  }

  @override
  Widget build(BuildContext context) {
    final gap = context.sp(16);
    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(GameId.math.title),
        actions: [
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
              // Oyun bitince tam ekran oyun sonu penceresi açılır; arkada
              // gösterilecek soru kalmaz.
              child: _logic.isFinished
                  ? const SizedBox.expand()
                  : _GameView(logic: _logic, onAnswer: _answer),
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
                color: GameId.math.color,
                onFinished: _onCountdownFinished,
              ),
            ),
        ],
      ),
    );
  }
}

/// Süreyi Türkçe ondalıklı saniye olarak biçimlendirir, ör. `2,4 sn`.
@visibleForTesting
String formatSeconds(Duration duration) =>
    '${(duration.inMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',')}'
    ' sn';

// Soru sırasında gösterilen düzen.
class _GameView extends StatelessWidget {
  const _GameView({required this.logic, required this.onAnswer});

  final MathLogic logic;
  final ValueChanged<int> onAnswer;

  @override
  Widget build(BuildContext context) {
    final gap = context.sp(16);
    final event = logic.lastEvent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: gap * 0.25),
        Row(
          children: [
            _Hearts(lives: logic.lives),
            const Spacer(),
            _Chip(
              text: 'SKOR ${Format.score(logic.score)}',
              color: GameId.math.color,
            ),
          ],
        ),
        SizedBox(height: gap * 0.75),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Pill(text: logic.difficulty.label),
              ),
            ),
            _TimeRing(logic: logic),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: logic.multiplier > 1
                    ? _Chip(
                        // Her doğru cevapta rozet yeniden "nabız" atar.
                        key: ValueKey(logic.streak),
                        text: '⚡ x${logic.multiplier}',
                        color: AppColors.warning,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
        SizedBox(height: gap),
        Expanded(
          flex: 4,
          child: _QuestionCard(
            question: logic.currentQuestion,
            number: logic.questionNumber,
            revealed: logic.isAnswered,
            gain: logic.isCorrect == true ? logic.lastPoints : 0,
            eventId: event?.id,
            mood: switch (logic.isCorrect) {
              null => MascotMood.neutral,
              true => MascotMood.happy,
              false => MascotMood.sad,
            },
            message: _mascotMessage(logic),
          ),
        ),
        SizedBox(height: gap * 1.25),
        Expanded(
          flex: 5,
          child: _AnswerGrid(
            question: logic.currentQuestion,
            number: logic.questionNumber,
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

/// Baykuşun o anki durumda söylediği kısa söz.
String _mascotMessage(MathLogic logic) => switch (logic.isCorrect) {
  null => 'Düşün bakalım…',
  true when logic.multiplier > 1 => 'Süpersin! x${logic.multiplier}',
  true => 'Harika!',
  false when logic.isTimedOut => 'Süre doldu!',
  false => 'Doğrusu ${logic.currentQuestion.answer}',
};

/// Kalan canlar: dolu kalpler ve kırılmış kalpler (Figma §5).
class _Hearts extends StatelessWidget {
  const _Hearts({required this.lives});

  final int lives;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant
        .withValues(alpha: 0.45);
    return Semantics(
      label: 'Can $lives / ${MathLogic.maxLives}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < MathLogic.maxLives; i++)
            Padding(
              padding: EdgeInsets.only(right: context.sp(4)),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutBack,
                  ),
                  child: child,
                ),
                child: i < lives
                    ? Icon(
                        Icons.favorite_rounded,
                        key: const ValueKey(true),
                        color: GameId.math.color,
                        size: context.sp(28),
                      )
                    : Icon(
                        Icons.heart_broken_rounded,
                        key: const ValueKey(false),
                        color: muted,
                        size: context.sp(28),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Küçük yuvarlak bilgi etiketi (skor, combo); belirirken büyüyerek gelir.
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

/// Zorluk seviyesini gösteren sade etiket.
class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sp(12),
        vertical: context.sp(6),
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Ortadaki dairesel geri sayım halkası ve kalan saniye.
///
/// Yalnızca [MathLogic.remainingListenable] değişince yeniden çizilir; son
/// üç saniyede sayı kırmızıya döner ve nabız atar.
class _TimeRing extends StatelessWidget {
  const _TimeRing({required this.logic});

  final MathLogic logic;

  static const int _urgentSeconds = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = context.sp(72);
    return ValueListenableBuilder<Duration>(
      valueListenable: logic.remainingListenable,
      builder: (context, remaining, _) {
        final fraction = logic.timeFraction;
        // Yukarı yuvarlanır: 9,2 sn kala "10", 0,4 sn kala "1" görünür.
        final seconds = logic.remainingSeconds;
        final urgent = seconds <= _urgentSeconds;
        final pulse = urgent
            ? 1 + 0.08 * math.sin(remaining.inMilliseconds / 1000 * math.pi * 2)
            : 1.0;
        return Semantics(
          label: 'Kalan süre',
          value: '$seconds saniye',
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: fraction,
                  strokeWidth: context.sp(6),
                  strokeCap: StrokeCap.round,
                  color: Color.lerp(
                    AppColors.error,
                    GameId.math.color,
                    fraction,
                  ),
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
                Center(
                  child: Transform.scale(
                    scale: pulse,
                    child: Text(
                      '$seconds',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: context.sp(28),
                        fontWeight: FontWeight.w900,
                        color: urgent
                            ? AppColors.error
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// İşlemin gösterildiği kırmızı gradyanlı büyük kart.
///
/// Cevaptan sonra "?" yerine doğru sonuç yazılır; doğruda kazanılan puan
/// yukarı süzülür, süre dolduysa "Süre doldu!" etiketi çıkar.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.number,
    required this.revealed,
    required this.gain,
    required this.eventId,
    required this.mood,
    required this.message,
  });

  final MathQuestion question;
  final int number;
  final bool revealed;
  final int gain;
  final int? eventId;
  final MascotMood mood;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const white = Colors.white;
    final text = '${question.expression} = ${revealed ? question.answer : '?'}';
    return Container(
      decoration: BoxDecoration(
        gradient: GameId.math.linearGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusXL),
        boxShadow: [
          BoxShadow(
            color: GameId.math.color.withValues(alpha: 0.3),
            blurRadius: context.sp(18),
            offset: Offset(0, context.sp(8)),
          ),
        ],
      ),
      padding: EdgeInsets.all(context.sp(20)),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Text(
              'Soru $number',
              style: theme.textTheme.labelLarge?.copyWith(
                color: white.withValues(alpha: 0.85),
              ),
            ),
          ),
          Align(
            // Alt kısım baykuşa ayrılır.
            alignment: const Alignment(0, -0.35),
            // Kısa ekranlarda (yatay telefon) içerik taşmak yerine küçülür.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.85, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  text,
                  key: ValueKey(text),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: context.sp(48),
                    fontWeight: FontWeight.w900,
                    color: white,
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: LayoutBuilder(
              builder: (context, constraints) => Mascot(
                character: MascotCharacter.owl,
                mood: mood,
                // Her yeni olayda (art arda doğrular dahil) yeniden zıplar.
                reactionKey: eventId,
                size: math.min(constraints.maxHeight * 0.48, context.sp(96)),
                message: message,
              ),
            ),
          ),
          if (gain > 0)
            Align(
              alignment: Alignment.topRight,
              child: _FloatingText(key: ValueKey(eventId), text: '+$gain'),
            ),
        ],
      ),
    );
  }
}

/// Yukarı süzülüp sönen kısa metin ("+34").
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
          ?.copyWith(color: Colors.white),
    ),
  );
}

/// 2x2 cevap düğmeleri.
class _AnswerGrid extends StatelessWidget {
  const _AnswerGrid({
    required this.question,
    required this.number,
    required this.selectedIndex,
    required this.revealed,
    required this.onAnswer,
  });

  final MathQuestion question;
  final int number;
  final int? selectedIndex;
  final bool revealed;
  final ValueChanged<int> onAnswer;

  @override
  Widget build(BuildContext context) {
    final gap = context.sp(12);
    Widget button(int i) => Expanded(
      child: _AnswerButton(
        key: ValueKey((number, i)),
        text: '${question.options[i]}',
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

/// Tek bir cevap düğmesi; doğruda yeşil, yanlışta kırmızı ve sallanır,
/// kaçırılan doğru şık yeşil çerçeveyle gösterilir.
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
                    Icon(icon, color: foreground, size: context.sp(24)),
                    SizedBox(width: context.sp(6)),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: context.sp(30),
                          fontWeight: FontWeight.w900,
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

/// Oyun sonu ekranında zorluk ve doğruluk özeti.
class _GameSummary extends StatelessWidget {
  const _GameSummary({required this.logic});

  final MathLogic logic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = (logic.accuracy * 100).round();
    return Text(
      'Zorluk: ${logic.difficulty.label} · Doğruluk %$percent',
      textAlign: TextAlign.center,
      style: theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
