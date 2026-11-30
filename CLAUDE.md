# CLAUDE.md — PlaySmart

Bu dosya, projede çalışan **her iki ekip üyesinin Claude Code oturumu** için ortak bağlamdır.
Claude Code bu dosyayı her oturumda otomatik okur. Kurallar değişirse bu dosya PR ile güncellenir.

## Proje

- **Ders:** BMH309 Mobil Cihaz Programlama — Siirt Üniversitesi, Bilgisayar Mühendisliği
- **Ders sorumlusu:** Dr. Öğr. Üyesi Fesih KESKİN
- **Uygulama:** PlaySmart — Dart/Flutter ile, tek uygulamada 5 mini oyun
- **Ekip:** Rozerin DEVECİ (GitHub: `rozerincode`), Bekir Alperen AYGÜN (GitHub: `alperen1143`)
- **Kaynak gereksinim belgesi:** `docs/PlaySmart_Proje_Raporu.pdf` (hocaya teslim edilen ön rapor).
  Rapordaki gereksinimler (FG-1…FG-10, FOG-1…FOG-7) bağlayıcıdır. Rapordan sapma gerekiyorsa
  önce ekibe sorulur ve rapor da güncellenir.
- Ayrıntılı görevler: `docs/GOREV_DAGILIMI.md` — iş akışı: `CONTRIBUTING.md` — tasarım: `docs/FIGMA_PROMPTS.md`

**Kalite hedefi:** Proje çok profesyonel olmalı. Sınıfta benzer bir proje yapan başka biri var;
kod kalitesi, testler, CI, tasarım ve dokümantasyon ondan açıkça üstün olmalı.

## Oyunlar (rapor §5)

| Oyun | Özet | Teknik vurgu |
|---|---|---|
| 2048 | 4x4 kaydır-birleştir; taş aynı hamlede tek kez birleşir; skor = oluşan taş değeri; `isGameOver()` | GestureDetector (swipe) |
| Hızlı Matematik | 10 sn'de 4 şıktan doğru cevap; +, −, × (zorda ÷); 3 can; kolay/orta/zor; combo x2/x3 | Timer, combo |
| İngilizce Kelime | Türkçe kelime → 4 İngilizce şık; 10 soru; 100+ kelime `data/words.dart`; 5 kategori (hayvanlar, renkler, fiiller, nesneler, yiyecekler); doğru yeşil / yanlış kırmızı animasyon; combo | Animasyon |
| Kuş Oyunu | Alttaki kuşu sürükle, düşen yiyecek yakala (solucan/tohum/meyve +; taş/çöp −can); 3 can; mutlu/üzgün kuş | Ticker (vsync) döngüsü, `Rect.overlaps` |
| Uzaylı Avı | Rastgele beliren uzaylılara dokun; 3 kaçırma = bitiş; zamanla hızlanır; patlama animasyonu | `Random`, Stack + AnimatedOpacity |

**Tüm oyunlarda ortak (FG-3…FG-9):** 3-2-1 geri sayım, duraklat/devam (AlertDialog),
arka plana geçince otomatik duraklatma (WidgetsBindingObserver), oyun sonu ekranı
(skor, rekor, rekor kırılırsa konfeti, "Tekrar Oyna"), `HapticFeedback.lightImpact()`,
kalıcı skor (en yüksek, son, oynanma sayısı), açık/koyu tema.

## Mimari (rapor §3) — uyulması zorunlu

```
UI (screens, widgets)  →  Logic (ChangeNotifier)  →  ScoreRepository (soyut)  →  LocalScoreRepository (SharedPreferences)
```

- **Oyun kuralları asla widget içinde yazılmaz.** Her oyunun mantığı `lib/logic/` altında,
  Flutter widget'ına bağımlı olmayan, birim testi yazılabilir bir `ChangeNotifier` sınıfıdır.
- Mantık sınıfları `Random` nesnesini constructor'dan opsiyonel alır (testte sabit seed için).
- Durum yönetimi: `provider`. Depo nesnesi uygulamanın tepesinden Provider ile verilir;
  mantık sınıfları somut sınıfa değil `ScoreRepository` arayüzüne bağımlıdır.
- Veri modeli: `GameScore { gameId, score, playedAt, durationSeconds }`.
- Bozuk/eksik kayıtlı veri uygulamayı çökertmez, varsayılan değer döner (FOG-4).

### Klasör yapısı

```
lib/
├── main.dart
├── screens/      splash, home ve 5 oyun ekranı
├── logic/        5 oyunun mantık sınıfları (ChangeNotifier)
├── repository/   score_repository.dart, local_score_repository.dart
├── models/       game_score.dart
├── data/         words.dart (100+ kelime)
├── theme/        renkler, ThemeData (Figma stilleriyle birebir)
└── widgets/      game_card, countdown_overlay, game_over_dialog, pause_dialog
test/
├── logic/        oyun mantığı testleri
└── repository/   skor deposu testleri
```

## Kod kuralları (FOG-1…FOG-7)

- Ölçüler sabit piksel değil, `MediaQuery`/`LayoutBuilder` ile ekrana oranlı (FOG-1).
- Sürekli hareket içeren oyunlarda `Timer` değil, Ticker / `SingleTickerProviderStateMixin` (FOG-2).
- Her `Timer`, `AnimationController`, `StreamSubscription` `dispose()` içinde serbest bırakılır (FOG-3).
- `flutter analyze` **sıfır uyarı**; `dart format .` uygulanmış; null-safety; public sınıf/metotlarda DartDoc (FOG-5).
- Her mantık sınıfı için `test/logic/` altında birim testi (FOG-6).
- Arayüz metinleri Türkçe. Kod tanımlayıcıları İngilizce, yorumlar/DartDoc Türkçe.
- Font: Nunito (`google_fonts`). Oyun renkleri: 2048 sarı/turuncu, Matematik kırmızı,
  Kelime mavi, Kuş yeşil, Uzaylı mor.
- Paketler: `material_ui`, `provider`, `shared_preferences`, `google_fonts`, `confetti`, `flutter_launcher_icons`
  (dev), `flutter_test`, `integration_test`. Yeni paket eklemek ekip onayı ister.

## Ekip iş akışı — Claude için kesin kurallar

1. **`main` dalına asla doğrudan push yapma.** Her iş kendi dalında yapılır:
   `feature/<kisi>-<konu>` (ör. `feature/rozerin-2048`, `feature/alperen-kus-oyunu`).
2. İş bitince dal push edilir ve `main`'e **Pull Request** açılır (`gh pr create`).
3. **`main`'e merge'i yalnızca Alperen (`alperen1143`) yapar.** Rozerin'in Claude oturumu
   hiçbir koşulda PR merge etmez. Alperen'in oturumu da merge'i yalnızca Alperen açıkça
   isterse yapar.
4. Çalışmaya başlamadan önce: `git checkout main && git pull`, sonra yeni dal aç.
   Uzun süren dallarda düzenli olarak `git merge main` (ya da rebase) yapılır.
5. **Diğer kişinin görev alanındaki dosyalara dokunma** (bkz. `docs/GOREV_DAGILIMI.md`).
   Ortak dosyada (ör. `main.dart`, `pubspec.yaml`, `theme/`) değişiklik gerekiyorsa küçük,
   ayrı bir PR aç ve PR açıklamasında belirt.
6. PR açmadan önce yerelde şu üçü temiz geçmeli:
   `dart format --set-exit-if-changed .` · `flutter analyze` · `flutter test`
7. Commit mesajları Türkçe ve Conventional Commits biçiminde:
   `feat(2048): kaydırma ile birleştirme eklendi`, `fix(kus): çarpışma sınırı düzeltildi`,
   `test(matematik): combo testleri`, `docs: rapor güncellendi`, `chore: ...`.
8. Bir görevi bitirince `docs/GOREV_DAGILIMI.md` içindeki kutucuğu `[x]` yap (aynı PR'da).
9. Figma tasarımı geldiğinde renk/yazı değerleri `lib/theme/` içinde tek yerden tanımlanır.

## Altyapı (merge edildikten sonra hazır olanlar)

- `models/game_id.dart` — `GameId` enum: 5 oyunun kalıcı anahtarı (`key`), adı, simgesi, renkleri.
  Skor kaydederken `gameId: GameId.math.key` kullanılır.
- `controllers/stats_controller.dart` — `context.read<StatsController>().record(GameScore(...))`
  skoru kaydeder, rekor kırıldıysa `true` döner; ana menü otomatik güncellenir.
- `controllers/settings_controller.dart` — tema modu + `hapticsEnabled` (titreşim öncesi kontrol et).
- `theme/app_colors.dart`, `theme/app_theme.dart` — renkler yalnızca buradan okunur.
- `core/responsive.dart` — `context.wp()`, `context.hp()`, `context.sp()` (FOG-1).
- `test/helpers/fake_score_repository.dart` — testlerde kullanılacak sahte depo.
- `screens/game_routes.dart` — menüden açılan oyun ekranları. Oyun bitince **yalnızca kendi
  satırını** `ComingSoonScreen` yerine gerçek ekranla değiştir (ör. `GameId.math => const MathScreen(),`).
- `test/helpers/pump_app.dart` — `pumpApp(tester, home: ...)` uygulamayı sahte depo ve telefon
  boyutuyla (390x844) açar; widget testlerinde bunu kullanın.
- `core/format.dart` — `Format.score(1250)` → `'1.250'` (skorlar her yerde böyle gösterilir).

## Ortam notları

- **Proje yolunda Türkçe karakter olmamalı** (ör. `Masaüstü`). Windows'ta `flutter analyze`
  bu yolda çöküyor. Önerilen konum: `C:\dev\PlaySmart`. OneDrive klasörü de dosya kilitleme
  sorunları çıkarır.
- **Sürüm: Flutter 3.50.1 · Dart 3.14.0 · DevTools 2.61.0.** İkiniz de bu sürümü kullanın
  (`flutter --version`). `pubspec.yaml` bunu `flutter: ">=3.50.1"` ile zorunlu kılar.
- **`package:flutter/material.dart` KULLANILMAZ** — Flutter 3.50'de deprecated. Material için
  `import 'package:material_ui/material_ui.dart';` yazılır (Cupertino için `cupertino_ui`).
  `flutter/widgets.dart`, `flutter/services.dart`, `flutter/foundation.dart` aynen kullanılır.
- `confetti` paketi hâlâ `flutter/material.dart` kullanıyor. Oyun sonu ekranında tema/renk
  sorunu görülürse `MaterialApp.builder` içinde `MaterialUiCompatibilityBridge` kullanılır
  (bkz. material_ui README, "Bridge legacy dependencies").
- Widget testlerinde fontlar için: `await tester.runAsync(GoogleFonts.pendingFonts);`

## Komutlar

```bash
flutter pub get
flutter run
dart format .
flutter analyze
flutter test
flutter test --coverage
flutter build apk --release
```
