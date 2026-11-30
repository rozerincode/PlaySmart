import 'package:material_ui/material_ui.dart';

/// 2048 taşlarının renkleri (rapor §4.2: sarı / turuncu tonlar).
///
/// Taş değeri büyüdükçe renk sarıdan turuncuya, oradan kırmızı ve mora
/// ilerler. Renkler açık ve koyu temada aynıdır; boş hücre ve tahta zemini
/// ise temadan okunur.
abstract final class TilePalette {
  static const Map<int, Color> _backgrounds = {
    2: Color(0xFFFFF4D6),
    4: Color(0xFFFFE8A8),
    8: Color(0xFFFFC233),
    16: Color(0xFFFFA62B),
    32: Color(0xFFFF8A1F),
    64: Color(0xFFFF6A13),
    128: Color(0xFFF2542D),
    256: Color(0xFFE23E3E),
    512: Color(0xFFD12A5C),
    1024: Color(0xFFB0247A),
    2048: Color(0xFF7C3AED),
  };

  /// 2048'den büyük taşların rengi.
  static const Color beyond = Color(0xFF4C1D95);

  /// Açık renkli taşlardaki (2 ve 4) yazı rengi.
  static const Color darkText = Color(0xFF5A3A00);

  /// Koyu renkli taşlardaki yazı rengi.
  static const Color lightText = Color(0xFFFFFFFF);

  /// [value] değerli taşın arka plan rengi.
  static Color background(int value) => _backgrounds[value] ?? beyond;

  /// [value] değerli taşın yazı rengi.
  static Color foreground(int value) => value <= 4 ? darkText : lightText;

  /// Değeri yüksek taşlarda parıltı (gölge) rengi; düşük taşlarda null.
  static Color? glow(int value) =>
      value >= 128 ? background(value).withValues(alpha: 0.55) : null;
}
