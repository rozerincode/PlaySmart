import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/widgets/mascot.dart';

import '../helpers/pump_app.dart';

void main() {
  test('her karakterin her ifadesi için görsel var', () {
    for (final character in MascotCharacter.values) {
      for (final mood in MascotMood.values) {
        final path = Mascot.asset(character, mood);
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  testWidgets('mesaj verilince balonda gösterilir', (tester) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: Center(
          child: Mascot(
            character: MascotCharacter.owl,
            mood: MascotMood.happy,
            size: 80,
            message: 'Harika!',
          ),
        ),
      ),
    );
    expect(find.text('Harika!'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mesaj yoksa yalnızca maskot çizilir', (tester) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: Center(
          child: Mascot(
            character: MascotCharacter.chick,
            mood: MascotMood.neutral,
            size: 80,
          ),
        ),
      ),
    );
    expect(find.byType(Text), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('ifade değişince yeni görsele geçer', (tester) async {
    Widget mascot(MascotMood mood) => Scaffold(
      body: Center(
        child: Mascot(
          character: MascotCharacter.owl,
          mood: mood,
          size: 80,
          message: mood.name,
        ),
      ),
    );
    await pumpApp(tester, home: mascot(MascotMood.neutral));
    await tester.pumpWidget(MaterialApp(home: mascot(MascotMood.sad)));
    await tester.pumpAndSettle();

    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      Mascot.asset(MascotCharacter.owl, MascotMood.sad),
    );
    expect(find.text('sad'), findsOneWidget);
  });
}
