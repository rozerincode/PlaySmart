# Figma Tasarım Prompt'ları — PlaySmart

Bu prompt'lar **Figma Make** / **Figma AI (First Draft)** için hazırlanmıştır.
Prompt'lar İngilizce yazıldı çünkü Figma'nın yapay zekâsı İngilizcede daha tutarlı sonuç veriyor.
Ekrandaki **metinler ise Türkçe** olacak; prompt'larda tırnak içinde verildi.

> **Güncelleme (Aralık 2026):** Uygulama artık yazıldı. Rozerin'in bölümleri (0, 1, 2, 2.1, 3, 4, 8.4)
> **çalışan uygulamaya göre** yeniden yazıldı. Metinler, renkler, yarıçaplar ve yerleşim koddaki değerlerle
> aynıdır (`lib/theme/`, `lib/screens/`). Amaç, Figma'nın uygulamayla birebir eşleşmesidir; rapor
> §4.4 bunu söylüyor. Referans ekran görüntüleri: `docs/screenshots/`.

## Nasıl kullanılır?

1. Figma'da tek bir dosya açın: **PlaySmart — UI**. İkiniz de aynı dosyada çalışın
   (Share → `alperen1143`'ün e-postası → *can edit*).
2. **Önce Bölüm 0'ı (tasarım sistemi) Rozerin oluşturur.** Bundan sonraki tüm prompt'ların başına
   Bölüm 0'daki **ORTAK STİL BLOĞU** eklenir; böylece iki kişinin ekranları aynı görünür.
3. Her ekran için önce **açık tema**, ardından aynı prompt'un sonuna `Dark theme variant.` eklenerek
   **koyu tema** üretilir.
4. Yapay zekânın ürettiği taslak son hâl değildir. Renkleri mutlaka **Color Styles**'a,
   yazıları **Text Styles**'a bağlayın. Rapor "stiller ThemeData ile birebir eşleşti" diyor.
5. Frame: **iPhone 14 / 15 — 390 × 844**. Kodda ölçüler bu genişliğe oranlanıyor (`context.sp()`).
6. **İllüstrasyonları yapay zekâya çizdirmeyin.** Prompt'larda `[IMAGE: …]` yazan yerler gri yer tutucu
   olarak gelir. Bunları uygulamadaki gerçek görsellerle değiştirin: dosyayı Figma'ya sürükleyin ve
   yer tutucunun *Fill → Image* alanına koyun. WebP açılmazsa önce PNG'ye çevirin. Kullanılacak görseller:
   - Oyun kartları: `assets/images/games/{2048,math,english,bird,alien}.webp`
   - Maskotlar: `assets/images/mascot/chick_*.webp` (2048), `owl_*.webp` (Matematik)
   - Kelime resimleri: `assets/images/words/*.webp`
   - Uygulama ikonu: `assets/icon/icon.png`
7. Bitince her ekranı PNG olarak dışa aktarın → `docs/rapor/img/figma/` (rapor §4.4 için).

> Renk kodları `lib/theme/app_colors.dart` ile aynıdır. Figma'da bir rengi değiştirirseniz
> o dosyayı da aynı PR'da güncelleyin.

### Görev dağılımı ve sıra

Figma'da **Rozerin** yalnızca şu ekranları tasarlar (açık + koyu):

| # | Ekran | Bölüm | Referans görüntü |
|---|---|---|---|
| 1 | Tasarım sistemi + bileşenler | 0.1 | — |
| 2 | Ana menü | 2 | `home_light.png`, `home_dark.png` |
| 3 | "Nasıl oynanır?" (oyun detay alt sayfası) | 2.1 | `detail_light.png`, `detail_dark.png` |
| 4 | Ayarlar alt sayfası | 8.4 | — |
| 5 | Duraklatma penceresi | 8.2 | `pause_light.png` |
| 6 | Oyun sonu ekranı | 8.3 | `gameover_light.png` |

Oyun ekranları (2048, Matematik, Kelime, Kuş, Uzaylı), açılış ekranı ve geri sayım **Alperen**'in
kontrolündedir. Bu ekranların Figma'da tasarlanıp tasarlanmayacağına Alperen karar verir; bölüm 1 ve 3–8.1'deki
prompt'lar ona referans olarak bırakıldı.

Bileşenleri önce kurmak, sonraki ekranların hızlı ve tutarlı çıkmasını sağlar.

---

## 0. Tasarım Sistemi — *Rozerin*

### ORTAK STİL BLOĞU (her prompt'un başına kopyalayın)

```
PlaySmart is a mobile mini-games app (5 casual games) for university students.
Style: clean modern "soft UI" combined with warm hand-drawn storybook
illustrations. Large rounded corners, generous whitespace, no clutter.
Signature detail: hero cards and speech bubbles have a 2 px dark "ink" outline
#2B2140 and a hard offset shadow (0, 5 px, no blur) in the same ink color at
90% opacity, like a sticker. Plain surface cards have no outline.
Font: Nunito only. Weights: Black 900 for big numbers and display text,
ExtraBold 800 for titles, Bold 700 for subtitles, Regular/SemiBold for body.
Frame: iPhone 390x844, 16 px side margins, 8 px spacing grid, respect safe areas.
All UI text is in Turkish.
Brand colors: primary #6C4CF1, deep #1B1340, accent #FFC233, ink #2B2140,
paper #FBF5E9 (warm paper background of the light home screen).
Light theme: background #F4F5FB, surface #FFFFFF, surface-alt #E9EBF5,
text #16172B, secondary text #6B6F86.
Dark theme: background #0E0F1F, surface #1A1B30, surface-alt #262842,
text #F3F4FF, secondary text #A2A5C3.
States: success #22C55E, error #EF4444, warning #F59E0B.
Game gradients (top-left → bottom-right):
2048 #FFC233→#FF7A1A, Math #FF6B6B→#E11D48, English #4FACFE→#2563EB,
Bird #4ADE80→#16A34A, Alien #A78BFA→#7C3AED.
Corner radius tokens: S 10, M 16, L 24, XL 32.
Use rounded Material Symbols icons. Wherever an illustration is needed,
draw a plain light-gray rectangle labeled [IMAGE: name]; do NOT generate
illustrations. Original design only, no references to existing games or brands.
```

### Prompt 0.1 — Style guide ve bileşenler

```
[ORTAK STİL BLOĞU]
Create a design system / style guide page for PlaySmart, not an app screen.
1) Color swatches for every color above, labeled exactly:
Brand/Primary, Brand/Deep, Brand/Accent, Brand/Ink, Brand/Paper,
Light/Background, Light/Surface, Light/SurfaceAlt, Light/TextPrimary,
Light/TextSecondary, the same Dark/* set, State/Success, State/Error,
State/Warning, Game/2048, Game/Math, Game/English, Game/Bird, Game/Alien
(game colors as gradient swatches).
2) Type scale in Nunito (Material 3 sizes), labeled:
Display/Small 36 Black, Headline/Medium 28 Black, Headline/Small 24 ExtraBold,
Title/Large 22 ExtraBold, Title/Medium 16 Bold, Body/Large 16 Regular,
Body/Medium 14 Regular, Label/Large 14 ExtraBold, Body/Small 12 Regular.
3) Radius tokens S 10, M 16, L 24, XL 32 shown on rounded squares.
4) Components (each as a component with variants):
- Primary button: full width, height 56, radius 16, game gradient fill,
  white play icon + "Oyna" in Title/Medium ExtraBold.
- Icon button: 40 px circle, tonal light-lavender fill, dark icon
  (theme moon, settings gear).
- "Sticker" card: radius 24, 2 px ink outline, hard ink offset shadow.
- Score card: white surface, radius 24, caption label "SKOR" in secondary
  text with wide letter spacing, value "1.024" in Headline Black.
- Record pill: ink #2B2140 at 35%, padding 10x4, white 14 px trophy icon +
  "Rekor 2.480" in ExtraBold 12 white.
- Play circle: 42 px white circle with 2 px ink outline, play triangle in the
  game color.
- Answer option: white surface tile, radius 16, centered word in
  Headline/Small; 5 states: default, correct (#22C55E fill, white text,
  check icon), wrong (#EF4444 fill, white text), reveal (white with a
  2 px green border and green text = the right answer after a mistake),
  dimmed (gray text).
- Segmented progress: 10 short rounded bars (current = English blue,
  done = green or red, rest = surface-alt).
- Choice chip: outlined, radius 10, "Kolay"; selected = game color at 15%
  fill with a check icon.
- Numbered rule row: 32 px circle tinted with the game color holding the
  number, followed by body text.
- Speech bubble: paper #FBF5E9 fill, ink outline, hard offset shadow,
  small tail on the left.
- Combo badge "🔥 x2" and score chip "SKOR 140" (pill, English blue at 15%
  fill, blue text).
```

---

## 1. Açılış (Splash) — *Alperen*

```
[ORTAK STİL BLOĞU]
Splash screen. Full-bleed diagonal gradient #6C4CF1 → #1B1340 with very
subtle floating shapes in the 5 game colors (a small rounded square, a plus
sign, the letter "A", a leaf, a star) at low opacity in the background.
Center: the app logo, a 120 px white rounded square (radius 32, soft drop
shadow) holding a smaller #6C4CF1→#1B1340 gradient square with a white
rounded game-controller icon. Below it, 24 px gap, the wordmark "PlaySmart"
in Nunito Black 40 white, then the tagline "Oyna. Öğren. Rekor kır." in
white 70%. Then the caption "Siirt Üniversitesi · BMH309" in white 60%.
Bottom: a thin rounded loading bar in #FFC233.
Show 2 frames: start (logo scaled 80%, faded) and end (logo 100%).
```

## 2. Ana Menü — *Rozerin*

```
[ORTAK STİL BLOĞU]
Home screen (main menu). Light background is warm paper #FBF5E9
(dark theme: #0E0F1F).
Top row: left a two-line greeting, "Merhaba 👋" in secondary text
(Title/Medium) and "Bugün ne oynuyoruz?" in Headline/Medium; right two
40 px circular tonal icon buttons (light lavender fill): a moon icon
(dark theme: sun) and a settings gear.
Below: a "sticker" summary card (radius 24, ink outline + hard ink offset
shadow) with a diagonal gradient #6C4CF1 → #1B1340. Left: two stats in
white, big number in Nunito Black 28 over a Body/Medium Bold label at
white 75%: "39" / "Toplam Oyun" and
"5/5" / "Oynanan". Right: a large #FFC233 trophy icon.
Section title "Oyunlar" (Headline/Small).
Then a vertical list of 5 large game cards, full width, height 196 px,
radius 24, ink outline + hard ink offset shadow, 14 px apart. Each card:
- background [IMAGE: game illustration] filling the whole card,
- a bottom-up gradient overlay in the game's main color (97% opacity at
  the bottom, 72% lower-middle, 0% by mid-height) so white text is readable,
- bottom-left (padding 16/12/14/12): game name in Nunito Black 22 white,
  tagline in Nunito Bold 14 white, then a record pill (ink #2B2140 at 35%,
  padding 10x4, fully rounded) with a 14 px white trophy icon and
  "Rekor 2.480" in Nunito ExtraBold 12 white,
- bottom-right: a 42 px white play circle with 2 px ink outline and a play
  triangle in the game's color.
Cards in this order and copy:
1) "2048" — "Kaydır, birleştir, 2048'e ulaş" — "Rekor 2.480"
2) "Hızlı Matematik" — "10 saniyede doğru cevap" — "Rekor 1.250"
3) "İngilizce Kelime" — "Kelime hazneni test et" — "Rekor 230"
4) "Kuş Oyunu" — "Doğru yemi yakala"
5) "Uzaylı Avı" — "Reflekslerini konuştur"
Also make an empty-state variant: summary "0" and "0/5", and every record
pill reads "Henüz oynanmadı" with a sparkle icon instead of the trophy.
Show one card in pressed state (scale 0.97).
```

### 2.1 Oyun detay alt sayfası (karta dokununca) — *Rozerin*

```
[ORTAK STİL BLOĞU]
Bottom sheet over the home screen dimmed with black 50%. Sheet is the
surface color, top corners radius 32, gray drag handle (40x5, radius 3).
Content padding 20 left/right. Header row: a 64 px rounded-square tile
(radius 16) in the game's gradient with a white 34 px glyph, 16 px gap, then
the game name in Headline/Small and below it "Rekor 1.250 · 9 kez oynandı"
in Body/Medium secondary text.
24 px gap. Section title "Nasıl oynanır?" (Title/Medium Bold), 12 px gap,
then 4 numbered rule rows (10 px apart): a 24 px circle filled with the
game's main color at 15% holding the number (12 px Black) in the game's
main color, 12 px gap, then the rule in Body/Large.
24 px gap. Bottom: a full-width button (height 56, radius 16) with a
left-to-right gradient of the game colors, a white play icon and "Oyna" in
Title/Medium ExtraBold white.
Make 3 variants:
(a) "Hızlı Matematik", red. Rules:
 "Her soruda dört şıktan doğru sonucu seç; zor seviyede bölme de var."
 "Her soru için 10 saniyen var; ne kadar hızlıysan o kadar puan."
 "Yanlış cevap ya da süre dolması bir can götürür; 3 canın var."
 "Art arda doğrular x2, x3 puan çarpanı kazandırır."
 Then section "Zorluk" with outlined choice chips "Kolay", "Orta"
 (selected: #E11D48 at 20% fill + check icon), "Zor", and the caption
 "Toplama, çıkarma, çarpma · iki basamaklı sayılar".
(b) "İngilizce Kelime", blue. Rules:
 "Türkçe kelimenin İngilizce karşılığını dört şıktan bul."
 "Her soru için 12 saniyen var; oyun 10 sorudan oluşur."
 "Art arda doğrular x2, x3 puan çarpanı kazandırır."
 "Oyun sonunda yanlış yaptığın kelimeleri tekrar edebilirsin."
 Then section "Kategori" with one horizontally scrolling row of chips
 "Karışık" (selected, #2563EB at 20% + check icon), "Hayvanlar", "Renkler",
 "Fiiller", "Nesneler", "Yiyecekler"; the row runs off the right edge.
(c) "2048", orange-yellow, header "Henüz oynanmadı". Rules:
 "Ekranı kaydırarak tüm taşları o yöne it."
 "Aynı sayılar çarpışınca birleşir ve değeri ikiye katlanır."
 "Her birleşmede oluşan taşın değeri kadar puan kazanırsın."
 "Boş hücre ve birleşecek komşu kalmayınca oyun biter."
```

## 3. 2048 — *Alperen*

```
[ORTAK STİL BLOĞU]
In-game screen for the number-merging puzzle "2048" (original visual style,
warm amber tiles, not a copy of any existing game).
Background #F4F5FB (dark: #0E0F1F). Top bar: centered title "2048"
(Title/Large), right an undo icon (gray when disabled) and a pause icon.
Below: two equal white score cards side by side (radius 24, no outline):
caption "SKOR" / "REKOR" in secondary text with wide letter spacing,
value under it in Headline Black: "1.024" and "2.480".
Center: a square 4x4 board, board fill #E9EBF5 (dark: #262842), radius 24,
cell gap ~10 px, empty cells are a lighter rounded square (radius 16).
Tiles: rounded squares (radius 16), number in Nunito Black, colors:
2 #FFF4D6, 4 #FFE7A8, 8 #FFD166, 16 #FFB547, 32 #FF9A3C, 64 #FF7A1A,
128 #F25C05, 256 #E5484D, 512 #D6336C, 1024 #B4308F, 2048 #7C3AED,
above 2048 #4C1D95. Text #5A3A00 on 2–8, white from 16 up; 2048 tile has
a soft purple glow. Show a realistic mid-game board with about 11 tiles and
a "+16" score label floating up from the SKOR card.
Below the board: a mascot row: [IMAGE: chick mascot] (~110 px) on the left
and a speech bubble on the right (paper fill, ink outline, hard offset
shadow, tail pointing to the chick) with "Taşları kaydırmak için ekranı
sürükle".
Make 2 more frames of the same screen with only the bubble changed:
(b) big tile reached: happy chick, bubble "512! Süpersin!";
(c) no moves left: sad chick, bubble "Hamle kalmadı".
```

## 4. İngilizce Kelime — *Alperen*

```
[ORTAK STİL BLOĞU]
In-game screen for "İngilizce Kelime", blue theme #4FACFE → #2563EB.
Background #F4F5FB (dark: #0E0F1F). Top bar: centered title
"İngilizce Kelime" (Title/Large), pause icon on the right.
Row: "Soru 4 / 10" (Title/Medium) on the left; on the right a combo chip
"🔥 x2" (warning #F59E0B at 15% fill, orange text) and a score chip
"SKOR 140" (blue at 15% fill, blue text), both pills.
Under it a segmented progress of 10 short rounded bars: 2 green, 1 red,
current one blue, the rest surface-alt. Under that a thin full-width time
bar (12 s) in blue that turns red as it runs out (show ~75% left).
Question card: full width, radius 32, blue diagonal gradient. Inside,
centered: a square word picture [IMAGE: word picture] ~140 px, slightly
rotated (-3°), with paper fill, ink outline and hard ink offset shadow;
below it the Turkish word "kelebek" in Display Black white, then a white
20% pill with the category "Hayvanlar".
Below: 4 answer tiles in a 2x2 grid, white surface, radius 16, each word
centered in Headline/Small: "butterfly", "bee", "owl", "ant".
Make 3 frames:
(a) waiting for an answer;
(b) correct: "butterfly" turns #22C55E with white text and a check icon,
    a "+20" floats up from the card, the other tiles get gray text;
(c) wrong: "bee" turns #EF4444 with white text, the right answer
    "butterfly" stays white with a 2 px green border and green text, a red
    segment is added to the progress, the combo chip disappears.
Also make the end-of-game review list titled "Tekrar et": rows with a small
word picture, the Turkish word and its English answer in green.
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

## 8. Ortak katmanlar

### 8.1 Geri sayım — *Alperen*

```
[ORTAK STİL BLOĞU]
Countdown overlay on top of a dimmed (60% #0E0F1F) blurred game screen.
Huge centered number in Nunito Black 160 px white with a soft glow ring in
the current game's color. Make 4 frames: "3", "2", "1", "Başla!".
Each frame shows a scale-from-1.4-to-1.0 + fade animation hint.
```

### 8.2 Duraklatma penceresi — *Rozerin*

```
[ORTAK STİL BLOĞU]
Pause dialog centered over the game screen, which is dimmed with black 54%
(use a 2048 game screen with tiles as the background). Card: surface color,
radius 32, width ~280, padding 24, contents centered, 12 px gaps.
Top: a 64 px circle filled with the game's gradient holding a white 36 px
pause icon. Title "Oyun Duraklatıldı" (Headline/Small), then "Skorun: 1.024"
in Title/Medium, secondary text color.
Buttons, full width, stacked:
- filled button (height 56, radius 16) in the game's main color #FF7A1A with
  a play icon and "Devam Et" in white;
- outlined button (1 px gray outline, radius 16) with a replay icon and
  "Yeniden Başlat" in brand purple #6C4CF1;
- text button "Ana Menüye Dön" in error red #EF4444.
Make a second variant where a small caption in secondary text appears under
the score: "Uygulama arka plana alındığı için oyun durduruldu."
Make a third variant for "Hızlı Matematik" (red: gradient #FF6B6B→#E11D48,
filled button #E11D48) to show the dialog takes the game's color.
```

### 8.3 Oyun sonu ekranı — *Rozerin*

```
[ORTAK STİL BLOĞU]
Full-screen game over page, background #F4F5FB (dark: #0E0F1F), contents
centered, 16 px gaps. Two variants for "Hızlı Matematik" (main color
#E11D48):
(A) New record: colorful confetti strips falling from the top center
(game colors + #FFC233 + brand purple). A 120 px circle with gradient
#FFE08A → #FFC233, a soft #FFC233 glow (blur 32, y 8) and a white trophy
icon. Title "Yeni Rekor! 🎉" (Headline/Medium). Score "1.480" in Nunito
Black 64, color #FFC233. Caption "Eski rekor: 1.250" in Title/Medium
secondary text.
(B) Normal: same layout without confetti; the 120 px circle uses the game
gradient #FF6B6B → #E11D48 with the game's white glyph (calculator); title
"Oyun Bitti"; score "860" in Nunito Black 64, color #E11D48; caption
"Rekor: 1.480".
Under the caption, a row of 3 equal stat cards, 12 px apart (surface,
radius 16, padding 12x8, centered): a 20 px icon in the game's main color,
value in Title/Large Black and a label in secondary text: check-circle icon
"23/26" / "Doğru", flame icon "9" / "En uzun seri", timer icon "3,4 sn" /
"Ort. süre".
Bottom, pinned: a full-width filled button (height 56, radius 16) in the
game's main color with a replay icon and "Tekrar Oyna", then a full-width
outlined button with a home icon and "Ana Menü" in brand purple.
Also make a variant (C) for the first ever game: like (A) but the caption is
"İlk rekorun!".
```

### 8.4 Ayarlar alt sayfası — *Rozerin*

```
[ORTAK STİL BLOĞU]
Settings bottom sheet over the home screen dimmed with black 50%. Surface
color, top corners radius 32, drag handle, content padding 8 left/right.
Title "Ayarlar" (Headline/Small), 16 px from the left.
Then Material 3 list rows (56–72 px tall, 16 px inner padding, 24 px
leading icons in secondary text color):
1) Row with palette icon and title "Tema" (Body/Large). Under it a
   full-width 3-part outlined segmented button (height 40, fully rounded):
   "Sistem" (auto-brightness icon), "Açık" (sun icon), "Koyu" (moon icon);
   the selected segment has a light lavender fill and a check mark instead
   of its icon.
2) Switch row: vibration icon, title "Titreşim", subtitle "Oyunlarda
   dokunsal geri bildirim" (Body/Medium, secondary), switch on the right
   (on = brand #6C4CF1).
3) Row with a restart icon and the title "Skorları Sıfırla", both in error
   red #EF4444, title Bold.
12 px gap, then a centered footer in Body/Small secondary text:
"PlaySmart v1.0.0 · Rozerin Deveci & Bekir Alperen Aygün".
Also make 2 extra frames:
(a) confirmation dialog (radius 32, surface color) with a warning icon on
top, title "Skorları sıfırla", body "Tüm skorlar silinecek. Emin misin?",
actions on the right: text button "Vazgeç" (brand purple) and filled button
"Sıfırla" (error red, height 44);
(b) the sheet closed, home screen with a dark snackbar at the bottom:
"Tüm skorlar sıfırlandı."
```

## Kontrol listesi (Figma dosyası teslim öncesi)

- [ ] Tüm renkler Color Style, tüm yazılar Text Style olarak tanımlı
- [ ] Her ekranın açık + koyu varyasyonu var
- [ ] Butonlar, kartlar, kalpler, combo rozeti, şıklar **Component** (varyantlarıyla)
- [ ] Ekranlar Prototype modunda birbirine bağlı (menü → detay → geri sayım → oyun → oyun sonu)
- [ ] Figma paylaşım linki (görüntüleme) rapora eklendi (§4.4)
- [ ] Ekranlar `docs/rapor/img/figma/` altına PNG olarak aktarıldı
