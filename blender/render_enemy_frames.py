# Aufruf: blender -b -P blender/render_enemy_frames.py -- <Ausgabeordner>
# Rendert die Gegner aus build_world.py in 8 Bewegungsbildern (transparent, nach rechts schauend).
# Danach macht build_enemy_atlas.py daraus das Pixel-Bild out/Monsters.png.

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import lib  # noqa: E402
import build_world  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

OUT = sys.argv[sys.argv.index("--") + 1]
os.makedirs(OUT, exist_ok=True)

CELL_W, CELL_H = 64, 56  # Zelle eines normalen Gegners in Pixeln (Boss: doppelt)
PX_PER_UNIT = 10.5  # Pixel pro Modell-Einheit beim normalen Gegner
GROUND_PX = 4  # Abstand der Füße vom unteren Bildrand
SUPER = 4  # erst größer rendern, dann sauber verkleinern
ANGLE = math.radians(-38)
FLYERS = {"Kerker", "Schattenreich", "Himmelsthron"}
WINGED = {"Lavahoehle": 0.9, "Schattenreich": 0.75, "Himmelsthron": 0.85}


def pose(theme, i):
    """(Höhe über Boden, Streckung, Neigung nach vorne, Flügelschlag)"""
    if i < 6:
        t = 2 * math.pi * i / 6
        flap = math.sin(t) * 0.45
        if theme in FLYERS:
            return 0.35 + 0.18 * math.sin(t), 1 + 0.04 * math.cos(t), 0.0, flap
        hop = max(0.0, math.sin(t))
        return 0.45 * hop, 1 + 0.14 * math.sin(t), 0.0, flap
    base = 0.35 if theme in FLYERS else 0.0
    if i == 6:  # ausholen
        return base, 0.84, -0.22, 0.5
    return base + 0.1, 1.1, 0.38, -0.4  # zustoßen


def setup(scene):
    scene.render.engine = "BLENDER_WORKBENCH"
    sh = scene.display.shading
    sh.light = "STUDIO"
    sh.color_type = "TEXTURE"
    sh.show_backface_culling = True
    sh.show_object_outline = False
    sh.show_cavity = False
    scene.display.render_aa = "8"
    scene.render.resolution_x = CELL_W * SUPER * 2
    scene.render.resolution_y = CELL_H * SUPER * 2
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = CELL_W / PX_PER_UNIT  # Bildbreite in Einheiten
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    d = Vector((math.sin(ANGLE), -math.cos(ANGLE), 0))
    # Boden (z = 0) liegt GROUND_PX über dem unteren Bildrand
    cam.location = d * 40 + Vector((0, 0, (CELL_H / 2 - GROUND_PX) / PX_PER_UNIT))
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


for theme, fn in build_world.ENEMIES:
    for boss in (False, True):
        lib.clear_scene()
        scene = bpy.context.scene
        piece = fn(boss)
        img = lib.palette_image(os.path.join(OUT, "palette.png"))
        obj, _, _ = lib.piece_to_object(piece, lib.palette_material(img), scene.collection)
        me = obj.data
        # Mitte über dem Ursprung, Füße auf z = 0
        me.transform(Matrix.Translation(Vector((0, 0, -min(v.co.z for v in me.vertices)))))
        obj.location = (0, 0, 0)
        rest = [v.co.copy() for v in me.vertices]
        setup(scene)
        for i in range(8):
            lift, stretch, lean, flap = pose(theme, i)
            start = WINGED.get(theme)
            for v, co in zip(me.vertices, rest):
                z = co.z
                if start and abs(co.x) > start and co.z > 0.8:
                    z += (abs(co.x) - start) * flap
                v.co = Vector((co.x, co.y, z))
            me.update()
            side = 1 / math.sqrt(stretch)
            # vorne ist -Y, Neigung nach vorne = Drehung um +X
            obj.matrix_world = (
                Matrix.Translation(Vector((0, 0, lift)))
                @ Matrix.Rotation(lean, 4, "X")
                @ Matrix.Diagonal(Vector((side, side, stretch, 1)))
            )
            scene.render.filepath = os.path.join(OUT, f"{theme}_{'Boss' if boss else 'Enemy'}_{i}.png")
            bpy.ops.render.render(write_still=True)
print("FERTIG")
