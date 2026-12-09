import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../audio/sounds.dart';
import '../controllers/audio_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/stats_controller.dart';
import '../core/format.dart';
import '../core/responsive.dart';
import '../models/game_id.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';
import '../widgets/game_detail_sheet.dart';
import '../widgets/settings_sheet.dart';

/// Ana menü: özet istatistikler ve beş oyunun kartları (FG-1, FG-2).
///
/// Kartlar [StatsController]'ı dinler; bir oyun bitip skor kaydedildiğinde
/// rekorlar kendiliğinden güncellenir.
class HomeScreen extends StatelessWidget {
  /// Ana menüyü oluşturur.
  const HomeScreen({super.key});

  /// İçeriğin geniş ekranlarda (tablet) aşırı yayılmasını önleyen sınır.
  static const double _maxContentWidth = 960;

  /// Bu genişlikten itibaren kartlar iki sütunda dizilir.
  static const double _twoColumnBreakpoint = 720;

  void _openGame(BuildContext context, GameId game) {
    context.playSfx(Sfx.tap);
    if (context.read<SettingsController>().hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    showGameDetailSheet(context, game);
  }

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatsController>();
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      // Açık temada illüstrasyonlarla uyumlu sıcak kâğıt zemini.
      backgroundColor: isDark ? null : AppColors.paper,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final gutter = math.max(
              context.sp(16),
              (width - _maxContentWidth) / 2,
            );
            final columns = width >= _twoColumnBreakpoint ? 2 : 1;
            final gap = context.sp(14);

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    context.sp(12),
                    gutter,
                    0,
                  ),
                  sliver: SliverList.list(
                    children: [
                      const _Header(),
                      SizedBox(height: context.sp(20)),
                      _SummaryCard(stats: stats),
                      SizedBox(height: context.sp(24)),
                      Text(
                        'Oyunlar',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      SizedBox(height: context.sp(12)),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    0,
                    gutter,
                    context.sp(24) + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverGrid.builder(
                    itemCount: GameId.values.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: context.sp(196) * textScale,
                      mainAxisSpacing: gap,
                      crossAxisSpacing: gap,
                    ),
                    itemBuilder: (context, index) {
                      final game = GameId.values[index];
                      return GameCard(
                        key: ValueKey(game),
                        game: game,
                        stats: stats.statsFor(game),
                        onTap: () => _openGame(context, game),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Selamlama metni ile tema ve ayarlar düğmeleri.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Merhaba 👋',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Bugün ne oynuyoruz?',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: context.sp(24),
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Temayı değiştir',
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          ),
          onPressed: () => context.read<SettingsController>().toggleTheme(
            MediaQuery.platformBrightnessOf(context),
          ),
        ),
        SizedBox(width: context.sp(4)),
        IconButton.filledTonal(
          tooltip: 'Ayarlar',
          icon: const Icon(Icons.settings_rounded),
          onPressed: () => showSettingsSheet(context),
        ),
      ],
    );
  }
}

/// Marka gradyanlı özet kartı: toplam oyun ve keşfedilen oyun sayısı.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.stats});

  final StatsController stats;

  @override
  Widget build(BuildContext context) {
    final played = GameId.values
        .where((g) => stats.statsFor(g).hasPlayed)
        .length;

    return Container(
      padding: EdgeInsets.all(context.sp(20)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        gradient: const LinearGradient(
          colors: [AppColors.brand, AppColors.brandDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        // Oyun kartlarıyla aynı el yapımı görünüm: mürekkep çerçeve ve
        // bulanıksız gölge.
        border: Border.all(color: AppColors.ink, width: context.sp(2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.9),
            offset: Offset(0, context.sp(5)),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _Stat(
              label: 'Toplam Oyun',
              value: Format.score(stats.totalPlays),
            ),
          ),
          Expanded(
            child: _Stat(
              label: 'Oynanan',
              value: '$played/${GameId.values.length}',
            ),
          ),
          ExcludeSemantics(
            child: Icon(
              Icons.emoji_events_rounded,
              color: AppColors.accent,
              size: context.sp(52),
            ),
          ),
        ],
      ),
    );
  }
}

/// Özet kartındaki tek bir istatistik.
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontSize: context.sp(28),
            ),
          ),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.75),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
