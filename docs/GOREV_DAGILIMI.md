# Görev Dağılımı — PlaySmart

Her görev bitince kutucuk `[x]` yapılır ve aynı PR'a eklenir.
Dal adı önerisi her görevin yanında verilmiştir. Merge: **Alperen**.

## Rozerin DEVECİ (`rozerincode`)

### Ortak altyapı
- [x] Proje iskeleti, paketler, katı `analysis_options.yaml` — `feature/rozerin-altyapi`
- [x] `models/game_score.dart`, `repository/score_repository.dart`, `repository/local_score_repository.dart`
- [x] Tema: `theme/` (açık/koyu, Nunito, oyun renkleri) + tema geçişi ve kalıcılığı (FG-8)
- [x] Splash ekranı — `feature/rozerin-splash-menu`
- [x] Ana menü + `widgets/game_card.dart` (ad, simge, en yüksek skor — FG-1, FG-2)
- [x] Ayarlar alt sayfası: tema modu, titreşim, skorları sıfırlama (Figma 8.4)
- [x] Oyun detay alt sayfası: rekor, oynanma sayısı, kurallar, kelime kategorisi seçimi (Figma 2.1)
- [x] 2048 ve İngilizce Kelime ekranları menüye bağlandı (`screens/game_routes.dart`)

### Oyunlar
- [x] **2048** — `logic/game_2048_logic.dart` + `screens/game_2048_screen.dart` — `feature/rozerin-2048`
  - [x] Mantık (#5)
  - [x] Tahta: kaydırma, ok tuşları, taş animasyonları — `widgets/game_2048_board.dart`
  - [x] Ekran: skor/rekor, geri al, 2048 bildirimi, skor kaydı, titreşim — `screens/game_2048_screen.dart`
  - [x] Geri sayım, duraklat/devam, geri tuşu ve arka planda otomatik duraklatma, oyun sonu ekranı (FG-3…FG-6)
- [x] **İngilizce Kelime** — `logic/english_logic.dart` + `data/words.dart` (100+ kelime) + ekran — `feature/rozerin-kelime`
  - [x] Mantık + 125 kelime + ortak `logic/combo_counter.dart` (FG-10)
  - [x] 12 sn soru süresi
  - [x] Ekran: ilerleme çubuğu, süre çubuğu, combo rozeti, doğru/yanlış animasyonu, skor kaydı, oyun sonunda yanlış kelimelerin tekrarı — `screens/english_screen.dart`
  - [x] Geri sayım, duraklat/devam, geri tuşu ve arka planda otomatik duraklatma, oyun sonu ekranı (FG-3…FG-6)

### Testler
- [x] `test/logic/game_2048_logic_test.dart`
- [x] `test/logic/english_logic_test.dart`

### Figma
- [x] Tasarım sistemi (renk/yazı stilleri), ana menü, "Nasıl oynanır?" detay sayfası ve ayarlar (açık + koyu) — dışa aktarılan ekranlar: `docs/figma/`
- Duraklatma ve oyun sonu ekranları Alperen'e devredildi (aşağıda)

## Bekir Alperen AYGÜN (`alperen1143`)

### Ortak altyapı
- [x] GitHub Actions CI: format, analyze, test, APK derleme (FOG-7) — `feature/alperen-ci`
- [x] `widgets/countdown_overlay.dart` — 3-2-1 geri sayım (FG-3) — `feature/alperen-ortak-widgetlar`
- [x] Duraklat/devam diyaloğu + arka planda otomatik duraklatma (FG-4, FG-5)
- [x] `widgets/game_over_dialog.dart` — skor, rekor, konfeti, Tekrar Oyna (FG-6)

### Oyunlar
- [x] **Hızlı Matematik** — `logic/math_logic.dart` + ekran (zorluk seviyeleri, 3 can, combo, hız bonusu, zorluk seçimi) — `feature/alperen-matematik`
- [x] **Kuş Oyunu** — `logic/bird_logic.dart` + ekran (Ticker döngüsü, `Rect.overlaps`) — `feature/alperen-kus-oyunu`
  - [x] Mantık + birim testleri (#16)
  - [x] Ekran: Ticker döngüsü, sürükleme, vektör çizimli kuş ve yiyecekler, geri sayım / duraklatma / oyun sonu, skor kaydı — `screens/bird_screen.dart`
- [x] **Uzaylı Avı** — `logic/alien_logic.dart` + ekran (patlama animasyonu, hızlanma) — `feature/alperen-uzayli`, `feature/alperen-uzayli-ekrani`

### Testler
- [x] `test/logic/math_logic_test.dart` (+ `test/screens/math_screen_test.dart`)
- [x] `test/repository/score_repository_test.dart`

### Figma
- [x] Oyun ekranları, açılış ve geri sayım: Figma'da tasarlanmadı (Alperen'in kararı) — görselleri elle çizim illüstrasyonlardan oluştuğu için doğrudan uygulamada tasarlandı; gerçek ekran görüntüleri `docs/screenshots/` ve rapor §8'de
- [x] Rozerin'den devralınan: ana menü kartlarına oyun görselleri, duraklatma ve oyun sonu ekranları (açık + koyu), PNG dışa aktarma — `docs/figma/`

## Ortak (birlikte)

- [x] Elle çizim görseller: Kuş/Uzaylı sahneleri (#27), Matematik baykuşu ve 2048 civcivi maskotları,
  İngilizce Kelime'de 125 kelimenin resmi — `widgets/mascot.dart`, `assets/images/{mascot,words}/` (Rozerin'in onayıyla)
- [x] Uygulama ikonu (`flutter_launcher_icons`) + uygulama adı "PlaySmart" — kaynak: `tool/icon/generate_icon_test.dart`
- [x] Entegrasyon testi (`integration_test/app_flow_test.dart`) — menüden oyun açma, oynama ve kalıcı skor kaydı akışı
- [x] README: ekran görüntüleri, kurulum, mimari
- [x] Rapor: Figma linki, test çıktısı, ekran görüntüleri, karşılaşılan zorluklar, sonuç bölümleri

## Bağımlılık sırası

1. Rozerin'in **altyapı** PR'ı (model, repository, tema) ilk merge edilmeli; oyunlar ona dayanır.
2. Alperen'in **CI** ve **ortak widget'lar** PR'ı ikinci sırada; tüm oyun ekranları bunları kullanır.
3. Bundan sonra oyunlar paralel geliştirilir.
