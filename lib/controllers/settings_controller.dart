import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema, titreşim, ses ve müzik tercihlerini yöneten ve kalıcı olarak saklayan sınıf (FG-8).
class SettingsController extends ChangeNotifier {
  /// Kayıtlı tercihleri [SharedPreferences] üzerinden okur. Kayıtlı değer
  /// bozuksa varsayılanlar kullanılır (FOG-4).
  SettingsController(this._prefs)
    : _themeMode = _parseThemeMode(_prefs.get(_themeKey)),
      _hapticsEnabled = _readBool(_prefs, _hapticsKey),
      _soundEnabled = _readBool(_prefs, _soundKey),
      _musicEnabled = _readBool(_prefs, _musicKey);

  final SharedPreferences _prefs;
  ThemeMode _themeMode;
  bool _hapticsEnabled;
  bool _soundEnabled;
  bool _musicEnabled;

  static const String _themeKey = 'settings.themeMode';
  static const String _hapticsKey = 'settings.haptics';
  static const String _soundKey = 'settings.sound';
  static const String _musicKey = 'settings.music';

  /// Seçili tema modu.
  ThemeMode get themeMode => _themeMode;

  /// Titreşim geri bildirimi açık mı? (FG-9)
  bool get hapticsEnabled => _hapticsEnabled;

  /// Ses efektleri açık mı?
  bool get soundEnabled => _soundEnabled;

  /// Arka plan müziği açık mı?
  bool get musicEnabled => _musicEnabled;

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

  /// Ses efektlerini açar veya kapatır.
  Future<void> setSoundEnabled({required bool enabled}) async {
    if (enabled == _soundEnabled) return;
    _soundEnabled = enabled;
    notifyListeners();
    await _prefs.setBool(_soundKey, enabled);
  }

  /// Arka plan müziğini açar veya kapatır.
  Future<void> setMusicEnabled({required bool enabled}) async {
    if (enabled == _musicEnabled) return;
    _musicEnabled = enabled;
    notifyListeners();
    await _prefs.setBool(_musicKey, enabled);
  }

  /// Kayıtlı açık/kapalı tercihini okur; kayıt yoksa ya da bozuksa açık
  /// kabul edilir (FOG-4).
  static bool _readBool(SharedPreferences prefs, String key) =>
      switch (prefs.get(key)) {
        final bool value => value,
        _ => true,
      };

  static ThemeMode _parseThemeMode(Object? raw) => ThemeMode.values.firstWhere(
    (m) => m.name == raw,
    orElse: () => ThemeMode.system,
  );
}
