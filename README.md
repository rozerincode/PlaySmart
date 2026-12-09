# PlaySmart

Flutter ile geliştirilmiş, tek uygulamada 5 mini oyun sunan mobil uygulama.

BMH309 Mobil Cihaz Programlama dönem projesi — Siirt Üniversitesi Bilgisayar Mühendisliği  
Ders sorumlusu: Dr. Öğr. Üyesi Fesih KESKİN

<p align="center">
  <img src="docs/screenshots/home_light.png" width="200" alt="Ana menü">
  <img src="docs/screenshots/math_dark.png" width="200" alt="Hızlı Matematik">
  <img src="docs/screenshots/bird_light.png" width="200" alt="Kuş Oyunu">
  <img src="docs/screenshots/alien_dark.png" width="200" alt="Uzaylı Avı">
</p>

## Ekip

- Rozerin DEVECİ — [rozerincode](https://github.com/rozerincode)
- Bekir Alperen AYGÜN — [alperen1143](https://github.com/alperen1143)

## Oyunlar

| Oyun | Nasıl oynanır | Teknik vurgu |
| --- | --- | --- |
| 2048 | 4x4 tabloda kaydırarak aynı sayıları birleştir; geri alma | `GestureDetector`, `AnimatedPositioned` |
| Hızlı Matematik | 10 saniyede 4 şıktan doğru cevap, 3 can, kolay/orta/zor (zorda bölme), hız bonusu | `Ticker` ile süre halkası, combo çarpanı |
| İngilizce Kelime | Türkçe kelimenin İngilizcesini 4 şıktan bul, 10 soru, 125 kelime, 5 kategori; sonunda yanlışların tekrarı | Animasyon, combo çarpanı |
| Kuş Oyunu | Kuşu sürükleyip yiyecekleri yakala, taş ve çöpten kaç; mutlu/üzgün kuş | `Ticker` (vsync) oyun döngüsü, `Rect.overlaps`, `CustomPainter` |
| Uzaylı Avı | Rastgele beliren uzaylılara dokun, 3 kaçırmada biter, giderek hızlanır; altın uzaylı x3 | `Random`, `Stack` + `AnimatedOpacity`, patlama animasyonu |

Combo çarpanı: art arda 3 doğruda x2, 6 doğruda x3 (Matematik ve Kelime ortak `ComboCounter`).

## Ortak Özellikler

- 3-2-1 geri sayım
- Duraklat/devam ve uygulama arka plana geçince otomatik duraklatma
- Oyun sonu ekranı (skor, rekor, rekor kırılınca konfeti, Tekrar Oyna)
- En yüksek skor, son skor ve oynanma sayısının cihazda kalıcı saklanması
- Açık/koyu tema
- Dokunsal geri bildirim (ayarlardan kapatılabilir)
- Arka plan müziği (menüde ve oyunlarda ayrı; oyun açılınca ve yeniden başlatılınca baştan çalar) ve oyuna özgü ses efektleri — ayarlardan ayrı ayrı kapatılabilir. Kaynaklar: [assets/audio/CREDITS.md](assets/audio/CREDITS.md)
- Ekran boyutuna oranlı arayüz

## Mimari

Uygulama katmanlı mimari ile tasarlanmıştır:

```mermaid
flowchart LR
    UI["UI (screens, widgets)"] --> Logic["Logic (ChangeNotifier)"]
    Logic --> Repo["ScoreRepository (soyut)"]
    Repo --> Local["LocalScoreRepository (SharedPreferences)"]
```

- Oyun kuralları widget içinde yazılmaz; her oyunun mantığı `lib/logic` altında Flutter widget'ına bağımlı olmayan ve birim testi yazılabilen bir `ChangeNotifier` sınıfıdır.
- Mantık sınıfları `Random` nesnesini constructor'dan alır (testlerde sabit tohum).
- Durum yönetimi `provider` ile sağlanır; mantık somut depoya değil `ScoreRepository` arayüzüne bağımlıdır.
- Bozuk veya eksik kayıtlı veri uygulamayı çökertmez, varsayılan değer döner.

## Klasör Yapısı

```text
PlaySmart/
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── screens/          # Açılış, ana menü, oyun ekranları
│   ├── logic/            # Oyun mantıkları
│   ├── controllers/      # İstatistik, ayarlar ve ses
│   ├── audio/            # Ses arka ucu (soyut + audioplayers) ve ses listesi
│   ├── repository/       # Skor deposu
│   ├── models/           # Veri modelleri
│   ├── data/             # Kelime havuzu
│   ├── theme/            # Renkler, tema
│   ├── core/             # Yardımcılar
│   └── widgets/          # Ortak bileşenler
├── test/                 # lib ile aynı yapı
├── integration_test/     # Uçtan uca akışlar (beş oyun)
├── tool/                 # İkon ve ekran görüntüsü üreticileri
└── docs/                 # Rapor, görev dağılımı, Figma promptları, ekran görüntüleri
```

## Gereksinimler

- Flutter 3.50.1
- Dart 3.14.0

Not: Windows'ta proje yolunda Türkçe karakter olmamalıdır (örneğin Masaüstü yerine `C:\dev\PlaySmart`), aksi halde `flutter analyze` çökebilir.

## Kurulum

```bash
git clone https://github.com/rozerincode/PlaySmart.git
cd PlaySmart
flutter pub get
flutter run
```

## Geliştirme Komutları

```bash
dart format .
flutter analyze
flutter test
flutter test --coverage
flutter test integration_test          # bağlı cihaz/emülatör gerekir
flutter build apk --release

# README ekran görüntülerini yeniden üret
flutter test --update-goldens tool/screenshots/generate_screenshots_test.dart
```

## Kalite

- GitHub Actions CI her PR'da format, analiz, test ve APK derlemesini çalıştırır
- `flutter analyze` sıfır uyarı (katı lint kuralları: `strict-casts`, `strict-inference`, `strict-raw-types`)
- 380'den fazla otomatik test (%98 satır kapsaması; oyun mantığında %100):
  - her oyun mantığı için birim testleri (sabit `Random` tohumu ile)
  - her ekran ve ortak bileşen için widget testleri (açık/koyu tema, taşma kontrolü)
  - skor deposu testleri (bozuk veride çökmeme dahil)
  - beş oyunu menüden açıp oynayan entegrasyon testleri
- Sürekli hareketli oyunlarda `Ticker`; tüm `Timer`/`AnimationController`'lar `dispose` edilir

## Ekran Görüntüleri

| | Açık tema | Koyu tema |
| --- | --- | --- |
| Ana menü | <img src="docs/screenshots/home_light.png" width="180"> | <img src="docs/screenshots/home_dark.png" width="180"> |
| Oyun detayı | <img src="docs/screenshots/detail_light.png" width="180"> | <img src="docs/screenshots/detail_dark.png" width="180"> |
| 2048 | <img src="docs/screenshots/game_2048_light.png" width="180"> | <img src="docs/screenshots/game_2048_dark.png" width="180"> |
| Hızlı Matematik | <img src="docs/screenshots/math_light.png" width="180"> | <img src="docs/screenshots/math_dark.png" width="180"> |
| İngilizce Kelime | <img src="docs/screenshots/english_light.png" width="180"> | <img src="docs/screenshots/english_dark.png" width="180"> |
| Kuş Oyunu | <img src="docs/screenshots/bird_light.png" width="180"> | <img src="docs/screenshots/bird_dark.png" width="180"> |
| Uzaylı Avı | <img src="docs/screenshots/alien_light.png" width="180"> | <img src="docs/screenshots/alien_dark.png" width="180"> |

Görüntüler `tool/screenshots/` altındaki üreticiyle koddan alınır; test ortamında emoji fontu olmadığı için emojiler kutu olarak görünür (cihazda normaldir).

## Figma Tasarımı

Arayüz, Figma'da "PlaySmart — UI" dosyasında tasarlandı. Figma ekranlarındaki renk kodları, yazı tipi (Nunito) ve
yazı boyutları `lib/theme/` içindeki değerlerle birebir aynıdır; tasarım ve kod aynı değerleri kullanır.

Figma dosyası (görüntüleme): [PlaySmart — UI](https://www.figma.com/design/CeYWQUeJKZykJu2tSG5fIv/PlaySmart-UI)

<p align="center">
  <img src="docs/figma/ana_menu.png" width="180" alt="Figma — ana menü">
  <img src="docs/figma/detay_matematik.png" width="180" alt="Figma — Hızlı Matematik detay paneli">
  <img src="docs/figma/ayarlar_koyu.png" width="180" alt="Figma — ayarlar, koyu tema">
  <img src="docs/figma/detay_matematik_koyu.png" width="180" alt="Figma — detay paneli, koyu tema">
</p>

Dışa aktarılan tüm ekranlar ve tasarım notları: [docs/figma/](docs/figma/README.md)

## Katkı

`main` dalına doğrudan push yapılmaz; her iş `feature/<kişi>-<konu>` dalında geliştirilir ve Pull Request ile birleştirilir. Commit mesajları Türkçe Conventional Commits kurallarına uygun yazılır. Ayrıntılar için [CONTRIBUTING.md](CONTRIBUTING.md) ve [docs/GOREV_DAGILIMI.md](docs/GOREV_DAGILIMI.md) dosyalarına bakabilirsiniz.

## Dokümanlar

- [Proje Raporu](docs/PlaySmart_Proje_Raporu.pdf)
- [Görev Dağılımı](docs/GOREV_DAGILIMI.md)
- [Figma Ekranları](docs/figma/README.md)
- [Figma Promptları](docs/FIGMA_PROMPTS.md)
- [Katkı Rehberi](CONTRIBUTING.md)
