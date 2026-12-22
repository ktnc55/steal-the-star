# Aufruf: blender -b -P blender/build_world.py -- [--preview-only]
# Erzeugt Gegner (pro Welt ein normaler Gegner + Boss) und Map-Deko pro Welt.

import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import lib  # noqa: E402
from lib import Piece, ellipsoid, rbox, loft, tube, torus, bezier, add_panel, flat_disc, shade  # noqa: E402
from mathutils import Vector, Matrix  # noqa: E402

ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "assets", "world")
PREVIEW = os.path.join(ROOT, "assets", "previews")
os.makedirs(OUT, exist_ok=True)
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
preview_only = "--preview-only" in argv

OL = 0.06


# ---------------------------------------------------------------------------
# Gemeinsame Teile
# ---------------------------------------------------------------------------
def anime_eyes(p, center, spacing, size, color, angry=True, z_front=None):
    """Große Monster-Augen nach vorne (-z)."""
    for sx in (-1, 1):
        c = Vector(center) + Vector((sx * spacing, 0, 0))
        n = Vector((sx * 0.25, 0, -1)).normalized()
        p.add(flat_disc(c, n, size * 0.9, size, 0.05, tilt=sx * 0.2), "#ffffff", OL * 0.5, smooth=False)
        p.add(flat_disc(c + n * 0.04 + Vector((0, -size * 0.1, 0)), n, size * 0.6, size * 0.75, 0.04), color, 0, smooth=False)
        p.add(flat_disc(c + n * 0.07 + Vector((0, -size * 0.1, 0)), n, size * 0.28, size * 0.45, 0.03), "#120a10", 0, smooth=False)
        p.add(flat_disc(c + n * 0.09 + Vector((-sx * size * 0.2, size * 0.25, 0)), n, size * 0.2, size * 0.2, 0.02), "#ffffff", 0, smooth=False)
        if angry:
            b0 = c + Vector((-sx * size * 1.0, size * 0.8, -0.05))
            b1 = c + Vector((sx * size * 0.9, size * 1.3, -0.05))
            p.add(tube([b0, b1], [size * 0.18, size * 0.12], sides=5, flatten=0.5), "#1a1018", 0)


def crown(p, center, r, color):
    p.add(torus(center, r, 0.08, sides=6), color, OL * 0.6)
    for i in range(6):
        a = 2 * math.pi * i / 6
        base = Vector(center) + Vector((math.cos(a) * r, 0, math.sin(a) * r))
        p.add(tube([base, base + Vector((0, r * 0.7, 0))], [0.14, 0], sides=5), color, OL * 0.6)


# ---------------------------------------------------------------------------
# Gegner
# ---------------------------------------------------------------------------
def slime(boss):
    p = Piece("Enemy")
    body = ellipsoid((0, 1.0, 0), (1.45, 1.05, 1.3), segs=(28, 16),
                     deform=lambda co: co if co.y > 0.25 else Vector((co.x * 1.05, 0.25 + (co.y - 0.25) * 0.3, co.z * 1.05)))
    p.add(body, "#58d66b", OL)
    p.add(ellipsoid((-0.55, 1.55, -0.55), (0.35, 0.22, 0.25)), "#b8ffc4", 0)  # Glanz
    p.add(tube(bezier(Vector((0, 1.9, 0)), Vector((0, 2.4, 0)), Vector((0.3, 2.6, 0)), Vector((0.5, 2.5, 0.1)), 5),
               [0.18, 0.15, 0.12, 0.08, 0.05, 0], sides=6), "#3fae55", OL * 0.6)
    anime_eyes(p, (0, 1.2, -1.2), 0.45, 0.28, "#d23c3c")
    p.add(tube([Vector((-0.2, 0.75, -1.22)), Vector((0, 0.68, -1.25)), Vector((0.2, 0.75, -1.22))], [0.04] * 3, sides=5), "#1a1018", 0)
    if boss:
        crown(p, (0, 2.0, 0), 0.6, "#ffd23f")
    return p


def fire_imp(boss):
    p = Piece("Enemy")
    p.add(ellipsoid((0, 1.3, 0), (1.05, 1.15, 0.95), segs=(24, 14)), "#4a2a2a", OL)
    p.add(ellipsoid((0, 1.15, -0.55), (0.65, 0.7, 0.45)), "#ff8a3a", 0)  # glühender Bauch
    anime_eyes(p, (0, 1.65, -0.85), 0.38, 0.24, "#ffcc00")
    rng = random.Random(3)
    for i in range(7):
        a = -1.2 + 2.4 * i / 6
        base = Vector((math.sin(a) * 0.6, 2.2, math.cos(a) * 0.3 + 0.1))
        pts = bezier(base, base + Vector((0, 0.5, 0)), base + Vector((math.sin(a) * 0.3, 0.9, 0.2)),
                     base + Vector((math.sin(a) * 0.4 + rng.uniform(-0.1, 0.1), 1.4, 0.35)), 5)
        p.add(tube(pts, [0.3, 0.27, 0.22, 0.15, 0.08, 0], sides=7), "#ff5a1c" if i % 2 else "#ffb02e", OL * 0.7)
    for sx in (-1, 1):
        base = Vector((sx * 0.65, 2.0, 0))
        p.add(tube(bezier(base, base + Vector((sx * 0.4, 0.2, 0)), base + Vector((sx * 0.6, 0.6, 0)), base + Vector((sx * 0.5, 1.0, -0.1)), 5),
                   [0.18, 0.15, 0.12, 0.08, 0.04, 0], sides=6), "#1c1010", OL * 0.6)
        # Flügelchen
        def wing(u, v, sx=sx):
            return Vector((sx * (0.8 + 1.0 * u), 1.4 + 0.8 * u - 0.6 * v * (1 - u * 0.5), 0.5 + 0.2 * u))
        add_panel(p, wing, 6, 3, 0.06, "#2a1414", "#ff6a1c", OL * 0.6)
        p.add(ellipsoid((sx * 0.5, 0.3, -0.1), (0.32, 0.3, 0.4)), "#2a1414", OL * 0.6)
    if boss:
        crown(p, (0, 3.2, 0.2), 0.55, "#ffd23f")
    return p


def ghost(boss):
    p = Piece("Enemy")
    p.add(ellipsoid((0, 2.0, 0), (1.05, 1.05, 1.0), segs=(24, 14)), "#c9b8ff", OL)

    def sheet(u, v):
        a = 2 * math.pi * u
        r = 1.04 + 0.15 * v
        wave = 0.18 * math.sin(a * 5) * v
        return Vector((math.sin(a) * r, 2.0 - 1.9 * v + wave, math.cos(a) * r))
    add_panel(p, sheet, 30, 5, 0.05, "#c9b8ff", "#6e55b8", OL)
    anime_eyes(p, (0, 2.1, -0.95), 0.38, 0.26, "#7a2cff")
    p.add(ellipsoid((0, 1.55, -0.93), (0.22, 0.17, 0.08)), "#2a1440", 0)
    for sx in (-1, 1):
        base = Vector((sx * 0.95, 1.6, 0))
        p.add(tube(bezier(base, base + Vector((sx * 0.4, -0.1, -0.2)), base + Vector((sx * 0.6, -0.4, -0.4)),
                          base + Vector((sx * 0.65, -0.7, -0.5)), 5), [0.22, 0.2, 0.17, 0.14, 0.1, 0.05], sides=6),
              "#c9b8ff", OL * 0.7)
    if boss:
        crown(p, (0, 3.0, 0), 0.55, "#ffd23f")
    return p


def bat(boss):
    p = Piece("Enemy")
    p.add(ellipsoid((0, 1.7, 0), (0.85, 0.85, 0.75)), "#5b2a8a", OL)
    anime_eyes(p, (0, 1.8, -0.7), 0.3, 0.22, "#ff2a6a")
    for sx in (-1, 1):
        p.add(tube([Vector((sx * 0.4, 2.3, 0)), Vector((sx * 0.65, 3.0, 0.05))], [0.22, 0], sides=6), "#5b2a8a", OL * 0.7)

        def wing(u, v, sx=sx):
            x = sx * (0.7 + 2.0 * u)
            top = 2.0 + 0.9 * math.sin(math.pi * u * 0.8)
            bottom = 1.6 - 0.35 * math.sin(math.pi * u * 3) * u
            return Vector((x, top + (bottom - top) * v, 0.2 + 0.3 * u))
        add_panel(p, wing, 12, 4, 0.06, "#3a1a5e", "#9a4ddc", OL * 0.7)
        p.add(tube([Vector((sx * 0.25, 1.05, -0.2)), Vector((sx * 0.3, 0.75, -0.3))], [0.08, 0.02], sides=5), "#ffffff", 0)
    if boss:
        crown(p, (0, 2.55, 0), 0.45, "#ffd23f")
    return p


def sky_golem(boss):
    p = Piece("Enemy")
    p.add(ellipsoid((0, 1.6, 0), (1.0, 1.0, 1.0), segs=(24, 14)), "#f3efe0", OL)
    p.add(torus((0, 1.6, 0), 1.08, 0.12, sides=6, rot=Matrix.Rotation(math.radians(90), 3, "X")), "#ffd76a", OL * 0.5)
    # Visier mit einem großen Auge
    p.add(flat_disc((0, 1.65, -1.0), (0, 0, -1), 0.5, 0.42, 0.08), "#1d2a4a", OL * 0.5, smooth=False)
    p.add(flat_disc((0, 1.65, -1.05), (0, 0, -1), 0.26, 0.26, 0.05), "#5fd0ff", 0, smooth=False)
    p.add(flat_disc((0.08, 1.75, -1.09), (0, 0, -1), 0.08, 0.08, 0.03), "#ffffff", 0, smooth=False)
    p.add(torus((0, 2.95, 0.2), 0.6, 0.07, sides=6, rot=Matrix.Rotation(math.radians(-15), 3, "X")), "#ffe27a", 0)
    for sx in (-1, 1):
        for k in range(3):
            base = Vector((sx * 0.8, 1.9 - k * 0.25, 0.4))
            tip = base + Vector((sx * (1.4 - k * 0.25), 0.7 - k * 0.35, 0.3))
            p.add(tube(bezier(base, base + Vector((sx * 0.5, 0.3, 0)), tip - Vector((sx * 0.3, 0, 0)), tip, 5),
                       [0.28, 0.27, 0.24, 0.18, 0.1, 0], sides=6, flatten=0.4, ref=lambda q: Vector((0, 0, 1))),
                  "#ffffff", OL * 0.6)
    if boss:
        crown(p, (0, 2.65, 0), 0.5, "#ff4a6a")
    return p


ENEMIES = [("Grasland", slime), ("Lavahoehle", fire_imp), ("Kerker", ghost), ("Schattenreich", bat), ("Himmelsthron", sky_golem)]


# ---------------------------------------------------------------------------
# Deko
# ---------------------------------------------------------------------------
def tree(name, trunk, leaves, rng, dead=False):
    p = Piece(name)
    p.add(loft([(0, 0.7), (1.5, 0.5), (4.0, 0.4)], sides=10), trunk, OL)
    if dead:
        for i in range(5):
            a = rng.uniform(0, 2 * math.pi)
            base = Vector((0, rng.uniform(2.5, 3.8), 0))
            tip = base + Vector((math.cos(a) * 2.2, rng.uniform(0.8, 1.8), math.sin(a) * 1.2))
            p.add(tube(bezier(base, base + Vector((0, 0.6, 0)), tip - Vector((0, 0.4, 0)), tip, 5),
                       [0.3, 0.25, 0.2, 0.14, 0.08, 0], sides=6), trunk, OL)
    else:
        for i, (y, r) in enumerate([(4.2, 2.6), (5.6, 2.1), (6.8, 1.4)]):
            p.add(ellipsoid((rng.uniform(-0.2, 0.2), y, 0), (r, r * 0.6, r), segs=(16, 10)),
                  leaves if i % 2 == 0 else shade(leaves, 1.15), OL)
    return p


def rock(name, color, rng, scale=1.0, spikes=False):
    p = Piece(name)

    def deform(co):
        k = 1 + 0.18 * math.sin(co.x * 3.1 + co.z * 2.3) + 0.12 * math.cos(co.y * 4.0)
        return Vector((co.x * k, max(co.y, 0), co.z * k))
    p.add(ellipsoid((0, 0.7 * scale, 0), (1.6 * scale, 1.2 * scale, 1.2 * scale), segs=(10, 7), deform=deform), color, OL)
    p.add(ellipsoid((1.3 * scale, 0.4 * scale, -0.3), (0.8 * scale, 0.6 * scale, 0.7 * scale), segs=(8, 6), deform=deform),
          shade(color, 0.85), OL)
    if spikes:
        for i in range(4):
            x = rng.uniform(-1, 1) * scale
            p.add(tube([Vector((x, 0.8 * scale, 0)), Vector((x * 1.3, 3.2 * scale, rng.uniform(-0.3, 0.3)))],
                       [0.55 * scale, 0], sides=5), color, OL)
    return p


def crystal(name, color, rng):
    p = Piece(name)
    for i in range(5):
        a = rng.uniform(-0.5, 0.5)
        base = Vector((rng.uniform(-0.7, 0.7), 0, rng.uniform(-0.4, 0.4)))
        h = rng.uniform(1.8, 3.6)
        tip = base + Vector((math.sin(a) * h * 0.4, h, 0))
        p.add(tube([base, base + (tip - base) * 0.75, tip], [0.45, 0.45, 0], sides=6), color if i % 2 else shade(color, 1.3), OL)
    return p


def pillar(name, color, trim):
    p = Piece(name)
    p.add(rbox((0, 0.3, 0), (2.0, 0.6, 2.0), bevel=0.1), trim, OL)
    p.add(loft([(0.6, 0.7), (7.4, 0.62)], sides=12), color, OL)
    p.add(rbox((0, 7.7, 0), (2.0, 0.6, 2.0), bevel=0.1), trim, OL)
    return p


def torch(name):
    p = Piece(name)
    p.add(loft([(0, 0.35), (3.2, 0.18)], sides=8), "#3a2a22", OL)
    p.add(loft([(3.2, 0.4), (3.6, 0.55)], sides=10), "#5a5a66", OL)
    p.add(tube(bezier(Vector((0, 3.5, 0)), Vector((0, 4.1, 0)), Vector((0.15, 4.4, 0)), Vector((0.05, 4.9, 0)), 5),
               [0.45, 0.4, 0.3, 0.2, 0.1, 0], sides=8), "#ffb02e", 0)
    p.add(tube(bezier(Vector((0, 3.55, -0.1)), Vector((0, 3.9, -0.1)), Vector((0, 4.1, -0.1)), Vector((0, 4.4, -0.1)), 4),
               [0.25, 0.2, 0.12, 0.06, 0], sides=6), "#fff27a", 0)
    return p


def bush(name, color):
    p = Piece(name)
    for x, r in [(-0.8, 0.9), (0.2, 1.1), (1.1, 0.8)]:
        p.add(ellipsoid((x, r * 0.7, 0), (r, r * 0.8, r)), color if x < 0.5 else shade(color, 1.15), OL)
    return p


def cloud(name):
    p = Piece(name)
    for x, y, r in [(-1.6, 0.6, 1.0), (-0.4, 1.1, 1.4), (1.0, 0.8, 1.1), (2.0, 0.5, 0.8)]:
        p.add(ellipsoid((x, y, 0), (r, r * 0.75, r)), "#ffffff", OL * 0.6)
    return p


def gravestone(name, color):
    p = Piece(name)
    p.add(rbox((0, 1.1, 0), (1.4, 2.2, 0.45), bevel=0.12), color, OL)
    p.add(ellipsoid((0, 2.2, 0), (0.7, 0.45, 0.225)), color, OL)
    p.add(rbox((0, 1.6, -0.24), (0.2, 0.9, 0.05), bevel=0.02), shade(color, 0.6), 0)
    p.add(rbox((0, 1.75, -0.24), (0.6, 0.2, 0.05), bevel=0.02), shade(color, 0.6), 0)
    return p


def barrel(name):
    p = Piece(name)
    p.add(loft([(0, 0.6), (0.7, 0.75), (1.4, 0.6)], sides=14), "#8a5a34", OL)
    for y in (0.2, 1.2):
        p.add(torus((0, y, 0), 0.66, 0.06, sides=5), "#3a3a44", 0)
    return p


def build_decor(theme):
    rng = random.Random(sum(map(ord, theme)))
    if theme == "Grasland":
        return [tree("Tree", "#7a4a2a", "#4caf50", rng), tree("Tree2", "#6a3e22", "#66c35a", rng),
                bush("Bush", "#3f9a46"), rock("Rock", "#9aa0a8", rng)]
    if theme == "Lavahoehle":
        return [rock("Rock", "#3a2420", rng, 1.2, spikes=True), rock("Rock2", "#4a2a22", rng),
                tree("DeadTree", "#2a1a16", "#000000", rng, dead=True), crystal("Crystal", "#ff7a2a", rng)]
    if theme == "Kerker":
        return [pillar("Pillar", "#5a6688", "#3e4866"), torch("Torch"), barrel("Barrel"), rock("Rock", "#4a5470", rng)]
    if theme == "Schattenreich":
        return [crystal("Crystal", "#9a4ddc", rng), tree("DeadTree", "#2a1a36", "#000000", rng, dead=True),
                gravestone("Grave", "#4a4060"), rock("Rock", "#3a2a50", rng)]
    if theme == "Himmelsthron":
        return [cloud("Cloud"), pillar("Pillar", "#fffaf0", "#ffd76a"), crystal("Crystal", "#bfe6ff", rng), cloud("Cloud2")]
    return []


def export_set(name, pieces, preview_name):
    img = lib.palette_image(os.path.join(OUT, name + "_palette.png"))
    mat = lib.palette_material(img)
    col = bpy.context.scene.collection
    objs, sizes = [], {}
    x = 0
    for p in pieces:
        obj, center, size = lib.piece_to_object(p, mat, col)
        sizes[p.name] = size
        # für die Vorschau nebeneinander stellen
        obj.location.x -= x
        x += max(size.x, size.z) + 1.5
        objs.append(obj)
    lib.render_preview(os.path.join(PREVIEW, preview_name), objs, angle_deg=-20, size=(1400, 700))
    if not preview_only:
        for o in objs:
            o.location.x = 0
        lib.export_fbx(os.path.join(OUT, name + ".fbx"), objs)
    return sizes


if __name__ == "__main__":
    for theme, fn in ENEMIES:
        lib.clear_scene()
        normal = fn(False)
        normal.name = "Enemy"
        boss = fn(True)
        boss.name = "Boss"
        export_set("Enemies_" + theme, [normal, boss], "Enemies_" + theme + ".png")
        lib.clear_scene()
        export_set("Decor_" + theme, build_decor(theme), "Decor_" + theme + ".png")
