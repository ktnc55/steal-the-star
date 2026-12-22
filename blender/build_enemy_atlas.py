"""Aufruf: python blender/build_enemy_atlas.py <Ordner aus render_enemy_frames.py> <Ausgabe.png> <Vorschau.png>

Verkleinert die gerenderten Bilder zu Pixel-Art und setzt sie zu einem Atlas zusammen.
Aufbau (1024 x 840): oben 5 Zeilen normale Gegner (8 Bilder à 64x56), darunter 5 Zeilen Bosse (8 Bilder à 128x112).
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance

SRC, OUT, PREVIEW = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
THEMES = ["Grasland", "Lavahoehle", "Kerker", "Schattenreich", "Himmelsthron"]
CELL = {"Enemy": (64, 56), "Boss": (128, 112)}
OUTLINE = (24, 14, 28, 255)


def pixelate(img, size):
    # vormultipliziertes Alpha, damit keine dunklen Ränder entstehen
    small = img.convert("RGBa").resize(size, Image.BOX).convert("RGBA")
    a = small.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    # die Vorschau-Beleuchtung ist dunkel: kräftigere Farben wie beim Helden
    small = ImageEnhance.Color(ImageEnhance.Brightness(small.convert("RGB")).enhance(1.45)).enhance(1.25).convert("RGBA")
    small.putalpha(a)
    return small


def quantize(strip, colors):
    a = strip.getchannel("A")
    bg = Image.new("RGB", strip.size, OUTLINE[:3])
    bg.paste(strip.convert("RGB"), mask=a)
    q = bg.quantize(colors, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.putalpha(a)
    return q


def outline(img):
    src, out = img.load(), img.copy()
    px = out.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3]:
                    px[x, y] = OUTLINE
                    break
    return out


atlas = Image.new("RGBA", (1024, 840), (0, 0, 0, 0))
for kind, y0 in (("Enemy", 0), ("Boss", 5 * 56)):
    w, h = CELL[kind]
    for row, theme in enumerate(THEMES):
        strip = Image.new("RGBA", (w * 8, h), (0, 0, 0, 0))
        for i in range(8):
            strip.paste(pixelate(Image.open(SRC / f"{theme}_{kind}_{i}.png"), (w, h)), (i * w, 0))
        strip = quantize(strip, 56)
        for i in range(8):
            cell = outline(strip.crop((i * w, 0, (i + 1) * w, h)))
            b = cell.getbbox()
            if b[0] == 0 or b[1] == 0 or b[2] == w or b[3] == h:
                print(f"WARNUNG: {theme} {kind} {i} stößt an den Rand: {b}")
            atlas.paste(cell, (i * w, y0 + row * h))
            if i == 0:
                print(f"{theme} {kind}: BodyH {b[3] - b[1]}")
atlas.save(OUT)
bg = Image.new("RGBA", atlas.size, (90, 100, 120, 255))
bg.alpha_composite(atlas)
bg.resize((1536, 1260), Image.NEAREST).save(PREVIEW)
print("gespeichert:", OUT)
