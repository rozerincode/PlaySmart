import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Uygulamadaki beş oyunun kimliği ve menüde gösterilen temel bilgileri.
///
/// Yeni bir oyun eklemek ya da oyun adını değiştirmek için yalnızca bu enum
/// güncellenir. [key] değerleri depolamada kullanıldığı için değiştirilmemelidir.
enum GameId {
  /// 4x4 tabloda sayıları birleştirme oyunu.
  game2048(
    key: '2048',
    title: '2048',
    tagline: 'Kaydır, birleştir, 2048\'e ulaş',
    icon: Icons.grid_view_rounded,
    gradient: AppColors.game2048,
  ),

  /// Süre sınırlı çoktan seçmeli aritmetik oyunu.
  math(
    key: 'math',
    title: 'Hızlı Matematik',
    tagline: '10 saniyede doğru cevap',
    icon: Icons.calculate_rounded,
    gradient: AppColors.math,
  ),

  /// Türkçe kelimenin İngilizce karşılığını bulma oyunu.
  english(
    key: 'english',
    title: 'İngilizce Kelime',
    tagline: 'Kelime hazneni test et',
    icon: Icons.translate_rounded,
    gradient: AppColors.english,
  ),

  /// Düşen yiyecekleri yakalama oyunu.
  bird(
    key: 'bird',
    title: 'Kuş Oyunu',
    tagline: 'Doğru yemi yakala',
    icon: Icons.flutter_dash_rounded,
    gradient: AppColors.bird,
  ),

  /// Rastgele beliren uzaylılara dokunma refleks oyunu.
  alien(
    key: 'alien',
    title: 'Uzaylı Avı',
    tagline: 'Reflekslerini konuştur',
    icon: Icons.rocket_launch_rounded,
    gradient: AppColors.alien,
  );

  const GameId({
    required this.key,
    required this.title,
    required this.tagline,
    required this.icon,
    required this.gradient,
  });

  /// Depolamada kullanılan kalıcı anahtar.
  final String key;

  /// Menüde gösterilen oyun adı.
  final String title;

  /// Oyun kartındaki kısa açıklama.
  final String tagline;

  /// Oyunun simgesi (Figma'dan özel simgeler gelince değiştirilebilir).
  final IconData icon;

  /// Oyuna özgü iki renkli gradyan.
  final List<Color> gradient;

  /// [key] değerine karşılık gelen oyunu döner; bilinmeyen anahtarda null.
  ///
  /// Depodan ya da dışarıdan gelen anahtarlar için güvenli dönüşüm sağlar,
  /// böylece tanınmayan bir değer uygulamayı çökertmez (FOG-4).
  static GameId? fromKey(String key) {
    for (final id in values) {
      if (id.key == key) return id;
    }
    return null;
  }

  /// Menü kartındaki elle çizilmiş illüstrasyonun asset yolu.
  String get illustration => 'assets/images/games/$key.webp';

  /// Oyunun ana (koyu) rengi.
  Color get color => gradient.last;

  /// [gradient] renklerinden oluşan sol üst → sağ alt gradyan.
  LinearGradient get linearGradient => LinearGradient(
    colors: gradient,
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
