import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/controllers/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsController> _create([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsController(await SharedPreferences.getInstance());
}

void main() {
  group('SettingsController', () {
    test('kayıt yoksa varsayılanlar: sistem teması, titreşim açık', () async {
      final settings = await _create();
      expect(settings.themeMode, ThemeMode.system);
      expect(settings.hapticsEnabled, isTrue);
    });

    test('bozuk kayıtta çökmez, varsayılana döner (FOG-4)', () async {
      final settings = await _create({
        'settings.themeMode': 'mor',
        'settings.haptics': 'evet',
      });
      expect(settings.themeMode, ThemeMode.system);
      expect(settings.hapticsEnabled, isTrue);
    });

    test('tema seçimi kalıcı olarak saklanır (FG-8)', () async {
      final settings = await _create();
      await settings.setThemeMode(ThemeMode.dark);

      final reloaded = SettingsController(
        await SharedPreferences.getInstance(),
      );
      expect(reloaded.themeMode, ThemeMode.dark);
    });

    test('toggleTheme sistem modunda platformun tersine geçer', () async {
      final settings = await _create();
      await settings.toggleTheme(Brightness.dark);
      expect(settings.themeMode, ThemeMode.light);
      await settings.toggleTheme(Brightness.dark);
      expect(settings.themeMode, ThemeMode.dark);
    });

    test('değişiklik dinleyicilere bir kez bildirilir', () async {
      final settings = await _create();
      var notified = 0;
      settings.addListener(() => notified++);
      await settings.setHapticsEnabled(enabled: false);
      await settings.setHapticsEnabled(enabled: false); // değişiklik yok
      expect(notified, 1);
      expect(settings.hapticsEnabled, isFalse);
    });

    test(
      'ses ve müzik varsayılan açık, bozuk kayıtta da açık (FOG-4)',
      () async {
        final settings = await _create({
          'settings.sound': 1,
          'settings.music': 'kapalı',
        });
        expect(settings.soundEnabled, isTrue);
        expect(settings.musicEnabled, isTrue);
      },
    );

    test('ses ve müzik tercihleri kalıcı olarak saklanır', () async {
      final settings = await _create();
      await settings.setSoundEnabled(enabled: false);
      await settings.setMusicEnabled(enabled: false);

      final reloaded = SettingsController(
        await SharedPreferences.getInstance(),
      );
      expect(reloaded.soundEnabled, isFalse);
      expect(reloaded.musicEnabled, isFalse);
    });
  });
}
