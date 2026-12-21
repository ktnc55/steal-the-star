# Aufruf:  blender -b -P blender/build_hunters.py -- [Class1 Class2 ...] [--preview-only]
# Erzeugt pro Klasse: assets/hunters/<id>.fbx, Vorschaubild, Palette und SkinData.luau

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import lib  # noqa: E402
from hunter import build_hunter, BODY  # noqa: E402
from specs import HUNTERS  # noqa: E402

ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "assets", "hunters")
PREVIEW = os.path.join(ROOT, "assets", "previews")
os.makedirs(OUT, exist_ok=True)
os.makedirs(PREVIEW, exist_ok=True)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
preview_only = "--preview-only" in argv
wanted = [a for a in argv if not a.startswith("--")]


def lua_vec(v):
    return "Vector3.new(%.4f, %.4f, %.4f)" % (v.x, v.y, v.z)


skin_entries = []

for spec in HUNTERS:
    if wanted and spec["id"] not in wanted:
        continue
    lib.clear_scene()
    pieces = build_hunter(spec)
    img = lib.palette_image(os.path.join(OUT, spec["id"] + "_palette.png"))
    mat = lib.palette_material(img)
    col = bpy.context.scene.collection
    objs = []
    parts = []
    tris = 0
    for name, piece in pieces.items():
        obj, center, size = lib.piece_to_object(piece, mat, col)
        objs.append(obj)
        pt = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        tris += pt
        if pt > 8000:
            print("  %s: %d Dreiecke" % (name, pt))
        offset = center - BODY[name]
        parts.append((name, size, offset))
    print("[%s] Dreiecke gesamt: %d" % (spec["id"], tris))

    lib.render_preview(os.path.join(PREVIEW, spec["id"] + "_front.png"), objs, angle_deg=-30)
    if not preview_only:
        lib.render_preview(os.path.join(PREVIEW, spec["id"] + "_side.png"), objs, angle_deg=-100)
        lib.export_fbx(os.path.join(OUT, spec["id"] + ".fbx"), objs)
        lines = ['\t%s = {\n\t\tName = "%s",\n\t\tParts = {' % (spec["id"], spec["name"])]
        for name, size, offset in parts:
            lines.append("\t\t\t%s = { Size = %s, Offset = %s }," % (name, lua_vec(size), lua_vec(offset)))
        lines.append("\t\t},\n\t},")
        skin_entries.append("\n".join(lines))

if skin_entries and not wanted:
    path = os.path.join(ROOT, "src", "shared", "SkinData.luau")
    with open(path, "w", encoding="utf-8") as f:
        f.write("--!nocheck\n-- AUTOMATISCH ERZEUGT von blender/build_hunters.py – nicht von Hand ändern.\n")
        f.write("-- Größe und Versatz jedes Skin-Teils relativ zum passenden R15-Körperteil (in Studs).\n\n")
        f.write("return {\n" + "\n".join(skin_entries) + "\n}\n")
    print("SkinData geschrieben:", path)
