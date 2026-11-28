import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import '../controllers/stats_controller.dart';
import '../models/game_id.dart';

/// Geçici ana ekran: altyapının (tema, Provider, skor deposu) çalıştığını
/// doğrular. `feature/rozerin-splash-menu` dalında splash ve gerçek ana menü
/// ile değiştirilecektir.
class PlaceholderHome extends StatelessWidget {
  /// Geçici ana ekranı oluşturur.
  const PlaceholderHome({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = context.watch<StatsController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('PlaySmart'),
        actions: [
          IconButton(
            tooltip: 'Temayı değiştir',
            icon: const Icon(Icons.brightness_6_rounded),
            onPressed: () => context.read<SettingsController>().toggleTheme(
              MediaQuery.platformBrightnessOf(context),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final game in GameId.values)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: game.color,
                  foregroundColor: Colors.white,
                  child: Icon(game.icon),
                ),
                title: Text(game.title),
                subtitle: Text(game.tagline),
                trailing: Text('Rekor: ${stats.statsFor(game).highScore}'),
              ),
            ),
        ],
      ),
    );
  }
}
