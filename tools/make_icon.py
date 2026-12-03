#!/usr/bin/env python3
"""Generates the GuildEssentials.ERROR icon.

The mark is a gold hex shield with three pips inside - the three essentials - drawn
with 4x supersampling so it stays legible at 16 px on the minimap.

Outputs:
  GuildEssentialsERROR/Media/icon.tga   64x64, 32-bit uncompressed TGA (WoW)
  docs/icon-512.png                     512x512 PNG (CurseForge avatar, README)
  docs/icon-64.png                      64x64 PNG (preview)
"""
import math
import os

from PIL import Image, ImageDraw

BG = (18, 18, 24, 255)
BG_EDGE = (10, 10, 14, 255)
GOLD = (216, 180, 90, 255)
GOLD_BRIGHT = (240, 205, 120, 255)
GOLD_DIM = (150, 120, 60, 255)

SS = 4  # supersampling factor


def rounded_rect(draw, box, radius, fill):
    draw.rounded_rectangle(box, radius=radius, fill=fill)


def hex_point(cx, cy, radius, index):
    angle = math.radians(-90 + index * 60)
    return (cx + radius * math.cos(angle), cy + radius * math.sin(angle))


def render(size):
    canvas = size * SS
    image = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    margin = canvas * 0.03
    rounded_rect(draw, (margin, margin, canvas - margin, canvas - margin),
                 radius=canvas * 0.16, fill=BG)

    # Outer gold ring
    ring_pad = canvas * 0.085
    draw.rounded_rectangle(
        (ring_pad, ring_pad, canvas - ring_pad, canvas - ring_pad),
        radius=canvas * 0.12, outline=GOLD_DIM, width=max(2, int(canvas * 0.012)))

    # Hex shield
    cx = cy = canvas / 2
    outer = canvas * 0.31
    inner = canvas * 0.235
    shield = [hex_point(cx, cy, outer, i) for i in range(6)]
    draw.polygon(shield, fill=(24, 24, 32, 255))
    draw.line(shield + [shield[0]], fill=GOLD, width=max(2, int(canvas * 0.014)),
              joint="curve")

    # Three pips in a triangle: the three essentials.
    pip_radius = canvas * 0.034
    spread = canvas * 0.085
    pips = [
        (cx, cy - spread * 1.05),
        (cx - spread, cy + spread * 0.62),
        (cx + spread, cy + spread * 0.62),
    ]
    for px, py in pips:
        draw.ellipse((px - pip_radius, py - pip_radius, px + pip_radius, py + pip_radius),
                     fill=GOLD_BRIGHT)

    return image.resize((size, size), Image.LANCZOS)


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    media = os.path.join(root, "GuildEssentialsERROR", "Media")
    docs = os.path.join(root, "docs")
    os.makedirs(media, exist_ok=True)
    os.makedirs(docs, exist_ok=True)

    icon64 = render(64)
    icon64.save(os.path.join(media, "icon.tga"), format="TGA")
    icon64.save(os.path.join(docs, "icon-64.png"), format="PNG")

    icon512 = render(512)
    icon512.save(os.path.join(docs, "icon-512.png"), format="PNG")
    print("icon.tga (64x64), docs/icon-64.png, docs/icon-512.png written")


if __name__ == "__main__":
    main()
