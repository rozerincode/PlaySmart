import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'repository/local_score_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fontlar assets/fonts altında gömülü; çalışma anında indirme yapılmaz.
  GoogleFonts.config.allowRuntimeFetching = false;

  final prefs = await SharedPreferences.getInstance();
  runApp(PlaySmartApp(prefs: prefs, repository: LocalScoreRepository(prefs)));
}
