import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/app.dart';
import 'package:playsmart/audio/audio_backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_score_repository.dart';

/// Figma çerçevesiyle aynı telefon boyutu (390 x 844).
const Size phoneSize = Size(390, 844);

/// İki sütunlu yerleşimi tetikleyen tablet boyutu.
const Size tabletSize = Size(1024, 1366);

/// Uygulamayı sahte depo ile başlatır ve fontların yüklenmesini bekler.
///
/// [home] verilirse splash atlanır. Ekran boyutu [size] ile ayarlanır ve test
/// bitince eski haline döner.
Future<FakeScoreRepository> pumpApp(
  WidgetTester tester, {
  Widget? home,
  FakeScoreRepository? repository,
  Map<String, Object> prefs = const {},
  Size size = phoneSize,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();
  final repo = repository ?? FakeScoreRepository();

  await tester.pumpWidget(
    PlaySmartApp(
      prefs: sharedPrefs,
      repository: repo,
      home: home,
      audioBackend: const SilentAudioBackend(),
    ),
  );
  // Gömülü Nunito fontları asenkron yüklenir; yerleşim ölçülmeden önce
  // yüklenmelerini bekle.
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
  return repo;
}
