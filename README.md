# PlaySmart

Flutter ile geliştirilmiş, tek uygulamada 5 mini oyun sunan mobil uygulama.

BMH309 Mobil Cihaz Programlama dönem projesi — Siirt Üniversitesi Bilgisayar Mühendisliği  
Ders sorumlusu: Dr. Öğr. Üyesi Fesih KESKİN

> Proje geliştirme aşamasındadır. Güncel ilerleme: [docs/GOREV_DAGILIMI.md](docs/GOREV_DAGILIMI.md)

## Ekip

- Rozerin DEVECİ — [rozerincode](https://github.com/rozerincode)
- Bekir Alperen AYGÜN — [alperen1143](https://github.com/alperen1143)

## Oyunlar

| Oyun | Nasıl oynanır | Teknik vurgu |
| --- | --- | --- |
| 2048 | 4x4 tabloda kaydırarak aynı sayıları birleştir | `GestureDetector`, `AnimatedPositioned` |
| Hızlı Matematik | 10 saniyede 4 şıktan doğru cevap, 3 can, kolay/orta/zor | `Timer`, combo çarpanı |
| İngilizce Kelime | Türkçe kelimenin İngilizcesini 4 şıktan bul, 10 soru, 125 kelime, 5 kategori | Animasyon, combo çarpanı |
| Kuş Oyunu | Kuşu sürükleyip doğru yiyecekleri yakala | `Ticker` (vsync) oyun döngüsü, `Rect.overlaps` |
| Uzaylı Avı | Rastgele beliren uzaylılara dokun, giderek hızlanır | `Random`, `AnimatedOpacity` |

## Ortak Özellikler

- 3-2-1 geri sayım
- Duraklat/devam ve uygulama arka plana geçince otomatik duraklatma
- Oyun sonu ekranı (skor, rekor, rekor kırılınca konfeti, Tekrar Oyna)
- En yüksek skor, son skor ve oynanma sayısının cihazda kalıcı saklanması
- Açık/koyu tema
- Dokunsal geri bildirim (ayarlardan kapatılabilir)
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
│   ├── controllers/      # İstatistik ve ayarlar
│   ├── repository/       # Skor deposu
│   ├── models/           # Veri modelleri
│   ├── data/             # Kelime havuzu
│   ├── theme/            # Renkler, tema
│   ├── core/             # Yardımcılar
│   └── widgets/          # Ortak bileşenler
├── test/                 # lib ile aynı yapı
└── docs/                 # Rapor, görev dağılımı, Figma promptları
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
flutter build apk --release
```

## Kalite

- `flutter analyze` sıfır uyarı (katı lint kuralları: `strict-casts`, `strict-inference`, `strict-raw-types`)
- Her oyun mantığı için birim testi
- Widget testleri

## Ekran Görüntüleri

Ekran görüntüleri oyunlar tamamlandığında eklenecek.

## Katkı

`main` dalına doğrudan push yapılmaz; her iş `feature/<kişi>-<konu>` dalında geliştirilir ve Pull Request ile birleştirilir. Commit mesajları Türkçe Conventional Commits kurallarına uygun yazılır. Ayrıntılar için [CONTRIBUTING.md](CONTRIBUTING.md) ve [docs/GOREV_DAGILIMI.md](docs/GOREV_DAGILIMI.md) dosyalarına bakabilirsiniz.

## Dokümanlar

- [Proje Raporu](docs/PlaySmart_Proje_Raporu.pdf)
- [Görev Dağılımı](docs/GOREV_DAGILIMI.md)
- [Figma Promptları](docs/FIGMA_PROMPTS.md)
- [Katkı Rehberi](CONTRIBUTING.md)
