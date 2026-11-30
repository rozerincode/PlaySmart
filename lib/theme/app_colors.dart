import 'package:material_ui/material_ui.dart';

/// PlaySmart tasarım sistemindeki renk belirteçleri (design tokens).
///
/// İsimler Figma'daki "Color Styles" ile birebir aynıdır. Figma tasarımı
/// tamamlandığında yalnızca bu dosyadaki değerler güncellenir; uygulamanın geri
/// kalanı renkleri her zaman buradan (ya da `Theme.of(context)`) okur.
abstract final class AppColors {
  // ---------------------------------------------------------------- Marka --
  /// Ana marka rengi (Brand/Primary).
  static const Color brand = Color(0xFF6C4CF1);

  /// Marka renginin koyu tonu (Brand/Deep).
  static const Color brandDeep = Color(0xFF1B1340);

  /// Vurgu rengi (Brand/Accent).
  static const Color accent = Color(0xFFFFC233);

  /// El çizimi illüstrasyonlarla uyumlu koyu "mürekkep" rengi (menü kartı
  /// çerçevesi ve gölgesi).
  static const Color ink = Color(0xFF2B2140);

  /// Ana menünün açık temadaki sıcak kâğıt zemini.
  static const Color paper = Color(0xFFFBF5E9);

  // ------------------------------------------------------------- Açık tema --
  /// Açık tema arka planı (Light/Background).
  static const Color lightBackground = Color(0xFFF4F5FB);

  /// Açık tema yüzey rengi (Light/Surface).
  static const Color lightSurface = Color(0xFFFFFFFF);

  /// Açık tema ikincil yüzey rengi (Light/SurfaceAlt).
  static const Color lightSurfaceAlt = Color(0xFFE9EBF5);

  /// Açık tema ana metin rengi (Light/TextPrimary).
  static const Color lightTextPrimary = Color(0xFF16172B);

  /// Açık tema ikincil metin rengi (Light/TextSecondary).
  static const Color lightTextSecondary = Color(0xFF6B6F86);

  // ------------------------------------------------------------- Koyu tema --
  /// Koyu tema arka planı (Dark/Background).
  static const Color darkBackground = Color(0xFF0E0F1F);

  /// Koyu tema yüzey rengi (Dark/Surface).
  static const Color darkSurface = Color(0xFF1A1B30);

  /// Koyu tema ikincil yüzey rengi (Dark/SurfaceAlt).
  static const Color darkSurfaceAlt = Color(0xFF262842);

  /// Koyu tema ana metin rengi (Dark/TextPrimary).
  static const Color darkTextPrimary = Color(0xFFF3F4FF);

  /// Koyu tema ikincil metin rengi (Dark/TextSecondary).
  static const Color darkTextSecondary = Color(0xFFA2A5C3);

  // ------------------------------------------------------------ Durumlar --
  /// Doğru cevap / başarı (State/Success).
  static const Color success = Color(0xFF22C55E);

  /// Yanlış cevap / hata (State/Error).
  static const Color error = Color(0xFFEF4444);

  /// Uyarı (State/Warning).
  static const Color warning = Color(0xFFF59E0B);

  // --------------------------------------------------------- Oyun renkleri --
  // Rapor §4.2: her oyunun kendine özgü renk paleti.

  /// 2048: sarı → turuncu.
  static const List<Color> game2048 = [Color(0xFFFFC233), Color(0xFFFF7A1A)];

  /// Hızlı Matematik: mercan → kırmızı.
  static const List<Color> math = [Color(0xFFFF6B6B), Color(0xFFE11D48)];

  /// İngilizce Kelime: açık mavi → mavi.
  static const List<Color> english = [Color(0xFF4FACFE), Color(0xFF2563EB)];

  /// Kuş Oyunu: açık yeşil → yeşil.
  static const List<Color> bird = [Color(0xFF4ADE80), Color(0xFF16A34A)];

  /// Uzaylı Avı: lila → mor.
  static const List<Color> alien = [Color(0xFFA78BFA), Color(0xFF7C3AED)];
}
