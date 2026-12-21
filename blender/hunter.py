# Baut einen Chibi-Anime-Hunter aus Einzelteilen, die zu den R15-Körperteilen passen.
# Koordinaten: Roblox (x rechts, y oben, z hinten; der Charakter schaut nach -z).

import math
import random
from mathutils import Vector, Matrix

from lib import (
    Piece, ellipsoid, rbox, loft, tube, torus, bezier, add_panel, flat_disc, Surface,
    shade, mix, hexcol,
)

OL = 0.055  # Umrissdicke

# Angenommene Mitten der R15-Körperteile (Boden = 0)
BODY = {
    "Head": Vector((0, 4.5, 0)),
    "UpperTorso": Vector((0, 3.2, 0)),
    "LowerTorso": Vector((0, 2.2, 0)),
    "LeftUpperArm": Vector((-1.5, 3.42, 0)),
    "LeftLowerArm": Vector((-1.5, 2.4, 0)),
    "LeftHand": Vector((-1.5, 1.73, 0)),
    "RightUpperArm": Vector((1.5, 3.42, 0)),
    "RightLowerArm": Vector((1.5, 2.4, 0)),
    "RightHand": Vector((1.5, 1.73, 0)),
    "LeftUpperLeg": Vector((-0.5, 1.42, 0)),
    "LeftLowerLeg": Vector((-0.5, 0.62, 0)),
    "LeftFoot": Vector((-0.5, 0.15, 0)),
    "RightUpperLeg": Vector((0.5, 1.42, 0)),
    "RightLowerLeg": Vector((0.5, 0.62, 0)),
    "RightFoot": Vector((0.5, 0.15, 0)),
}

HC = Vector((0, 5.62, -0.05))  # Kopfmitte (Chibi: großer Kopf über dem Head-Teil)
HR = Vector((1.42, 1.38, 1.32))  # Kopfradien


def head_deform(co):
    # Anime-Gesicht: untere Hälfte schmaler, spitzes Kinn nach vorne
    d = (HC.y - 0.35) - co.y
    if d > 0:
        k = min(d / (HR.y - 0.35), 1.0)
        co.x *= 1 - 0.42 * k**1.3
        if co.z < HC.z:
            co.z = HC.z + (co.z - HC.z) * (1 - 0.18 * k)
        co.z -= 0.12 * k**2
        co.y += 0.12 * k**2
    return co


def build_head(p, s):
    skin = s["skin"]
    # Hals
    p.add(loft([(-0.1, 0.27), (0.75, 0.25)], center=(0, 4.0, 0.02), sides=12), skin, OL)
    # Kopf
    head = ellipsoid(HC, HR, segs=(32, 20), deform=head_deform)
    surf = Surface(head)
    p.add(head, skin, OL)

    # Ohren
    for sx in (-1, 1):
        ear = ellipsoid((sx * 1.18, HC.y - 0.2, HC.z + 0.1), (0.14, 0.3, 0.2))
        p.add(ear, shade(skin, 0.93), OL * 0.6)

    def on_face(x, y, out=0.0):
        loc, nrm = surf.hit((x, y, -10), (0, 0, 1))
        return loc + nrm * out, nrm

    # --- Augen ---
    eye = s["eyes"]
    ey = HC.y - 0.32
    for sx in (-1, 1):
        ex = sx * 0.55
        loc, nrm = on_face(ex, ey, 0.0)
        tilt = -sx * 0.12
        # Weiß
        p.add(flat_disc(loc + nrm * 0.025, nrm, 0.33, 0.4, 0.04, tilt=tilt), "#ffffff", 0, smooth=False)
        # Iris (groß, typisch Anime)
        loc2, n2 = on_face(ex + sx * 0.02, ey - 0.03)
        p.add(flat_disc(loc2 + n2 * 0.05, n2, 0.25, 0.35, 0.04, tilt=tilt), eye, 0, smooth=False)
        # helles unteres Drittel der Iris
        loc3, n3 = on_face(ex + sx * 0.02, ey - 0.17)
        p.add(flat_disc(loc3 + n3 * 0.062, n3, 0.17, 0.13, 0.03, tilt=tilt), shade(eye, 1.45), 0, smooth=False)
        # Pupille
        loc4, n4 = on_face(ex + sx * 0.02, ey + 0.0)
        p.add(flat_disc(loc4 + n4 * 0.07, n4, 0.12, 0.19, 0.03, tilt=tilt), shade(eye, 0.3), 0, smooth=False)
        # Glanzpunkte
        loc5, n5 = on_face(ex - sx * 0.08, ey + 0.13)
        p.add(flat_disc(loc5 + n5 * 0.085, n5, 0.085, 0.1, 0.02), "#ffffff", 0, smooth=False)
        loc6, n6 = on_face(ex + sx * 0.1, ey - 0.17)
        p.add(flat_disc(loc6 + n6 * 0.085, n6, 0.045, 0.045, 0.02), "#ffffff", 0, smooth=False)
        # Oberes Lid / Wimpernlinie (dick, mit Schwung nach außen)
        lash = []
        for i in range(9):
            t = i / 8
            lx = ex + sx * (-0.36 + 0.78 * t)
            ly = ey + 0.33 + 0.1 * math.sin(math.pi * min(t * 1.15, 1)) - 0.12 * max(0, t - 0.8) / 0.2 * (1 if s.get("sharp_eyes") else 0.5)
            l, n = on_face(lx, ly)
            lash.append(l + n * 0.07)
        lash_r = [0.035 + 0.04 * math.sin(math.pi * (i / 8) * 0.9) for i in range(9)]
        p.add(tube(lash, lash_r, sides=6, flatten=0.5, ref=lambda q: (q - HC).normalized()), "#16121c", 0)
        # Augenbraue
        brow = []
        for i in range(6):
            t = i / 5
            bx = ex + sx * (-0.3 + 0.62 * t)
            by = ey + 0.62 + 0.06 * math.sin(math.pi * t) - (0.12 * (1 - t) if s.get("angry_brows") else 0)
            l, n = on_face(bx, by)
            brow.append(l + n * 0.05)
        p.add(tube(brow, [0.03, 0.04, 0.04, 0.035, 0.03, 0.02], sides=5, flatten=0.5,
                   ref=lambda q: (q - HC).normalized()), shade(s["hair"], 0.55), 0)
        # Wangenröte
        if s.get("blush", True):
            l, n = on_face(sx * 0.78, ey - 0.5)
            p.add(flat_disc(l + n * 0.02, n, 0.17, 0.07, 0.02), mix(skin, "#ff6f7d", 0.45), 0, smooth=False)

    # Mund (kleiner Strich, leicht schräg = cooler Blick)
    mouth = []
    for i in range(5):
        t = i / 4
        l, n = on_face(-0.13 + 0.26 * t, HC.y - 0.98 + 0.02 * math.sin(math.pi * t) + (0.03 * t if s.get("smirk") else 0))
        mouth.append(l + n * 0.03)
    p.add(tube(mouth, [0.025] * 5, sides=5, flatten=0.6), "#7a3040", 0)

    # Maske über Mund und Nase (Schattenschnitter)
    if s.get("mask"):
        def mask_fn(u, v):
            a = math.radians(-75 + 150 * u)
            y = HC.y - 0.62 - 0.6 * v
            loc, n = surf.hit((math.sin(a) * 3, y, -math.cos(a) * 3 + HC.z), (-math.sin(a), 0, math.cos(a)))
            if loc is None:
                return Vector((0, y, 0))
            return loc + n * 0.06
        add_panel(p, mask_fn, 14, 4, 0.06, s["mask"], shade(s["mask"], 0.6), OL * 0.7)

    return surf


# ---------------------------------------------------------------------------
# Haare
# ---------------------------------------------------------------------------
def strand(p, color, base_dir, length, width, sweep, curl=0.0, flatten=0.45, inset=0.92, seg=7, ol=OL):
    d = Vector(base_dir).normalized()
    base = HC + Vector((d.x * HR.x, d.y * HR.y, d.z * HR.z)) * inset
    g = Vector(sweep)
    p0 = base
    p1 = base + d * length * 0.45
    p2 = base + d * length * 0.6 + g * length * 0.5
    p3 = base + d * length * 0.55 + g * length * 1.0 + Vector((0, curl, 0))
    pts = bezier(p0, p1, p2, p3, seg)
    radii = [width * (1 - i / seg) ** 0.85 for i in range(seg + 1)]
    radii[-1] = 0
    p.add(tube(pts, radii, sides=7, flatten=flatten, ref=lambda q: (q - HC).normalized()), color, ol)


def hair_cap(p, color, front_line=0.35, scale=1.08, back_long=0.0):
    def deform(co):
        rel = co - HC
        # Gesicht frei lassen: vorne unterhalb der Stirnlinie nach innen drücken
        if rel.z < 0.25 and rel.y < front_line:
            # Gesichtsbereich: Haarkappe nach innen ziehen (liegt dann im Kopf)
            k = min(1.0, (front_line - rel.y) / 0.35)
            co = HC + rel * (1 - 0.2 * k)
        if back_long and rel.z > 0.3 and rel.y < 0:
            co.y -= back_long * (-rel.y / HR.y) * min(rel.z, 1)
        return co
    cap = ellipsoid(HC + Vector((0, 0.08, 0.04)), HR * scale, segs=(28, 18), deform=deform)
    p.add(cap, color, OL)


def build_hair(p, s, rng):
    c = s["hair"]
    c2 = s.get("hair_tip", shade(c, 0.85))
    style = s["hair_style"]
    hair_cap(p, c, back_long=0.6 if style in ("long", "ponytail") else 0.0)

    # Pony (Strähnen über der Stirn) – typisches Anime-Merkmal
    bangs = s.get("bangs", 7)
    for i in range(bangs):
        t = i / (bangs - 1)
        x = -0.95 + 1.9 * t
        d = Vector((x * 0.55, 0.55, -0.85))
        length = 1.15 + rng.uniform(-0.15, 0.2) - 0.25 * abs(x)
        strand(p, c if i % 2 else c2, d, length, 0.3, (x * 0.15, -1.0, -0.12), flatten=0.4)

    # Seitensträhnen an den Wangen
    for sx in (-1, 1):
        strand(p, c, (sx * 1.0, 0.1, -0.35), 1.6, 0.3, (sx * 0.05, -1.0, -0.05), flatten=0.45)
        strand(p, c2, (sx * 1.0, 0.25, 0.05), 1.5, 0.32, (sx * 0.1, -1.0, 0.15), flatten=0.45)

    if style == "spiky":
        # große Stacheln nach oben/hinten
        for i in range(16):
            a = -math.pi * 0.85 + 1.7 * math.pi * (i / 15) + rng.uniform(-0.12, 0.12)
            up = rng.uniform(0.45, 1.0)
            d = Vector((math.sin(a) * 0.8, up, math.cos(a) * 0.8 + 0.25))
            strand(p, c if i % 3 else c2, d, rng.uniform(1.5, 2.3), rng.uniform(0.33, 0.45),
                   (math.sin(a) * 0.4, 0.35, 0.6), flatten=0.55)
    elif style == "messy":
        for i in range(14):
            a = -math.pi * 0.8 + 1.6 * math.pi * (i / 13) + rng.uniform(-0.15, 0.15)
            up = rng.uniform(0.2, 0.9)
            d = Vector((math.sin(a), up, math.cos(a) * 0.9 + 0.3))
            strand(p, c if i % 3 else c2, d, rng.uniform(1.0, 1.6), rng.uniform(0.3, 0.4),
                   (math.sin(a) * 0.6, -0.2, 0.5), flatten=0.5)
    elif style in ("long", "ponytail"):
        for i in range(8):
            a = rng.uniform(-math.pi * 0.8, math.pi * 0.8)
            d = Vector((math.sin(a) * 0.8, 0.7, math.cos(a) * 0.6 + 0.4))
            strand(p, c, d, rng.uniform(0.9, 1.3), 0.35, (math.sin(a) * 0.3, -0.4, 0.6), flatten=0.5)
        if style == "long":
            for i in range(9):
                x = -1.0 + 2.0 * i / 8
                strand(p, c if i % 2 else c2, (x * 0.8, -0.1, 1.0), 2.9, 0.42,
                       (x * 0.12, -1.0, 0.18), flatten=0.4, seg=9)
        else:
            # Pferdeschwanz
            base = HC + Vector((0, 0.7, 1.25))
            p.add(torus(base, 0.22, 0.09, rot=Matrix.Rotation(math.radians(70), 3, "X")), s.get("tie", "#ffd34d"), OL * 0.6)
            for i in range(5):
                off = Vector((rng.uniform(-0.15, 0.15), 0, rng.uniform(-0.1, 0.1)))
                pts = bezier(base + off, base + Vector((0, 0.3, 0.9)), base + Vector((0, -1.3, 1.4)),
                             base + Vector((rng.uniform(-0.3, 0.3), -3.2, 1.1)), 9)
                radii = [0.33 * (1 - k / 9) ** 0.7 for k in range(10)]
                radii[-1] = 0
                p.add(tube(pts, radii, sides=7, flatten=0.6), c if i % 2 else c2, OL)
    elif style == "swept":
        # nach hinten gekämmte Stacheln (Kaiser)
        for i in range(14):
            x = rng.uniform(-1.0, 1.0)
            d = Vector((x * 0.7, rng.uniform(0.5, 0.9), rng.uniform(0.2, 0.8)))
            strand(p, c if i % 3 else c2, d, rng.uniform(1.8, 2.6), rng.uniform(0.35, 0.45),
                   (x * 0.3, 0.1, 1.0), flatten=0.5)
        for i in range(7):
            x = -0.9 + 1.8 * i / 6
            strand(p, c2, (x * 0.8, -0.2, 1.0), 2.4, 0.4, (x * 0.2, -1.0, 0.3), flatten=0.45)

    # Antenne / Ahoge (die eine abstehende Strähne)
    if s.get("ahoge", True):
        strand(p, c, (0.1, 1.0, -0.1), 1.3, 0.16, (0.5, -0.3, -0.4), flatten=0.5)


# ---------------------------------------------------------------------------
# Kopf-Accessoires
# ---------------------------------------------------------------------------
def build_head_extras(p, s, rng):
    for acc in s.get("head_acc", []):
        kind = acc["type"]
        if kind == "headband":
            rot = Matrix.Rotation(math.radians(-8), 3, "X")
            p.add(torus(HC + Vector((0, 0.42, 0.0)), 1.42, 0.12, rot=rot, sides=6, flatten=0.5), acc["color"], OL)
            # Plakette vorne
            p.add(rbox(HC + Vector((0, 0.36, -1.47)), (0.6, 0.3, 0.08), bevel=0.04), acc.get("plate", "#c9d1dc"), OL)
            # flatternde Bänder hinten
            for sx in (-1, 1):
                base = HC + Vector((sx * 0.2, 0.38, 1.4))
                pts = bezier(base, base + Vector((sx * 0.3, -0.1, 0.5)), base + Vector((sx * 0.6, -0.6, 1.0)),
                             base + Vector((sx * 0.8, -1.3, 1.3)), 6)
                p.add(tube(pts, [0.16] * 6 + [0.05], sides=6, flatten=0.25), acc["color"], OL)
        elif kind == "horns":
            for sx in (-1, 1):
                base = HC + Vector((sx * 0.75, 1.0, 0.1))
                pts = bezier(base, base + Vector((sx * 0.5, 0.4, 0.2)), base + Vector((sx * 0.9, 0.6, 0.6)),
                             base + Vector((sx * 0.8, 1.4, 0.9)), 8)
                radii = [0.22 * (1 - k / 8) for k in range(9)]
                p.add(tube(pts, radii, sides=8), acc["color"], OL)
        elif kind == "halo":
            p.add(torus(HC + Vector((0, 1.95, 0.35)), 0.9, 0.08, rot=Matrix.Rotation(math.radians(-15), 3, "X"), sides=8),
                  acc["color"], 0)
        elif kind == "hood":
            def deform(co):
                rel = co - HC
                if rel.z < 0.1 and rel.y < 0.75:
                    k = min(1.0, (0.75 - rel.y) / 0.4)
                    zt = rel.z + (0.1 - rel.z) * k
                    co = HC + Vector((rel.x, rel.y, zt))
                return co
            hood = ellipsoid(HC + Vector((0, 0.18, 0.1)), HR * 1.3, segs=(28, 18), deform=deform)
            p.add(hood, acc["color"], OL)
            # Spitze des Kapuzenzipfels
            base = HC + Vector((0, 1.3, 1.0))
            pts = bezier(base, base + Vector((0, 0.3, 0.5)), base + Vector((0, 0.0, 1.0)), base + Vector((0, -0.7, 1.5)), 6)
            p.add(tube(pts, [0.6, 0.5, 0.4, 0.3, 0.2, 0.1, 0], sides=8, flatten=0.7), acc["color"], OL)
        elif kind == "crown_spikes":
            for i in range(5):
                x = -0.6 + 0.3 * i
                base = HC + Vector((x, 1.25, -0.5))
                h = 0.55 if i == 2 else 0.38
                p.add(tube([base, base + Vector((0, h, 0.05))], [0.12, 0], sides=6), acc["color"], OL * 0.7)


# ---------------------------------------------------------------------------
# Körper
# ---------------------------------------------------------------------------
def build_upper_torso(p, s):
    coat, trim, shirt = s["coat"], s["trim"], s["shirt"]
    # Oberkörper / Mantel
    p.add(loft([(2.42, 0.72, 0.5), (2.9, 0.7, 0.5), (3.5, 0.86, 0.53), (3.82, 1.12, 0.54), (4.02, 0.8, 0.46)], sides=20), coat, OL)
    # Hemd sichtbar in der Mantelöffnung (V-Ausschnitt)
    def v_fn(u, v):
        y = 2.5 + 1.45 * v
        w = 0.08 + 0.28 * v
        x = -w + 2 * w * u
        return Vector((x, y, -0.53 - 0.02 * math.cos(math.pi * (u - 0.5))))
    add_panel(p, v_fn, 4, 4, 0.06, shirt, shirt, 0)
    # Mantelkanten (Trim) entlang der Öffnung
    for sx in (-1, 1):
        pts = [Vector((sx * (0.08 + 0.28 * t), 2.45 + 1.5 * t, -0.56)) for t in (0, 0.33, 0.66, 1)]
        p.add(tube(pts, [0.06] * 4, sides=6, flatten=0.6), trim, 0)
    # Kragen
    collar_h = s.get("collar", 0.45)
    p.add(loft([(3.95, 0.62, 0.48), (3.95 + collar_h, 0.78, 0.6, 0, 0.1)], sides=18, caps=False), coat, 0)
    p.add(loft([(3.95, 0.6, 0.46), (3.95 + collar_h, 0.76, 0.58, 0, 0.1)], sides=18, caps=False), shade(coat, 0.7), 0)

    # Schal
    if s.get("scarf"):
        p.add(torus((0, 4.02, 0.0), 0.62, 0.22, sides=10, seg=24), s["scarf"], OL)
        base = Vector((0.35, 3.95, 0.45))
        pts = bezier(base, base + Vector((0.3, -0.1, 0.5)), base + Vector((0.6, -0.4, 1.1)), base + Vector((0.9, -0.9, 1.5)), 6)
        p.add(tube(pts, [0.24, 0.24, 0.22, 0.2, 0.19, 0.18, 0.05], sides=8, flatten=0.35), s["scarf"], OL)

    # Schulterpanzer
    if s.get("pauldrons"):
        for sx in (-1, 1):
            p.add(ellipsoid((sx * 1.05, 3.98, 0), (0.55, 0.32, 0.55)), s["pauldrons"], OL)
            p.add(torus((sx * 1.05, 3.86, 0), 0.52, 0.06, sides=5), trim, 0)

    # Umhang
    if s.get("cape"):
        cape = s["cape"]

        def cape_fn(u, v):
            a = math.radians(-80 + 160 * u)
            r = 0.75 + 0.85 * v
            y = 3.95 - 3.4 * v
            return Vector((math.sin(a) * r, y, 0.45 + math.cos(a) * 0.35 * (0.6 + v) + 0.35 * v))
        add_panel(p, cape_fn, 14, 8, 0.07, cape, shade(s.get("cape_in", cape), 0.6), OL)

    # Gürtel mit Brustgurt (Hunter-Look)
    if s.get("strap", True):
        pts = [Vector((0.75, 3.85, -0.4)), Vector((0.2, 3.3, -0.62)), Vector((-0.45, 2.75, -0.58)), Vector((-0.75, 2.5, -0.3))]
        p.add(tube(pts, [0.08] * 4, sides=6, flatten=0.5), s.get("leather", "#3a2a22"), OL * 0.6)

    # Emblem
    if s.get("emblem"):
        p.add(flat_disc((-0.48, 3.55, -0.58), (0, 0, -1), 0.13, 0.13, 0.05), s["emblem"], 0)


def build_lower_torso(p, s):
    coat = s["coat"]
    # Gürtel
    p.add(loft([(2.05, 0.74, 0.52), (2.42, 0.74, 0.52)], sides=20), s.get("belt", "#2b2230"), OL)
    p.add(rbox((0, 2.23, -0.55), (0.34, 0.26, 0.08), bevel=0.04), s.get("buckle", "#e8c252"), 0)
    # Hose oben
    p.add(loft([(1.85, 0.7, 0.48), (2.1, 0.72, 0.5)], sides=18), s["pants"], OL)

    # Mantelschoß (vorne offen, flattert)
    if s.get("coat_tail", True):
        open_deg = s.get("tail_open", 55)
        length = s.get("tail_len", 1.55)

        def tail_fn(u, v):
            a = math.radians(-180 + open_deg + (360 - 2 * open_deg) * u)
            r = 0.78 + 0.5 * v
            y = 2.35 - length * v
            # nach hinten wehen
            back = 0.25 * v * v
            return Vector((math.sin(a) * r, y, math.cos(a) * r * 0.75 + back))
        add_panel(p, tail_fn, 22, 6, 0.06, coat, s.get("lining", shade(coat, 0.55)), OL)
        # Saum
        pts = []
        for i in range(23):
            u = i / 22
            a = math.radians(-180 + open_deg + (360 - 2 * open_deg) * u)
            pts.append(Vector((math.sin(a) * 1.29, 2.35 - length + 0.04, math.cos(a) * 1.29 * 0.75 + 0.25)))
        p.add(tube(pts, [0.05] * len(pts), sides=5, flatten=0.6), s["trim"], 0)


def build_arm(pieces, s, side):
    sx = 1 if side == "Right" else -1
    coat, trim = s["coat"], s["trim"]
    sleeve = s.get("sleeve", coat)
    up, lo, hand = pieces[side + "UpperArm"], pieces[side + "LowerArm"], pieces[side + "Hand"]
    x = sx * 1.5
    # Schulterkugel (verbindet Arm mit Oberkörper)
    up.add(ellipsoid((sx * 1.28, 3.8, 0), (0.55, 0.46, 0.52)), sleeve, OL)
    up.add(loft([(2.82, 0.33), (3.4, 0.35), (3.9, 0.38)], center=(x, 0, 0), sides=14), sleeve, OL)
    # Unterarm mit weitem Ärmelende
    lo.add(loft([(1.9, 0.38), (2.05, 0.37), (2.5, 0.31), (2.95, 0.33)], center=(x, 0, 0), sides=14), sleeve, OL)
    lo.add(torus((x, 1.96, 0), 0.37, 0.06, sides=5), trim, 0)
    # Hand / Handschuh
    glove = s.get("gloves", s["skin"])
    hand.add(ellipsoid((x, 1.7, -0.02), (0.27, 0.3, 0.27)), glove, OL)
    hand.add(ellipsoid((x - sx * 0.05, 1.68, -0.24), (0.13, 0.16, 0.12)), glove, OL * 0.6)  # Daumen
    if s.get("gauntlet"):
        lo.add(loft([(1.95, 0.36), (2.5, 0.34)], center=(x, 0, 0), sides=10), s["gauntlet"], OL)


def build_leg(pieces, s, side):
    sx = 1 if side == "Right" else -1
    up, lo, foot = pieces[side + "UpperLeg"], pieces[side + "LowerLeg"], pieces[side + "Foot"]
    x = sx * 0.42
    pants, boots = s["pants"], s["boots"]
    up.add(loft([(0.85, 0.31), (1.4, 0.34), (2.0, 0.37)], center=(x, 0, 0), sides=14), pants, OL)
    lo.add(loft([(0.28, 0.33), (0.5, 0.33), (0.9, 0.36), (1.02, 0.4)], center=(x, 0, 0), sides=14), boots, OL)
    lo.add(torus((x, 1.0, 0), 0.39, 0.06, sides=5), s.get("boot_trim", s["trim"]), 0)
    foot.add(rbox((x, 0.17, -0.12), (0.58, 0.34, 0.95), bevel=0.14, segs=3), boots, OL)
    foot.add(rbox((x, 0.04, -0.1), (0.6, 0.08, 0.98), bevel=0.03), shade(boots, 0.5), 0)


def build_hunter(spec):
    rng = random.Random(spec.get("seed", 1))
    pieces = {name: Piece(name) for name in BODY}
    build_head(pieces["Head"], spec)
    build_hair(pieces["Head"], spec, rng)
    build_head_extras(pieces["Head"], spec, rng)
    build_upper_torso(pieces["UpperTorso"], spec)
    build_lower_torso(pieces["LowerTorso"], spec)
    for side in ("Left", "Right"):
        build_arm(pieces, spec, side)
        build_leg(pieces, spec, side)
    return pieces
