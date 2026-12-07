# Figma ekranları — "PlaySmart — UI"

Rozerin'in Figma dosyasından 2x dışa aktarılmış ekranlar (780×1688, 390 px çerçeve).
Renk ve yazı stilleri `lib/theme/` içindeki değerlerden Tokens Studio ile alındı.

**Figma dosyası (görüntüleme linki):** https://www.figma.com/design/CeYWQUeJKZykJu2tSG5fIv/PlaySmart-UI

## Tamamlananlar (Rozerin)

| Ekran | Açık | Koyu / durum |
|---|---|---|
| Ana menü | [ana_menu](ana_menu.png) | [koyu](ana_menu_koyu.png) · [boş (hiç oynanmamış)](ana_menu_bos.png) · [kart basılı](ana_menu_basili.png) |
| "Nasıl oynanır?" detay paneli | [Matematik](detay_matematik.png) · [2048](detay_2048.png) · [İngilizce](detay_ingilizce.png) · [Kuş](detay_kus.png) · [Uzaylı](detay_uzayli.png) | [Matematik koyu](detay_matematik_koyu.png) |
| Ayarlar | [ayarlar](ayarlar.png) | [koyu](ayarlar_koyu.png) · [sıfırlama onayı](ayarlar_onay.png) · [sıfırlandı](ayarlar_sifirlandi.png) |

Metinler ve renkler koddaki ile karşılaştırıldı, eşleşiyor.

## Kalanlar (Alperen)

1. **Kart görselleri:** Ana menü kartlarındaki `[IMAGE: …]` yer tutucularına
   `assets/images/games/{2048,math,english,bird,alien}.webp` görsellerini koy
   (*Fill → Image*; WebP açılmazsa PNG'ye çevir). Kaynak notu:
   "Oyun illüstrasyonları: Bekir Alperen Aygün (yerel Stable Diffusion ile üretildi)".
2. **Duraklatma** ekranı: açık ve koyu (ölçüler aşağıda).
3. **Oyun sonu** ekranı: rekor (açık) ve koyu (ölçüler aşağıda).
4. *(İsteğe bağlı)* Zorluk/Kategori çipleri: Figma'da tam genişlik ve kalın çerçeveli.
   Uygulamada ise yazı genişliğinde `ChoiceChip`, ince gri çerçeveli; seçili olan oyun renginin
   %20 tonuyla dolu (`lib/widgets/game_detail_sheet.dart`). İstenirse Figma uygulamaya benzetilir.
5. Dışa aktarma: yeni ve değişen ekranlar PNG 2x, bu klasöre yukarıdaki dosya adlarıyla.
   (Görüntüleme linki Rozerin tarafından eklendi, yukarıda.)

---

## Duraklatma ve Oyun sonu ölçüleri (koddan)

Çerçeve 390 px; koddaki `sp()` ölçüleri 390'da birebir px. Font Nunito, yazı boyutları Material 3.
Örnek oyun Hızlı Matematik (kırmızı). Skorlar binlik ayraçla yazılır: `1.480`.

### Ortak renkler

| Ad | Açık | Koyu |
|---|---|---|
| Zemin (scaffold) | `#F4F5FB` | `#0E0F1F` |
| Yüzey (diyalog, kart) | `#FFFFFF` | `#1A1B30` |
| Ana metin | `#16172B` | `#F3F4FF` |
| İkincil metin | `#6B6F86` | `#A2A5C3` |
| Hata (kırmızı yazı) | `#EF4444` | `#EF4444` |
| Altın (accent) | `#FFC233` | `#FFC233` |
| Matematik gradyanı | `#FF6B6B → #E11D48` | aynı |

Butonlar (iki ekranda da aynı):
- **Dolu buton:** tam genişlik, yükseklik **56**, köşe **16**, oyun rengi `#E11D48` dolgu, beyaz yazı 16 / ExtraBold (800), solda ikon.
- **Çerçeveli buton:** tam genişlik, yükseklik **56**, köşe **16**, 1 px çerçeve (Material outline rengi), yazı 16 / 800, solda ikon.

---

### 1. Duraklatma — `lib/widgets/pause_dialog.dart`

Ortada duran bir **diyalog**. Arka plan, karartılmış oyun ekranıdır. Diyalog **yüzey renginde**, köşesi **32**.
Yukarıdan aşağı, hepsi ortalı:

1. **Daire ikon:** 64×64, Matematik gradyanı (sol üst → sağ alt). İçinde `pause_rounded`, beyaz, 36 px.
2. **Başlık:** "Oyun Duraklatıldı". Yazı stili Material 3 headlineSmall (24 px, Nunito).
3. **Skor:** "Skorun: 1.480". 16 px / Bold 700, ikincil metin rengi.
4. *(Sadece arka plan varyantında)* 12 px boşluk, ardından "Uygulama arka plana alındığı için oyun durduruldu." 14 px, ikincil renk, ortalı.
5. 24 px boşluk.
6. **Dolu buton:** ▶ `play_arrow_rounded` "Devam Et".
7. 12 px boşluk.
8. **Çerçeveli buton:** ⟳ `replay_rounded` "Yeniden Başlat".
9. 6 px boşluk.
10. **Yazı butonu:** "Ana Menüye Dön". Kırmızı `#EF4444`, ikon yok, çerçeve yok.

Varyantlar: **açık**, **koyu**. İstersen bir de *arka plan notlu* varyant ekleyebilirsin.

---

### 2. Oyun sonu — `lib/widgets/game_over_dialog.dart`

**Tam ekran** bir pencere. Zemin rengi scaffold rengidir (açıkta `#F4F5FB`, kâğıt rengi değil).
Kenar boşluğu **24**. İçerik dikeyde ortada, butonlar en altta sabit.

Yukarıdan aşağı, hepsi ortalı:

1. **Daire illüstrasyon:** 120×120.
   - *Rekor:* altın gradyan `#FFE08A → #FFC233` (sol üst → sağ alt). İçinde `emoji_events_rounded` (kupa), beyaz, 66 px.
     Gölge: altın %40 opaklık, blur 32, y = 8.
   - *Normal:* oyun gradyanı. İçinde oyunun ikonu, beyaz, 66 px. Gölge: oyun rengi %40, blur 32, y = 8.
2. 24 px boşluk.
3. **Başlık:** *Rekor:* "Yeni Rekor! 🎉" · *Normal:* "Oyun Bitti". 28 px / Black 900.
4. 8 px boşluk.
5. **Skor:** "1.480". **64 px / Black 900**.
   - *Rekor:* altın `#FFC233`.
   - *Normal:* oyun rengi `#E11D48`.
6. **Alt yazı:** 16 px / 700, ikincil renk.
   - *Rekor:* "Eski rekor: 1.250". İlk kez oynanıyorsa "İlk rekorun!".
   - *Normal:* "Rekor: 1.250".
7. 24 px boşluk.
8. **İstatistik kartları:** yan yana, eşit genişlikte, aralarında 12 px boşluk.
   - Her kart **yüzey rengi** dolgulu, köşe **16**, iç boşluk dikey 12 / yatay 8. Çerçeve ve gölge yok.
   - Kartın içinde alt alta:
     - ikon: oyun rengi, 20 px
     - değer: 22 px / 900, ana metin rengi
     - etiket: 12 px, ikincil renk, en fazla 2 satır
   - Matematik kartları:
     - `check_circle_rounded` · "12/14" · "Doğru"
     - `local_fire_department_rounded` · "7" · "En uzun seri"
     - `timer_rounded` · "3,2 sn" · "Ort. süre"
9. *(Matematik'te kartların altında 24 px sonra oyun özeti gelir. Figma'da istersen boş bırakabilirsin.)*
10. **Altta:** 16 px boşluk, sonra **dolu buton** ⟳ `replay_rounded` "Tekrar Oyna". 12 px boşluk, sonra **çerçeveli buton** `home_rounded` "Ana Menü".

**Konfeti** (sadece rekorda): en üst ortadan dört yöne patlar. Renkler: oyun gradyanı + `#FFC233` + `#6C4CF1` + `#22C55E`.
Figma'da birkaç küçük renkli dikdörtgen ve daire serpiştirmen yeterli.

Varyantlar (plandaki dosya adlarıyla):
- `oyun_sonu_rekor`: açık, rekor
- `oyun_sonu_koyu`: koyu. Normal ya da rekor olabilir, rekor daha gösterişli durur.
- İstersen bir de açık temada normal bitiş.

---

### Prototip okları

- Duraklatma → "Devam Et": diyaloğu kapat. "Ana Menüye Dön" → Ana menü.
- Oyun sonu → "Ana Menü" → Ana menü. "Tekrar Oyna" → oyun ekranı (oyun ekranları Figma'da yoksa ok gerekmez).
