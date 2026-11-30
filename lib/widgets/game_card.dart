import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/responsive.dart';
import '../models/game_id.dart';
import '../models/game_stats.dart';
import '../theme/app_theme.dart';

/// Ana menüde bir oyunu temsil eden gradyanlı kart (FG-1, FG-2).
///
/// Oyunun adını, simgesini, kısa açıklamasını ve en yüksek skorunu gösterir.
/// Basılıyken hafifçe küçülerek dokunma geri bildirimi verir.
class GameCard extends StatefulWidget {
  /// [game] için [stats] bilgisini gösteren bir kart oluşturur.
  const GameCard({
    required this.game,
    required this.stats,
    required this.onTap,
    super.key,
  });

  /// Kartın temsil ettiği oyun.
  final GameId game;

  /// Oyunun kayıtlı istatistikleri.
  final GameStats stats;

  /// Karta dokunulunca çağrılır.
  final VoidCallback onTap;

  /// Kartta gösterilen rekor metni; oyun hiç oynanmadıysa bilgilendirme metni.
  static String recordLabel(GameStats stats) => stats.hasPlayed
      ? 'Rekor ${Format.score(stats.highScore)}'
      : 'Henüz oynanmadı';

  @override
  State<GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<GameCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppTheme.radiusL);
    final record = GameCard.recordLabel(widget.stats);

    return Semantics(
      button: true,
      label: '${game.title}. ${game.tagline}. $record',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: game.color.withValues(alpha: 0.30),
                blurRadius: context.sp(18),
                offset: Offset(0, context.sp(8)),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Ink(
              decoration: BoxDecoration(
                gradient: game.linearGradient,
                borderRadius: radius,
              ),
              child: InkWell(
                borderRadius: radius,
                onTap: widget.onTap,
                onHighlightChanged: _setPressed,
                splashColor: Colors.white24,
                highlightColor: Colors.white10,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.sp(16),
                    vertical: context.sp(14),
                  ),
                  child: Row(
                    children: [
                      _IconTile(game: game),
                      SizedBox(width: context.sp(14)),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              game.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontSize: context.sp(20),
                                height: 1.1,
                              ),
                            ),
                            SizedBox(height: context.sp(2)),
                            Text(
                              game.tagline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w600,
                                fontSize: context.sp(14),
                              ),
                            ),
                            SizedBox(height: context.sp(8)),
                            _RecordPill(
                              label: record,
                              hasPlayed: widget.stats.hasPlayed,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: context.sp(8)),
                      _PlayButton(size: context.sp(38)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Oyun simgesini taşıyan beyaz, yuvarlak köşeli kare.
class _IconTile extends StatelessWidget {
  const _IconTile({required this.game});

  final GameId game;

  @override
  Widget build(BuildContext context) {
    final size = context.sp(56);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Icon(game.icon, color: game.color, size: context.sp(30)),
    );
  }
}

/// Rekoru gösteren yarı saydam hap etiketi.
class _RecordPill extends StatelessWidget {
  const _RecordPill({required this.label, required this.hasPlayed});

  final String label;
  final bool hasPlayed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.sp(10),
        vertical: context.sp(4),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasPlayed ? Icons.emoji_events_rounded : Icons.auto_awesome_rounded,
            color: Colors.white,
            size: context.sp(14),
          ),
          SizedBox(width: context.sp(4)),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: context.sp(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartın sağındaki küçük "oyna" dairesi.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.25),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.play_arrow_rounded,
        color: Colors.white,
        size: size * 0.62,
      ),
    );
  }
}
