import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/models/game_id.dart';
import 'package:playsmart/screens/home_screen.dart';
import 'package:playsmart/screens/splash_screen.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('uygulama splash ile açılır ve ana menüye geçer', (tester) async {
    // pumpApp, splash animasyonu ve geçiş bitene kadar bekler.
    await pumpApp(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(GameId.game2048.title), findsOneWidget);
  });
}
