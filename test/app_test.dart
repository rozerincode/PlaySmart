import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/app.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_score_repository.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('uygulama açılır, beş oyun listelenir ve tema değişir', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      PlaySmartApp(prefs: prefs, repository: FakeScoreRepository()),
    );
    // Gömülü Nunito fontları asenkron yüklenir; yerleşim ölçülmeden önce
    // yüklenmelerini bekle.
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();

    for (final game in GameId.values) {
      expect(find.text(game.title), findsOneWidget);
    }

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.system);

    await tester.tap(find.byTooltip('Temayı değiştir'));
    await tester.pumpAndSettle();
    expect(app().themeMode, isNot(ThemeMode.system));
  });
}
