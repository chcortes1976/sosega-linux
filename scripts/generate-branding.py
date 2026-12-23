#!/usr/bin/env python3
"""Generate crisp Bosque y Piedra PNG branding assets for SOSEGA Linux."""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


REPO_ROOT = Path(__file__).resolve().parent.parent
PIXMAPS_DIR = REPO_ROOT / "system_files/usr/share/pixmaps"
BG_DIR = REPO_ROOT / "system_files/usr/share/backgrounds/sosega"

# Bosque y Piedra palette
SLATE_DARK = (30, 34, 32)
SLATE_TOP = (24, 28, 26)
PAPER_LIGHT = (244, 241, 234)
PAPER_TOP = (248, 246, 240)
SAGE = (122, 154, 126)
SAGE_DEEP = (95, 127, 99)
SAGE_SOFT = (163, 191, 166)
SAND = (212, 163, 115)


def load_font(size: int, bold: bool = False) -> ImageFont.ImageFont:
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
        "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/dejavu/DejaVuSans.ttf",
    ]
    for path in candidates:
        if Path(path).is_file():
            return ImageFont.truetype(path, size=size)
    return ImageFont.load_default()


def draw_emblem(draw: ImageDraw.ImageDraw, cx: int, cy: int, scale: float, bg_badge: bool = True) -> None:
    if bg_badge:
        r = int(96 * scale)
        rad = int(42 * scale)
        draw.rounded_rectangle((cx - r, cy - r, cx + r, cy + r), radius=rad, fill=(*SLATE_DARK, 255))

    # Three balanced calm stones
    draw.ellipse((cx - int(56 * scale), cy + int(22 * scale), cx + int(56 * scale), cy + int(62 * scale)), fill=(*SAGE_DEEP, 255))
    draw.ellipse((cx - int(40 * scale), cy - int(6 * scale), cx + int(40 * scale), cy + int(28 * scale)), fill=(*SAGE, 255))
    draw.ellipse((cx - int(25 * scale), cy - int(32 * scale), cx + int(25 * scale), cy - int(6 * scale)), fill=(*SAND, 255))

    # Subtle sage leaves sprouting on top
    right_leaf = [
        (cx, cy - int(32 * scale)),
        (cx + int(10 * scale), cy - int(54 * scale)),
        (cx + int(34 * scale), cy - int(66 * scale)),
        (cx + int(26 * scale), cy - int(44 * scale)),
    ]
    left_leaf = [
        (cx, cy - int(32 * scale)),
        (cx - int(8 * scale), cy - int(48 * scale)),
        (cx - int(26 * scale), cy - int(54 * scale)),
        (cx - int(18 * scale), cy - int(38 * scale)),
    ]
    draw.polygon(right_leaf, fill=(*SAGE_SOFT, 255))
    draw.polygon(left_leaf, fill=(*SAGE, 255))


def make_wordmark(path: Path, text_color: tuple[int, int, int], subtitle_color: tuple[int, int, int], badge: bool) -> None:
    img = Image.new("RGBA", (1200, 300), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw_emblem(draw, cx=155, cy=150, scale=1.08, bg_badge=badge)

    title_font = load_font(104, bold=True)
    sub_font = load_font(34, bold=False)

    draw.text((300, 74), "SOSEGA", font=title_font, fill=(*text_color, 255))
    draw.text((306, 192), "LINUX 45  ·  CALMA ESTRUCTURADA", font=sub_font, fill=(*subtitle_color, 235))
    img.save(path, format="PNG")


def make_watermark(path: Path) -> None:
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw_emblem(draw, cx=128, cy=134, scale=1.18, bg_badge=False)
    img.save(path, format="PNG")


def lerp(a: int, b: int, t: float) -> int:
    return int(round(a + (b - a) * t))


def make_wallpaper(
    path: Path,
    top_rgb: tuple[int, int, int],
    bottom_rgb: tuple[int, int, int],
    glow_rgb: tuple[int, int, int],
    glow_strength: float,
    layers: list[tuple[float, float, float, tuple[int, int, int]]],
) -> None:
    width, height = 2560, 1440
    # Smooth vertical sky gradient built efficiently from 1px column then resized
    strip = Image.new("RGB", (1, height))
    sp = strip.load()
    for y in range(height):
        t = y / (height - 1)
        sp[0, y] = (
            lerp(top_rgb[0], bottom_rgb[0], t),
            lerp(top_rgb[1], bottom_rgb[1], t),
            lerp(top_rgb[2], bottom_rgb[2], t),
        )
    img = strip.resize((width, height), Image.Resampling.BILINEAR).convert("RGBA")

    # Subtle radial warm glow in upper-right quadrant (low dopamine, soothing)
    glow = Image.new("RGBA", (320, 180), (0, 0, 0, 0))
    gp = glow.load()
    gx, gy = 230.0, 50.0
    max_r = 140.0
    for y in range(180):
        for x in range(320):
            dist = math.hypot(x - gx, (y - gy) * 1.4)
            if dist < max_r:
                alpha = int(255 * glow_strength * ((1.0 - dist / max_r) ** 2))
                gp[x, y] = (*glow_rgb, alpha)
    glow_full = glow.resize((width, height), Image.Resampling.BICUBIC)
    img = Image.alpha_composite(img, glow_full)

    # Gentle layered rolling hills (Bosque y Piedra)
    overlay = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    for base_ratio, amp, phase, color in layers:
        pts: list[tuple[int, int]] = []
        base_y = height * base_ratio
        for x in range(0, width + 32, 32):
            nx = x / width
            wave = (
                math.sin(nx * math.pi * 2.0 + phase) * amp
                + math.sin(nx * math.pi * 4.2 + phase * 1.7) * (amp * 0.28)
            )
            pts.append((x, int(base_y + wave)))
        pts.extend([(width, height), (0, height)])
        draw.polygon(pts, fill=(*color, 255))

    img = Image.alpha_composite(img, overlay).convert("RGB")
    img.save(path, format="PNG", optimize=True)


def main() -> None:
    PIXMAPS_DIR.mkdir(parents=True, exist_ok=True)
    BG_DIR.mkdir(parents=True, exist_ok=True)

    # Light background -> dark text; Dark background -> light text
    make_wordmark(PIXMAPS_DIR / "sosega-logo-light.png", SLATE_DARK, SAGE_DEEP, badge=True)
    make_wordmark(PIXMAPS_DIR / "sosega-logo-dark.png", PAPER_LIGHT, SAGE_SOFT, badge=False)
    make_watermark(PIXMAPS_DIR / "sosega-watermark.png")

    make_wallpaper(
        BG_DIR / "sosega-bosque-dark.png",
        top_rgb=SLATE_TOP,
        bottom_rgb=(37, 43, 40),
        glow_rgb=SAND,
        glow_strength=0.14,
        layers=[
            (0.68, 42.0, 0.4, (42, 51, 46)),
            (0.75, 36.0, 1.8, (53, 66, 58)),
            (0.83, 28.0, 3.1, (70, 89, 76)),
            (0.91, 20.0, 4.7, (84, 110, 88)),
        ],
    )
    make_wallpaper(
        BG_DIR / "sosega-bosque-light.png",
        top_rgb=PAPER_TOP,
        bottom_rgb=(228, 223, 210),
        glow_rgb=SAND,
        glow_strength=0.16,
        layers=[
            (0.68, 42.0, 0.4, (220, 227, 220)),
            (0.75, 36.0, 1.8, (196, 209, 198)),
            (0.83, 28.0, 3.1, (156, 178, 159)),
            (0.91, 20.0, 4.7, (122, 154, 126)),
        ],
    )
    print("Generated SOSEGA Bosque y Piedra branding assets successfully.")


if __name__ == "__main__":
    main()
