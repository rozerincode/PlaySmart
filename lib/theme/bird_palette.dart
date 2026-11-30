import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Kuş Oyunu sahnesinin renkleri (rapor §4.2: yeşil doğa teması).
///
/// Değerler Figma tasarımıyla (docs/FIGMA_PROMPTS.md §6) birebir aynıdır.
/// Gökyüzü ve bulutlar açık/koyu temaya göre değişir; kuş ve düşen nesnelerin
/// renkleri iki temada da aynıdır, böylece oyuncu nesneleri her zaman aynı
/// renkle tanır.
abstract final class BirdPalette {
  // ------------------------------------------------------------ Gökyüzü --
  /// Açık tema gökyüzü gradyanı (üst → alt).
  static const List<Color> skyLight = [Color(0xFFE0F7FF), Color(0xFFF4F5FB)];

  /// Koyu tema gökyüzü gradyanı (üst → alt).
  static const List<Color> skyDark = [Color(0xFF0E1A2B), Color(0xFF0E0F1F)];

  /// Açık temada bulut rengi.
  static const Color cloudLight = Color(0xE6FFFFFF);

  /// Koyu temada bulut rengi (soluk).
  static const Color cloudDark = Color(0x14FFFFFF);

  /// Koyu temadaki yıldızların rengi.
  static const Color star = Color(0xFFF3F4FF);

  // -------------------------------------------------------------- Çimen --
  /// Çimen şeridinin gradyanı (oyun rengi: açık yeşil → yeşil).
  static const List<Color> grass = AppColors.bird;

  /// Koyu temada çimen şeridinin gradyanı.
  static const List<Color> grassDark = [Color(0xFF22A05A), Color(0xFF0F6B32)];

  /// Kuşun yere düşen gölgesi.
  static const Color shadow = Color(0x26000000);

  // --------------------------------------------------------------- Kuş --
  /// Kuşun gövde rengi.
  static const Color birdBody = Color(0xFF22C55E);

  /// Gövdedeki parlak vurgu.
  static const Color birdBodyLight = Color(0xFF6EE7A0);

  /// Kanat ve tepe tüyü rengi.
  static const Color birdWing = Color(0xFF16A34A);

  /// Göğüs rengi.
  static const Color birdBelly = Color(0xFFDCFCE7);

  /// Gaga ve ayak rengi.
  static const Color beak = Color(0xFFFFC233);

  /// Gaganın gölgeli alt kısmı.
  static const Color beakShade = Color(0xFFF59E0B);

  /// Göz bebeği ve çizgi rengi.
  static const Color ink = Color(0xFF16172B);

  /// Yanak allığı.
  static const Color cheek = Color(0x99FF8FA3);

  /// Gözyaşı (üzgün kuş).
  static const Color tear = Color(0xFF4FACFE);

  /// Mutlu kuşun etrafındaki parıltılar.
  static const Color sparkle = Color(0xFFFFC233);

  // ------------------------------------------------------ Düşen nesneler --
  /// Solucan rengi.
  static const Color worm = Color(0xFFFF8FB1);

  /// Solucan halkaları.
  static const Color wormShade = Color(0xFFE0527F);

  /// Tohum rengi.
  static const Color seed = Color(0xFFC08A4A);

  /// Tohum çizgisi.
  static const Color seedShade = Color(0xFF7A4B1E);

  /// Elma rengi.
  static const Color apple = Color(0xFFEF4444);

  /// Elmanın koyu tonu.
  static const Color appleShade = Color(0xFFB91C1C);

  /// Elma sapı.
  static const Color stem = Color(0xFF7C4A1E);

  /// Elma yaprağı.
  static const Color leaf = Color(0xFF22C55E);

  /// Taş rengi.
  static const Color stone = Color(0xFF9CA3AF);

  /// Taşın koyu tonu.
  static const Color stoneShade = Color(0xFF6B7280);

  /// Ezik kutu (çöp) rengi.
  static const Color can = Color(0xFF64748B);

  /// Ezik kutunun açık tonu.
  static const Color canLight = Color(0xFFCBD5E1);

  /// Ezik kutunun etiket şeridi.
  static const Color canLabel = Color(0xFFF97316);
}
