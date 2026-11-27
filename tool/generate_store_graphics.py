#!/usr/bin/env python3
"""Compose Play Store graphics from raw device screenshots.

Usage (from project root):
  python3 tool/generate_store_graphics.py <dir-with-raw-screenshots>

Expects st1_home.png … st6_dark.png in that directory (raw adb screencaps).
Writes:
  store/feature_graphic_1024x500.png   Play "feature graphic" (banner)
  store/screenshots/01_….png           1080×1920 phone screenshots (9:16)

Bangla text needs Pillow built with libraqm (complex script shaping).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, features

ROOT = Path(__file__).resolve().parent.parent
BN_BOLD = "/usr/share/fonts/truetype/noto/NotoSansBengali-Bold.ttf"
BN_REG = "/usr/share/fonts/truetype/noto/NotoSansBengali-Regular.ttf"
# Note: Noto Sans Bengali has no "•" (U+2022) glyph; use commas in Bangla text.
LATIN_BOLD = str(ROOT / "Assets/Fonts/Poppins-Bold.ttf")
EMBLEM = ROOT / "assets/brand/emblem_white.png"

BG = (0, 0, 0)
WHITE = (255, 255, 255)
SOFT = (160, 160, 168)
FRAME = (42, 42, 47)

SHOTS = [
    ("st1_home", "সব বাংলা খবর, এক জায়গায়", "১৪টি জনপ্রিয় সংবাদ মাধ্যম"),
    ("st2_article", "পড়ুন অথবা শুনুন", "পরিষ্কার রিডার, খবর পড়ে শোনানোর সুবিধা"),
    ("st3_explore", "বিভাগ অনুযায়ী খবর", "জাতীয়, খেলা, বিনোদন, প্রযুক্তি এবং আরও"),
    ("st4_following", "পছন্দের মাধ্যম ফলো করুন", "শুধু আপনার বাছাই করা খবর"),
    ("st5_notifications", "নতুন খবরের নোটিফিকেশন", "ফলো করা মাধ্যমের খবর সবার আগে"),
    ("st6_dark", "ডার্ক মোড", "রাতে চোখের আরামে পড়ুন"),
]


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size, layout_engine=ImageFont.Layout.RAQM)


def rounded(img: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.width - 1, img.height - 1), radius, fill=255)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def phone(shot: Image.Image, height: int) -> Image.Image:
    """Screenshot in a thin dark bezel with rounded corners."""
    w = round(shot.width * height / shot.height)
    screen = rounded(shot.convert("RGB").resize((w, height), Image.LANCZOS), radius=int(w * 0.075))
    bezel = 10
    frame = Image.new("RGBA", (w + 2 * bezel, height + 2 * bezel), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        (0, 0, frame.width - 1, frame.height - 1), int(w * 0.075) + bezel, fill=FRAME
    )
    frame.alpha_composite(screen, (bezel, bezel))
    return frame


def centered_text(d: ImageDraw.ImageDraw, cx: int, y: int, text: str, f, fill) -> int:
    l, t, r, b = d.textbbox((0, 0), text, font=f)
    d.text((cx - (r - l) / 2 - l, y - t), text, font=f, fill=fill)
    return y + (b - t)


def store_screenshot(raw: Path, title: str, subtitle: str, out: Path) -> None:
    W, H = 1080, 1920
    c = Image.new("RGBA", (W, H), BG + (255,))
    d = ImageDraw.Draw(c)
    y = centered_text(d, W // 2, 120, title, font(BN_BOLD, 66), WHITE)
    centered_text(d, W // 2, y + 36, subtitle, font(BN_REG, 36), SOFT)
    # Phone starts right under the caption and bleeds off the bottom edge.
    ph = phone(Image.open(raw), 1600)
    c.alpha_composite(ph, ((W - ph.width) // 2, 370))
    c.convert("RGB").save(out, optimize=True)


def feature_graphic(home: Path, out: Path) -> None:
    W, H = 1024, 500
    c = Image.new("RGBA", (W, H), BG + (255,))
    d = ImageDraw.Draw(c)

    emblem = Image.open(EMBLEM)
    eh = 250
    emblem = emblem.resize((round(emblem.width * eh / emblem.height), eh), Image.LANCZOS)
    c.alpha_composite(emblem, (70, (H - eh) // 2))

    x = 70 + emblem.width + 50
    d.text((x, 118), "NewsFlutt", font=font(LATIN_BOLD, 74), fill=WHITE)
    d.text((x, 222), "বাংলা খবর, এক জায়গায়", font=font(BN_BOLD, 40), fill=WHITE)
    d.text((x, 290), "১৪টি সংবাদ মাধ্যম, নোটিফিকেশন", font=font(BN_REG, 26), fill=SOFT)
    d.text((x, 330), "অফলাইন পড়া, ডার্ক মোড", font=font(BN_REG, 26), fill=SOFT)

    ph = phone(Image.open(home), 520)
    c.alpha_composite(ph, (W - ph.width - 40, 60))  # bleeds off the bottom edge
    c.convert("RGB").save(out, optimize=True)


def main() -> None:
    if not features.check("raqm"):
        sys.exit("Pillow lacks libraqm: Bangla text would render incorrectly.")
    raw_dir = Path(sys.argv[1])
    shots_out = ROOT / "store/screenshots"
    shots_out.mkdir(parents=True, exist_ok=True)
    for i, (name, title, sub) in enumerate(SHOTS, start=1):
        store_screenshot(raw_dir / f"{name}.png", title, sub, shots_out / f"{i:02d}_{name[4:]}.png")
    feature_graphic(raw_dir / "st1_home.png", ROOT / "store/feature_graphic_1024x500.png")
    print("Store graphics generated.")


if __name__ == "__main__":
    main()
