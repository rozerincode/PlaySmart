import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import '../controllers/stats_controller.dart';
import '../core/app_info.dart';

/// Ayarlar alt sayfasını açar (tema, titreşim, skorları sıfırlama).
Future<void> showSettingsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SettingsSheet(),
    );

/// Tema modu, titreşim tercihi ve skor sıfırlama seçeneklerini içeren
/// alt sayfa (FG-8).
class SettingsSheet extends StatelessWidget {
  /// Ayarlar alt sayfasını oluşturur.
  const SettingsSheet({super.key});

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: const Text('Skorları sıfırla'),
        content: const Text('Tüm skorlar silinecek. Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    await context.read<StatsController>().resetAll();
    messenger.showSnackBar(
      const SnackBar(content: Text('Tüm skorlar sıfırlandı.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Ayarlar', style: theme.textTheme.headlineSmall),
            ),
            const ListTile(
              leading: Icon(Icons.palette_rounded),
              title: Text('Tema'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Sistem'),
                    icon: Icon(Icons.brightness_auto_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Açık'),
                    icon: Icon(Icons.light_mode_rounded),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Koyu'),
                    icon: Icon(Icons.dark_mode_rounded),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) =>
                    settings.setThemeMode(selection.first),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              secondary: const Icon(Icons.vibration_rounded),
              title: const Text('Titreşim'),
              subtitle: const Text('Oyunlarda dokunsal geri bildirim'),
              value: settings.hapticsEnabled,
              onChanged: (enabled) =>
                  settings.setHapticsEnabled(enabled: enabled),
            ),
            ListTile(
              leading: Icon(Icons.restart_alt_rounded, color: scheme.error),
              title: Text(
                'Skorları Sıfırla',
                style: TextStyle(
                  color: scheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => _confirmReset(context),
            ),
            const SizedBox(height: 12),
            Text(
              '${AppInfo.name} v${AppInfo.version} · ${AppInfo.authors}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
