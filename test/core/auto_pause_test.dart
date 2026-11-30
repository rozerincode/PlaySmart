import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/core/auto_pause.dart';

class _Probe extends StatefulWidget {
  const _Probe(this.calls);

  final List<int> calls;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with AutoPauseMixin {
  @override
  void onAppBackgrounded() => widget.calls.add(1);

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  late List<int> calls;

  void lifecycle(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  setUp(() => calls = []);

  testWidgets('arka plana geçişte bir kez çağrılır', (tester) async {
    await tester.pumpWidget(_Probe(calls));

    lifecycle(tester, AppLifecycleState.inactive);
    lifecycle(tester, AppLifecycleState.hidden);
    lifecycle(tester, AppLifecycleState.paused);
    expect(calls, hasLength(1));

    lifecycle(tester, AppLifecycleState.hidden);
    lifecycle(tester, AppLifecycleState.inactive);
    lifecycle(tester, AppLifecycleState.resumed);
    expect(calls, hasLength(1));
  });

  testWidgets('öne geldikten sonra tekrar arka plana geçince yine çağrılır', (
    tester,
  ) async {
    await tester.pumpWidget(_Probe(calls));

    lifecycle(tester, AppLifecycleState.inactive);
    lifecycle(tester, AppLifecycleState.resumed);
    lifecycle(tester, AppLifecycleState.inactive);
    expect(calls, hasLength(2));
    lifecycle(tester, AppLifecycleState.resumed);
  });

  testWidgets('ekran kapandıktan sonra gözlemci kaldırılır', (tester) async {
    await tester.pumpWidget(_Probe(calls));
    await tester.pumpWidget(const SizedBox());

    lifecycle(tester, AppLifecycleState.inactive);
    expect(calls, isEmpty);
    lifecycle(tester, AppLifecycleState.resumed);
  });
}
