"""Dönem sonu raporunu HTML kaynağından PDF'e derler.

Kaynak: docs/rapor/rapor.html (+ rapor.css, img/, ../screenshots/)
Çıktı:  docs/PlaySmart_Proje_Raporu.pdf

Adımlar:
1. Microsoft Edge (ya da Chrome) başsız modda HTML'i A4 PDF'e basar.
2. PyMuPDF ile her başlığın hangi sayfada olduğu bulunur, içindekiler
   tablosuna sayfa numaraları yazılıp yeniden basılır (numaralar sabitlenene
   kadar, en fazla 3 tur).
3. Kapak dışındaki sayfalara alt bilgi ve sayfa numarası eklenir
   (kapak numarasız, içindekiler 1. sayfa); görseller 200 dpi JPEG'e
   sıkıştırılır.

Gereksinim: pip install pymupdf
Çalıştırma:  python tool/report/build_report.py
"""

import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

import pymupdf

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "docs" / "rapor" / "rapor.html"
OUT = ROOT / "docs" / "PlaySmart_Proje_Raporu.pdf"
FOOTER = "BMH309 Mobil Cihaz Programlama — PlaySmart Proje Raporu"
FONT = pathlib.Path(r"C:\Windows\Fonts\calibri.ttf")
BROWSERS = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    "msedge",
    "google-chrome",
    "chromium",
]


def browser() -> str:
    for candidate in BROWSERS:
        if pathlib.Path(candidate).exists() or shutil.which(candidate):
            return candidate
    sys.exit("Edge ya da Chrome bulunamadı.")


def print_pdf(html: pathlib.Path, pdf: pathlib.Path) -> None:
    """[html] dosyasını başsız tarayıcıyla [pdf] olarak basar."""
    with tempfile.TemporaryDirectory() as profile:
        subprocess.run(
            [
                browser(),
                "--headless",
                "--disable-gpu",
                "--no-pdf-header-footer",
                f"--user-data-dir={profile}",
                f"--print-to-pdf={pdf}",
                html.as_uri(),
            ],
            check=True,
            capture_output=True,
        )


def toc_entries(html: str) -> list[tuple[str, str]]:
    """İçindekilerdeki (kimlik, başlık metni) çiftleri."""
    return re.findall(r'<a href="#([\w-]+)">([^<]+)</a>', html)


def heading_pages(pdf: pathlib.Path, entries, first_body_page: int) -> dict:
    """Her başlığın 0 tabanlı sayfa dizinini bulur (kapak = 0)."""
    doc = pymupdf.open(pdf)
    pages = {}
    start = first_body_page
    for ref, title in entries:
        for index in range(start, doc.page_count):
            if doc[index].search_for(title):
                pages[ref] = index
                start = index  # başlıklar sırayla gelir
                break
        else:
            sys.exit(f"Başlık PDF'te bulunamadı: {title}")
    doc.close()
    return pages


def stamp_footer(pdf: pathlib.Path, out: pathlib.Path) -> None:
    doc = pymupdf.open(pdf)
    for index, page in enumerate(doc):
        if index == 0:
            continue  # kapak
        rect = page.rect
        y = rect.height - 1.25 * 72 / 2.54  # alttan 1,25 cm
        left, right = 2.2 * 72 / 2.54, rect.width - 2.2 * 72 / 2.54
        page.draw_line((left, y - 11), (right, y - 11), color=(0.75, 0.79, 0.86), width=0.6)
        kwargs = {"fontname": "calibri", "fontfile": str(FONT)} if FONT.exists() else {}
        page.insert_text((left, y), FOOTER, fontsize=8.5, color=(0.36, 0.39, 0.46), **kwargs)
        number = str(index)
        font = pymupdf.Font(fontfile=str(FONT)) if FONT.exists() else pymupdf.Font("helv")
        width = font.text_length(number, fontsize=9)
        page.insert_text((right - width, y), number, fontsize=9, color=(0.12, 0.22, 0.39), **kwargs)
    # Ekran görüntüleri tam çözünürlükte gömülür; baskı için 200 dpi yeterli.
    doc.rewrite_images(dpi_threshold=220, dpi_target=200, quality=82)
    doc.save(out, garbage=4, deflate=True)
    doc.close()


def main() -> None:
    html = SRC.read_text(encoding="utf-8")
    entries = toc_entries(html)
    build = SRC.with_name(".build.html")
    with tempfile.TemporaryDirectory() as tmp:
        raw = pathlib.Path(tmp) / "raw.pdf"
        pages: dict = {}
        try:
            for _ in range(3):
                filled = re.sub(
                    r'<span class="pg" data-ref="([\w-]+)"></span>',
                    lambda m: f'<span class="pg" data-ref="{m[1]}">{pages.get(m[1], "00")}</span>',
                    html,
                )
                build.write_text(filled, encoding="utf-8")
                print_pdf(build, raw)
                # Kapak 0, içindekiler 1; başlık araması gövdeden başlar.
                found = heading_pages(raw, entries, first_body_page=2)
                if found == pages:
                    break
                pages = found
        finally:
            build.unlink(missing_ok=True)
        stamp_footer(raw, OUT)
    count = pymupdf.open(OUT).page_count
    print(f"{OUT.relative_to(ROOT)}: {count} sayfa")


if __name__ == "__main__":
    main()
