"""Oyun içi görsellerin arka planını siler ve uygulamaya hazırlar.

Stable Diffusion beyaz/kâğıt zemin üzerinde "sticker" çizimler üretir; bu
betik zemini `rembg` (isnet-anime modeli) ile siler, kenardaki küçük kopuk
parçaları (ör. kâğıdın yanındaki kalem) atar, görseli sıkıca kırpar ve
WebP olarak kaydeder.

Uygulama paketi değildir; yalnızca görsel hazırlarken ayrı bir sanal ortamda
çalıştırılır:
    python -m venv .venv-rembg
    .venv-rembg/Scripts/pip install "rembg[cpu]"
    .venv-rembg/Scripts/python tool/illustrations/cutout.py kaynak.png hedef.webp 384
"""

import sys

import numpy as np
from PIL import Image
from rembg import new_session, remove
from scipy import ndimage


def cutout(src: str, dst: str, size: int) -> None:
    """[src] görselinin zeminini siler, en büyük kenarı [size] olacak şekilde kaydeder."""
    out = remove(
        Image.open(src).convert("RGB"),
        session=new_session("isnet-anime"),
        post_process_mask=True,
    )
    alpha = np.asarray(out.getchannel("A")).copy()
    alpha[alpha < 40] = 0
    labels, count = ndimage.label(alpha > 0)
    if count > 1:  # Yalnızca en büyük parça kalır.
        sizes = ndimage.sum(alpha > 0, labels, range(1, count + 1))
        alpha[labels != np.argmax(sizes) + 1] = 0
    out.putalpha(Image.fromarray(alpha))
    out = out.crop(out.getbbox())
    out.thumbnail((size, size), Image.LANCZOS)
    out.save(dst, "WEBP", quality=88, method=6)


if __name__ == "__main__":
    cutout(sys.argv[1], sys.argv[2], int(sys.argv[3]))
