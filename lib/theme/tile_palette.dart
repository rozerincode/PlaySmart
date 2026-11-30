import 'package:material_ui/material_ui.dart';

/// 2048 taşlarının renkleri (rapor §4.2: sarı / turuncu tonlar).
///
/// Değerler Figma tasarımındaki (docs/FIGMA_PROMPTS.md §3) renk rampasıyla
/// birebir aynıdır: sarıdan turuncuya, oradan kırmızı ve mora ilerler. Renkler açık ve koyu temada aynıdır; boş hücre ve tahta zemini
/// ise temadan okunur.
abstract final class TilePalette {
  static const Map<int, Color> _backgrounds = {
    2: Color(0xFFFFF4D6),
    4: Color(0xFFFFE7A8),
    8: Color(0xFFFFD166),
    16: Color(0xFFFFB547),
    32: Color(0xFFFF9A3C),
    64: Color(0xFFFF7A1A),
    128: Color(0xFFF25C05),
    256: Color(0xFFE5484D),
    512: Color(0xFFD6336C),
    1024: Color(0xFFB4308F),
    2048: Color(0xFF7C3AED),
  };

  /// 2048'den büyük taşların rengi.
  static const Color beyond = Color(0xFF4C1D95);

  /// Açık renkli taşlardaki (2, 4, 8) yazı rengi.
  static const Color darkText = Color(0xFF5A3A00);

  /// Koyu renkli taşlardaki yazı rengi.
  static const Color lightText = Color(0xFFFFFFFF);

  /// [value] değerli taşın arka plan rengi.
  static Color background(int value) => _backgrounds[value] ?? beyond;

  /// [value] değerli taşın yazı rengi.
  static Color foreground(int value) => value <= 8 ? darkText : lightText;

  /// 2048 ve üzeri taşlardaki parıltı (gölge) rengi; diğerlerinde null.
  static Color? glow(int value) =>
      value >= 2048 ? background(value).withValues(alpha: 0.6) : null;
}
