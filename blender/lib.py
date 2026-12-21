# Hilfsfunktionen für den Blender-Generator.
# Alle Formen werden in "Roblox-Koordinaten" gebaut:
#   x = rechts (vom Charakter aus), y = oben, z = hinten  (vorne ist -z)
# Erst beim Erzeugen der Blender-Objekte wird nach Blender umgerechnet.

import math
import bmesh
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

OUTLINE_COLOR = (12, 10, 18)
GRID = 16  # Palette: 16 x 16 Farben
CELL_PX = 16

# Roblox -> Blender (Rotation, keine Spiegelung)
R2B = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))

_palette = []


def hexcol(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def color_index(c):
    if isinstance(c, str):
        c = hexcol(c)
    c = tuple(int(v) for v in c)
    if c not in _palette:
        if len(_palette) >= GRID * GRID:
            raise RuntimeError("Palette voll")
        _palette.append(c)
    return _palette.index(c)


def uv_for(c):
    i = color_index(c)
    return Vector((((i % GRID) + 0.5) / GRID, 1 - ((i // GRID) + 0.5) / GRID))


def mix(c1, c2, t):
    a, b = hexcol(c1) if isinstance(c1, str) else c1, hexcol(c2) if isinstance(c2, str) else c2
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def shade(c, f):
    """f < 1 dunkler, f > 1 heller"""
    a = hexcol(c) if isinstance(c, str) else c
    if f < 1:
        return tuple(int(v * f) for v in a)
    return tuple(int(v + (255 - v) * (f - 1)) for v in a)


def palette_image(path):
    size = GRID * CELL_PX
    img = bpy.data.images.new("palette", size, size, alpha=False)
    px = [0.0] * (size * size * 4)
    for i, c in enumerate(_palette):
        gx, gy = i % GRID, i // GRID
        for yy in range(CELL_PX):
            for xx in range(CELL_PX):
                x = gx * CELL_PX + xx
                y = size - 1 - (gy * CELL_PX + yy)
                k = (y * size + x) * 4
                # sRGB-Werte direkt (Bild wird als sRGB gespeichert)
                px[k] = c[0] / 255
                px[k + 1] = c[1] / 255
                px[k + 2] = c[2] / 255
                px[k + 3] = 1
    img.pixels = px
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


# ---------------------------------------------------------------------------
# Piece = ein Körperteil (wird zu einem MeshPart in Roblox)
# ---------------------------------------------------------------------------
class Piece:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def add(self, tmp, color, outline=0.0, smooth=True):
        """Fügt ein temporäres bmesh (in Roblox-Koordinaten) hinzu."""
        uvl = tmp.loops.layers.uv.active or tmp.loops.layers.uv.new("UVMap")
        uv = uv_for(color)
        for f in tmp.faces:
            f.smooth = smooth
            for l in f.loops:
                l[uvl].uv = uv
        if outline > 0:
            add_hull(tmp, outline)
        me = bpy.data.meshes.new("tmp")
        tmp.to_mesh(me)
        tmp.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)


def add_hull(bm, t):
    """Inverted-Hull-Umriss: vergrößerte, umgedrehte Kopie in Schwarz."""
    uvl = bm.loops.layers.uv.active
    bm.normal_update()
    black = uv_for(OUTLINE_COLOR)
    old_faces = list(bm.faces)
    vmap = {}
    for v in list(bm.verts):
        n = v.normal if v.normal.length > 0 else Vector((0, 1, 0))
        vmap[v] = bm.verts.new(v.co + n * t)
    for f in old_faces:
        verts = [vmap[l.vert] for l in reversed(f.loops)]
        try:
            nf = bm.faces.new(verts)
        except ValueError:
            continue
        nf.smooth = True
        for l in nf.loops:
            l[uvl].uv = black


def _tmp():
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    return bm


# ---------------------------------------------------------------------------
# Grundformen
# ---------------------------------------------------------------------------
def ellipsoid(center, radii, segs=(24, 14), deform=None, rot=None):
    bm = _tmp()
    bmesh.ops.create_uvsphere(bm, u_segments=segs[0], v_segments=segs[1], radius=1.0)
    for v in bm.verts:
        co = Vector((v.co.x * radii[0], v.co.z * radii[1], v.co.y * radii[2]))
        if rot:
            co = rot @ co
        co = co + Vector(center)
        if deform:
            co = deform(co)
        v.co = co
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    return bm


def rbox(center, size, bevel=0.08, rot=None, segs=2):
    bm = _tmp()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=segs, affect="EDGES", profile=0.5)
    for v in bm.verts:
        co = v.co
        if rot:
            co = rot @ co
        v.co = co + Vector(center)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    return bm


def loft(levels, center=(0, 0, 0), sides=20, axis="y", angle0=0.0, caps=True):
    """Körper aus Querschnitten. levels = [(höhe, rx, rz), ...] (rz optional, auch (h, rx, rz, dx, dz))"""
    bm = _tmp()
    rings = []
    cx, cy, cz = center
    for lv in levels:
        h, rx = lv[0], lv[1]
        rz = lv[2] if len(lv) > 2 else rx
        dx = lv[3] if len(lv) > 3 else 0
        dz = lv[4] if len(lv) > 4 else 0
        ring = []
        for i in range(sides):
            a = angle0 + 2 * math.pi * i / sides
            x, z = math.sin(a) * rx + dx, math.cos(a) * rz + dz
            if axis == "y":
                co = Vector((cx + x, cy + h, cz + z))
            elif axis == "x":
                co = Vector((cx + h, cy + x, cz + z))
            else:
                co = Vector((cx + x, cy + z, cz + h))
            ring.append(bm.verts.new(co))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    if caps:
        bm.faces.new(list(reversed(rings[0])) if axis != "x" else rings[0])
        bm.faces.new(rings[-1] if axis != "x" else list(reversed(rings[-1])))
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    return bm


def bezier(p0, p1, p2, p3, n):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append(p0 * u**3 + p1 * 3 * u * u * t + p2 * 3 * u * t * t + p3 * t**3)
    return pts


def tube(points, radii, sides=8, flatten=1.0, ref=None, cap_start=True):
    """Röhre entlang Punkten. Letzter Radius 0 -> Spitze.
    flatten < 1 macht den Querschnitt flach (für Haarsträhnen, Bänder).
    ref(p) liefert die Richtung, entlang der abgeflacht wird."""
    bm = _tmp()
    pts = [Vector(p) for p in points]
    n = len(pts)
    rings = []
    tip = None
    prev_side = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        r = radii[i]
        if r <= 1e-4 and i == n - 1:
            tip = bm.verts.new(p)
            break
        up_ref = ref(p) if ref else Vector((0, 1, 0))
        side = t.cross(up_ref)
        if side.length < 1e-4:
            side = prev_side if prev_side is not None else t.orthogonal()
        side.normalize()
        if prev_side is not None and side.dot(prev_side) < 0:
            side = -side
        prev_side = side
        up = side.cross(t).normalized()
        ring = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            co = p + side * math.cos(a) * r + up * math.sin(a) * r * flatten
            ring.append(bm.verts.new(co))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
    if tip is not None:
        last = rings[-1]
        for k in range(sides):
            bm.faces.new((last[k], last[(k + 1) % sides], tip))
    elif rings:
        bm.faces.new(rings[-1])
    if cap_start and rings:
        bm.faces.new(list(reversed(rings[0])))
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    return bm


def torus(center, R, r, rot=None, seg=28, sides=8, arc=2 * math.pi, flatten=1.0):
    pts = []
    closed = arc >= 2 * math.pi - 1e-6
    count = seg if closed else seg + 1
    for i in range(count):
        a = arc * i / seg
        p = Vector((math.cos(a) * R, 0, math.sin(a) * R))
        if rot:
            p = rot @ p
        pts.append(p + Vector(center))
    if closed:
        pts.append(pts[0])
    return tube(pts, [r] * len(pts), sides=sides, flatten=flatten)


def panel(fn, nu, nv, thickness):
    """Dicke Fläche (z. B. Mantelschoß, Umhang). fn(u, v) -> Vector.
    Liefert (bm, front_faces, back_faces), damit Innen-/Außenfarbe unterschiedlich sein kann."""
    bm = _tmp()
    grid = [[Vector(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    normals = [[None] * (nv + 1) for _ in range(nu + 1)]
    for i in range(nu + 1):
        for j in range(nv + 1):
            du = grid[min(i + 1, nu)][j] - grid[max(i - 1, 0)][j]
            dv = grid[i][min(j + 1, nv)] - grid[i][max(j - 1, 0)]
            nrm = du.cross(dv)
            normals[i][j] = nrm.normalized() if nrm.length > 1e-6 else Vector((0, 0, 1))
    outer = [[bm.verts.new(grid[i][j] + normals[i][j] * thickness / 2) for j in range(nv + 1)] for i in range(nu + 1)]
    inner = [[bm.verts.new(grid[i][j] - normals[i][j] * thickness / 2) for j in range(nv + 1)] for i in range(nu + 1)]
    front, back = [], []
    for i in range(nu):
        for j in range(nv):
            front.append(bm.faces.new((outer[i][j], outer[i + 1][j], outer[i + 1][j + 1], outer[i][j + 1])))
            back.append(bm.faces.new((inner[i][j], inner[i][j + 1], inner[i + 1][j + 1], inner[i + 1][j])))
    # Ränder
    for i in range(nu):
        bm.faces.new((outer[i][0], inner[i][0], inner[i + 1][0], outer[i + 1][0]))
        bm.faces.new((outer[i][nv], outer[i + 1][nv], inner[i + 1][nv], inner[i][nv]))
    for j in range(nv):
        bm.faces.new((outer[0][j], outer[0][j + 1], inner[0][j + 1], inner[0][j]))
        bm.faces.new((outer[nu][j], inner[nu][j], inner[nu][j + 1], outer[nu][j + 1]))
    return bm, front, back


def add_panel(piece, fn, nu, nv, thickness, color_out, color_in, outline=0.0):
    bm, front, back = panel(fn, nu, nv, thickness)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    uvl = bm.loops.layers.uv.active

    # Außenseite = weiter weg von der Körperachse
    def dist(faces):
        tot = 0.0
        for f in faces:
            c = f.calc_center_median()
            tot += math.hypot(c.x, c.z)
        return tot / max(len(faces), 1)
    if dist(back) > dist(front):
        front, back = back, front
    # Normalen prüfen: "front" soll von der Mitte weg zeigen -> wird über ref entschieden
    uo, ui = uv_for(color_out), uv_for(color_in)
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[uvl].uv = uo
    for f in back:
        for l in f.loops:
            l[uvl].uv = ui
    if outline > 0:
        add_hull(bm, outline)
    me = bpy.data.meshes.new("tmp")
    bm.to_mesh(me)
    bm.free()
    piece.bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def flat_disc(center, normal, rx, ry, depth=0.02, up_hint=(0, 1, 0), seg=20, tilt=0.0):
    """Flache Ellipse (Augen, Glanzpunkte), ausgerichtet nach normal."""
    n = Vector(normal).normalized()
    up = Vector(up_hint)
    side = up.cross(n)
    if side.length < 1e-4:
        side = n.orthogonal()
    side.normalize()
    up = n.cross(side).normalized()
    if tilt:
        rot = Matrix.Rotation(tilt, 3, n)
        side, up = rot @ side, rot @ up
    bm = _tmp()
    c = Vector(center)
    front, backv = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        p = c + side * math.cos(a) * rx + up * math.sin(a) * ry
        front.append(bm.verts.new(p + n * depth / 2))
        backv.append(bm.verts.new(p - n * depth / 2))
    bm.faces.new(front)
    bm.faces.new(list(reversed(backv)))
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((front[i], backv[i], backv[j], front[j]))
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    return bm


class Surface:
    """Raycast auf eine Form, um Details (Augen usw.) genau auf die Oberfläche zu setzen."""

    def __init__(self, bm):
        self.bm = bm.copy()
        self.tree = BVHTree.FromBMesh(self.bm)

    def hit(self, origin, direction):
        loc, nrm, _, _ = self.tree.ray_cast(Vector(origin), Vector(direction).normalized())
        return loc, nrm


# ---------------------------------------------------------------------------
# Export
# ---------------------------------------------------------------------------
def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _palette.clear()
    color_index(OUTLINE_COLOR)


def piece_to_object(piece, material, collection):
    me = bpy.data.meshes.new(piece.name)
    piece.bm.to_mesh(me)
    piece.bm.free()
    # Bounding-Box in Roblox-Koordinaten (vor der Umrechnung)
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    lo = Vector((min(xs), min(ys), min(zs)))
    hi = Vector((max(xs), max(ys), max(zs)))
    center = (lo + hi) / 2
    size = hi - lo
    # Ursprung in die Mitte, dann nach Blender drehen
    me.transform(Matrix.Translation(-center))
    me.transform(R2B)
    me.materials.append(material)
    obj = bpy.data.objects.new(piece.name, me)
    obj.location = R2B @ center
    collection.objects.link(obj)
    return obj, center, size


def palette_material(img):
    mat = bpy.data.materials.new("Palette")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    return mat


def export_fbx(path, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="-Z",
        axis_up="Y",
        object_types={"MESH"},
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
        bake_space_transform=True,
    )


def render_preview(path, objects, angle_deg=-35, size=(900, 1100), ortho_scale=None, target=None, elevation=8):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_backface_culling = True
    scene.display.shading.show_object_outline = False
    scene.display.shading.show_cavity = False
    scene.display.render_aa = "8"
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("w")
    world.color = (0.55, 0.62, 0.72)
    scene.world = world
    bpy.context.view_layer.update()
    scene.display.shading.background_type = "VIEWPORT"
    scene.display.shading.background_color = (0.55, 0.62, 0.72)
    scene.view_settings.view_transform = "Standard"

    # Bounding-Box aller Objekte
    pts = []
    for o in objects:
        for c in o.bound_box:
            pts.append(o.matrix_world @ Vector(c))
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    center = target if target is not None else (lo + hi) / 2
    height = (hi - lo).length

    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale or height * 1.0
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    a = math.radians(angle_deg)
    e = math.radians(elevation)
    # Blender: vorne ist -Y
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = center + d * 40
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
