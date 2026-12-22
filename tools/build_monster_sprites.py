"""Aufruf: python tools/build_monster_sprites.py <raw/Monster-Ordner> <Ausgabe-Ordner>

Setzt die Monster-Pakete von LuizMelo (itch.io, Lizenz CC0) zu zwei Bildern zusammen
(Monsters.png und Bosses.png, je höchstens 1024x1024), färbt sie pro Welt um und
gibt die Lua-Tabelle für src/shared/SpriteData.luau aus (sprites.txt).
"""
import colorsys
import sys
from pathlib import Path

from PIL import Image

RAW, OUT = Path(sys.argv[1]), Path(sys.argv[2])
M = RAW / "monsters-creatures-fantasy/Monsters_Creatures_Fantasy"
GOBLIN = (M / "Goblin", "Run", "Attack", [1, 4, 5, 6, 7])
MUSHROOM = (M / "Mushroom", "Run", "Attack", [1, 4, 5, 6, 7])
SKELETON = (M / "Skeleton", "Walk", "Attack", [1, 4, 5, 6, 7])
EYE = (M / "Flying eye", "Flight", "Attack", [1, 3, 5, 6, 7])
FIRE_WIZARD = (RAW / "evil-wizard/Evil Wizard/Sprites", "Move", "Attack", list(range(8)))
SHADOW_WIZARD = (RAW / "evil-wizard-2/EVil Wizard 2/Sprites", "Run", "Attack1", list(range(8)))
NECROMANCER = (RAW / "evil-wizard-3/Evil Wizard 3/Sprites", "Walk", "Attack", [1, 3, 5, 7, 8, 9, 10, 11])
# Bilder sind nicht quadratisch: Anzahl fest angeben
COUNTS = {("Medieval King Pack 2", "Run"): 8, ("Medieval King Pack 2", "Attack1"): 4}
KING = (RAW / "medieval-king-pack-2/Medieval King Pack 2/Sprites", "Run", "Attack1", list(range(4)))


def ramp(*colors):
    """Helligkeit -> Farbverlauf. Reinweiß (Schlag-Effekte, Zähne) bleibt weiß."""
    stops = [tuple(int(c[i : i + 2], 16) for i in (0, 2, 4)) for c in colors]

    def f(r, g, b):
        if min(r, g, b) > 235:
            return r, g, b
        t = min((0.3 * r + 0.59 * g + 0.11 * b) / 190, 1) * (len(stops) - 1)
        i = min(int(t), len(stops) - 2)
        return tuple(round(stops[i][k] + (stops[i + 1][k] - stops[i][k]) * (t - i)) for k in range(3))

    return f


def tune(value=1.0, sat=1.0):
    def f(r, g, b):
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        return tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, min(s * sat, 1), min(v * value, 1)))

    return f


# Welt, Quelle, Umfärbung, Höhe der Figur in Studs, Schwebehöhe in Studs
NORMAL = [
    ("Grasland", GOBLIN, tune(1.25, 1.1), 4.4, 0),
    ("Grasland", MUSHROOM, tune(1.1, 1.15), 4.2, 0),
    ("Lavahoehle", MUSHROOM, ramp("1c0a10", "5a1416", "c8321a", "ff8a1e", "ffe070"), 4.4, 0),
    ("Lavahoehle", EYE, ramp("240a10", "7a1a14", "e0501a", "ffb030", "fff0a0"), 3.6, 1.2),
    ("Kerker", SKELETON, tune(1.45, 0.9), 5.4, 0),
    ("Kerker", GOBLIN, ramp("10142c", "2a3a78", "4a7ac8", "8cc8f0", "e0f4ff"), 4.4, 0),
    ("Schattenreich", EYE, ramp("1a0a34", "5a22a0", "a04ae8", "e08aff", "ffd8ff"), 3.6, 1.2),
    ("Schattenreich", SKELETON, ramp("1c0c38", "4c2490", "8a48d8", "d088ff", "ffd0ff"), 5.4, 0),
    ("Himmelsthron", SKELETON, ramp("4a2c18", "9a6420", "e0a830", "ffe078", "fffbe0"), 5.4, 0),
    ("Himmelsthron", EYE, ramp("28406c", "4a88c8", "8ccaf0", "d8f0ff", "ffffff"), 3.6, 1.2),
]
BOSSES = [
    ("Grasland", MUSHROOM, ramp("20102c", "6a1c50", "c83c5c", "f0a070", "ffe8b8"), 9, 0),
    ("Lavahoehle", FIRE_WIZARD, tune(1.1, 1.05), 9.5, 0),
    ("Kerker", NECROMANCER, tune(1.35, 1.05), 9.5, 0),
    ("Schattenreich", SHADOW_WIZARD, tune(1.6, 1.0), 9.5, 0),
    ("Himmelsthron", KING, tune(1.1, 1.1), 9.5, 0),
]


def frames(folder, name):
    im = Image.open(folder / (name + ".png")).convert("RGBA")
    h = im.height
    count = COUNTS.get((folder.parent.name, name), round(im.width / h))
    w = im.width // count
    return [im.crop((i * w, 0, (i + 1) * w, h)) for i in range(count)]


def union(items):
    boxes = [f.getbbox() for f in items]
    return min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)


def recolor(im, f):
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (*f(r, g, b), a) if a else (0, 0, 0, 0)
    return im


def build(name, entries):
    """Zwei Pixel Abstand zwischen den Bildern, damit nichts durchscheint."""
    atlas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    lines, x, y, shelf = [], 0, 0, 0
    for world, (folder, walk, attack, pick), color, studs, hover in entries:
        W = frames(folder, walk)
        A = frames(folder, attack)
        A = [A[i] for i in pick]
        idle = W[0].getbbox()
        foot = union(W)[3]  # Boden im Bild
        centre = (idle[0] + idle[2]) / 2
        body = foot - idle[1]
        parts = []
        for key, items in (("Walk", W), ("Attack", A)):
            u = union(items)
            w, h = u[2] - u[0], u[3] - u[1]
            rects = []
            for f in items:
                if x + w > 1024:
                    x, y, shelf = 0, y + shelf + 2, 0
                assert y + h <= 1024, f"{name} ist voll"
                atlas.paste(recolor(f.crop(u), color), (x, y))
                rects.append(f"{{ {x}, {y} }}")
                x += w + 2
                shelf = max(shelf, h)
            parts.append(
                f"{key} = {{ W = {w}, H = {h}, AnchorX = {centre - u[0]:g}, AnchorY = {foot - u[1]}, "
                f"Frames = {{ {', '.join(rects)} }} }}"
            )
        lines.append(
            f"\t\t{{ World = \"{world}\", StudsPerPixel = {studs / body:.4f}, Height = {studs}, Hover = {hover},\n"
            f"\t\t\t{parts[0]},\n\t\t\t{parts[1]} }},"
        )
    atlas = atlas.crop((0, 0, 1024, y + shelf))
    atlas.save(OUT / f"{name}.png")
    bg = Image.new("RGBA", atlas.size, (90, 100, 120, 255))
    bg.alpha_composite(atlas)
    bg.save(OUT / f"preview_{name}.png")
    print(name, atlas.size)
    return "\n".join(lines)


OUT.mkdir(parents=True, exist_ok=True)
text = "\tNormal = {\n" + build("Monsters", NORMAL) + "\n\t},\n\tBoss = {\n" + build("Bosses", BOSSES) + "\n\t},\n"
(OUT / "sprites.txt").write_text(text, encoding="utf-8", newline="\n")
