#!/usr/bin/env python3
"""Generate every brand asset from Assets/Photos/logo.png.

Run from the project root:  python3 tool/generate_brand_assets.py
Then:                       dart run flutter_launcher_icons

Outputs
  assets/brand/emblem_white.png      in-app logo (white, transparent; tinted in Flutter)
  assets/icon/icon.png               legacy launcher icon (shield on black)
  assets/icon/foreground.png         adaptive icon foreground (inside 66% safe zone)
  assets/icon/monochrome.png         Android 13+ themed icon layer
  store/play_icon_512.png            Play Store icon (full logo with wordmark)
  android/.../drawable-*dpi/ic_stat_news.png   status-bar notification icon
  android/.../drawable-*dpi/launch_logo.png    splash logo
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "Assets/Photos/logo.png"
RES = ROOT / "android/app/src/main/res"
BLACK = (0, 0, 0, 255)


def white_matte(img: Image.Image) -> Image.Image:
    """White-on-black artwork → white shapes with alpha from luminance.
    Keeps anti-aliased edges smooth instead of a hard threshold."""
    lum = img.convert("L").point(lambda v: 0 if v < 12 else min(255, int((v - 12) * 255 / 230)))
    out = Image.new("RGBA", img.size, (255, 255, 255, 0))
    out.putalpha(lum)
    return out


def fit(img: Image.Image, box_w: int, box_h: int) -> Image.Image:
    s = min(box_w / img.width, box_h / img.height)
    return img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)


def centered(canvas: Image.Image, art: Image.Image, dy: int = 0) -> Image.Image:
    canvas.alpha_composite(art, ((canvas.width - art.width) // 2, (canvas.height - art.height) // 2 + dy))
    return canvas


def main() -> None:
    logo = Image.open(SRC).convert("RGB")
    matte = white_matte(logo)
    full = matte.crop(matte.getbbox())  # shield + wordmark

    # Shield only: the row band above the wordmark gap.
    gray = logo.convert("L")
    rows = [y for y in range(gray.height) if gray.crop((0, y, gray.width, y + 1)).getextrema()[1] > 128]
    top, bottom, prev = rows[0], rows[0], rows[0]
    for y in rows[1:]:
        if y > prev + 8:
            break
        bottom = prev = y
    shield = matte.crop((0, top, matte.width, bottom + 1))
    shield = shield.crop(shield.getbbox())

    (ROOT / "assets/brand").mkdir(parents=True, exist_ok=True)
    (ROOT / "assets/icon").mkdir(parents=True, exist_ok=True)
    (ROOT / "store").mkdir(exist_ok=True)

    fit(shield, 512, 512).save(ROOT / "assets/brand/emblem_white.png")

    # Legacy launcher icon: shield on black, ~54% height (space top/bottom).
    centered(Image.new("RGBA", (1024, 1024), BLACK), fit(shield, 1024, 550)).save(ROOT / "assets/icon/icon.png")

    # Adaptive layers: flutter_launcher_icons insets them by 16% per side, so the
    # box is ~68% of the icon (≈ the 66% safe circle). 85% of that box keeps the
    # tall shield's corners inside the circle on every launcher mask shape.
    # 72% leaves clear breathing room above and below the shield.
    fg = centered(Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)), fit(shield, 1024, 740))
    fg.save(ROOT / "assets/icon/foreground.png")
    fg.save(ROOT / "assets/icon/monochrome.png")

    # Play Store icon: full logo (wordmark legible at 512px), full-bleed black.
    centered(Image.new("RGBA", (512, 512), BLACK), fit(full, 330, 330)).convert("RGB").save(
        ROOT / "store/play_icon_512.png"
    )

    # Notification icon: 24dp with 2dp padding, white silhouette.
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, scale in densities.items():
        d = RES / f"drawable-{name}"
        d.mkdir(exist_ok=True)
        size, pad = round(24 * scale), round(2 * scale)
        centered(Image.new("RGBA", (size, size), (0, 0, 0, 0)), fit(shield, size - 2 * pad, size - 2 * pad)).save(
            d / "ic_stat_news.png"
        )
        # Splash logo: 96dp tall.
        fit(shield, round(96 * scale), round(96 * scale)).save(d / "launch_logo.png")

    print("Brand assets generated.")


if __name__ == "__main__":
    main()
