# İllüstrasyonlar

Uygulamadaki elle çizim görünümlü görseller yerelde **Stable Diffusion** ile
üretildi; hiçbir görsel hazır bir stok kaynaktan alınmadı.

| Ayar | Değer |
|---|---|
| Arayüz | Automatic1111 web arayüzü, `--api` ile (`http://127.0.0.1:7860`) |
| Checkpoint | DreamShaper XL Lightning (Lykon) — huggingface.co/Lykon/dreamshaper-xl-lightning |
| LoRA | StoryBookRedmond SDXL, tetikleyici `KidsRedmAF` — civitai.com/models/132128 |
| Örnekleyici | DPM++ SDE, Karras, 7 adım, CFG 2 |

Ortak stil eki (her prompt'un sonuna):

> `<lora:StoryBookRedmond-KidsRedmAF:W> KidsRedmAF, kids book illustration, hand-drawn,
> colored pencil and watercolor texture, soft wobbly ink outlines, warm paper grain, cute,
> simple shapes, cheerful, high quality`

Karakter ve nesnelerde (sprite) buna ek olarak `single isolated sticker, centered, full body,
thick dark ink outline, on a plain pure white background` istenir; zemin sonra
[`cutout.py`](cutout.py) ile silinir (rembg, isnet-anime).

## Menü kartları — `assets/images/games/`

[`generate_illustrations.py`](generate_illustrations.py) ile yeniden üretilir (1344x768 → 960x548).

## Kuş Oyunu — `assets/images/bird/`

| Dosya | Yöntem | Tohum | Prompt (özet) |
|---|---|---|---|
| `sky_day.webp` | txt2img 768x1344 | 4001 | huge wide open pale blue sky, small fluffy clouds, very low horizon, thin strip of grass and daisies |
| `sky_night.webp` | txt2img 768x1344 | 4101 | deep navy night sky, twinkling stars, crescent moon, thin strip of dark grass |
| `bird_neutral.webp` | txt2img 1024² | 1100 | cute round chubby little green bird, front view, small wings, orange beak, big friendly eyes |
| `bird_happy.webp` | img2img (kaynak: neutral), güç 0.72 | 3150 | overjoyed laughing bird, wings raised up high |
| `bird_sad.webp` | img2img (kaynak: neutral + elle çizilmiş eğik kaş ve gözyaşı), güç 0.4 | 3801 | sad crying bird with sad eyebrows and blue tears |
| `worm.webp` | img2img (kaynak: elle çizilmiş pembe S eğrisi), güç 0.62, LoRA 0.6 | 3503 | cute pink earthworm wiggling, two little eyes |
| `seed.webp` | img2img (kaynak: üç çizgili oval), güç 0.75, LoRA 0.6 | 3903 | three sunflower seeds, dark grey and cream striped shells |
| `fruit.webp` | txt2img 1024² | 1400 | shiny red apple with a green leaf |
| `stone.webp` | txt2img 1024², LoRA 0.6 | 5002 | die-cut sticker of one small grey cartoon rock pebble |
| `trash.webp` | txt2img 1024², LoRA 0.6 | 5200 | die-cut sticker of a tied garbage bag, fish bone sticking out |

Kuş ve nesneler 384/256 piksele küçültülür. Sahne her karede yeniden çizildiği
için görseller `BirdSprites` ile bir kez çözülüp tuvale basılır; yüklenene kadar
(ve widget testlerinde) vektörel çizim kullanılır.

## Uzaylı Avı — `assets/images/alien/`

| Dosya | Tohum | Prompt (özet) |
|---|---|---|
| `space.webp` | 4600 | deep space, indigo and purple sky, watercolor nebula, tiny stars, empty, no characters |
| `blob.webp` | 4303 | cute friendly green blob alien, round jelly body, tiny arms, smiling (LoRA 0.8) |
| `antenna.webp` | 4402 | cute friendly purple alien with two antennae, two big eyes, waving (LoRA 0.8) |
| `golden.webp` | 4503 | cute shiny golden yellow alien with one antenna and sparkles (LoRA 0.8) |

## Notlar

- Aynı ayar ve tohumla neredeyse aynı görsel elde edilir; SDE örnekleyicisi
  nedeniyle piksel düzeyinde küçük farklar olabilir. Toplu üretimde (batch)
  n. görselin tohumu `tohum + n`'dir; tablodaki tohumlar seçilen görselinkidir.
- LoRA her nesneye yüz ve bacak ekleme eğilimindedir; solucan ve tohum gibi
  basit nesnelerde kaba bir taslaktan img2img daha iyi sonuç verir.
- Prompt'ta yazı/marka istenmez; SD bozuk harf ve logo üretir.

## Maskotlar — `assets/images/mascot/`

Hızlı Matematik'te gözlüklü baykuş, 2048'de civciv soruya/hamleye göre ifade
değiştirir (`lib/widgets/mascot.dart`). Kuştaki yöntemle: önce normal ifade
txt2img (1024², sticker), sonra mutlu/üzgün ifadeler normal görselin üzerine
elle çizilmiş kapalı göz yayları + açık ağız ya da kaş + gözyaşı taslağından
img2img (güç 0.4). Üç ifade ortak bir kutuya kırpılır ki geçişte boyut zıplamasın.

| Dosya | Yöntem | Tohum | Prompt (özet) |
|---|---|---|---|
| `owl_neutral.webp` | txt2img 1024² | 6101 | cute round chubby little brown owl with big round glasses, orange beak and feet |
| `owl_happy.webp` | img2img taslak, güç 0.4 | 6802 | overjoyed laughing owl, happy closed eyes, open smiling beak |
| `owl_sad.webp` | img2img taslak, güç 0.4 | 6801 | sad crying owl, sad eyebrows, blue tears |
| `chick_neutral.webp` | txt2img 1024² | 7100 | cute round fluffy little yellow baby chick, small orange beak, tiny wings |
| `chick_happy.webp` | img2img taslak, güç 0.42 | 6701 | overjoyed laughing chick, happy closed eyes, open smiling beak |
| `chick_sad.webp` | img2img taslak, güç 0.42 | 6700 | sad crying chick, sad eyebrows, blue tears |

## İngilizce Kelime — `assets/images/words/`

125 kelimenin her biri için bir görsel; prompt ve tohumlar
[`word_prompts.py`](word_prompts.py) içinde. Her kelime için 3–4 aday üretilip
elle seçildi; bozuk nesne (kırık makas, fazla parmak), anlamsız yazı ya da
marka/logo içeren adaylar elendi. Renkler kategorisi
[`tint_colors.py`](tint_colors.py) ile tek bir boya lekesinden birebir renge
boyandı.
