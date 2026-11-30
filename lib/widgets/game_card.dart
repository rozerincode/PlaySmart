import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/responsive.dart';
import '../models/game_id.dart';
import '../models/game_stats.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Ana menüde bir oyunu temsil eden illüstrasyonlu kart (FG-1, FG-2).
///
/// Oyunun elle çizilmiş görseli kartı kaplar; altta oyun renginde bir geçiş
/// üzerinde adı, kısa açıklaması ve en yüksek skoru yer alır. Koyu "mürekkep"
/// çerçeve ve bulanıksız gölge kartlara çıkartma gibi el yapımı bir görünüm
/// verir. Basılıyken kart gölgesine doğru iner.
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
    final depth = context.sp(5);
    final textShadow = [
      Shadow(
        color: AppColors.ink.withValues(alpha: 0.45),
        blurRadius: context.sp(6),
      ),
    ];

    return Semantics(
      button: true,
      label: '${game.title}. ${game.tagline}. $record',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Padding(
        // Gölge kartın altına taşar; yer ayrılır ki komşu karta binmesin.
        padding: EdgeInsets.only(bottom: depth),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(
            0,
            _pressed ? depth * 0.6 : 0,
            0,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.ink, width: context.sp(2)),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.9),
                offset: Offset(0, _pressed ? depth * 0.4 : depth),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              type: MaterialType.transparency,
              child: Ink(
                decoration: BoxDecoration(
                  color: game.color,
                  image: DecorationImage(
                    image: AssetImage(game.illustration),
                    fit: BoxFit.cover,
                  ),
                ),
                child: InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: _setPressed,
                  splashColor: Colors.white24,
                  highlightColor: Colors.white10,
                  child: DecoratedBox(
                    // Metnin okunması için alttan oyun renginde geçiş.
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        stops: const [0, 0.5, 0.82],
                        colors: [
                          game.color.withValues(alpha: 0.97),
                          game.color.withValues(alpha: 0.72),
                          game.color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.sp(16),
                        context.sp(12),
                        context.sp(14),
                        context.sp(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  game.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontSize: context.sp(22),
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                    shadows: textShadow,
                                  ),
                                ),
                                SizedBox(height: context.sp(2)),
                                Text(
                                  game.tagline,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: context.sp(14),
                                    shadows: textShadow,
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
                          _PlayButton(size: context.sp(42), color: game.color),
                        ],
                      ),
                    ),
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
        color: AppColors.ink.withValues(alpha: 0.35),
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

/// Kartın sağ altındaki "oyna" düğmesi.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.ink, width: context.sp(2)),
      ),
      child: Icon(Icons.play_arrow_rounded, color: color, size: size * 0.62),
    );
  }
}
