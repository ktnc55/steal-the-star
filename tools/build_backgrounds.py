"""Aufruf: python tools/build_backgrounds.py

Baut ein Bild mit zwei Ebenen (hinten, vorne) für jede der 5 Welten.
Quelle: AwakenedHunters/raw/Hintergrund (OpenGameArt, alle CC0):
  Forest of Illusion, Rocky Pass, GothicVania Church, GothicVania Cemetery von ansimuz,
  Background Clouds And Mountains Parallax.
Ausgabe: AwakenedHunters/out/Backgrounds.png (1024x1020) und die Luau-Tabelle für SpriteData.
"""
import colorsys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW, OUT = ROOT / "raw/Hintergrund", ROOT / "out"
H, CELL = 204, 512  # Höhe einer Ebene, Spaltenbreite


def load(name):
    hits = sorted(RAW.rglob(name))
    assert hits, name
    return Image.open(hits[0]).convert("RGBA")


def recolor(img, fn):
    cache = {}
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a:
                key = (r, g, b)
                if key not in cache:
                    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                    cache[key] = tuple(int(max(0, min(1, c)) * 255) for c in colorsys.hsv_to_rgb(*fn(h, s, v)))
                px[x, y] = cache[key] + (a,)
    return img


def tiled(img, width, y, canvas=None):
    canvas = canvas or Image.new("RGBA", (width, H))
    for x in range(0, width, img.width):
        canvas.alpha_composite(img.crop((0, max(-y, 0), min(img.width, width - x), min(img.height, H - y))), (x, max(y, 0)))
    return canvas


def grassland():
    far = tiled(Image.open(next(RAW.rglob("Layers/back.png"))).convert("RGBA"), 480, -34)
    near = tiled(Image.open(next(RAW.rglob("Layers/middle.png"))).convert("RGBA"), 384, -34)
    return far, near


def lava():
    base = next(RAW.rglob("Rocky Pass Files/PNG"))
    hot = lambda h, s, v: (0.02 + 0.07 * max(v - 0.55, 0) / 0.45, 0.88, (v - 0.32) * 1.25)
    far = tiled(recolor(Image.open(base / "back.png").convert("RGBA"), hot), 512, -26)
    middle = recolor(Image.open(base / "middle.png").convert("RGBA"), lambda h, s, v: (0.0, 0.75, v * 0.5))
    far = tiled(middle, 512, -26, far)
    near = tiled(recolor(Image.open(base / "near.png").convert("RGBA"), lambda h, s, v: (0.03, 0.8, v * 0.62)), 512, -26)
    return far, near


def colonnade(column):
    near = Image.new("RGBA", (400, H))
    gap = H - column.height
    top = column.crop((0, 0, column.width, 1)).resize((column.width, gap))  # bis zur Decke verlängern
    for x in (40, 240):
        near.alpha_composite(top, (x, 0))
        near.alpha_composite(column, (x, gap))
    return near


def dungeon():
    src = load("backgrounds.png")
    wall = src.getpixel((2, 2))
    far = Image.new("RGBA", (512, H), wall)
    # Felder im Bild an den durchsichtigen Spalten trennen
    alpha = src.getchannel("A")
    solid = [alpha.crop((x, 0, x + 1, src.height)).getbbox() is not None for x in range(src.width)]
    parts, start = [], None
    for x, s in enumerate(solid + [False]):
        if s and start is None:
            start = x
        elif not s and start is not None:
            parts.append(src.crop((start, 0, x, src.height)))
            start = None
    print("-- Kerker-Teile:", [p.size for p in parts])
    x = 0
    for p in (parts[0], parts[2], parts[0], parts[3]):
        far.alpha_composite(p.crop((0, 0, min(p.width, 512 - x), p.height)), (x, H - p.height))
        x += p.width
        if x >= 512:
            break
    column = load("column.png")
    return far, colonnade(column)


def shadow():
    violet = lambda h, s, v: (0.77, s * 0.85, v * 1.05) if h > 0.8 or h < 0.05 else (h, s, v)
    env = next(RAW.rglob("PNG/Environment"))
    far = tiled(recolor(Image.open(env / "background.png").convert("RGBA"), violet), 384, 0)
    lift = lambda h, s, v: (0.74, 0.75, v + 0.05)
    far = tiled(recolor(Image.open(env / "mountains.png").convert("RGBA"), lift), 384, 66, far)
    grave = recolor(Image.open(env / "graveyard.png").convert("RGBA"), lambda h, s, v: (h, s * 0.8, v * 1.35 + 0.03))
    return far, tiled(grave, 384, H - grave.height)


def heaven():
    top, low = (74, 140, 236), (255, 236, 190)
    far = Image.new("RGBA", (512, H))
    steps = 17
    for y in range(H):
        t = int(y / H * steps) / (steps - 1)  # grobe Farbstufen passen zum Pixel-Stil
        far.paste(tuple(round(a + (b - a) * t) for a, b in zip(top, low)) + (255,), (0, y, 512, y + 1))
    for name, x, y in (("Clouds04.png", 0, -10), ("Cloud01.png", 250, 30), ("Cloud02.png", 60, 60)):
        cloud = load(name)
        cloud = recolor(cloud, lambda h, s, v: (0.11, 0.0 if v > 0.95 and s < 0.7 else 0.16, 1.0 if s < 0.7 else 0.94))
        far.alpha_composite(cloud.crop((0, max(-y, 0), min(270, 512 - x), min(170, H - y))), (x, max(y, 0)))
    gold = lambda h, s, v: (0.11, 0.65, 0.95) if h < 0.15 or h > 0.9 else (0.12, 0.14, v * 1.75 + 0.18)
    column = recolor(load("column.png"), gold)
    return far, colonnade(column)


atlas = Image.new("RGBA", (CELL * 2, H * 5))
preview = Image.new("RGBA", (1000, (H + 6) * 5))
print("local BackgroundLayers = { -- je Ebene: x, y, Breite, Höhe")
for row, (key, build) in enumerate((("Grasland", grassland), ("Lavahoehle", lava), ("Kerker", dungeon), ("Schattenreich", shadow), ("Himmelsthron", heaven))):
    layers = build()
    cells = []
    for col, img in enumerate(layers):
        atlas.paste(img, (col * CELL, row * H))
        cells.append(f"{{ {col * CELL}, {row * H}, {img.width}, {H} }}")
        for x in range(0, 1000, img.width):
            preview.alpha_composite(img.crop((0, 0, min(img.width, 1000 - x), H)), (x, row * (H + 6)))
    print(f"\t{key} = {{ {', '.join(cells)} }},")
print("}")
atlas.save(OUT / "Backgrounds.png")
preview.save(OUT / "Backgrounds_Vorschau.png")
