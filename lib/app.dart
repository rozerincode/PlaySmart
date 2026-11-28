import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controllers/settings_controller.dart';
import 'controllers/stats_controller.dart';
import 'repository/score_repository.dart';
import 'screens/placeholder_home.dart';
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
    super.key,
  });

  /// Ayarların saklandığı SharedPreferences örneği.
  final SharedPreferences prefs;

  /// Skor deposu (soyut arayüz).
  final ScoreRepository repository;

  /// Açılış ekranı; verilmezse varsayılan ekran kullanılır.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ScoreRepository>.value(value: repository),
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        ChangeNotifierProvider(
          create: (_) => StatsController(repository)..load(),
        ),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp(
          title: 'PlaySmart',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          home: home ?? const PlaceholderHome(),
        ),
      ),
    );
  }
}
