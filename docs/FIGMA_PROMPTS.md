# Figma Tasarım Prompt'ları — PlaySmart

Bu prompt'lar **Figma Make** / **Figma AI (First Draft)** için hazırlanmıştır.
Prompt'lar İngilizce yazıldı çünkü Figma'nın yapay zekâsı İngilizcede daha tutarlı sonuç veriyor.
Ekrandaki **metinler ise Türkçe** olacak; prompt'larda tırnak içinde verildi.

## Nasıl kullanılır?

1. Figma'da tek bir dosya açın: **PlaySmart — UI**. İkiniz de aynı dosyada çalışın
   (Share → `alperen1143`'ün e-postası → *can edit*).
2. **Önce Bölüm 0'ı (tasarım sistemi) Rozerin oluşturur.** Bundan sonraki tüm prompt'ların başına
   Bölüm 0'daki **ORTAK STİL BLOĞU** eklenir; böylece iki kişinin ekranları aynı görünür.
3. Her ekran için önce **açık tema**, ardından aynı prompt'un sonuna `Dark theme variant.` eklenerek
   **koyu tema** üretilir.
4. Yapay zekânın ürettiği taslak son hâl değildir. Renkleri mutlaka **Color Styles**'a,
   yazıları **Text Styles**'a bağlayın. Rapor §4 "stiller ThemeData ile birebir eşleşti" diyor.
5. Frame: **iPhone 14 / 15 — 390 × 844**. Kodda ölçüler bu genişliğe oranlanıyor (`context.sp()`).
6. Bitince her ekranı PNG olarak dışa aktarın → `docs/figma/` klasörü (rapor §4 ve §8 için).

> Renk kodları `lib/theme/app_colors.dart` ile aynıdır. Figma'da bir rengi değiştirirseniz
> o dosyayı da aynı PR'da güncelleyin.

---

## 0. Tasarım Sistemi — *Rozerin*

### ORTAK STİL BLOĞU (her prompt'un başına kopyalayın)

```
PlaySmart is a mobile mini-games app (5 casual games) for university students.
Style: modern, playful but premium, clean "soft UI" with generous whitespace,
large rounded corners (16–32 px), subtle soft shadows, smooth gradients, no clutter.
Font: Nunito (ExtraBold/Black for headings and numbers, SemiBold for body).
Frame: iPhone 390x844, 16 px side margins, 8 px spacing grid, respect safe areas.
All UI text is in Turkish.
Brand colors: primary #6C4CF1, deep #1B1340, accent #FFC233.
Light theme: background #F4F5FB, surface #FFFFFF, surface-alt #E9EBF5,
text #16172B, secondary text #6B6F86.
Dark theme: background #0E0F1F, surface #1A1B30, surface-alt #262842,
text #F3F4FF, secondary text #A2A5C3.
States: success #22C55E, error #EF4444, warning #F59E0B.
Game gradients (top-left → bottom-right):
2048 #FFC233→#FF7A1A, Math #FF6B6B→#E11D48, English #4FACFE→#2563EB,
Bird #4ADE80→#16A34A, Alien #A78BFA→#7C3AED.
Use rounded Material Symbols icons. Original illustrations only, no
references to existing games or brands.
```

### Prompt 0.1 — Style guide sayfası

```
[ORTAK STİL BLOĞU]
Create a design system / style guide page for PlaySmart, not an app screen.
Include: color swatches for every color above labeled with names
(Brand/Primary, Brand/Deep, Brand/Accent, Light/Background, Light/Surface,
Light/SurfaceAlt, Light/TextPrimary, Light/TextSecondary, the same Dark/* set,
State/Success, State/Error, State/Warning, Game/2048, Game/Math, Game/English,
Game/Bird, Game/Alien); a type scale in Nunito
(Display 36 Black, Headline 28 Black, Title 22 ExtraBold, Subtitle 16 Bold,
Body 15 SemiBold, Label 13 ExtraBold, Caption 12 SemiBold);
corner radius tokens (S 10, M 16, L 24, XL 32); elevation/shadow samples;
components: primary filled button "Oyna", secondary outlined button "Ana Menü",
icon button, score chip "🏆 1.250", life hearts row (3 hearts, one empty),
combo badge "x2 COMBO", timer progress bar, answer option button in
4 states (default, selected, correct green, wrong red), segmented control
"Kolay | Orta | Zor", toggle switch, dialog container.
```

### Prompt 0.2 — Uygulama ikonu

```
[ORTAK STİL BLOĞU]
Design a 1024x1024 app icon for "PlaySmart". A bold, friendly glyph combining
a game controller silhouette and a lightbulb (smart + play), white with a soft
inner shadow, centered on a diagonal gradient from #6C4CF1 to #1B1340 with a
small #FFC233 sparkle. Flat, no text, works at 48 px, squircle-safe padding.
Also provide the foreground layer alone on transparent background for an
Android adaptive icon (keep the glyph inside the central 66% safe zone).
```

---

## 1. Açılış (Splash) — *Rozerin*

```
[ORTAK STİL BLOĞU]
Splash screen. Full-bleed diagonal gradient #6C4CF1 → #1B1340 with very subtle
floating shapes in the 5 game colors (a small rounded square, a plus sign,
the letter "A", a leaf, a star) blurred at low opacity in the background.
Center: the PlaySmart app icon (120 px), below it the wordmark "PlaySmart" in
Nunito Black 40 px white, and the tagline "Oyna. Öğren. Rekor kır." in
#FFFFFF at 70% opacity. Bottom: a thin rounded loading bar in #FFC233 and the
caption "Siirt Üniversitesi · BMH309". Show 2 frames: start (logo scaled 80%,
faded) and end (logo 100%) for a scale+fade animation.
```

## 2. Ana Menü — *Rozerin*

```
[ORTAK STİL BLOĞU]
Home screen (main menu). Top bar: left greeting "Merhaba 👋" (caption) and
"Bugün ne oynuyoruz?" (headline); right a circular theme toggle button
(sun/moon icon) and a settings icon button.
Below: a summary card with brand gradient #6C4CF1→#1B1340 showing three stats
in white: "Toplam Oyun 42", "Oynanan 5/5", "En İyi Seri 9", with a small
trophy illustration on the right.
Section title "Oyunlar". Then a vertical list of 5 large game cards
(height ~112 px, radius 24), each card uses its own game gradient, contains:
a 56 px white rounded-square icon tile with the game's glyph on the left,
the game name (Title, white), a one-line tagline (white 80%), and on the
right a translucent white pill "🏆 Rekor 1.250" plus a small "▶" play circle.
Cards in this order and copy:
1) "2048" — "Kaydır, birleştir, 2048'e ulaş" (grid icon)
2) "Hızlı Matematik" — "10 saniyede doğru cevap" (calculator icon)
3) "İngilizce Kelime" — "Kelime hazneni test et" (translate icon)
4) "Kuş Oyunu" — "Doğru yemi yakala" (bird icon)
5) "Uzaylı Avı" — "Reflekslerini konuştur" (rocket/alien icon)
Show one card in pressed state (scale 0.97). Also show an empty-state variant
where records show "Henüz oynanmadı".
```

### 2.1 Oyun detay alt sayfası (karta dokununca) — *Rozerin*

```
[ORTAK STİL BLOĞU]
Bottom sheet over the dimmed home screen, radius 32 top corners, drag handle.
Header: the game's gradient icon tile (64 px) + game name + "Rekor 1.250 ·
12 kez oynandı". Section "Nasıl oynanır?" with 4 short numbered rules.
For "Hızlı Matematik" add a segmented control "Kolay | Orta | Zor".
For "İngilizce Kelime" add horizontally scrolling category chips
"Karışık, Hayvanlar, Renkler, Fiiller, Nesneler, Yiyecekler".
Bottom: full-width primary button in the game's gradient "Oyna".
Make 3 variants: 2048, Hızlı Matematik, İngilizce Kelime.
```

## 3. 2048 — *Rozerin*

```
[ORTAK STİL BLOĞU]
In-game screen for the number-merging puzzle "2048" (original visual style,
warm amber theme, not a copy of any existing game).
Top bar: back button, title "2048", pause button.
Below: two score cards side by side "SKOR 1.024" and "REKOR 4.096"
(surface cards, numbers in Nunito Black, label in caption).
Center: a 4x4 board, board background #E9EBF5 (dark: #262842), radius 20,
cell gap 10 px, empty cells slightly darker rounded squares (radius 14).
Tiles are rounded squares with numbers in Nunito Black, colors ramp:
2 #FFF4D6, 4 #FFE7A8, 8 #FFD166, 16 #FFB547, 32 #FF9A3C, 64 #FF7A1A,
128 #F25C05, 256 #E5484D, 512 #D6336C, 1024 #B4308F, 2048 #7C3AED
(dark text on 2–8, white text from 16 up; 2048 tile has a soft glow).
Show a realistic mid-game board with about 10 tiles, one tile with a "+16"
floating score label animating upward.
Bottom: hint text "Taşları kaydırmak için ekranı sürükle" with 4 small arrows.
Also create a small toast variant: "🎉 2048'e ulaştın! Devam edebilirsin."
```

## 4. İngilizce Kelime — *Rozerin*

```
[ORTAK STİL BLOĞU]
In-game screen for "İngilizce Kelime", blue theme #4FACFE→#2563EB.
Top bar: back, title, pause. Under it: progress "Soru 4 / 10" with a
segmented progress bar of 10 segments (3 green, 1 red, current blue, rest gray),
a score chip "SKOR 140" and a combo badge "🔥 x2".
A thin countdown bar (12 s) that shifts from blue to red as time runs out.
Center: a large card with the blue gradient, small caption "Türkçesi" and the
word "kelebek" in Nunito Black 40 px white, category pill "Hayvanlar".
Below: 4 large answer buttons in a 2x2 grid (or vertical list), radius 16,
texts: "butterfly", "bee", "owl", "ant".
Make 3 frames: (a) waiting for answer, (b) correct — chosen button turns
#22C55E with a check icon and "+20" floats up, (c) wrong — chosen button turns
#EF4444 with a shake hint and the correct answer outlined in green.
```

## 5. Hızlı Matematik — *Alperen*

```
[ORTAK STİL BLOĞU]
In-game screen for "Hızlı Matematik", red theme #FF6B6B→#E11D48.
Top bar: back, title, pause. Status row: 3 hearts (lives, one empty),
score chip "SKOR 320", combo badge "⚡ x3", difficulty pill "Orta".
A circular countdown ring (10 s) around the number "7" in the top center,
ring color red gradient, track in surface-alt.
Center card (red gradient, radius 28): the question "12 × 7 = ?" in
Nunito Black 48 px white.
Below: 4 answer buttons in a 2x2 grid, large numbers "84", "78", "86", "96".
Make 3 frames: waiting, correct (green + "+34" float + combo badge pulses),
wrong/timeout (red, one heart breaks, correct answer highlighted green).
```

## 6. Kuş Oyunu — *Alperen*

```
[ORTAK STİL BLOĞU]
In-game screen for "Kuş Oyunu", green nature theme.
Full-screen playfield: soft sky gradient (#E0F7FF → #F4F5FB; dark variant:
#0E1A2B → #0E0F1F) with simple flat clouds and a grassy ground strip
(#4ADE80→#16A34A) at the bottom.
HUD overlay at top on translucent surface pills: 3 hearts, "SKOR 85",
pause button.
At the bottom center: an original cute round bird character (flat vector,
green body #22C55E, yellow beak, big eyes) — draw 3 states as separate
components: neutral, happy (closed smiling eyes, sparkles), sad (tear,
droopy wings).
Falling items (flat vector, ~44 px), each as a separate component:
good — "solucan" (pink worm), "tohum" (seeds), "meyve" (red apple / cherry);
bad — "taş" (gray rock), "çöp" (crumpled can / trash bag).
Show 5 items falling at different heights, a "+10" popup above the bird,
and a small hint at first launch: "Kuşu parmağınla sağa sola sürükle".
```

## 7. Uzaylı Avı — *Alperen*

```
[ORTAK STİL BLOĞU]
In-game screen for "Uzaylı Avı", purple space theme.
Background: deep space gradient #1B1340 → #0E0F1F with small stars and a faint
purple nebula (same in light and dark theme, but light variant uses
#2A1F5C → #1B1340).
HUD: "SKOR 240", a "Kaçan: ●●○" indicator (3 slots, 2 filled red),
pause button, and a small "Tepki: 412 ms" caption.
Playfield: 3 original cute alien characters (flat vector, ~72 px) at random
positions: green one-eyed blob, purple antenna alien, and a rare golden alien
with a sparkle ("x3"). Each alien has a thin circular lifetime ring around it.
Make components: alien appear (scale up), alien hit — explosion burst with
particles + "+10" (and "+30" for golden), alien escaped (fades out with
"kaçtı!" label).
```

## 8. Ortak katmanlar — *Alperen*

### 8.1 Geri sayım

```
[ORTAK STİL BLOĞU]
Countdown overlay on top of a dimmed (60% #0E0F1F) blurred game screen.
Huge centered number in Nunito Black 160 px white with a soft glow ring in
the current game's color. Make 4 frames: "3", "2", "1", "Başla!".
Each frame shows a scale-from-1.4-to-1.0 + fade animation hint.
```

### 8.2 Duraklatma penceresi

```
[ORTAK STİL BLOĞU]
Pause dialog centered over a blurred, dimmed game screen. Card radius 32,
surface color. Top: a circular icon badge with a pause icon in the game color.
Title "Oyun Duraklatıldı", subtitle "Skorun: 320".
Buttons stacked: primary "Devam Et" (game gradient), secondary outlined
"Yeniden Başlat", text button "Ana Menüye Dön" (error color).
Also a variant with the note "Uygulama arka plana alındığı için oyun durduruldu."
```

### 8.3 Oyun sonu ekranı

```
[ORTAK STİL BLOĞU]
Game over screen (full-screen modal). Two variants:
(A) New record: colorful confetti across the top, a gold trophy illustration,
title "Yeni Rekor! 🎉", big score "1.480" in Nunito Black 64 px, "Eski rekor:
1.250" caption, and a stats row of 3 small cards "Doğru 12/14",
"En uzun seri 7", "Süre 1:12".
(B) Normal: game-colored illustration, title "Oyun Bitti", score "860",
"Rekor: 1.480" caption, same stats row.
Bottom buttons: primary "Tekrar Oyna" (game gradient, replay icon),
secondary outlined "Ana Menü".
```

### 8.4 Ayarlar alt sayfası — *Rozerin*

```
[ORTAK STİL BLOĞU]
Settings bottom sheet. Title "Ayarlar". Rows with icons:
"Tema" with a segmented control "Sistem | Açık | Koyu";
"Titreşim" with a toggle switch; "Skorları Sıfırla" in error color with a
confirmation dialog variant "Tüm skorlar silinecek. Emin misin?" (buttons
"Vazgeç" / "Sıfırla"); footer "PlaySmart v1.0.0 · Rozerin Deveci & Bekir
Alperen Aygün".
```

---

## Kontrol listesi (Figma dosyası teslim öncesi)

- [ ] Tüm renkler Color Style, tüm yazılar Text Style olarak tanımlı
- [ ] Her ekranın açık + koyu varyasyonu var
- [ ] Butonlar, kartlar, kalpler, combo rozeti, şıklar **Component** (varyantlarıyla)
- [ ] Ekranlar Prototype modunda birbirine bağlı (menü → detay → geri sayım → oyun → oyun sonu)
- [ ] Figma paylaşım linki (görüntüleme) rapora eklendi (§4 "Doldurulacak")
- [ ] Ekranlar `docs/figma/` altına PNG olarak aktarıldı
