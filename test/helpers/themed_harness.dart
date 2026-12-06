import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/theme/app_theme.dart';

/// Widget'ı uygulamanın temasıyla, Provider olmadan, telefon boyutunda kurar.
///
/// Ortak widget'ların (geri sayım, duraklatma, oyun sonu) testleri için
/// yeterlidir; tam uygulama gerekmez. [dark] true ise koyu tema kullanılır.
/// Ekran varsayılan olarak 390x844'tür; farklı boyut için [size] verilir.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  bool dark = false,
  Size size = const Size(390, 844),
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(theme: dark ? AppTheme.dark : AppTheme.light, home: child),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump();
}

/// "aç" düğmesine basılınca [open] ile diyalog açan basit ekran.
///
/// Diyalog kapandığında dönen değer [onResult] ile bildirilir.
class DialogLauncher<T> extends StatelessWidget {
  /// Yeni bir başlatıcı oluşturur.
  const DialogLauncher({required this.open, required this.onResult, super.key});

  /// Diyaloğu açan fonksiyon.
  final Future<T> Function(BuildContext context) open;

  /// Diyalog kapandığında dönen değeri alır.
  final void Function(T result) onResult;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async => onResult(await open(context)),
        child: const Text('aç'),
      ),
    ),
  );
}
