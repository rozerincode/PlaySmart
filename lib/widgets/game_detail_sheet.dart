import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/stats_controller.dart';
import '../core/format.dart';
import '../core/responsive.dart';
import '../data/game_guides.dart';
import '../logic/math_logic.dart';
import '../models/game_id.dart';
import '../models/word_pair.dart';
import '../screens/game_routes.dart';
import '../theme/app_theme.dart';

/// [game] için detay alt sayfasını açar (Figma 2.1).
///
/// Sayfada oyunun rekoru, oynanma sayısı, kuralları, (İngilizce Kelime
/// için) kategori seçimi ve (Hızlı Matematik için) zorluk seçimi bulunur.
/// "Oyna" düğmesi sayfayı kapatıp oyunu açar.
Future<void> showGameDetailSheet(BuildContext context, GameId game) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => GameDetailSheet(game: game),
    );

/// Oyun detay alt sayfasının içeriği.
class GameDetailSheet extends StatefulWidget {
  /// [game] için detay sayfası oluşturur.
  const GameDetailSheet({super.key, required this.game});

  /// Gösterilen oyun.
  final GameId game;

  @override
  State<GameDetailSheet> createState() => _GameDetailSheetState();
}

class _GameDetailSheetState extends State<GameDetailSheet> {
  /// İngilizce Kelime için seçili kategori; null = karışık.
  WordCategory? _category;

  /// Hızlı Matematik için seçili zorluk.
  MathDifficulty _difficulty = MathDifficulty.medium;

  void _play() {
    final navigator = Navigator.of(context)..pop();
    navigator.push(
      gameRoute(widget.game, category: _category, difficulty: _difficulty),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final theme = Theme.of(context);
    final stats = context.watch<StatsController>().statsFor(game);
    final gap = context.sp(16);
    final rules = gameRules[game] ?? const <String>[];

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(gap * 1.25, 0, gap * 1.25, gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: context.sp(64),
                  height: context.sp(64),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: game.gradient,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                  child: Icon(
                    game.icon,
                    color: Colors.white,
                    size: context.sp(34),
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(game.title, style: theme.textTheme.headlineSmall),
                      Text(
                        stats.hasPlayed
                            ? 'Rekor ${Format.score(stats.highScore)} · '
                                  '${Format.score(stats.playCount)} kez oynandı'
                            : 'Henüz oynanmadı',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: gap * 1.5),
            Text('Nasıl oynanır?', style: theme.textTheme.titleMedium),
            SizedBox(height: gap * 0.75),
            for (final (i, rule) in rules.indexed)
              Padding(
                padding: EdgeInsets.only(bottom: gap * 0.6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: context.sp(24),
                      height: context.sp(24),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: game.color.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: game.color,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    SizedBox(width: gap * 0.75),
                    Expanded(
                      child: Text(rule, style: theme.textTheme.bodyLarge),
                    ),
                  ],
                ),
              ),
            if (game == GameId.english) ...[
              SizedBox(height: gap * 0.5),
              Text('Kategori', style: theme.textTheme.titleMedium),
              SizedBox(height: gap * 0.5),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in <WordCategory?>[
                      null,
                      ...WordCategory.values,
                    ])
                      Padding(
                        padding: EdgeInsets.only(right: gap * 0.5),
                        child: ChoiceChip(
                          label: Text(category?.label ?? 'Karışık'),
                          selected: _category == category,
                          selectedColor: game.color.withValues(alpha: 0.2),
                          onSelected: (_) =>
                              setState(() => _category = category),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (game == GameId.math) ...[
              SizedBox(height: gap * 0.5),
              Text('Zorluk', style: theme.textTheme.titleMedium),
              SizedBox(height: gap * 0.5),
              Wrap(
                spacing: gap * 0.5,
                children: [
                  for (final difficulty in MathDifficulty.values)
                    ChoiceChip(
                      label: Text(difficulty.label),
                      selected: _difficulty == difficulty,
                      selectedColor: game.color.withValues(alpha: 0.2),
                      onSelected: (_) =>
                          setState(() => _difficulty = difficulty),
                    ),
                ],
              ),
              SizedBox(height: gap * 0.25),
              Text(
                _difficulty.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            SizedBox(height: gap * 1.5),
            _GradientButton(
              colors: game.gradient,
              label: 'Oyna',
              onPressed: _play,
            ),
          ],
        ),
      ),
    );
  }
}

/// Oyunun gradyanıyla dolu, tam genişlikte birincil düğme.
class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.colors,
    required this.label,
    required this.onPressed,
  });

  final List<Color> colors;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusM);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: radius,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          // Sabit yükseklik yerine en az yükseklik: büyük yazı boyutunda
          // etiket kırpılmaz (FOG-1).
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.sp(56)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_arrow_rounded, color: Colors.white),
                SizedBox(width: context.sp(6)),
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
