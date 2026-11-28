import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/core/app_info.dart';
import 'package:playsmart/screens/splash_screen.dart';

const _nextKey = Key('next-screen');

Widget _splash() => SplashScreen(
  next: (_) => const Scaffold(body: SizedBox(key: _nextKey)),
);

void main() {
  group('SplashScreen', () {
    testWidgets('animasyon sırasında içeriği gösterir, bitince geçer', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: _splash()));
      await tester.pump(const Duration(milliseconds: 900));

      expect(find.text(AppInfo.name), findsOneWidget);
      expect(find.text(AppInfo.tagline), findsOneWidget);
      expect(find.text(AppInfo.course), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byKey(_nextKey), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byKey(_nextKey), findsOneWidget);
    });

    testWidgets('animasyonlar kapalıysa kısa sürede geçer', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(MaterialApp(home: _splash()));
      // Normal süre 1800 ms; kısaltılmış süre + geçiş (450 ms) yetmeli.
      await tester.pump(SplashScreen.reducedMotionDuration);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(_nextKey), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
    });
  });
}
