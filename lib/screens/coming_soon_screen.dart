import 'package:material_ui/material_ui.dart';

import '../core/responsive.dart';
import '../models/game_id.dart';
import '../theme/app_theme.dart';

/// Henüz geliştirilmekte olan bir oyun için geçici ekran.
///
/// Her oyun tamamlandığında `game_routes.dart` içinde gerçek ekranla
/// değiştirilir; menüden her oyuna o zamana kadar da güvenle gidilebilir.
class ComingSoonScreen extends StatelessWidget {
  /// [game] için "Yakında" ekranı oluşturur.
  const ComingSoonScreen({required this.game, super.key});

  /// Ekranın gösterdiği oyun.
  final GameId game;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tileSize = context.sp(112);

    return Scaffold(
      appBar: AppBar(title: Text(game.title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(context.sp(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: tileSize,
                  height: tileSize,
                  decoration: BoxDecoration(
                    gradient: game.linearGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                  ),
                  child: Icon(
                    game.icon,
                    color: Colors.white,
                    size: tileSize * 0.5,
                  ),
                ),
                SizedBox(height: context.sp(24)),
                Text('Yakında', style: theme.textTheme.headlineMedium),
                SizedBox(height: context.sp(8)),
                Text(
                  'Bu oyun şu an geliştiriliyor.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: context.sp(32)),
                FilledButton.icon(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Menüye Dön'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
