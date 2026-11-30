import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playsmart/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final (name, theme) in [
    ('açık', AppTheme.light),
    ('koyu', AppTheme.dark),
  ]) {
    group('$name tema', () {
      test('metin stillerinde M3 yazı boyutları tanımlı', () {
        expect(theme.textTheme.titleLarge?.fontSize, 22);
        expect(theme.textTheme.titleMedium?.fontSize, 16);
        expect(theme.textTheme.headlineMedium?.fontSize, 28);
        expect(theme.textTheme.bodyMedium?.fontSize, 14);
      });

      test('AppBar başlığı ve buton yazıları boyutsuz kalmaz', () {
        expect(theme.appBarTheme.titleTextStyle?.fontSize, 22);
        expect(theme.appBarTheme.titleTextStyle?.fontWeight, FontWeight.w800);
        expect(
          theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontSize,
          16,
        );
        expect(
          theme.outlinedButtonTheme.style?.textStyle?.resolve({})?.fontSize,
          16,
        );
      });

      test('gömülü olmayan kalınlık (w500) kullanılmaz', () {
        final t = theme.textTheme;
        for (final style in [
          t.displayLarge,
          t.headlineLarge,
          t.titleSmall,
          t.bodyLarge,
          t.bodyMedium,
          t.labelMedium,
          t.labelSmall,
        ]) {
          expect(style?.fontWeight, isNot(FontWeight.w500));
        }
      });

      test('yazı tipi Nunito', () {
        expect(theme.textTheme.bodyMedium?.fontFamily, contains('Nunito'));
      });
    });
  }
}
