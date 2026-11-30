import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/widgets/countdown_overlay.dart';

import '../helpers/themed_harness.dart';

void main() {
  const step = Duration(milliseconds: 800);

  testWidgets('3-2-1-Başla! sırasıyla gösterilir ve sonunda bir kez biter', (
    tester,
  ) async {
    var finished = 0;
    await pumpThemed(
      tester,
      CountdownOverlay(color: Colors.red, onFinished: () => finished++),
    );

    // Her adımın ortasında hangi metnin göründüğüne bakılır.
    await tester.pump(step ~/ 2);
    for (final label in ['3', '2', '1', CountdownOverlay.startLabel]) {
      expect(find.text(label), findsOneWidget, reason: label);
      expect(finished, 0);
      await tester.pump(step);
    }
    expect(finished, 1);

    // Bitişten sonra fazladan çağrı olmaz.
    await tester.pump(step * 3);
    expect(finished, 1);
  });

  testWidgets('from ve stepDuration özelleştirilebilir', (tester) async {
    var finished = false;
    await pumpThemed(
      tester,
      CountdownOverlay(
        color: Colors.blue,
        from: 1,
        stepDuration: const Duration(milliseconds: 100),
        onFinished: () => finished = true,
      ),
    );

    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(CountdownOverlay.startLabel), findsOneWidget);
    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 100));
    expect(finished, isTrue);
  });

  testWidgets('arkadaki oyuna dokunuş geçmez', (tester) async {
    var tapped = false;
    await pumpThemed(
      tester,
      Stack(
        children: [
          Positioned.fill(child: GestureDetector(onTap: () => tapped = true)),
          Positioned.fill(
            child: CountdownOverlay(color: Colors.green, onFinished: () {}),
          ),
        ],
      ),
    );

    await tester.tapAt(const Offset(20, 20));
    expect(tapped, isFalse);
    await tester.pump(step * 4);
  });

  testWidgets('erken kapatılırsa onFinished çağrılmaz', (tester) async {
    var finished = false;
    await pumpThemed(
      tester,
      CountdownOverlay(color: Colors.red, onFinished: () => finished = true),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(step * 5);
    expect(finished, isFalse);
  });

  testWidgets('arka plana alınınca durur, dönüşte baştan sayar (FG-5)', (
    tester,
  ) async {
    var finished = 0;
    await pumpThemed(
      tester,
      CountdownOverlay(color: Colors.red, onFinished: () => finished++),
    );
    await tester.pump(step * 2 + step ~/ 2);
    expect(find.text('1'), findsOneWidget);

    // Gelen arama / bildirim paneli: inactive → hidden → paused.
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(find.text('3'), findsOneWidget);

    // Arka planda ne kadar beklenirse beklensin oyun başlamaz.
    await tester.pump(step * 20);
    expect(finished, 0);
    expect(find.text('3'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(step ~/ 2);
    expect(find.text('3'), findsOneWidget);
    await tester.pump(step);
    expect(find.text('2'), findsOneWidget);
    expect(finished, 0);

    // Yeniden başlayan ticker ilk karede sıfırdan saydığı için bir kare payı.
    await tester.pump(step * 3);
    await tester.pump(step);
    expect(finished, 1);
  });

  testWidgets('bittikten sonra yaşam döngüsü olayları yok sayılır', (
    tester,
  ) async {
    var finished = 0;
    await pumpThemed(
      tester,
      CountdownOverlay(color: Colors.red, onFinished: () => finished++),
    );
    await tester.pump(step * 5);
    expect(finished, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(step * 5);
    expect(finished, 1);
  });
}
