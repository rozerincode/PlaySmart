import '../models/game_id.dart';

/// Oyun detay sayfasındaki "Nasıl oynanır?" kuralları (rapor §5).
///
/// Her oyun için dört kısa madde; metinler rapordaki oyun tanımlarıyla
/// birebir uyumludur.
const Map<GameId, List<String>> gameRules = {
  GameId.game2048: [
    'Ekranı kaydırarak tüm taşları o yöne it.',
    'Aynı sayılar çarpışınca birleşir ve değeri ikiye katlanır.',
    'Her birleşmede oluşan taşın değeri kadar puan kazanırsın.',
    'Boş hücre ve birleşecek komşu kalmayınca oyun biter.',
  ],
  GameId.math: [
    'Her soruda dört şıktan doğru sonucu seç; zor seviyede bölme de var.',
    'Her soru için 10 saniyen var; ne kadar hızlıysan o kadar puan.',
    'Yanlış cevap ya da süre dolması bir can götürür; 3 canın var.',
    'Art arda doğrular x2, x3 puan çarpanı kazandırır.',
  ],
  GameId.english: [
    'Türkçe kelimenin İngilizce karşılığını dört şıktan bul.',
    'Her soru için 12 saniyen var; oyun 10 sorudan oluşur.',
    'Art arda doğrular x2, x3 puan çarpanı kazandırır.',
    'Oyun sonunda yanlış yaptığın kelimeleri tekrar edebilirsin.',
  ],
  GameId.bird: [
    'Kuşu sola ve sağa sürükleyerek düşen yiyecekleri yakala.',
    'Solucan, tohum ve meyve puan kazandırır.',
    'Taş ve çöp bir can götürür; 3 canın var.',
    'Doğru yiyecekte kuş sevinir, yanlışta üzülür.',
  ],
  GameId.alien: [
    'Ekranda beliren uzaylılara kaybolmadan önce dokun.',
    'Her vuruş puan kazandırır.',
    'Üç uzaylıyı kaçırırsan oyun biter.',
    'Zaman geçtikçe uzaylılar daha hızlı belirir.',
  ],
};
