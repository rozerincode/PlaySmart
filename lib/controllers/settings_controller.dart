import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema ve titreşim tercihlerini yöneten ve kalıcı olarak saklayan sınıf (FG-8).
class SettingsController extends ChangeNotifier {
  /// Kayıtlı tercihleri [SharedPreferences] üzerinden okur. Kayıtlı değer
  /// bozuksa varsayılanlar kullanılır (FOG-4).
  SettingsController(this._prefs)
    : _themeMode = _parseThemeMode(_prefs.get(_themeKey)),
      _hapticsEnabled = switch (_prefs.get(_hapticsKey)) {
        final bool value => value,
        _ => true,
      };

  final SharedPreferences _prefs;
  ThemeMode _themeMode;
  bool _hapticsEnabled;

  static const String _themeKey = 'settings.themeMode';
  static const String _hapticsKey = 'settings.haptics';

  /// Seçili tema modu.
  ThemeMode get themeMode => _themeMode;

  /// Titreşim geri bildirimi açık mı? (FG-9)
  bool get hapticsEnabled => _hapticsEnabled;

  /// Tema modunu değiştirir ve kaydeder.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_themeKey, mode.name);
  }

  /// Açık ve koyu tema arasında geçiş yapar.
  ///
  /// Sistem modundaysa [platformBrightness] dikkate alınarak tersine geçilir.
  Future<void> toggleTheme(Brightness platformBrightness) {
    final isDarkNow = switch (_themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };
    return setThemeMode(isDarkNow ? ThemeMode.light : ThemeMode.dark);
  }

  /// Titreşimi açar veya kapatır.
  Future<void> setHapticsEnabled({required bool enabled}) async {
    if (enabled == _hapticsEnabled) return;
    _hapticsEnabled = enabled;
    notifyListeners();
    await _prefs.setBool(_hapticsKey, enabled);
  }

  static ThemeMode _parseThemeMode(Object? raw) => ThemeMode.values.firstWhere(
    (m) => m.name == raw,
    orElse: () => ThemeMode.system,
  );
}
