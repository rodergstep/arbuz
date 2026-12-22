"""The boy's own car: a small round hatchback, 3.5 m long. Used by build_village.py (model "car").

The shell is one smooth surface over a coarse cage. Windows, doors, bonnet, tailgate and wheel arches are
cut out of it with outlines seen from the side, the front or above, so every edge is clean, and the paint
keeps the smooth surface's own normals (no dents in the reflections). Front is +Y, wheels stand on z = 0."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

WHEELS = (1.05, -1.02)
RADIUS = 0.345
TRACK = 0.735
# y, half width, lowest, middle, shoulder, then the upper points (x, z) up to the middle line's height.
CAGE = [
    (1.71, 0.66, 0.33, 0.48, 0.62, (0.60, 0.69), (0.46, 0.725), (0.25, 0.74), 0.745),
    (1.61, 0.775, 0.27, 0.50, 0.70, (0.70, 0.785), (0.54, 0.825), (0.29, 0.84), 0.845),
    (1.28, 0.825, 0.24, 0.53, 0.765, (0.745, 0.855), (0.57, 0.90), (0.30, 0.92), 0.925),
    (0.88, 0.84, 0.24, 0.54, 0.80, (0.765, 0.89), (0.60, 0.94), (0.31, 0.965), 0.972),
    (0.70, 0.843, 0.24, 0.54, 0.815, (0.77, 0.90), (0.63, 0.955), (0.33, 0.985), 0.995),
    (0.16, 0.847, 0.24, 0.54, 0.84, (0.775, 0.93), (0.665, 1.36), (0.44, 1.465), 1.485),
    (-0.35, 0.85, 0.24, 0.54, 0.845, (0.777, 0.935), (0.675, 1.385), (0.45, 1.495), 1.515),
    (-0.92, 0.847, 0.24, 0.54, 0.845, (0.772, 0.935), (0.662, 1.37), (0.44, 1.48), 1.50),
    (-1.27, 0.838, 0.24, 0.54, 0.84, (0.755, 0.93), (0.63, 1.31), (0.42, 1.425), 1.445),
    (-1.57, 0.81, 0.26, 0.53, 0.80, (0.71, 0.885), (0.59, 0.96), (0.33, 0.985), 0.99),
    (-1.67, 0.77, 0.29, 0.51, 0.73, (0.68, 0.80), (0.53, 0.84), (0.29, 0.855), 0.86),
    (-1.73, 0.66, 0.35, 0.49, 0.63, (0.60, 0.68), (0.46, 0.71), (0.25, 0.72), 0.725),
]


def shell(levels):
    """The uncut body as a smooth mesh."""
    rows = []
    bm = bmesh.new()
    for y, w, low, mid, shoulder, a, b, c, top in CAGE:
        half = [(w * 0.5, low), (w * 0.93, low + 0.01), (w, low + 0.12), (w * 1.012, mid), (w * 0.99, shoulder), a, b, c]
        ring = [(0, low)] + half + [(0, top)] + [(-x, z) for x, z in reversed(half)]
        rows.append([bm.verts.new((x, y, z)) for x, z in ring])
    n = len(rows[0])
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
    for row in (rows[0], rows[-1]):
        # The nose and the tail: straight strips from side to side.
        for k in range(n // 2):
            ids = [row[k], row[k + 1], row[(n - k - 1) % n], row[(n - k) % n]]
            ids = list(dict.fromkeys(ids))
            if len(ids) > 2:
                bm.faces.new(ids)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("shell")
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new("shell", mesh)
    bpy.context.collection.objects.link(ob)
    ob.modifiers.new("round", "SUBSURF").levels = levels
    smooth = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    return smooth


class Skin:
    def __init__(self, mesh):
        self.points = [v.co.copy() for v in mesh.vertices]
        self.normals = [v.normal.copy() for v in mesh.vertices]
        self.polys = [tuple(p.vertices) for p in mesh.polygons]
        self.tree = BVHTree.FromPolygons(self.points, self.polys)

    def normal(self, p):
        at, _, i, _ = self.tree.find_nearest(p)
        out = Vector()
        for v in self.polys[i]:
            out += self.normals[v] / ((self.points[v] - at).length + 1e-5)
        return out.normalized()

    def hit(self, origin, way):
        at, _, i, _ = self.tree.ray_cast(Vector(origin), Vector(way))
        return at, self.normal(at)


def rounded(points, r, steps=5):
    """A convex outline with round corners."""
    out = []
    n = len(points)
    for i in range(n):
        p, a, b = Vector(points[i]), Vector(points[i - 1]), Vector(points[(i + 1) % n])
        radius = r[i] if isinstance(r, (list, tuple)) else r
        u, v = (a - p).normalized(), (b - p).normalized()
        half = math.acos(max(-1, min(1, u.dot(v)))) / 2
        reach = radius / math.tan(half)
        start, end = p + u * reach, p + v * reach
        for k in range(steps + 1):
            t = k / steps
            out.append(start * (1 - t) ** 2 + p * 2 * t * (1 - t) + end * t * t)
    return out


def shrink(points, by):
    """The outline moved inwards."""
    n = len(points)
    centre = sum(points, Vector((0, 0))) / n
    out = []
    for i in range(n):
        a, p, b = points[i - 1], points[i], points[(i + 1) % n]
        turn = Vector((0, 0))
        for u, v in ((a, p), (p, b)):
            side = Vector((-(v - u).y, (v - u).x)).normalized()
            turn += side if side.dot(centre - p) > 0 else -side
        out.append(p + turn.normalized() * by)
    return out


SIDE, FRONT, TOP = (1, 2), (0, 2), (0, 1)


def flat(p, view):
    return Vector((p[view[0]], p[view[1]]))


def inside(q, outline):
    sign = 0
    for i in range(len(outline)):
        a, b = outline[i - 1], outline[i]
        c = (b - a).cross(q - a)
        if abs(c) < 1e-9:
            continue
        if sign == 0:
            sign = 1 if c > 0 else -1
        elif (c > 0) != (sign > 0):
            return False
    return True


def cut(bm, outline, view, where):
    """Cuts the outline into the faces that `where` accepts; returns the faces inside it."""
    low = Vector((min(p.x for p in outline), min(p.y for p in outline))) - Vector((0.10, 0.10))
    high = Vector((max(p.x for p in outline), max(p.y for p in outline))) + Vector((0.10, 0.10))

    def near():
        return [f for f in bm.faces if where(f) and all(low[k] < flat(f.calc_center_median(), view)[k] < high[k] for k in (0, 1))]

    for i in range(len(outline)):
        a, b = outline[i - 1], outline[i]
        if (b - a).length < 1e-5:
            continue
        # Only the faces this edge crosses, so the lines do not run on over the panel.
        reach = 0.06
        ahead = (b - a).normalized()
        faces = []
        for f in near():
            along = [(flat(v.co, view) - a).dot(ahead) for v in f.verts]
            if max(along) > -reach * 0.02 and min(along) < (b - a).length + reach * 0.02:
                faces.append(f)
        point, side = [0, 0, 0], [0, 0, 0]
        point[view[0]], point[view[1]] = a
        side[view[0]], side[view[1]] = -ahead.y, ahead.x
        geom = faces + list({e for f in faces for e in f.edges}) + list({v for f in faces for v in f.verts})
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=point, plane_no=side)
    return [f for f in near() if inside(flat(f.calc_center_median(), view), outline)]


def sink(bm, faces, depth, slot, wall):
    """Pushes a panel in; its new walls get their own material."""
    before = set(bm.faces)
    keep = set(faces)
    made = bmesh.ops.extrude_face_region(bm, geom=faces)["geom"]
    top = [g for g in made if isinstance(g, bmesh.types.BMFace)]
    bmesh.ops.delete(bm, geom=[f for f in keep if f.is_valid], context="FACES_ONLY")
    moved = {}
    for f in top:
        f.material_index = slot
        for v in f.verts:
            moved.setdefault(v, Vector())
            moved[v] += f.normal
    for v, n in moved.items():
        v.co -= n.normalized() * depth
    for f in bm.faces:
        if f not in before and f not in top:
            f.material_index = wall
    return top


def lathe(b, at, way, profile, material, n=28, tone=(1, 1, 1)):
    """A turned part: profile is (radius, how far along `way`)."""
    way = Vector(way).normalized()
    side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0))).normalized()
    up = side.cross(way)
    rows = []
    for r, d in profile:
        rows.append([b.vert(Vector(at) + way * d + (side * math.cos(math.tau * k / n) + up * math.sin(math.tau * k / n)) * r, tone) for k in range(n)])
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            b.face((r1[k], r1[(k + 1) % n], r0[(k + 1) % n], r0[k]), [(0, 0)] * 4, material)


def tubes_out(b):
    """Turns every face whose corners know their outward direction (tubes) to look that way."""
    for i, ids in enumerate(b.faces):
        if any(b.normals[v] is None for v in ids):
            continue
        p = [Vector(b.verts[v]) for v in ids]
        look = (p[2] - p[0]).cross(p[3 % len(p)] - p[1])
        if look.dot(sum((Vector(b.normals[v]) for v in ids), Vector())) < 0:
            b.faces[i], b.uvs[i] = ids[::-1], b.uvs[i][::-1]


def road_wheel(b, x, y):
    out = (math.copysign(1, x), 0, 0)
    at = (x, y, RADIUS)
    r, w = RADIUS, 0.20
    half = w / 2
    tyre = [(0.64, -0.9), (0.80, -1.0), (0.93, -0.92), (0.985, -0.72), (1.0, -0.5), (1.0, -0.46), (0.975, -0.44), (0.975, -0.36), (1.0, -0.34),
            (1.0, -0.06), (0.975, -0.04), (0.975, 0.04), (1.0, 0.06), (1.0, 0.34), (0.975, 0.36), (0.975, 0.44), (1.0, 0.46), (1.0, 0.5),
            (0.985, 0.72), (0.93, 0.92), (0.80, 1.0), (0.72, 0.96), (0.655, 0.88)]
    lathe(b, at, out, [(p * r, d * half) for p, d in tyre], "rubber", 32)
    lathe(b, at, out, [(0.68 * r, 0.90 * half), (0.665 * r, 0.98 * half), (0.635 * r, 0.94 * half), (0.615 * r, 0.60 * half), (0.56 * r, 0.34 * half),
                       (0.50 * r, 0.42 * half), (0.36 * r, 0.62 * half), (0.30 * r, 0.62 * half)], "wheel", 32)
    lathe(b, at, out, [(0.335 * r, 0.62 * half), (0.32 * r, 0.76 * half), (0.25 * r, 0.96 * half), (0.13 * r, 1.08 * half), (0.0005, 1.12 * half)], "chrome", 24)
    for k in range(10):
        a = math.tau * k / 10
        way = Vector((0, math.cos(a), math.sin(a)))
        spot = Vector(at) + Vector(out) * 0.50 * half + way * 0.465 * r
        lathe(b, spot, Vector(out) + way * 0.25, [(0.030, 0.0), (0.027, 0.004), (0.0005, 0.004)], "soot", 12)


def car(Builder):
    # Light in triangles; the reflections come from a finer version of the same surface.
    smooth, skin = shell(2), Skin(shell(4))
    names = ["car_paint", "cab_glass", "rubber", "chrome", "soot"]
    PAINT, GLASS, RUBBER, CHROME, SOOT = range(5)
    bm = bmesh.new()
    bm.from_mesh(smooth)
    for f in bm.faces:
        f.material_index = PAINT
    for s in (1, -1):
        def beside(f, s=s):
            return f.material_index == PAINT and f.calc_center_median().x * s > 0.45 and f.normal.x * s > 0.30

        # Wheel arches: open through the side and the floor.
        for y in WHEELS:
            ring = [Vector((y + math.cos(math.tau * k / 32) * 0.405, RADIUS + 0.01 + math.sin(math.tau * k / 32) * 0.405)) for k in range(32)]
            gone = cut(bm, ring, SIDE, lambda f, s=s: f.calc_center_median().x * s > 0.42)
            bmesh.ops.delete(bm, geom=gone, context="FACES")
        # Side windows, each in a chrome frame with a rubber seal.
        panes = (([(0.50, 0.955), (0.10, 1.335), (-0.335, 1.365), (-0.335, 0.955)], (0.03, 0.05, 0.04, 0.04)),
                 ([(-0.415, 0.955), (-0.415, 1.365), (-0.93, 1.345), (-1.21, 0.965)], (0.04, 0.04, 0.09, 0.07)))
        for points, r in panes:
            pane = rounded(points, r)
            for f in cut(bm, pane, SIDE, beside):
                f.material_index = CHROME
            seal = cut(bm, shrink(pane, 0.013), SIDE, lambda f, s=s: f.material_index == CHROME and f.calc_center_median().x * s > 0)
            for f in seal:
                f.material_index = RUBBER
            glass = cut(bm, shrink(pane, 0.024), SIDE, lambda f, s=s: f.material_index == RUBBER and f.calc_center_median().x * s > 0)
            sink(bm, glass, 0.010, GLASS, RUBBER)
        # The door, and the little flap for the petrol.
        door = rounded([(0.63, 0.335), (0.63, 0.885), (-0.375, 0.90), (-0.375, 0.335)], (0.10, 0.05, 0.03, 0.10))
        cap = [Vector((-1.18 + math.cos(math.tau * k / 24) * 0.065, 0.83 - 0.02 + math.sin(math.tau * k / 24) * 0.065)) for k in range(24)]
        for outline in (door, cap):
            seam = cut(bm, outline, SIDE, beside)
            for f in seam:
                f.material_index = SOOT
            for f in cut(bm, shrink(outline, 0.009), SIDE, lambda f, s=s: f.material_index == SOOT and f.calc_center_median().x * s > 0):
                f.material_index = PAINT
            sink(bm, [f for f in bm.faces if f.material_index == SOOT and f.calc_center_median().x * s > 0 and all(abs(e.calc_length()) >= 0 for e in f.edges) and f.normal.x * s > 0.3 and skin.tree.find_nearest(f.calc_center_median())[3] < 0.002], 0.014, SOOT, SOOT)

    def pane_across(points, r, view, where):
        outline = rounded(points, r)
        for f in cut(bm, outline, view, lambda f: f.material_index == PAINT and where(f)):
            f.material_index = CHROME
        for f in cut(bm, shrink(outline, 0.014), view, lambda f: f.material_index == CHROME and where(f)):
            f.material_index = RUBBER
        sink(bm, cut(bm, shrink(outline, 0.028), view, lambda f: f.material_index == RUBBER and where(f)), 0.010, GLASS, RUBBER)

    def seam_across(points, r, view, where):
        outline = rounded(points, r)
        for f in cut(bm, outline, view, lambda f: f.material_index == PAINT and where(f)):
            f.material_index = SOOT
        for f in cut(bm, shrink(outline, 0.009), view, lambda f: f.material_index == SOOT and where(f)):
            f.material_index = PAINT
        sink(bm, [f for f in bm.faces if f.material_index == SOOT and where(f) and skin.tree.find_nearest(f.calc_center_median())[3] < 0.002], 0.014, SOOT, SOOT)

    def screen(f):
        c = f.calc_center_median()
        return 0.05 < c.y < 0.80 and f.normal.y > 0.25 and f.normal.z > 0.2 and abs(c.x) < 0.66

    def back(f):
        return f.calc_center_median().y < -1.15 and f.normal.y < -0.25

    pane_across([(-0.60, 1.035), (0.60, 1.035), (0.505, 1.385), (-0.505, 1.385)], 0.07, FRONT, screen)
    pane_across([(-0.545, 1.02), (0.545, 1.02), (0.45, 1.335), (-0.45, 1.335)], 0.08, FRONT, back)
    seam_across([(-0.64, 0.80), (0.64, 0.80), (0.56, 1.585), (-0.56, 1.585)], (0.05, 0.05, 0.14, 0.14), TOP, lambda f: f.normal.z > 0.35 and f.calc_center_median().y > 0.70)
    # The grille: a dark mouth with chrome bars.
    mouth = rounded([(-0.29, 0.50), (0.29, 0.50), (0.29, 0.665), (-0.29, 0.665)], 0.05)
    ahead = cut(bm, mouth, FRONT, lambda f: f.material_index == PAINT and f.calc_center_median().y > 1.5)
    for f in ahead:
        f.material_index = CHROME
    sink(bm, cut(bm, shrink(mouth, 0.016), FRONT, lambda f: f.material_index == CHROME and f.calc_center_median().y > 1.5), 0.045, SOOT, SOOT)

    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
    mesh = bpy.data.meshes.new("CarBody")
    bm.to_mesh(mesh)
    bm.free()
    for name in names:
        mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
    mesh.uv_layers.new(name="UVMap")
    tint = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    for d in tint.data:
        d.color = (1, 1, 1, 1)
    # Panels take the uncut surface's normals; the walls of the seams stay flat.
    normals = []
    for p in mesh.polygons:
        p.use_smooth = True
        near = skin.normal(p.center)
        for v in p.vertices:
            normals.append(tuple(skin.normal(mesh.vertices[v].co) if near.dot(p.normal) > 0.85 else p.normal))
    mesh.normals_split_custom_set(normals)
    bpy.context.collection.objects.link(bpy.data.objects.new("CarBody", mesh))

    b = Builder("CarParts")
    for s in (1, -1):
        for y in WHEELS:
            road_wheel(b, s * TRACK, y)
            # A dark well over the wheel, and a painted lip round the opening.
            arc = [math.radians(a) for a in range(-12, 193, 12)]
            rows, copy = [], []
            for a in arc:
                spot = Vector((0, y + math.cos(a) * 0.405, RADIUS + 0.01 + math.sin(a) * 0.405))
                edge, _, _, _ = skin.tree.ray_cast(spot + Vector((s * 1.4, 0, 0)), Vector((-s, 0, 0)))
                rim = min(abs(edge.x), 0.84) - 0.004 if edge else 0.46
                for side in (rows, copy):
                    side.append([b.vert(spot + Vector((s * x, 0, 0))) for x in (0.44, max(0.46, rim))])
            for r0, r1 in zip(rows, rows[1:]):
                b.face((r0[0], r0[1], r1[1], r1[0]), [(0, 0)] * 4, "soot")
            for r0, r1 in zip(copy, copy[1:]):
                b.face((r1[0], r1[1], r0[1], r0[0]), [(0, 0)] * 4, "soot")
            for order in (arc, arc[::-1]):
                hole = [b.vert((s * 0.44, y + math.cos(a) * 0.405, RADIUS + 0.01 + math.sin(a) * 0.405)) for a in order]
                b.face(hole, [(0, 0)] * len(hole), "soot", False)
            lip = []
            for k in range(33):
                a = math.radians(-9 + 198 * k / 32)
                at, _ = skin.hit((s * 1.4, y + math.cos(a) * 0.418, max(0.262, RADIUS + 0.01 + math.sin(a) * 0.418)), (-s, 0, 0))
                lip.append(at)
            b.tube(lip, [0.017] * len(lip), "car_paint", 10)
        # Door handle, mirror, chrome strip along the side.
        at, n = skin.hit((s * 1.4, -0.24, 0.83), (-s, 0, 0))
        b.tube([at + n * 0.004 + Vector((0, 0.075, 0)), at + n * 0.030 + Vector((0, 0.055, 0)), at + n * 0.032 + Vector((0, -0.055, 0)), at + n * 0.004 + Vector((0, -0.075, 0))], [0.011, 0.012, 0.012, 0.011], "chrome", 10)
        at, n = skin.hit((s * 1.4, 0.50, 0.935), (-s, 0, 0))
        head = at + Vector((s * 0.115, 0.02, 0.075))
        b.tube([at, at + Vector((s * 0.06, 0.01, 0.02)), head], [0.014, 0.012, 0.012], "chrome", 10)
        lathe(b, head, (0, 1, 0), [(0.0005, -0.018), (0.062, -0.018), (0.070, -0.022), (0.075, -0.012), (0.070, 0.020), (0.048, 0.044), (0.0005, 0.054)], "chrome", 28)
        strip = []
        for k in range(25):
            at, n = skin.hit((s * 1.4, 0.60 - 1.18 * k / 24, 0.60), (-s, 0, 0))
            strip.append(at + n * 0.010)
        b.tube(strip, [0.004] + [0.010] * 23 + [0.004], "chrome", 8)
        # Round headlamps: a chrome bowl, a bright reflector, a domed glass.
        at, n = skin.hit((s * 0.50, 2.4, 0.60), (0, -1, 0))
        way = Vector((s * 0.10, 1, 0.02)).normalized()
        base = Vector((s * 0.50, at.y - 0.055, 0.605))
        lathe(b, base, way, [(0.135, -0.06), (0.140, 0.06), (0.136, 0.088), (0.120, 0.094), (0.113, 0.080)], "chrome", 28)
        lathe(b, base, way, [(0.114, 0.080), (0.106, 0.100), (0.082, 0.117), (0.045, 0.128), (0.0005, 0.132)], "headlamp", 28)
        for r in (0.035, 0.075):
            lathe(b, base, way, [(r - 0.004, 0.131 - r * 0.16), (r, 0.1345 - r * 0.16), (r + 0.004, 0.130 - r * 0.17)], "headlamp", 28)
        at, n = skin.hit((s * 0.665, 2.4, 0.445), (0, -1, 0))
        lathe(b, at - n * 0.01, n, [(0.044, 0.0), (0.044, 0.018), (0.038, 0.020)], "chrome", 20)
        lathe(b, at - n * 0.01, n, [(0.038, 0.018), (0.030, 0.030), (0.0005, 0.036)], "lamp_amber", 20)
        # Tail lamps: red over amber in a chrome surround.
        for z, r, glow in ((0.70, 0.066, "lamp_red"), (0.565, 0.050, "lamp_amber")):
            at, n = skin.hit((s * 0.575, -2.4, z), (0, 1, 0))
            lathe(b, at - n * 0.02, n, [(r + 0.012, 0.0), (r + 0.012, 0.034), (r, 0.038)], "chrome", 28)
            lathe(b, at - n * 0.02, n, [(r, 0.034), (r * 0.8, 0.050), (r * 0.4, 0.058), (0.0005, 0.060)], glow, 28)
        # Wipers.
        foot, n = skin.hit((s * 0.20 - 0.06, 0.715, 2.0), (0, 0, -1))
        tip, m = skin.hit((s * 0.20 + 0.26, 3.0, 1.115), (0, -1, 0))
        b.tube([foot, foot + n * 0.02, tip + m * 0.012], [0.010, 0.008, 0.005], "rubber", 8)
    # Bumpers: a polished bar bent round each end, on two short irons.
    for end, reach, z in ((1, 1.765, 0.40), (-1, 1.785, 0.42)):
        bar = []
        for k in range(29):
            a = math.radians(-82 + 164 * k / 28)
            x = math.copysign(abs(math.sin(a)) ** 0.75, a) * 0.80
            bar.append(Vector((x, end * (reach - 0.36 * (1 - math.cos(a) ** 0.55)), z)))
        for dz, r in ((0.030, 0.030), (0.0, 0.040), (-0.030, 0.030)):
            b.tube([p + Vector((0, 0, dz)) for p in bar], [r * 0.4] + [r] * 27 + [r * 0.4], "chrome", 12)
        for x in (-0.38, 0.38):
            b.box((x, end * (reach - 0.09), z), (0.05, 0.20, 0.05), "soot")
        b.box((0, end * (reach + 0.050), z + 0.005), (0.40, 0.014, 0.10), "chrome", None, (1, 1, 1), 0.004)
        b.box((0, end * (reach + 0.058), z + 0.005), (0.375, 0.010, 0.08), "trim", None, (1, 1, 1), 0.003)
    for k in range(4):
        z = 0.528 + k * 0.036
        bar = [skin.hit((x, 2.4, z), (0, -1, 0)) for x in [-0.265 + 0.53 * i / 12 for i in range(13)]]
        b.tube([p - n * 0.012 for p, n in bar], [0.0085] * 13, "chrome", 8)
    # A badge on the nose, a handle on the tailgate, the exhaust and the floor.
    at, n = skin.hit((0, 2.4, 0.725), (0, -1, 0))
    lathe(b, at, n, [(0.032, 0.0), (0.030, 0.008), (0.0005, 0.011)], "chrome", 20)
    at, n = skin.hit((0, -2.4, 0.80), (0, 1, 0))
    b.tube([at + Vector((x, 0, 0)) + n * d for x, d in ((-0.09, 0.0), (-0.075, 0.022), (0.075, 0.022), (0.09, 0.0))], [0.009, 0.011, 0.011, 0.009], "chrome", 10)
    b.tube([(-0.42, -1.30, 0.25), (-0.42, -1.62, 0.25), (-0.42, -1.76, 0.245)], [0.026, 0.026, 0.028], "chrome", 14, (1, 1, 1), "soot")
    tubes_out(b)
    b.build(recalc=True)
