"""Renkler kategorisinin görsellerini tek bir boya lekesi çiziminden üretir.

SD renk tonlarını (bej, haki, fildişi...) güvenilir tutturamadığı için leke bir
kez çizdirilir (txt2img 768x768, tohum 9201: "a cute smiling blob of pale grey
paint with a small paintbrush lying next to it", stil README'deki gibi), sonra
mürekkep çizginin içindeki açık, doygunluğu düşük boya alanı her renge boyanır;
gölge ve kâğıt dokusu korunur. Çıktılar word_prompts.py'deki gibi kırpılıp WebP
yapılır.

    python tool/illustrations/tint_colors.py leke.png hedef_dizin
"""

import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
COLORS = {"red":"D7263D","blue":"1E6FD9","green":"2E9E44","yellow":"F7CB15","black":"262626","white":"FFFFFF",
 "purple":"7B3FA0","pink":"F48FB1","brown":"8B5A2B","gray":"8E8E8E","gold":"D4A017","silver":"BFC3CC","navy":"1B2A5C",
 "beige":"E3CFA6","turquoise":"2EC4B6","maroon":"7A1F2B","cream":"FFF1C9","lilac":"C8A2D8","ivory":"FFFCEB","khaki":"B3A26A",
 "violet":"8F3FD1","scarlet":"FF2B12","amber":"FFB000","orange":"F57C00","fuchsia":"E0218A"}
src = Image.open(sys.argv[1]).convert("RGB")
a = np.asarray(src, dtype=float) / 255
# Mürekkep çizginin içinde kalan bölgeler: kenara değen açık bölgeler kâğıttır.
light = (a @ np.array([0.299, 0.587, 0.114])) > 0.45
labels, n = ndimage.label(ndimage.binary_opening(light, iterations=1))
border = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]])))
mask = (~np.isin(labels, list(border)) & (labels > 0)).astype(float)
mask = ndimage.binary_dilation(mask, iterations=2).astype(float)
mx, mn = a.max(2), a.min(2)
sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
lum = a @ np.array([0.299, 0.587, 0.114])
# Boya: maske içinde, doygunluğu düşük ve açık tonlu pikseller (fırça, yanak, mürekkep hariç).
w = mask * np.clip((0.28 - sat) / 0.1, 0, 1) * np.clip((lum - 0.14) / 0.14, 0, 1)
w = np.asarray(Image.fromarray((w * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), dtype=float)[..., None] / 255
ref = np.percentile(lum[w[..., 0] > 0.8], 85)
shade = np.clip(lum / ref, 0, 1.05)[..., None]
for name, hx in COLORS.items():
    t = np.array([int(hx[i:i + 2], 16) for i in (0, 2, 4)], dtype=float) / 255
    # Koyu renklerde gölge bilgisi kaybolmasın diye hafif açma.
    painted = np.clip(t * shade + (1 - shade) * 0.0, 0, 1)
    out = a * (1 - w) + painted * w
    Image.fromarray((out * 255).astype(np.uint8)).save(f"{sys.argv[2]}/{name}.png")
print("ok")
