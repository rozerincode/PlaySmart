import 'package:flutter/foundation.dart';

/// İngilizce Kelime oyunundaki kelime kategorileri (rapor §5.3).
enum WordCategory {
  /// Hayvan adları.
  animals('Hayvanlar'),

  /// Renkler.
  colors('Renkler'),

  /// Fiiller (mastar hâlinde).
  verbs('Fiiller'),

  /// Günlük nesneler.
  objects('Nesneler'),

  /// Yiyecek ve içecekler.
  foods('Yiyecekler');

  const WordCategory(this.label);

  /// Arayüzde gösterilen Türkçe kategori adı.
  final String label;
}

/// Bir Türkçe kelime ile İngilizce karşılığı.
@immutable
class WordPair {
  /// Yeni bir kelime çifti oluşturur.
  const WordPair({
    required this.turkish,
    required this.english,
    required this.category,
  });

  /// Soruda gösterilen Türkçe kelime.
  final String turkish;

  /// Doğru İngilizce karşılık.
  final String english;

  /// Kelimenin kategorisi.
  final WordCategory category;

  /// Kelimeyi anlatan elle çizim illüstrasyonun asset yolu.
  ///
  /// Görseller yerel Stable Diffusion ile üretildi
  /// (bkz. `tool/illustrations/README.md`); her İngilizce kelimenin bir
  /// görseli olduğu test ile doğrulanır.
  String get imageAsset => 'assets/images/words/$english.webp';

  @override
  bool operator ==(Object other) =>
      other is WordPair &&
      other.turkish == turkish &&
      other.english == english &&
      other.category == category;

  @override
  int get hashCode => Object.hash(turkish, english, category);

  @override
  String toString() => 'WordPair($turkish → $english, ${category.name})';
}
