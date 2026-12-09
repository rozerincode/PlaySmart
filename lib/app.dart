import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio/audio_backend.dart';
import 'audio/audioplayers_backend.dart';
import 'audio/sounds.dart';
import 'controllers/audio_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/stats_controller.dart';
import 'repository/score_repository.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

/// Uygulamanın kök widget'ı.
///
/// Bağımlılıklar (depo, ayarlar, istatistikler) burada Provider ile ağacın
/// tepesine verilir (bağımlılık enjeksiyonu, rapor §3.2). Testlerde
/// [repository] yerine sahte bir depo verilebilir.
class PlaySmartApp extends StatelessWidget {
  /// Kök widget'ı oluşturur.
  const PlaySmartApp({
    required this.prefs,
    required this.repository,
    this.home,
    this.audioBackend,
    super.key,
  });

  /// Ayarların saklandığı SharedPreferences örneği.
  final SharedPreferences prefs;

  /// Skor deposu (soyut arayüz).
  final ScoreRepository repository;

  /// Açılış ekranı; verilmezse splash ardından ana menü gösterilir.
  ///
  /// Testlerde splash'i atlamak için doğrudan bir ekran verilebilir.
  final Widget? home;

  /// Ses arka ucu; verilmezse gerçek oynatıcı ([AudioPlayersBackend])
  /// kullanılır. Testlerde [SilentAudioBackend] verilir.
  final AudioBackend? audioBackend;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ScoreRepository>.value(value: repository),
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        // Splash gösterilirken istatistikler arka planda yüklensin diye
        // tembel (lazy) değil.
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => StatsController(repository)..load(),
        ),
        // Efektler açılışta önceden yüklensin diye tembel değil.
        Provider<AudioController>(
          lazy: false,
          create: (context) => AudioController(
            backend: audioBackend ?? AudioPlayersBackend(),
            settings: context.read<SettingsController>(),
          ),
          dispose: (_, audio) => audio.dispose(),
        ),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp(
          title: 'PlaySmart',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          home: BackgroundMusic(
            track: MusicTrack.menu,
            child: home ?? SplashScreen(next: (_) => const HomeScreen()),
          ),
        ),
      ),
    );
  }
}
