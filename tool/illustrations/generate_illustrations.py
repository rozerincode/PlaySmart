"""Menü kartlarının illüstrasyonlarını yeniden üretir.

Görseller yerelde Stable Diffusion (Automatic1111 web arayüzü, `--api` ile)
kullanılarak üretilmiştir:

- Checkpoint: DreamShaper XL Lightning (Lykon) — huggingface.co/Lykon/dreamshaper-xl-lightning
- LoRA: StoryBookRedmond SDXL (artificialguybr) — civitai.com/models/132128

Çalıştırma (web arayüzü 127.0.0.1:7860'ta açıkken):
    python tool/illustrations/generate_illustrations.py

Çıktılar `assets/images/games/<anahtar>.webp` olarak yazılır (960x548, WebP).
Aynı checkpoint, LoRA ve tohumla neredeyse aynı görseller elde edilir; SDE
örnekleyicisi nedeniyle piksel düzeyinde küçük farklar olabilir.
"""

import base64
import io
import json
import pathlib
import urllib.request

from PIL import Image

API = "http://127.0.0.1:7860/sdapi/v1/txt2img"
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "images" / "games"

STYLE = (
    "<lora:StoryBookRedmond-KidsRedmAF:0.9> KidsRedmAF, kids book illustration, "
    "hand-drawn, colored pencil and watercolor texture, soft wobbly ink outlines, "
    "warm paper grain, cute, simple shapes, cheerful, high quality"
)
NEGATIVE = (
    "photo, realistic, 3d render, cgi, glossy, vector, flat design, gradient mesh, "
    "text, letters, words, watermark, signature, logo, frame, border, blurry, "
    "deformed, extra limbs, ugly, dark, scary"
)

# Oyun anahtarı (GameId.key) -> (tohum, sahne).
SCENES = {
    "2048": (
        310,
        "cartoon drawing of a cute smiling square puzzle board with sixteen rounded "
        "tiles in yellow and orange, the board has a happy face, two tiles jumping "
        "with little motion lines and sparkles, sitting on a sunny meadow, warm "
        "golden yellow background, doodle style, on the right side",
    ),
    "math": (
        411,
        "cartoon drawing of a cute smiling little chalkboard character with tiny "
        "arms and legs, holding a piece of chalk, a cheerful red apple and a pencil "
        "friend next to it, plus minus and multiply symbols floating around, warm "
        "coral red background, doodle style, on the right side",
    ),
    "english": (
        512,
        "cartoon drawing of cute colorful toy cubes stacked in a small tower on the "
        "right side, plain cubes with simple stars and hearts painted on them, an "
        "open storybook, a small blue butterfly, soft sky blue background, doodle "
        "style",
    ),
    "bird": (
        100,
        "a cute round little green bird hopping on a grassy hill on the right side, "
        "a pink worm and seeds on the grass, soft pale blue sky with fluffy clouds, "
        "plenty of empty sky on the left side",
    ),
    "alien": (
        201,
        "two cute friendly cartoon aliens on the right side, one green one-eyed blob "
        "alien and one purple alien with antennae, waving happily, small ringed "
        "planet and stars, deep purple night sky outer space, plenty of empty space "
        "on the left side",
    ),
}


def generate(seed: int, scene: str) -> Image.Image:
    """[seed] tohumuyla [scene] sahnesini stil tarifiyle birlikte üretir.

    Asıl görseller toplu üretimden seçildi; tekli üretim (batch_size=1) aynı
    tohumla gözle ayırt edilemeyecek kadar yakın sonuç verir.
    """
    payload = {
        "prompt": f"{scene}, {STYLE}",
        "negative_prompt": NEGATIVE,
        "sampler_name": "DPM++ SDE",
        "scheduler": "karras",
        "steps": 7,
        "cfg_scale": 2,
        "width": 1344,
        "height": 768,
        "seed": seed,
        "batch_size": 1,
        "override_settings": {"sd_model_checkpoint": "DreamShaperXL_Lightning"},
    }
    request = urllib.request.Request(
        API,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=600) as response:
        data = json.load(response)["images"][0]
    return Image.open(io.BytesIO(base64.b64decode(data))).convert("RGB")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for key, (seed, scene) in SCENES.items():
        image = generate(seed, scene).resize((960, 548), Image.LANCZOS)
        path = OUT / f"{key}.webp"
        image.save(path, "WEBP", quality=82, method=6)
        print(path)


if __name__ == "__main__":
    main()
