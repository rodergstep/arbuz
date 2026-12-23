"""Builds the realistic village models: hata, broadleaf tree, wattle fence, grass and wild flowers.

Run: Blender --background --factory-startup --python tools/blender/build_village.py -- [name ...] [--preview]
Writes assets/models/village/<name>.glb. Surfaces carry only a material *name*; the game binds the shared
scanned sets by that name (game/art/real_materials.gd), so the files stay small. UVs are in metres.
Vertex colour: on buildings a tint (dirt, shade); on plants R = wind (0 root, 1 tip), G = random, B = shade.
Fronts face Blender +Y (Godot -Z). --preview renders clay views to build/art/<name>/.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import land_things
import river_things  # noqa: E402
import card_things  # noqa: E402
import treasures  # noqa: E402
import village_car  # noqa: E402
import play_things  # noqa: E402
import village_things  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "village")
WHITE = (1.0, 1.0, 1.0)


class Builder:
    """Collects vertices with uv, colour and optional normals for one object."""

    def __init__(self, name):
        self.name = name
        self.verts, self.faces, self.uvs, self.cols, self.mats, self.normals = [], [], [], [], [], []
        self.slots = []
        self.smooth = []

    def slot(self, material):
        if material not in self.slots:
            self.slots.append(material)
        return self.slots.index(material)

    def vert(self, co, col=WHITE, normal=None):
        self.verts.append(tuple(co))
        self.cols.append(col)
        self.normals.append(normal)
        return len(self.verts) - 1

    def face(self, ids, uvs, material, smooth=True):
        self.faces.append(tuple(ids))
        self.uvs.append(uvs)
        self.mats.append(self.slot(material))
        self.smooth.append(smooth)

    def box(self, centre, size, material, rot=None, col=WHITE, bevel=0.012, along=None, jitter=0.0):
        """A bevelled board. The grain (v) runs along the longest side unless `along` says otherwise."""
        rot = rot or Matrix.Identity(3)
        half = [s / 2 for s in size]
        b = min(bevel, min(half) * 0.45)
        long_axis = along if along is not None else max(range(3), key=lambda i: size[i])
        shift = (random.random() * 3, random.random() * 3)
        ids = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for axis in range(3):
                        p = [sx * half[0], sy * half[1], sz * half[2]]
                        for k in range(3):
                            if k != axis:
                                p[k] -= math.copysign(b, p[k])
                        q = Vector(p) + Vector([random.uniform(-jitter, jitter) for _ in range(3)])
                        ids[(sx, sy, sz, axis)] = (self.vert(Vector(centre) + rot @ q, col), p)

        def uv(p, axis):
            others = [k for k in range(3) if k != axis]
            if long_axis in others:
                other = others[0] if others[1] == long_axis else others[1]
                return (p[other] + shift[0], p[long_axis] + shift[1])
            return (p[others[0]] + shift[0], p[others[1]] + shift[1])

        def quad(keys, axis):
            pts = [Vector(ids[k][1]) for k in keys]
            normal = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            if normal.dot(sum(pts, Vector())) < 0:
                keys = keys[::-1]
            self.face([ids[k][0] for k in keys], [uv(ids[k][1], axis) for k in keys], material, False)

        for axis in range(3):
            a, c = [k for k in range(3) if k != axis]
            for s in (-1, 1):
                ring = []
                for sa, sc in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    key = [0, 0, 0, axis]
                    key[axis], key[a], key[c] = s, sa, sc
                    ring.append(tuple(key))
                quad(ring, axis)
            for sa in (-1, 1):
                for sc in (-1, 1):
                    ring = []
                    for s, which in ((-1, a), (1, a), (1, c), (-1, c)):
                        key = [0, 0, 0, which]
                        key[axis], key[a], key[c] = s, sa, sc
                        ring.append(tuple(key))
                    quad(ring, a)
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    quad([(sx, sy, sz, 0), (sx, sy, sz, 1), (sx, sy, sz, 2)], 0)

    def tube(self, path, radii, material, sides=8, col=WHITE, cap=None, u_scale=1.0, rough=0.0):
        """A round branch, pole or log along a path of points."""
        rings, length = [], 0.0
        up = Vector((0.37, 0.21, 0.9)).normalized()
        for i, p in enumerate(path):
            p = Vector(p)
            ahead = Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])
            ahead.normalize()
            side = ahead.cross(up)
            side = side.normalized() if side.length > 0.01 else Vector((1, 0, 0))
            up = side.cross(ahead).normalized()
            if i:
                length += (p - Vector(path[i - 1])).length
            colour = col[i] if isinstance(col, list) else col
            ring = []
            for k in range(sides + 1):
                a = math.tau * (k % sides) / sides
                r = radii[i] * (1 + rough * noise.noise(Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, length * 1.3))))
                out = side * math.cos(a) + up * math.sin(a)
                ring.append((self.vert(p + out * r, colour, out), (k / sides * u_scale, length)))
            rings.append(ring)
        for lower, upper in zip(rings, rings[1:]):
            for k in range(sides):
                quad = (lower[k], lower[k + 1], upper[k + 1], upper[k])
                self.face([q[0] for q in quad], [q[1] for q in quad], material)
        if cap:
            for ring, flip in ((rings[0], True), (rings[-1], False)):
                ids = [self.vert(self.verts[q[0]], WHITE) for q in ring[:-1]]
                uvs = [(0.5 + 0.5 * math.cos(math.tau * k / sides), 0.5 + 0.5 * math.sin(math.tau * k / sides)) for k in range(sides)]
                self.face(ids[::-1] if flip else ids, uvs[::-1] if flip else uvs, cap, False)

    def build(self, parent=None, recalc=False):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        for name in self.slots:
            mesh.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))
        uv = mesh.uv_layers.new(name="UVMap")
        colour = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(self.cols):
            colour.data[i].color = (*c, 1.0)
        for poly, uvs, material, smooth in zip(mesh.polygons, self.uvs, self.mats, self.smooth):
            poly.material_index = material
            poly.use_smooth = smooth
            for loop, value in zip(poly.loop_indices, uvs):
                uv.data[loop].uv = value
        if not recalc and all(n is not None for n in self.normals):
            mesh.normals_split_custom_set_from_vertices([tuple(Vector(n).normalized()) for n in self.normals])
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.parent = parent
        return obj


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)


def rounded_rect(hx, hy, r, steps):
    """Points round a rounded rectangle, counter-clockwise from the middle of the +Y side going to -X.
    Returns (x, y, outward normal, metres along)."""
    r = min(r, hx, hy)
    legs = [("line", (0, hy), (-(hx - r), hy)), ("arc", (-(hx - r), hy - r), 90), ("line", (-hx, hy - r), (-hx, -(hy - r))),
            ("arc", (-(hx - r), -(hy - r)), 180), ("line", (-(hx - r), -hy), (hx - r, -hy)), ("arc", (hx - r, -(hy - r)), 270),
            ("line", (hx, -(hy - r)), (hx, hy - r)), ("arc", (hx - r, hy - r), 0), ("line", (hx - r, hy), (0, hy))]
    sizes = [math.dist(a[1], a[2]) if a[0] == "line" else math.pi / 2 * r for a in legs]
    total = sum(sizes)
    out = []
    stops = steps if isinstance(steps, list) else [total * i / steps for i in range(steps + 1)]
    for s in stops:
        d = min(max(s, 0.0), total)
        for leg, size in zip(legs, sizes):
            if d <= size + 1e-9 or leg is legs[-1]:
                break
            d -= size
        f = d / size if size > 1e-9 else 0.0
        if leg[0] == "line":
            x, y = (leg[1][0] + (leg[2][0] - leg[1][0]) * f, leg[1][1] + (leg[2][1] - leg[1][1]) * f)
            if size > 1e-9:
                dx, dy = (leg[2][0] - leg[1][0]) / size, (leg[2][1] - leg[1][1]) / size
                normal = (dy, -dx)
            else:
                normal = (0, 1)
        else:
            a = math.radians(leg[2] + 90 * f)
            normal = (math.cos(a), math.sin(a))
            x, y = leg[1][0] + r * normal[0], leg[1][1] + r * normal[1]
        out.append((x, y, normal, min(max(s, 0.0), total)))
    return out, total


def fbm(p, octaves=3):
    return sum(noise.noise(Vector(p) * 2 ** i) / 2 ** i for i in range(octaves))


# --- Hata ----------------------------------------------------------------------------------------

HX, HY, WALL = 2.5, 2.2, 2.35
RISE = 2.65  # The roof, from the eaves to the ridge.
BAND = 0.5
REVEAL = 0.22
# Openings on the front wall: middle x, half width, bottom, top.
DOOR = (0.0, 0.475, 0.12, 2.05)
WINDOWS = [(-1.45, 0.40, 0.95, 1.80), (1.45, 0.40, 0.95, 1.80)]


def wall_point(x, y, normal, z):
    """Hand-plastered: leans in a little, bulges softly, never a ruled surface."""
    push = -0.035 * z / WALL + 0.022 * fbm((x * 0.9, y * 0.9, z * 0.9 + 4.0)) + 0.006 * fbm((x * 5, y * 5, z * 5))
    return Vector((x + normal[0] * push, y + normal[1] * push, z))


def wall_tint(x, y, z):
    splash = max(0.0, 1 - z / 0.9) * (0.55 + 0.45 * fbm((x * 2, y * 2, z * 3)))
    drip = max(0.0, (z - 1.7) / 0.65) * 0.18
    k = max(0.0, min(1.0, 0.42 * splash + drip))
    return (1 - 0.35 * k, 1 - 0.5 * k, 1 - 0.75 * k)


def hata_walls(root):
    b = Builder("Walls")
    ring, total = rounded_rect(HX, HY, 0.11, 1)
    stops = {0.0, total}
    s = 0.0
    while s < total:
        stops.add(s)
        s += 0.16
    # The front wall runs through s = 0 (x = 0): x = -s on one side, x = total - s on the other.
    for x, half, _, _ in [DOOR, *WINDOWS]:
        for edge in (x - half, x + half):
            stops.add(-edge if edge <= 0 else total - edge)
    clean = []
    exact = {(-e if e <= 0 else total - e) for x, h, _, _ in [DOOR, *WINDOWS] for e in (x - h, x + h)} | {0.0, total}
    for s in sorted(stops):
        if s not in exact and any(abs(s - e) < 0.07 for e in exact):
            continue
        clean.append(s)
    ring, _ = rounded_rect(HX, HY, 0.11, clean)
    levels = [0.0, 0.12, 0.3, BAND, 0.7, 0.95, 1.15, 1.35, 1.55, 1.80, 2.05, 2.2, WALL, WALL + 0.25]
    grid = [[b.vert(wall_point(x, y, n, z), wall_tint(x, y, z)) for x, y, n, _ in ring] for z in levels]

    def inside(i, j):
        x = (ring[i][0] + ring[i + 1][0]) / 2
        z = (levels[j] + levels[j + 1]) / 2
        return ring[i][1] > HY - 0.02 and any(abs(x - m) < h and lo < z < hi for m, h, lo, hi in [DOOR, *WINDOWS])

    for j in range(len(levels) - 1):
        for i in range(len(ring) - 1):
            if inside(i, j):
                continue
            ids = (grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])
            uvs = [(ring[i][3], levels[j]), (ring[i + 1][3], levels[j]), (ring[i + 1][3], levels[j + 1]), (ring[i][3], levels[j + 1])]
            b.face(ids, uvs, "band" if levels[j + 1] <= BAND + 0.001 else "whitewash")
    # Deep reveals, so the openings show how thick the walls are.
    for m, h, lo, hi in [DOOR, *WINDOWS]:
        corners = [(m - h, lo), (m + h, lo), (m + h, hi), (m - h, hi)]
        for (x0, z0), (x1, z1) in zip(corners, corners[1:] + corners[:1]):
            pts = [wall_point(x0, HY, (0, 1), z0), wall_point(x1, HY, (0, 1), z1)]
            back = [Vector((x1, HY - REVEAL, z1)), Vector((x0, HY - REVEAL, z0))]
            ids = [b.vert(p, (0.92, 0.9, 0.86)) for p in pts + back]
            length = math.dist((x0, z0), (x1, z1))
            b.face(ids[::-1], [(0, REVEAL), (length, REVEAL), (length, 0), (0, 0)], "whitewash", False)
    b.build(root)
    # The clay bench round the foot of the walls (pryzba), left out at the door.
    c = Builder("ClayBench")
    ring, total = rounded_rect(HX, HY, 0.2, 110)
    profile = [(-0.03, 0.30), (0.12, 0.295), (0.215, 0.265), (0.255, 0.20), (0.27, 0.08), (0.31, -0.05)]
    rows = []
    for x, y, n, s in ring:
        row = []
        for k, (d, z) in enumerate(profile):
            wob = 0.018 * fbm((x * 2.3, y * 2.3, z * 2 + 9)) if k else 0.0
            at = abs(x) < DOOR[1] + 0.10 and y > HY - 0.01
            row.append(c.vert((x + n[0] * (d + wob) if not at else x, y + n[1] * (d + wob) if not at else y - 0.1, z + (wob * 0.6 if z > 0 else 0)),
                              tuple(v * (0.72 + 0.28 * max(0, z) / 0.3) for v in (1, 0.97, 0.92))))
        rows.append((row, s))
    run = [0.0]
    for p, q in zip(profile, profile[1:]):
        run.append(run[-1] + math.dist(p, q))
    for (r0, s0), (r1, s1) in zip(rows, rows[1:]):
        for k in range(len(profile) - 1):
            c.face((r0[k], r0[k + 1], r1[k + 1], r1[k]), [(s0, run[k]), (s0, run[k + 1]), (s1, run[k + 1]), (s1, run[k])], "clay")
    c.build(root)


def roof_ring(t, count):
    """One course of the hipped roof, t = 0 at the eaves, 1 at the ridge."""
    ex, ey, ridge = HX + 0.60, HY + 0.60, HX - 1.55
    hx, hy = ex + (ridge - ex) * t, max(ey * (1 - t), 0.03)
    ring, _ = rounded_rect(hx, hy, 0.55 * (1 - t) + 0.02, count)
    return ring


def hata_roof(root):
    b = Builder("Thatch")
    count, rows = 200, 34
    eave, rise = 2.22, RISE
    slope = math.hypot(HY + 0.6, rise)
    outer, _ = rounded_rect(HX + 0.60, HY + 0.60, 0.55, count)
    grid = []
    for j in range(rows + 1):
        t = j / rows
        line = []
        # Three laid courses: each steps out a little over the one below.
        course = (t * 3.2) % 1.0
        step = 0.055 * (1 - course) if t < 0.94 else 0.0
        sag = -0.10 * math.sin(math.pi * t)
        for i, (x, y, n, _) in enumerate(roof_ring(t, count)):
            s = outer[i][3]
            shag = 0.05 * fbm((x * 1.1, y * 1.1, t * 5)) + 0.022 * fbm((s * 7, t * 30, 2.0))
            lift = step + shag
            z = eave + 0.26 + rise * t + sag + lift * 0.75
            shade = 0.80 + 0.22 * course + 0.10 * fbm((s * 1.3, t * 4, 8.0))
            shade *= 0.88 + 0.12 * min(1, t * 6)
            line.append(b.vert((x + n[0] * lift, y + n[1] * lift, z), (shade, shade * 0.99, shade * 0.96)))
        grid.append(line)
    for j in range(rows):
        for i in range(count):
            u0, u1 = outer[i][3], outer[i + 1][3]
            b.face((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]),
                   [(u0, slope * j / rows), (u1, slope * j / rows), (u1, slope * (j + 1) / rows), (u0, slope * (j + 1) / rows)], "thatch")
    # The thick cut edge under the eaves and the shaded underside.
    ragged = [0.02 * fbm((outer[i % count][3] * 9, 0.0, 3.0)) for i in range(count + 1)]
    edge_top = [b.vert(b.verts[grid[0][i]], (0.74, 0.72, 0.69)) for i in range(count + 1)]
    edge_low = [b.vert((x - n[0] * (0.13 + ragged[i]), y - n[1] * (0.13 + ragged[i]), eave + ragged[i]), (0.52, 0.50, 0.47)) for i, (x, y, n, _) in enumerate(outer)]
    under = [b.vert((x - n[0] * 0.75, y - n[1] * 0.75, eave + 0.34), (0.26, 0.25, 0.23)) for x, y, n, _ in outer]
    for i in range(count):
        u0, u1 = outer[i][3], outer[i + 1][3]
        b.face((edge_low[i], edge_low[i + 1], edge_top[i + 1], edge_top[i]), [(u0, 0), (u1, 0), (u1, 0.3), (u0, 0.3)], "thatch")
        b.face((under[i], under[i + 1], edge_low[i + 1], edge_low[i]), [(u0, 0), (u1, 0), (u1, 0.7), (u0, 0.7)], "thatch")
    # Loose straws break the outline along the eaves and the ridge.
    for _ in range(620):
        i = random.randrange(count)
        x, y, n, s = outer[i]
        drop = random.uniform(0, 0.24)
        base = Vector((x - n[0] * 0.10 * (drop / 0.24), y - n[1] * 0.10 * (drop / 0.24), eave + 0.27 - drop))
        side = Vector((-n[1], n[0], 0))
        tip = base + Vector((n[0], n[1], 0)) * random.uniform(0.03, 0.10) + side * random.uniform(-0.05, 0.05) + Vector((0, 0, random.uniform(-0.12, -0.02)))
        w = side * 0.007
        k = random.uniform(0.7, 1.15)
        ids = [b.vert(p, (k, k, k)) for p in (base - w, base + w, tip)]
        b.face(ids, [(s, 0), (s + 0.02, 0), (s, 0.15)], "thatch", False)
    b.build(root)
    # A thick straw ridge roll, held by crossed poles.
    r = Builder("Ridge")
    top = eave + 0.26 + rise
    roll = HX - 1.28
    path = [(roll * (i / 6 - 1), 0.0, top - 0.06 + 0.035 * math.sin(i * 1.3) - (0.12 if i in (0, 12) else 0)) for i in range(13)]
    r.tube(path, [0.03] + [0.215 + 0.018 * math.sin(i * 2.1) for i in range(1, 12)] + [0.03], "thatch", 14, (0.86, 0.85, 0.83), None, 1.3, 0.12)
    poles = round(6 * roll / 1.22)
    for i in range(poles):
        x = (HX - 1.55) * (2 * i / (poles - 1) - 1)
        for s in (-1, 1):
            foot = Vector((x + random.uniform(-0.04, 0.04), s * 0.62, top - 0.46))
            head = Vector((x + 0.05 * s, -s * 0.16, top + 0.36))
            r.tube([foot, foot.lerp(head, 0.5) + Vector((0, 0, 0.03)), head], [0.034, 0.032, 0.026], "wood", 7, (0.8, 0.76, 0.7), "wood", 0.25)
    r.build(root)
    c = Builder("Chimney")
    c.box((1.05, -0.62, 4.75 + RISE - 2.65), (0.52, 0.52, 1.9), "whitewash", bevel=0.05, jitter=0.008)
    c.box((1.05, -0.62, 5.66 + RISE - 2.65), (0.64, 0.64, 0.12), "whitewash", bevel=0.03, col=(0.9, 0.88, 0.84), jitter=0.006)
    c.box((1.05, -0.62, 5.40 + RISE - 2.65), (0.545, 0.545, 0.10), "band", bevel=0.02)
    c.box((1.05, -0.62, 5.73 + RISE - 2.65), (0.40, 0.40, 0.03), "soot", bevel=0.01)
    c.build(root)


def hata_openings(root):
    b = Builder("Joinery")
    y0 = HY - REVEAL
    for m, h, lo, hi in WINDOWS:
        mid = (lo + hi) / 2
        tall = hi - lo
        b.box((m, y0 + 0.01, mid), (2 * h, 0.02, tall), "glass", bevel=0.002)
        for sx in (-1, 1):
            b.box((m + sx * (h - 0.03), y0 + 0.05, mid), (0.07, 0.07, tall), "trim")
        for z in (lo + 0.03, hi - 0.03):
            b.box((m, y0 + 0.05, z), (2 * h, 0.07, 0.07), "trim")
        b.box((m, y0 + 0.045, mid), (0.045, 0.05, tall), "trim")
        b.box((m, y0 + 0.045, lo + tall * 0.62), (2 * h, 0.05, 0.04), "trim")
        # Curtains just behind the panes read as a home, not a hole.
        for sx in (-1, 1):
            b.box((m + sx * h * 0.62, y0 + 0.024, mid + 0.05), (h * 0.55, 0.008, tall - 0.2), "curtain", bevel=0.002)
        b.box((m, HY + 0.03, lo - 0.025), (2 * h + 0.26, 0.20, 0.05), "painted", col=(1.05, 1.05, 1.05))
        # Casing with a little carved gable on top.
        for sx in (-1, 1):
            b.box((m + sx * (h + 0.06), HY + 0.012, mid), (0.11, 0.04, tall + 0.06), "painted")
        b.box((m, HY + 0.014, hi + 0.07), (2 * h + 0.34, 0.045, 0.13), "painted")
        for k in range(5):
            w = (2 * h + 0.2) / 5
            b.box((m + (k - 2) * w, HY + 0.018, hi + 0.15 + 0.035 * (2 - abs(k - 2))), (w * 0.94, 0.035, 0.10), "painted", bevel=0.015)
        # Open board shutters with ledges, hung a touch crooked.
        for sx in (-1, 1):
            centre = m + sx * (h + 0.115 + 0.21)
            tilt = Matrix.Rotation(sx * math.radians(7), 3, "Z") @ Matrix.Rotation(random.uniform(-0.012, 0.012), 3, "Y")
            for k in range(3):
                b.box(Vector((centre, HY + 0.065, mid)) + tilt @ Vector(((k - 1) * 0.138, 0, 0)), (0.133, 0.028, tall + 0.02), "painted", tilt,
                      col=(random.uniform(0.86, 1.06),) * 3, bevel=0.006)
            for z in (-0.28, 0.28):
                b.box(Vector((centre, HY + 0.065, mid)) + tilt @ Vector((0, 0.026, z)), (0.40, 0.024, 0.075), "painted", tilt, bevel=0.006)
    m, h, lo, hi = DOOR
    for sx in (-1, 1):
        b.box((m + sx * (h + 0.04), HY + 0.01, (lo + hi) / 2), (0.13, 0.06, hi - lo + 0.02), "painted")
    b.box((m, HY + 0.014, hi + 0.06), (2 * h + 0.34, 0.07, 0.14), "painted")
    b.build(root)
    d = Builder("Door")
    for k in range(5):
        w = 2 * h / 5
        d.box((m - h + w * (k + 0.5), y0 + 0.06, (lo + hi) / 2), (w * 0.97, 0.045, hi - lo - 0.02), "wood", col=(random.uniform(0.85, 1.1),) * 3, bevel=0.007)
    for z in (0.55, 1.65):
        d.box((m, y0 + 0.095, z), (2 * h - 0.08, 0.03, 0.12), "wood", col=(0.86, 0.82, 0.78), bevel=0.008)
    d.box((m, y0 + 0.095, 1.10), (1.32, 0.026, 0.10), "wood", Matrix.Rotation(math.radians(-54), 3, "Y") @ Matrix.Identity(3), col=(0.9, 0.86, 0.8), bevel=0.008)
    d.tube([(m + 0.33, y0 + 0.09, 1.02), (m + 0.33, y0 + 0.16, 1.05), (m + 0.33, y0 + 0.16, 1.19), (m + 0.33, y0 + 0.09, 1.22)], [0.012] * 4, "iron", 7)
    d.build(root)
    s = Builder("Step")
    s.box((0, HY + 0.26, 0.05), (1.35, 0.55, 0.16), "stone", bevel=0.035, jitter=0.012)
    s.box((0, HY + 0.68, -0.01), (1.6, 0.46, 0.12), "stone", bevel=0.035, jitter=0.012, col=(0.9, 0.88, 0.84))
    s.build(root)


def hata_yard_things(root):
    """What gathers at the foot of a wall: a bench and a stack of firewood under the eaves."""
    b = Builder("Bench")
    for k in range(2):
        b.box((-1.45, HY + 0.46 + k * 0.17, 0.46), (1.35, 0.155, 0.045), "wood", bevel=0.01, jitter=0.004)
    for x in (-1.98, -0.92):
        b.box((x, HY + 0.545, 0.215), (0.07, 0.30, 0.45), "wood", bevel=0.01)
    b.build(root)
    w = Builder("Woodpile")
    row, z = 0, 0.10
    while z < 1.15:
        n = 13 - row % 2
        for k in range(n):
            r = random.uniform(0.062, 0.088)
            y = -1.05 + (k + 0.5 * (row % 2)) * 0.165 + random.uniform(-0.01, 0.01)
            x = -HX - 0.52 + random.uniform(-0.035, 0.035)
            tone = random.uniform(0.75, 1.05)
            w.tube([(x - 0.22, y, z), (x + 0.22, y + random.uniform(-0.015, 0.015), z)], [r, r * 0.96], "bark", 9, (tone,) * 3, "log_end", 0.5, 0.25)
        row += 1
        z += 0.142
    w.build(root)


def hata_porch(root):
    """A small porch on two posts, its boards grey with rain."""
    b = Builder("Porch")
    deep = 1.35
    for x in (-0.95, 0.95):
        b.box((x, HY + deep, 1.08), (0.11, 0.11, 2.2), "painted", bevel=0.02)
        b.box((x, HY + deep / 2, 2.12), (0.09, deep, 0.10), "wood", col=(0.7, 0.67, 0.62))
        b.box((x, HY + deep * 0.62, 0.80), (0.05, deep * 0.72, 0.07), "painted")
        for k in range(4):
            b.box((x, HY + 0.42 + k * 0.27, 0.44), (0.035, 0.07, 0.68), "painted")
    b.box((0, HY + deep, 2.18), (2.15, 0.11, 0.11), "painted")
    slope = Matrix.Rotation(math.radians(-15), 3, "X")
    for k in range(12):
        t = random.uniform(0.62, 0.95)
        b.box((-1.21 + k * 0.22, HY + 0.72, 2.40), (0.212, 1.85, 0.035), "wood", slope, col=(t, t * 0.96, t * 0.9), bevel=0.006)
    b.box((0, HY + 0.95, 0.03), (2.1, 1.5, 0.14), "stone", bevel=0.03, jitter=0.01)
    b.build(root)


def hata_kind(half, rise, windows, repaint, porch):
    """The same way of building, another family: its own length, roof, windows, colours and porch."""
    global HX, RISE, WINDOWS
    keep = HX, RISE, WINDOWS
    HX, RISE, WINDOWS = half, rise, windows
    build_hata()
    if porch:
        hata_porch(bpy.data.objects["Hata"])
    HX, RISE, WINDOWS = keep
    for o in bpy.data.objects:
        if o.type == "MESH":
            for slot in o.data.materials:
                new = repaint.get(slot.name.split(".")[0])
                if new:
                    o.data.materials[o.data.materials.find(slot.name)] = bpy.data.materials.get(new) or bpy.data.materials.new(new)


def build_hata():
    root = bpy.data.objects.new("Hata", None)
    bpy.context.collection.objects.link(root)
    hata_walls(root)
    hata_roof(root)
    hata_openings(root)
    hata_yard_things(root)


# --- Tree ----------------------------------------------------------------------------------------


def grow(b, start, heading, length, radius, level, tips, wind):
    """One limb: bends upward, sheds side branches; returns nothing, adds leaf clump places to `tips`."""
    steps = 6 if level < 2 else 4
    path, radii, cols = [Vector(start)], [radius], [(wind, 0.5, 1.0)]
    d = Vector(heading).normalized()
    for i in range(steps):
        wander = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-0.3, 0.7)))
        d = (d + wander * (0.13 if level == 0 else 0.22) + Vector((0, 0, 0.05 * level))).normalized()
        path.append(path[-1] + d * length / steps)
        radii.append(radius * (1 - 0.62 * (i + 1) / steps))
        cols.append((min(1, wind + 0.10 * (i + 1) / steps), 0.5, 1.0))
    b.tube(path, radii, "bark", [12, 9, 6, 5][level], cols, None, max(0.25, radius * 5), 0.16 if level < 2 else 0.0)
    if level == 0:
        return path, radii
    if level >= 2:
        tips.append((path[-1], d))
        return path, radii
    for k in range(3):
        i = 2 + k + (k > 0)
        side = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(0.0, 0.8)))
        side = (side - d * side.dot(d)).normalized()
        grow(b, path[i], d * 0.55 + side * 0.85, length * random.uniform(0.45, 0.62), radii[i] * 0.72, level + 1, tips, wind + 0.12)
    tips.append((path[-1], d))
    return path, radii


def leaf_card(b, at, out, size, clump, crown, tile, shade):
    """A twig card bent along its length, lit by the shape of the crown rather than its own flat face."""
    out = out.normalized()
    side = out.cross(Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1)))).normalized()
    face = side.cross(out).normalized()
    u0, v0 = (tile % 2) * 0.5, (tile // 2) * 0.5
    ids, uvs = [], []
    phase = random.random()
    for k, bend in ((0, 0.0), (1, 0.05), (2, -0.10)):
        p = at + out * size * (k / 2) + face * bend * size
        for s in (-0.5, 0.5):
            q = p + side * s * size
            normal = ((q - clump).normalized() * 0.75 + (q - crown).normalized() * 0.55 + Vector((0, 0, 0.25))).normalized()
            ids.append(b.vert(q, (0.35 + 0.65 * k / 2, phase, shade), normal))
            uvs.append((u0 + (s + 0.5) * 0.5, v0 + k / 2 * 0.5))
    for k in range(2):
        i = k * 2
        order = (i, i + 1, i + 3, i + 2)
        b.face([ids[o] for o in order], [uvs[o] for o in order], "leaves")


def tree(name, seed, height, cards, card_size, far=False, habit="round"):
    """habit: round (an orchard crown), tall (a linden: narrow, limbs all the way up) or old (a broken oak:
    a thick trunk snapped by a storm, a lopsided crown and dead limbs)."""
    random.seed(seed)
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    wood = Builder("Wood")
    tips = []
    path, radii = grow(wood, (0, 0, -0.12), (0.04, 0.02, 1), height * {"round": 0.46, "tall": 0.74, "old": 0.40}[habit], {"round": 0.21, "tall": 0.24, "old": 0.42}[habit], 0, tips, 0.0)
    # Root flare.
    if far == "mid":  # The same limbs as its near copy.
        for k in range(12):
            random.random()
    if not far:
        for k in range(6):
            a = math.tau * k / 6 + random.uniform(-0.25, 0.25)
            out = Vector((math.cos(a), math.sin(a), 0))
            reach = random.uniform(0.34, 0.52)
            wood.tube([Vector((0, 0, 0.5)) + out * 0.08, Vector((0, 0, 0.18)) + out * 0.19, out * reach + Vector((0, 0, -0.07))],
                      [0.09, 0.105, 0.035], "bark", 7, (0.0, 0.5, 0.85), None, 0.5, 0.2)
    if habit == "tall":
        for k in range(13):
            i = min(6, 2 + k // 3)
            a = math.tau * k * 0.382 + random.uniform(-0.3, 0.3)
            up = k / 12
            out = Vector((math.cos(a), math.sin(a), 0.75 + 1.1 * up))
            grow(wood, path[i], out, height * (0.25 - 0.10 * abs(up - 0.35)) * random.uniform(0.85, 1.1), radii[i] * 0.55, 1, tips, 0.12)
    elif habit == "old":
        for k, (a, climb, long) in enumerate(((0.2, 0.55, 0.44), (0.9, 0.9, 0.40), (-0.6, 0.75, 0.42), (1.9, 1.3, 0.30), (3.5, 0.45, 0.27))):
            grow(wood, path[3 + k % 4], Vector((math.cos(a), math.sin(a), climb)), height * long, radii[4] * 0.62, 1, tips, 0.12)
        # The snapped top and two dead limbs.
        top = path[-1]
        for lean, long in ((0.10, 0.75), (-0.22, 0.45)):
            wood.tube([top - Vector((0, 0, 0.15)), top + Vector((-0.15 + lean, 0.05, long))], [radii[-1] * 0.9, 0.03], "bark", 8, (0.0, 0.5, 0.8), None, 0.5, 0.3)
        for a, i, long in ((2.6, 3, 1.5), (4.4, 4, 1.1)):
            out = Vector((math.cos(a), math.sin(a), 0.35))
            wood.tube([path[i], path[i] + out * long * 0.6, path[i] + out * long + Vector((0, 0, 0.35))], [0.10, 0.06, 0.02], "bark", 7, (0.0, 0.5, 0.8), None, 0.5, 0.25)
    limbs = 6 if habit == "round" else 0
    for k in range(limbs):
        i = 3 + k % 4 if k < limbs - 1 else 6
        i = min(i, 6)
        a = math.tau * k * 0.382 + random.uniform(-0.3, 0.3)
        climb = random.uniform(0.35, 0.85) if k < limbs - 1 else 2.5
        out = Vector((math.cos(a), math.sin(a), climb))
        grow(wood, path[i], out, height * random.uniform(0.30, 0.38), radii[i] * 0.66, 1, tips, 0.12)
    trunk = wood.build(root)
    if far:  # Nobody sees how round a twig is from sixty metres.
        o = trunk or next(o for o in bpy.data.objects if o.type == "MESH")
        fewer = o.modifiers.new("Fewer", "DECIMATE")
        fewer.ratio = 0.05 if far == "speck" else 0.22
    leaves = Builder("Leaves")
    crown = sum((t[0] for t in tips), Vector()) / len(tips)
    lowest = min(t[0].z for t in tips)
    for n in range(cards):
        tip, d = tips[n % len(tips)]
        clump = tip + d * 0.10
        out = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0.25, 0.8))).normalized()
        depth = random.random() ** 0.6
        at = clump + Vector((out.x, out.y, out.z * 0.72)) * depth * 0.50
        aim = (out + (at - crown).normalized() * 0.5 + Vector((0, 0, random.uniform(-0.45, 0.15)))).normalized()
        shade = 0.42 + 0.38 * depth + 0.20 * min(1, max(0, (at.z - lowest) / 2.5))
        leaf_card(leaves, at, aim, card_size * random.uniform(0.8, 1.2), clump - Vector((0, 0, 0.15)), crown, random.randrange(4), shade)
    leaves.build(root)


def willow():
    """A weeping willow for the water's edge: a short stout trunk, limbs that arch over, leaves in curtains."""
    random.seed(31)
    root = bpy.data.objects.new("Willow", None)
    bpy.context.collection.objects.link(root)
    wood, leaves = Builder("Wood"), Builder("Leaves")
    fork = Vector((0.12, 0.05, 1.7))
    wood.tube([(0, 0, -0.15), (0.03, 0, 0.7), fork], [0.36, 0.27, 0.25], "bark", 12, (0.0, 0.5, 0.95), None, 1.0, 0.2)
    crown = Vector((0, 0, 2.6))
    for k in range(13):
        a = math.tau * k * 0.382 + random.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        # Inner limbs climb high, outer ones reach far and hang low: a loose dome.
        spread = (k % 13) / 12
        reach, top = 0.7 + 2.1 * spread + random.uniform(-0.2, 0.2), 5.3 - 1.9 * spread ** 1.6 + random.uniform(-0.25, 0.25)
        limb = [fork, fork.lerp(out * reach * 0.5 + Vector((0, 0, top)), 0.6), out * reach * 0.62 + Vector((0, 0, top)),
                out * reach + Vector((0, 0, top - 0.45))]
        wood.tube(limb, [0.15, 0.09, 0.055, 0.018], "bark", 7, (0.1, 0.5, 0.9), None, 0.6, 0.15)
        for n in range(20):
            along = random.random()
            start = limb[1].lerp(limb[2], along) if n % 4 == 0 else limb[2].lerp(limb[3], along * 1.2)
            start = start + Vector((random.gauss(0, 0.30), random.gauss(0, 0.30), random.uniform(-0.05, 0.2)))
            long = random.uniform(0.7, 2.6) * (0.75 + 0.45 * spread)
            low = max(start.z - long, random.uniform(0.7, 1.6))
            drift = out * random.uniform(0.05, 0.45)
            z = start.z
            while z > low:
                fall = (start.z - z) / max(0.1, start.z - low)
                at = Vector((start.x, start.y, z)) + drift * fall
                aim = (drift + Vector((random.gauss(0, 0.22), random.gauss(0, 0.22), -1.3 + 0.9 * (1 - fall) * (z > 3.6)))).normalized()
                shade = 0.62 + 0.38 * min(1, Vector((at.x, at.y, 0)).length / 2.2)
                leaf_card(leaves, at, aim, random.uniform(0.30, 0.46) * (1.15 - 0.4 * fall), at - out * 0.3 - Vector((0, 0, 0.3)), crown, random.randrange(4), shade)
                z -= 0.29
    wood.build(root)
    leaves.build(root)


# --- Small things ----------------------------------------------------------------------------------


def build_wattle():
    """A 2 m panel of woven willow fence (tyn), with a clay jug drying on one post."""
    root = bpy.data.objects.new("Wattle", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Fence")
    posts = [-1.0, -0.6, -0.2, 0.2, 0.6, 1.0]
    tall = {}
    for x in posts:
        h = random.uniform(1.02, 1.22)
        tall[x] = h
        b.tube([(x, 0, -0.15), (x + random.uniform(-0.02, 0.02), 0, h * 0.5), (x + random.uniform(-0.03, 0.03), random.uniform(-0.02, 0.02), h)],
               [0.034, 0.032, 0.026], "bark", 8, (0.95, 0.88, 0.78), "log_end", 0.35, 0.2)
    z, row = 0.07, 0
    while z < 0.90:
        r = random.uniform(0.015, 0.021)
        tone = random.uniform(0.72, 1.12)
        sag = random.uniform(-0.012, 0.012)
        path = []
        for i in range(21):
            x = -1.0 + i * 0.1
            weave = math.cos((x + 1.0) / 0.4 * math.pi) * (1 if row % 2 else -1)
            path.append((x, weave * 0.044, z + sag * math.sin(i * 0.7) + random.uniform(-0.004, 0.004)))
        b.tube(path, [r * (1 - 0.15 * (i / 20 if row % 4 < 2 else 1 - i / 20)) for i in range(21)], "wattle", 5, (tone, tone * 0.94, tone * 0.85), None, 0.12)
        if random.random() < 0.18:
            end = Vector(path[-3])
            b.tube([end, end + Vector((0.13, 0.05, 0.10)), end + Vector((0.2, 0.09, 0.22))], [0.009, 0.007, 0.004], "wattle", 4, (0.9, 0.84, 0.74), None, 0.1)
        z += r * 1.35
        row += 1
    b.build(root)
    jug = Builder("Jug")
    profile = [(0.02, 0.0), (0.075, 0.0), (0.105, 0.05), (0.115, 0.11), (0.095, 0.17), (0.058, 0.205), (0.052, 0.235), (0.07, 0.26), (0.06, 0.262), (0.045, 0.23)]
    top = tall[-0.2] + 0.13
    rows = []
    for r, z in profile:
        rows.append([jug.vert((-0.2 + r * math.cos(math.tau * k / 20), r * math.sin(math.tau * k / 20), top - z),
                              (0.80, 0.55, 0.42) if 0.10 < z < 0.14 else WHITE) for k in range(21)])
    for j in range(len(rows) - 1):
        for k in range(20):
            jug.face((rows[j][k + 1], rows[j][k], rows[j + 1][k], rows[j + 1][k + 1]), [((k + 1) / 20, j / 9), (k / 20, j / 9), (k / 20, (j + 1) / 9), ((k + 1) / 20, (j + 1) / 9)], "terracotta")
    jug.build(root, recalc=True)


def haystack():
    """A copna: hay heaped round a pole, slumped and shaggy, wider than it is tall."""
    b = Builder("Haystack")
    rows, around = 22, 64
    profile = [(1.02, 0.0), (1.16, 0.22), (1.18, 0.55), (1.08, 0.95), (0.88, 1.35), (0.60, 1.70), (0.30, 1.95), (0.07, 2.08)]
    grid = []
    for j in range(rows + 1):
        f = j / rows * (len(profile) - 1)
        i = min(int(f), len(profile) - 2)
        r = profile[i][0] + (profile[i + 1][0] - profile[i][0]) * (f - i)
        z = profile[i][1] + (profile[i + 1][1] - profile[i][1]) * (f - i)
        line = []
        for k in range(around + 1):
            a = math.tau * (k % around) / around
            x, y = math.cos(a), math.sin(a)
            shag = 0.12 * fbm((x * 1.6, y * 1.6, z * 1.4)) + 0.05 * fbm((x * 6, y * 6, z * 5))
            tone = 0.86 + 0.25 * fbm((x * 3, y * 3, z * 4 + 2)) - 0.22 * max(0, 1 - z / 0.35)
            reach = r + shag * min(1, r * 2)
            line.append(b.vert((x * reach, y * reach, z + shag * 0.4 * (z > 0.1)), (tone, tone, tone * 0.96)))
        grid.append(line)
    for j in range(rows):
        for k in range(around):
            u0, u1, v0, v1 = k / around * 7, (k + 1) / around * 7, j * 0.11, (j + 1) * 0.11
            b.face((grid[j][k], grid[j][k + 1], grid[j + 1][k + 1], grid[j + 1][k]), [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], "thatch")
    for _ in range(700):
        k, j = random.randrange(around), random.randrange(rows - 1)
        p = Vector(b.verts[grid[j][k]])
        out = Vector((p.x, p.y, 0.25)).normalized()
        side = Vector((-out.y, out.x, 0)) * 0.008
        droop = Vector((random.uniform(-0.08, 0.08), random.uniform(-0.08, 0.08), random.uniform(-0.14, 0.02)))
        tone = random.uniform(0.8, 1.2)
        ids = [b.vert(q, (tone,) * 3) for q in (p - side, p + side, p + out * random.uniform(0.05, 0.16) + droop)]
        b.face(ids, [(0, 0), (0.02, 0), (0, 0.2)], "thatch", False)
    b.tube([(0, 0, 1.8), (0.02, 0.01, 2.55)], [0.035, 0.028], "wood", 7, (0.8, 0.78, 0.74), "wood", 0.25)
    b.build()


def build_wattle_far():
    """The same fence for the village edge: fewer, flatter rods."""
    b = Builder("FenceFar")
    for x in (-1.0, -0.5, 0.0, 0.5):
        h = random.uniform(1.0, 1.2)
        b.tube([(x, 0, -0.1), (x, 0, h)], [0.036, 0.028], "bark", 5, (0.95, 0.88, 0.78), None, 0.35)
    for row in range(17):
        tone = random.uniform(0.72, 1.12)
        path = [(-1.0 + i * 0.25, math.cos(i * math.pi / 2 + (row % 2) * math.pi) * 0.04, 0.08 + row * 0.052) for i in range(9)]
        b.tube(path, [0.028] * 9, "wattle", 3, (tone, tone * 0.94, tone * 0.85), None, 0.12)
    b.build()


def poplar():
    """Lombardy poplar: a tall narrow plume, the landmark of a Ukrainian road."""
    random.seed(11)
    root = bpy.data.objects.new("Poplar", None)
    bpy.context.collection.objects.link(root)
    wood, leaves = Builder("Wood"), Builder("Leaves")
    path = [Vector((0.05 * math.sin(i), 0.04 * math.cos(i * 1.7), -0.1 + i * 0.95)) for i in range(10)]
    wood.tube(path, [0.19 * (1 - i / 10.5) for i in range(10)], "bark", 9, [(0.02 * i, 0.5, 0.9) for i in range(10)], None, 1.0, 0.15)
    for n in range(620):
        z = 0.9 + 8.4 * (n / 620) ** 0.9
        wide = 0.92 * math.sin(math.pi * min(1, (z - 0.4) / 9.6) ** 0.62) + 0.10
        a = n * 2.39996 + random.uniform(-0.3, 0.3)
        out = Vector((math.cos(a), math.sin(a), 0))
        depth = random.random() ** 0.5
        at = Vector((0, 0, z)) + out * wide * depth * 0.72
        leaf_card(leaves, at, out * 0.45 + Vector((0, 0, 1.0)), random.uniform(0.55, 0.85), Vector((0, 0, z - 0.1)), Vector((0, 0, z - 0.5)),
                  random.randrange(4), 0.45 + 0.5 * depth)
    wood.build(root)
    leaves.build(root)


def blade(b, root, lean, height, width, tone, rows=2):
    side = Vector((-lean.y, lean.x, 0)).normalized() if lean.length > 0 else Vector((1, 0, 0))
    side = Matrix.Rotation(random.uniform(-0.9, 0.9), 3, "Z") @ side
    ids = []
    for k in range(rows):
        u = k / rows
        p = root + Vector((lean.x, lean.y, 0)) * u * u * height + Vector((0, 0, height * u * (1 - 0.12 * u)))
        w = width * (1 - 0.35 * u) / 2
        up = (Vector((0, 0, 1)) + Vector((lean.x, lean.y, 0)) * 0.35)
        for s in (-1, 1):
            ids.append(b.vert(p + side * w * s, (u, tone, 1), up + side * s * 0.35))
    tip = root + Vector((lean.x, lean.y, 0)) * height + Vector((0, 0, height * 0.88))
    ids.append(b.vert(tip, (1, tone, 1), Vector((lean.x * 0.5, lean.y * 0.5, 1))))
    for k in range(rows - 1):
        i = 2 * k
        b.face((ids[i], ids[i + 1], ids[i + 3], ids[i + 2]), [(0, 0)] * 4, "grass")
    b.face((ids[-3], ids[-2], ids[-1]), [(0, 0)] * 3, "grass")


def grass_patch(name, seed, blades, low, high, width, spread, rows):
    random.seed(seed)
    b = Builder(name)
    for _ in range(blades):
        a, r = random.uniform(0, math.tau), spread * math.sqrt(random.random())
        root = Vector((math.cos(a) * r, math.sin(a) * r, -0.01))
        lean_a = random.uniform(0, math.tau)
        lean = Vector((math.cos(lean_a), math.sin(lean_a), 0)) * random.uniform(0.10, 0.75)
        blade(b, root, lean, random.uniform(low, high), width * random.uniform(0.75, 1.25), random.random(), rows)
    b.build()


def stem(b, base, top, radius, tone=1.0):
    mid = base.lerp(top, 0.5) + Vector((random.uniform(-0.02, 0.02), random.uniform(-0.02, 0.02), 0))
    b.tube([base, mid, top], [radius, radius * 0.85, radius * 0.7], "stem", 4, [(0.0, 0.5, tone), (0.5, 0.5, tone), (1.0, 0.5, tone)], None, 0.1)


def small_petals(b, centre, facing, count, length, width, cup, material):
    """Narrow petals, one bent quad each: daisies and cornflowers are only a few pixels wide."""
    facing = facing.normalized()
    side = facing.cross(Vector((0.3, 0.8, 0.1))).normalized()
    other = facing.cross(side)
    for k in range(count):
        a = math.tau * k / count + random.uniform(-0.1, 0.1)
        out = side * math.cos(a) + other * math.sin(a)
        across = facing.cross(out)
        ids = []
        for u, w in ((0.1, 0.45), (1.0, 1.0)):
            for s in (-0.5, 0.5):
                p = centre + out * length * u + across * s * w * width + facing * cup * u * length
                ids.append(b.vert(p, (1.0, (k * 0.37) % 1.0, 0.75 + 0.25 * u), facing * 0.8 + out * 0.3))
        b.face((ids[0], ids[1], ids[3], ids[2]), [(0, 0), (1, 0), (1, 1), (0, 1)], material)


def petals(b, centre, facing, count, length, width, cup, material, layers=1, notch=0.0):
    facing = facing.normalized()
    side = facing.cross(Vector((0.3, 0.8, 0.1))).normalized()
    other = facing.cross(side)
    for layer in range(layers):
        for k in range(count):
            a = math.tau * (k + 0.5 * layer) / count + random.uniform(-0.08, 0.08)
            out = side * math.cos(a) + other * math.sin(a)
            across = facing.cross(out)
            rows = []
            for i, (u, w) in enumerate(((0.05, 0.25), (0.45, 0.95), (0.8, 1.0), (1.0, 0.55 + notch))):
                rise = cup * (u ** 1.5) * length * (1 + 0.35 * layer)
                p = centre + out * length * u * (1 - 0.15 * layer) + facing * rise
                crinkle = random.uniform(-0.05, 0.05) * length
                line = []
                for s in (-1, 0, 1):
                    q = p + across * s * w * width / 2 + facing * (abs(s) * 0.10 * length * cup + crinkle * (s == 0))
                    line.append(b.vert(q, (1.0, (k * 0.37) % 1.0, 0.55 + 0.45 * u), facing * 0.8 + out * 0.4))
                rows.append((line, u))
            for (r0, u0), (r1, u1) in zip(rows, rows[1:]):
                for i in range(2):
                    b.face((r0[i], r0[i + 1], r1[i + 1], r1[i]), [(i / 2, u0), ((i + 1) / 2, u0), ((i + 1) / 2, u1), (i / 2, u1)], material)


def dome(b, centre, facing, radius, material, tone=1.0):
    facing = facing.normalized()
    side = facing.cross(Vector((0.3, 0.8, 0.1))).normalized()
    other = facing.cross(side)
    top = b.vert(centre + facing * radius * 0.6, (1, 0.5, tone), facing)
    ring = []
    for k in range(9):
        a = math.tau * k / 9
        out = side * math.cos(a) + other * math.sin(a)
        ring.append(b.vert(centre + out * radius, (1, 0.5, tone * 0.7), out + facing * 0.3))
    for k in range(9):
        b.face((ring[k], ring[(k + 1) % 9], top), [(0, 0), (1, 0), (0.5, 1)], material)


def wild_flowers(name, seed, heads, low, high, draw, spread=0.24, leaves=16):
    random.seed(seed)
    b = Builder(name)
    for _ in range(leaves):
        a = random.uniform(0, math.tau)
        lean = Vector((math.cos(a), math.sin(a), 0)) * random.uniform(0.5, 1.1)
        blade(b, Vector((math.cos(a), math.sin(a), 0)) * random.uniform(0, spread * 0.8), lean, random.uniform(0.10, 0.22), 0.028, random.random(), 2)
    for _ in range(heads):
        a, r = random.uniform(0, math.tau), spread * math.sqrt(random.random())
        base = Vector((math.cos(a) * r, math.sin(a) * r, -0.01))
        lean = Vector((math.cos(a), math.sin(a), 0)) * random.uniform(0.02, 0.10)
        top = base + lean + Vector((0, 0, random.uniform(low, high)))
        stem(b, base, top, 0.006)
        facing = Vector((random.uniform(-0.5, 0.5), random.uniform(-0.2, 0.7), 1.0))
        draw(b, top, facing)
    b.build()


def poppy(b, top, facing):
    petals(b, top, facing, 4, 0.052, 0.075, 0.75, "poppy", 2, 0.25)
    dome(b, top + facing.normalized() * 0.010, facing, 0.011, "seed")


def daisy(b, top, facing):
    small_petals(b, top, facing, 12, 0.031, 0.013, 0.12, "daisy")
    dome(b, top, facing, 0.010, "pollen")


def cornflower(b, top, facing):
    small_petals(b, top, facing, 9, 0.031, 0.021, 0.45, "cornflower")
    small_petals(b, top, facing, 7, 0.018, 0.014, 1.0, "cornflower")
    dome(b, top, facing, 0.008, "cornflower", 0.5)


# --- Farmyard ------------------------------------------------------------------------------------

def loft(b, sections, material, around=24, wobble=0.0):
    """Skin over oval cross-sections: (centre, axis towards the next one, half width, half height, tint)."""
    rings, last = [], None
    for centre, axis, wide, high, tint in sections:
        axis = Vector(axis).normalized()
        side = axis.cross(Vector((0, 0, 1)))
        # An upright part (a leg) has no side of its own: keep the one below it, and never twist.
        side = side.normalized() if side.length > 1e-3 else last or Vector((1, 0, 0))
        if last and side.dot(last) < 0:
            side = -side
        last = side
        up = side.cross(axis)
        ring = []
        for k in range(around):
            a = math.tau * k / around
            p = Vector(centre) + side * math.cos(a) * wide + up * math.sin(a) * high
            p += (p - Vector(centre)) * wobble * noise.noise(p * 9)
            ring.append(b.vert(p, tint))
        rings.append(ring)
    for j in range(len(rings) - 1):
        for k in range(around):
            n = (k + 1) % around
            b.face((rings[j][k], rings[j][n], rings[j + 1][n], rings[j + 1][k]), [(k / around, j / 8), ((k + 1) / around, j / 8), ((k + 1) / around, (j + 1) / 8), (k / around, (j + 1) / 8)], material)
    for ring, turn in ((rings[0], -1), (rings[-1], 1)):
        b.face(ring[::turn], [(0, 0)] * around, material)
    return rings


def ball(b, centre, radius, material, tint=WHITE, squash=(1, 1, 1), sides=12):
    rows = []
    for j in range(1, sides // 2):
        t = math.pi * j / (sides // 2)
        rows.append([b.vert(Vector(centre) + Vector((math.sin(t) * math.cos(math.tau * k / sides) * squash[0], math.sin(t) * math.sin(math.tau * k / sides) * squash[1], math.cos(t) * squash[2])) * radius, tint) for k in range(sides)])
    top, low = (b.vert(Vector(centre) + Vector((0, 0, s * radius * squash[2])), tint) for s in (1, -1))
    for k in range(sides):
        n = (k + 1) % sides
        b.face((top, rows[0][k], rows[0][n]), [(0, 0)] * 3, material)
        b.face((low, rows[-1][n], rows[-1][k]), [(0, 0)] * 3, material)
        for r0, r1 in zip(rows, rows[1:]):
            b.face((r0[k], r1[k], r1[n], r0[n]), [(0, 0)] * 4, material)


def feather(b, at, back, normal, length, width, tint, lift=0.25, material="feather", root=0.52):
    """One feather lying on the body: a rounded blade with a raised quill line and a paler edge."""
    back = (back - normal * back.dot(normal)).normalized()
    across = back.cross(normal).normalized()
    tip = (back + normal * lift).normalized()
    rows = []
    for u, w in ((0.0, 0.55), (0.45, 1.0), (0.82, 0.82), (1.0, 0.25)):
        line = []
        for s in (-1, 0, 1):
            shade = (root + (1.02 - root) * min(1.0, u * 1.6)) * (1.0 if s else 0.5 + 0.69 * root)
            q = at + tip * length * u + across * s * w * width / 2 + normal * (0.10 * width * (s == 0) - 0.12 * length * u * u)
            line.append(b.vert(q, tuple(c * shade for c in tint), normal + tip * 0.35 + across * s * 0.3))
        rows.append(line)
    for r0, r1 in zip(rows, rows[1:]):
        for i in range(2):
            b.face((r0[i], r0[i + 1], r1[i + 1], r1[i]), [(0, 0)] * 4, material)


def hen():
    """A white village hen: deep breast, upright neck, fan tail, folded wings. 0.62 m tall."""
    b = Builder("Hen")
    cream, gold, dark = (0.95, 0.93, 0.87), (0.93, 0.80, 0.56), (0.42, 0.38, 0.36)
    # centre y, z, half width, half height along the body from the tail to the head
    spine = [(0.225, 0.42, 0.035, 0.045), (0.16, 0.375, 0.085, 0.095), (0.07, 0.325, 0.125, 0.135), (-0.03, 0.305, 0.140, 0.145),
             (-0.105, 0.330, 0.115, 0.125), (-0.145, 0.395, 0.078, 0.082), (-0.160, 0.460, 0.052, 0.056), (-0.172, 0.515, 0.045, 0.048),
             (-0.190, 0.548, 0.040, 0.040), (-0.222, 0.550, 0.022, 0.024)]
    sections = []
    for i, (y, z, wide, high) in enumerate(spine):
        before, after = spine[max(i - 1, 0)], spine[min(i + 1, len(spine) - 1)]
        sections.append(((0, y, z), (0, after[0] - before[0], after[1] - before[1]), wide, high, cream))
    rings = loft(b, sections, "feather", 24)
    normals = {}
    for i, ring in enumerate(rings):
        centre = sum((Vector(b.verts[k]) for k in ring), Vector()) / len(ring)
        for k in ring:
            normals[k] = (Vector(b.verts[k]) - centre).normalized()
    # Feathers in shingled rows, laid from the tail forwards; the hackle on the neck is golden.
    for i in range(1, 8):
        y0, y1 = Vector((0, spine[i][0], spine[i][1])), Vector((0, spine[i + 1][0], spine[i + 1][1]))
        back = (y0 - y1).normalized()
        for half in (0.0, 0.5):
            neck = i >= 5
            count = 15 if neck else 21
            for k in range(count):
                a = (k + 0.5 * (half > 0) + random.uniform(-0.12, 0.12)) / count * 24
                j, f = int(a) % 24, a - int(a)
                p = Vector(b.verts[rings[i][j]]).lerp(Vector(b.verts[rings[i][(j + 1) % 24]]), f)
                q = Vector(b.verts[rings[i + 1][j]]).lerp(Vector(b.verts[rings[i + 1][(j + 1) % 24]]), f)
                at, n = p.lerp(q, half), normals[rings[i][j]].lerp(normals[rings[i + 1][j]], half)
                tone = random.uniform(0.90, 1.06)
                tint = tuple(c * tone for c in (gold if neck else cream))
                feather(b, at, back, n, 0.060 if neck else 0.070, 0.026 if neck else 0.044, tint, 0.12)
    for side in (-1, 1):
        for row, (count, length, z) in enumerate(((7, 0.15, 0.300), (7, 0.115, 0.335), (6, 0.085, 0.368))):
            for k in range(count):
                u = k / (count - 1)
                at = Vector((side * (0.128 + 0.012 * row - 0.035 * abs(u - 0.4)), -0.075 + u * 0.135, z + 0.022 * u))
                n = Vector((side, 0.1, 0.18 * row)).normalized()
                feather(b, at, Vector((0, 1, 0.12 + 0.12 * u)), n, length, 0.052, tuple(c * random.uniform(0.86, 0.98) for c in cream), 0.03)
    # The tail: two halves of a fan leaning together over the back, short feathers over long ones.
    for side in (-1, 1):
        for row, (count, reach, wide) in enumerate(((7, 0.21, 0.062), (6, 0.13, 0.055))):
            for k in range(count):
                angle = math.radians(28 + 62 * k / (count - 1))
                back = Vector((side * 0.10, math.cos(angle), math.sin(angle)))
                n = Vector((side, 0, 0.12)).normalized()
                at = Vector((side * (0.020 + 0.012 * row), 0.165 - 0.02 * k / count, 0.385 + 0.008 * k))
                tone = random.uniform(0.92, 1.04)
                tint = tuple(c * tone for c in (dark if row == 0 and k % 2 else cream))
                feather(b, at, back, n, reach * (1 - 0.12 * abs(k - count / 2) / count), wide, tint, 0.02)
    for k, (y, z, r) in enumerate(((-0.165, 0.590, 0.017), (-0.185, 0.603, 0.021), (-0.206, 0.600, 0.019), (-0.224, 0.586, 0.014))):
        ball(b, (0, y, z), r, "comb", WHITE, (0.38, 0.85, 1.35), 10)
    for side in (-1, 1):
        ball(b, (side * 0.012, -0.228, 0.512), 0.019, "comb", WHITE, (0.45, 0.6, 1.25), 10)
        ball(b, (side * 0.034, -0.202, 0.556), 0.0105, "eye", WHITE, (0.6, 1, 1), 10)
        ball(b, (side * 0.031, -0.202, 0.553), 0.0165, "comb", (0.95, 0.9, 0.9), (0.4, 1, 0.9), 10)
        hip, foot = Vector((side * 0.055, 0.0, 0.19)), Vector((side * 0.060, -0.005, 0.016))
        b.tube([hip, hip.lerp(foot, 0.4) + Vector((0, 0.022, 0)), foot], [0.022, 0.011, 0.010], "beak", 8, (0.95, 0.85, 0.7), None, 1, 0.1)
        for angle in (-0.5, 0.0, 0.5, math.pi):
            toe = Vector((math.sin(angle), -math.cos(angle), 0)) * (0.065 if angle < 3 else 0.035)
            b.tube([foot, foot + toe * 0.55 + Vector((0, 0, 0.004)), foot + toe + Vector((0, 0, -0.010))], [0.010, 0.0085, 0.003], "beak", 6, (0.95, 0.85, 0.7))
    b.tube([(0, -0.215, 0.548), (0, -0.245, 0.545), (0, -0.268, 0.532)], [0.019, 0.013, 0.002], "beak", 8)
    # Built facing -Y; every other model faces the other way.
    b.verts = [(-x, -y, z) for x, y, z in b.verts]
    b.normals = [n and Vector((-n[0], -n[1], n[2])) for n in b.normals]
    b.build()


def well():
    """A log-cribbed village well: gabled plank roof on two posts, a windlass with its rope and a crank."""
    root = bpy.data.objects.new("Well", None)
    bpy.context.collection.objects.link(root)
    b = Builder("Crib")
    for course in range(5):
        z = 0.09 + course * 0.165
        for s in (-1, 1):
            for across in (0, 1):
                r = random.uniform(0.082, 0.094)
                tone = random.uniform(0.82, 1.06) * (0.72 if course == 0 else 1)
                wander = random.uniform(-0.012, 0.012)
                height = z + across * 0.0825
                ends = [(-0.80, s * 0.58 + wander, height), (0.0, s * 0.58, height + wander), (0.80, s * 0.58 - wander, height)]
                path = [(p[1], p[0], p[2]) for p in ends] if across else ends
                b.tube(path, [r, r * 0.98, r * 0.95], "wood", 14, (tone, tone * 0.98, tone * 0.95), "log_end", 0.55, 0.12)
    for s in (-1, 1):
        b.box((0, s * 0.56, 0.945), (1.50, 0.26, 0.05), "wood", None, (0.95, 0.92, 0.88), 0.012, 0, 0.006)
        b.box((s * 0.60, 0, 0.950), (0.25, 0.88, 0.05), "wood", None, (0.90, 0.88, 0.84), 0.012, 1, 0.006)
    b.box((0, 0, 0.30), (1.0, 1.0, 0.02), "soot")
    b.build(root)
    t = Builder("Frame")
    for s in (-1, 1):
        t.tube([(s * 0.80, 0, 0.0), (s * 0.795, 0.01, 1.0), (s * 0.80, 0, 2.06)], [0.075, 0.068, 0.062], "wood", 12, (0.86, 0.83, 0.78), "log_end", 0.45, 0.12)
        for y in (-1, 1):
            t.tube([(s * 0.80, y * 0.04, 1.60), (s * 0.80, y * 0.46, 2.02)], [0.032, 0.030], "wood", 8, (0.8, 0.77, 0.72), "log_end", 0.25)
    t.tube([(-0.98, 0, 1.36), (0.98, 0, 1.36)], [0.032, 0.032], "iron", 10, WHITE, "iron")
    t.tube([(-0.68, 0, 1.36), (0.68, 0, 1.36)], [0.095, 0.095], "wood", 16, (0.92, 0.88, 0.82), "log_end", 0.6, 0.05)
    t.tube([(0.98, 0, 1.36), (1.0, 0, 1.08)], [0.018, 0.018], "iron", 8, WHITE, "iron")
    t.tube([(0.99, 0, 1.09), (1.20, 0, 1.09)], [0.026, 0.024], "wood", 10, (0.9, 0.85, 0.78), "log_end", 0.2)
    turns = [(-0.17 + 0.34 * i / 72, math.cos(i * 0.785) * 0.108, 1.36 + math.sin(i * 0.785) * 0.108) for i in range(73)]
    t.tube(turns, [0.013] * 73, "rope", 6)
    t.tube([turns[-1], (0.17, 0.11, 1.25), (0.17, 0.108, 1.13)], [0.013] * 3, "rope", 6)
    t.build(root)
    r = Builder("Roof")
    slope = math.radians(40)
    for s in (-1, 1):
        rot = Matrix.Rotation(-s * slope, 3, "X")
        for row in range(5):
            x = -1.10
            while x < 1.09:
                w = min(random.uniform(0.12, 0.19), 1.12 - x)
                d = 0.10 + row * 0.185
                tone = random.uniform(0.66, 1.0)
                at = Vector((x + w / 2, s * d * math.cos(slope), 2.62 - d * math.sin(slope) + 0.018 * (row % 2) - 0.004 * row))
                tilt = Matrix.Rotation(-s * (slope - 0.07), 3, "X")
                r.box(at, (w - 0.008, random.uniform(0.25, 0.28), 0.022), "wood", tilt, (tone, tone * 0.97, tone * 0.93), 0.006, 1, 0.004)
                x += w
        for x in (-0.80, 0.80):
            r.box((x, s * 0.42 * math.cos(slope), 2.565 - 0.42 * math.sin(slope)), (0.07, 0.95, 0.06), "wood", rot, (0.75, 0.72, 0.68), 0.008, 1)
        r.box((0, s * 0.80 * math.cos(slope), 2.555 - 0.80 * math.sin(slope)), (2.1, 0.05, 0.05), "wood", rot, (0.75, 0.72, 0.68), 0.008, 0)
    r.box((0, 0, 2.655), (2.24, 0.10, 0.05), "wood", None, (0.72, 0.69, 0.65), 0.012, 0, 0.004)
    r.build(root)


def wheel(b, x, y, radius, width, lugs):
    """Tyre with slanted lugs, a dished painted rim and a hub. The axle runs along X."""
    out = math.copysign(1, x)
    tyre = [(0.60, -0.40), (0.72, -0.50), (0.90, -0.50), (0.965, -0.36), (0.975, 0.0), (0.965, 0.36), (0.90, 0.50), (0.72, 0.50), (0.60, 0.40)]
    rim = [(0.61, 0.40), (0.575, 0.42), (0.55, 0.30), (0.40, 0.10), (0.20, 0.08), (0.17, 0.22), (0.10, 0.25), (0.0, 0.25)]
    for profile, material, tone in ((tyre, "rubber", (1, 1, 1)), (rim, "paint_cream", (1, 1, 1))):
        n = 36
        rows = [[b.vert((x + out * w * width, y + math.cos(math.tau * k / n) * r * radius, radius + math.sin(math.tau * k / n) * r * radius), tone) for k in range(n)] for r, w in profile]
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(n):
                quad = (r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k])
                b.face(quad if out > 0 else quad[::-1], [(0, 0)] * 4, material)
    for k in range(lugs):
        for s in (-1, 1):
            a = math.tau * (k + 0.5 * (s > 0)) / lugs
            rot = Matrix.Rotation(a, 3, "X") @ Matrix.Rotation(s * 0.62, 3, "Z")
            at = Vector((x + s * width * 0.24, y + math.cos(a + math.pi / 2) * radius * 0.975, radius + math.sin(a + math.pi / 2) * radius * 0.975))
            b.box(at, (width * 0.56, radius * 0.085, radius * 0.07), "rubber", rot, (1.15, 1.15, 1.15), 0.008)
    for k in range(6):
        a = math.tau * k / 6
        ball(b, (x + out * 0.11 * width, y + math.cos(a) * radius * 0.30, radius + math.sin(a) * radius * 0.30), 0.022, "iron", WHITE, (0.6, 1, 1), 8)


def tractor():
    """A small old farm tractor: long blue bonnet, upright cab, tall rear wheels. Faces +Y (as the old one)."""
    b = Builder("Tractor")
    for s in (-1, 1):
        wheel(b, s * 0.80, -0.75, 0.74, 0.36, 18)
        wheel(b, s * 0.70, 1.02, 0.42, 0.22, 14)
    b.tube([(-0.75, -0.75, 0.74), (0.75, -0.75, 0.74)], [0.11, 0.11], "iron", 12, WHITE, "iron")
    b.tube([(-0.66, 1.02, 0.42), (0.66, 1.02, 0.42)], [0.055, 0.055], "iron", 10, WHITE, "iron")
    b.box((0, 0.15, 0.66), (0.42, 2.1, 0.34), "iron", None, (0.9, 0.9, 0.9), 0.04)

    def rounded(y, half, low, high, r, tint):
        pts = []
        for cx, cz, a0 in ((half - r, high - r, 0), (-(half - r), high - r, 90)):
            pts += [(cx + r * math.cos(math.radians(a0 + 15 * i)), cz + r * math.sin(math.radians(a0 + 15 * i))) for i in range(7)]
        pts += [(-half, low), (half, low)]
        return [b.vert((x, y, z), tint) for x, z in pts]

    # Bonnet: narrows and drops a little towards the nose.
    hood = [rounded(y, h, 0.80, top, 0.10, (1, 1, 1)) for y, h, top in ((0.02, 0.335, 1.36), (0.30, 0.33, 1.36), (0.95, 0.31, 1.31), (1.24, 0.295, 1.27), (1.29, 0.27, 1.23))]
    for r0, r1 in zip(hood, hood[1:]):
        for k in range(len(r0)):
            n = (k + 1) % len(r0)
            b.face((r0[k], r0[n], r1[n], r1[k]), [(0, 0)] * 4, "paint_blue", True)
    b.face(hood[-1], [(0, 0)] * len(hood[-1]), "paint_blue", False)
    b.box((0, 1.295, 0.99), (0.40, 0.03, 0.30), "iron", None, (0.55, 0.55, 0.55), 0.01)
    for k in range(7):
        b.box((0, 1.315, 0.875 + k * 0.04), (0.38, 0.02, 0.014), "paint_cream", None, WHITE, 0.004)
    for s in (-1, 1):
        b.tube([(s * 0.355, 1.10, 1.08), (s * 0.355, 1.20, 1.08), (s * 0.355, 1.225, 1.08)], [0.045, 0.082, 0.082], "paint_blue", 18, WHITE, "lamp")
        for k in range(5):
            b.box((s * (0.322 + 0.0008 * k), 0.42 + k * 0.10, 1.07), (0.014, 0.055, 0.22), "iron", None, (0.5, 0.5, 0.5), 0.004)
        b.box((s * 0.327, 0.60, 1.235), (0.012, 1.0, 0.028), "paint_cream", None, WHITE, 0.003)
    b.tube([(0.20, 0.66, 1.28), (0.20, 0.66, 1.62), (0.20, 0.66, 1.95), (0.20, 0.60, 2.04)], [0.030, 0.030, 0.028, 0.028], "iron", 12, (0.75, 0.65, 0.6), "soot")
    b.tube([(0.20, 0.66, 1.44), (0.20, 0.66, 1.74)], [0.052, 0.052], "iron", 14, (0.8, 0.7, 0.62), "iron")
    # Cab: painted lower panels, slim pillars, real panes, an overhanging roof.
    b.box((0, -0.55, 0.86), (0.98, 1.10, 0.10), "iron", None, (0.8, 0.8, 0.8), 0.02)
    b.box((0, -0.02, 1.11), (0.96, 0.05, 0.46), "paint_blue", None, WHITE, 0.015)
    b.box((0, -1.08, 1.11), (0.96, 0.05, 0.46), "paint_blue", None, WHITE, 0.015)
    corners = [(0.47, -0.02), (-0.47, -0.02), (-0.47, -1.08), (0.47, -1.08)]
    for x, y in corners:
        b.box((x, y, 1.62), (0.055, 0.055, 1.30), "paint_blue", None, WHITE, 0.012)
    for s in (-1, 1):
        b.box((s * 0.475, -0.55, 1.13), (0.035, 1.02, 0.42), "paint_blue", None, WHITE, 0.012)
        b.box((s * 0.475, -0.55, 1.35), (0.05, 1.06, 0.045), "paint_blue", None, WHITE, 0.012)
        b.box((s * 0.472, -0.55, 1.79), (0.008, 1.00, 0.84), "cab_glass", None, WHITE, 0.002)
        b.box((s * 0.505, -0.28, 1.27), (0.02, 0.12, 0.022), "iron", None, WHITE, 0.006)
        # Fender: a bent sheet over the rear wheel.
        arc = [math.radians(a) for a in range(8, 173, 11)]
        rows = [[b.vert((s * x, -0.75 + math.cos(a) * r, 0.74 + math.sin(a) * r)) for x, r in ((0.50, 0.83), (0.96, 0.83), (1.0, 0.80), (1.0, 0.765), (0.50, 0.80))] for a in arc]
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(5):
                n = (k + 1) % 5
                quad = (r0[k], r0[n], r1[n], r1[k])
                b.face(quad, [(0, 0)] * 4, "paint_blue", False)
        for row in (rows[0], rows[-1]):
            b.face(row, [(0, 0)] * 5, "paint_blue", False)
        b.box((s * 0.62, 0.05, 0.62), (0.26, 0.34, 0.03), "iron", None, WHITE, 0.008)
    b.box((0, -0.02, 1.80), (0.90, 0.008, 0.86), "cab_glass", None, WHITE, 0.002)
    b.box((0, -1.08, 1.80), (0.90, 0.008, 0.86), "cab_glass", None, WHITE, 0.002)
    b.box((0, -0.54, 2.28), (1.12, 1.30, 0.09), "paint_cream", None, WHITE, 0.04)
    b.box((0, -0.62, 1.20), (0.46, 0.44, 0.10), "rubber", None, (1.5, 1.3, 1.2), 0.03)
    b.box((0, -0.84, 1.42), (0.46, 0.09, 0.40), "rubber", None, (1.5, 1.3, 1.2), 0.03)
    b.tube([(0, -0.10, 1.25), (0, -0.28, 1.46)], [0.016, 0.016], "iron", 8)
    hub, tilt = Vector((0, -0.28, 1.46)), Matrix.Rotation(math.radians(40), 3, "X")
    b.tube([hub + tilt @ Vector((math.cos(math.tau * k / 20) * 0.17, math.sin(math.tau * k / 20) * 0.17, 0)) for k in range(21)], [0.014] * 21, "rubber", 6)
    b.box((0, -1.22, 0.60), (0.10, 0.30, 0.06), "iron", None, WHITE, 0.015)
    b.build(recalc=True)


def sunflower():
    """A garden sunflower, 2.2 m: hairy stem, big heart leaves, a heavy head looking over its shoulder."""
    b = Builder("Sunflower")
    path = [Vector(p) for p in ((0, 0, -0.03), (0.015, 0.02, 0.55), (-0.01, 0.0, 1.15), (0.0, -0.02, 1.72), (0.0, -0.07, 1.95), (0.0, -0.14, 1.99))]
    b.tube(path, [0.026, 0.024, 0.021, 0.018, 0.016, 0.022], "stem", 7, [(0.25 + 0.6 * p.z / 2.2, 0.45, 0.95) for p in path])
    for k in range(9):
        z = 0.30 + k * 0.175
        a = k * 2.4 + 0.5
        out, up = Vector((math.cos(a), math.sin(a), 0)), Vector((0, 0, 1))
        across = up.cross(out)
        size = 0.40 * (1.0 - 0.06 * abs(k - 3)) * random.uniform(0.9, 1.08)
        start = Vector((0, 0, z))
        knee = start + out * 0.12 + up * 0.07
        b.tube([start, knee], [0.009, 0.007], "stem", 4, (0.6, 0.45, 0.9))
        rows = []
        for u, w in ((0.0, 0.10), (0.10, 0.62), (0.30, 0.86), (0.58, 0.66), (0.82, 0.32), (1.0, 0.02)):
            line = []
            for s in (-1, -0.5, 0, 0.5, 1):
                drop = up * (0.10 * u - 0.50 * u * u) * size + up * (-0.10 * abs(s) + 0.05 * math.sin(u * 14 + s * 4)) * size * w
                q = knee + out * u * size + across * s * w * size / 2 + drop
                line.append(b.vert(q, (0.45 + 0.4 * u, 0.3 + 0.05 * (k % 5), (0.86 if s == 0 else 1.0) * (0.75 + 0.25 * z)), up + out * 0.3 * u + across * s * 0.35))
            rows.append(line)
        for r0, r1 in zip(rows, rows[1:]):
            for i in range(4):
                b.face((r0[i], r0[i + 1], r1[i + 1], r1[i]), [(0, 0)] * 4, "broadleaf")
    centre, facing = Vector((0, -0.16, 1.985)), Vector((0, -1, 0.10)).normalized()
    petals(b, centre + facing * 0.004, facing, 17, 0.255, 0.082, 0.10, "ray")
    petals(b, centre + facing * 0.018, facing, 15, 0.225, 0.078, 0.26, "ray")
    petals(b, centre - facing * 0.022, facing, 11, 0.17, 0.075, -0.10, "stem")
    side = facing.cross(Vector((0, 0, 1))).normalized()
    other = facing.cross(side)
    rings = []
    for r, lift, tone in ((0.135, 0.010, 1.5), (0.128, 0.040, 1.25), (0.100, 0.050, 1.0), (0.060, 0.044, 0.75), (0.022, 0.034, 1.3)):
        rings.append([b.vert(centre + (side * math.cos(math.tau * k / 22) + other * math.sin(math.tau * k / 22)) * r + facing * (lift + 0.007 * ((k + len(rings)) % 2)), (0.9, 0.5, tone), facing + (side * math.cos(math.tau * k / 22) + other * math.sin(math.tau * k / 22)) * (r * 4)) for k in range(22)])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(22):
            b.face((r0[k], r0[(k + 1) % 22], r1[(k + 1) % 22], r1[k]), [(0, 0)] * 4, "florets")
    b.face(rings[-1], [(0, 0)] * 22, "florets")
    b.build()


def bush():
    """A garden shrub (lilac-like): a dome of twig cards on a few stems, 1.3 m high."""
    root = bpy.data.objects.new("Bush", None)
    bpy.context.collection.objects.link(root)
    wood, leaves = Builder("Wood"), Builder("Leaves")
    tips = []
    for k in range(9):
        a = math.tau * k / 9 + random.uniform(-0.3, 0.3)
        lean = random.uniform(0.25, 0.75)
        out = Vector((math.cos(a) * lean, math.sin(a) * lean, 1.0)).normalized()
        top = out * random.uniform(0.75, 1.0) + Vector((math.cos(a), math.sin(a), 0)) * 0.12
        wood.tube([Vector((math.cos(a), math.sin(a), 0)) * 0.08, out * 0.45, top], [0.022, 0.016, 0.006], "bark", 5, (0.2, 0.5, 0.8))
        tips.append(top)
    crown = Vector((0, 0, 0.45))
    for n in range(230):
        a, h = random.random() * math.tau, random.random()
        lump = 1 + 0.16 * math.sin(a * 3 + 1) + 0.10 * math.sin(a * 5)
        depth = random.random() ** 0.45
        r = math.sqrt(max(0.0, 1 - (h * 0.95) ** 2.4)) * 0.78 * lump * depth
        at = Vector((math.cos(a) * r, math.sin(a) * r, 0.10 + h * 0.95 * (0.45 + 0.55 * depth)))
        aim = ((at - crown).normalized() + Vector((random.gauss(0, 0.4), random.gauss(0, 0.4), random.uniform(-0.1, 0.5)))).normalized()
        leaf_card(leaves, at, aim, 0.36 * random.uniform(0.8, 1.2), crown, crown, random.randrange(4), 0.40 + 0.45 * depth + 0.15 * h)
    wood.build(root)
    leaves.build(root)


def butterfly_wing():
    """The right pair of wings, hinged at x = 0, front towards +Y: a bright field with a dark scalloped
    edge, white edge spots and dark veins (vertex colours; white is tinted in the game)."""
    b = Builder("Wing")
    ink, bright, spot = (0.03, 0.025, 0.03), (1.0, 1.0, 1.0), (0.95, 0.95, 0.90)
    fore = ((0.0, 0.015), (0.10, 0.105), (0.20, 0.165), (0.265, 0.170), (0.275, 0.125), (0.255, 0.070), (0.225, 0.020), (0.12, 0.000))
    hind = ((0.0, -0.005), (0.11, 0.005), (0.195, -0.010), (0.215, -0.065), (0.185, -0.125), (0.130, -0.165), (0.075, -0.150), (0.025, -0.080))
    for outline, lift in ((hind, 0.0), (fore, 0.004)):
        pts = []
        for i in range(len(outline)):
            p0, p1, p2, p3 = (Vector(outline[(i + k) % len(outline)]) for k in (-1, 0, 1, 2))
            for step in range(4):
                t = step / 4
                pts.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        root = Vector((0.0, sum(p.y for p in pts) / len(pts) * 0.25))
        n = len(pts)
        rows = []
        for u, colour in ((0.04, ink), (0.16, bright), (0.55, bright), (0.76, bright), (0.80, ink), (0.90, None), (0.965, ink), (1.0, ink)):
            row = []
            for k, p in enumerate(pts):
                q = root + (p - root) * u
                c = colour if colour else (spot if k % 3 == 1 and p.x > 0.10 else ink)
                if colour == bright and k % 4 == 0:
                    c = (0.22, 0.20, 0.20)
                row.append(b.vert((q.x, q.y, lift + 0.018 * math.sin(u * 2.2)), c, Vector((0, 0, 1))))
            rows.append(row)
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(n):
                b.face((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]), [(0, 0)] * 4, "wing")
    b.build()


def scan(source):
    """A downloaded CC0 prop (tools/fetch_cc0.py get models <id> --res 1k), kept as it is with its own maps."""
    folder = os.path.join(ROOT, "build", "downloads", source)
    path = next(os.path.join(folder, f) for f in os.listdir(folder) if f.endswith(".gltf"))
    bpy.ops.import_scene.gltf(filepath=path)
    for o in bpy.data.objects:
        if o.type == "MESH" and len(o.data.polygons) > 9000:
            fewer = o.modifiers.new("fewer", "DECIMATE")
            fewer.ratio = 9000 / len(o.data.polygons)


MODELS = {
    "wooden_bucket": lambda: scan("wooden_bucket_01"),
    "wicker_basket": lambda: scan("wicker_basket_01"),
    "hata": build_hata,
    "hata_long": lambda: hata_kind(3.2, 2.55, [(-1.95, 0.42, 0.95, 1.80), (1.95, 0.42, 0.95, 1.80)],
                                   {"painted": "painted_green", "band": "band_ochre"}, True),
    "hata_tall": lambda: hata_kind(2.5, 3.15, WINDOWS, {"whitewash": "wash_yellow", "painted": "painted_red", "band": "clay"}, False),
    "hata_small": lambda: hata_kind(2.35, 2.25, [(1.38, 0.36, 0.95, 1.75)], {"whitewash": "wash_blue", "painted": "trim", "band": "clay"}, False),
    "tree_a": lambda: tree("TreeA", 5, 6.0, 1650, 0.52),
    "tree_b": lambda: tree("TreeB", 23, 6.6, 1650, 0.52),
    "tree_mid": lambda: tree("TreeMid", 5, 6.0, 400, 1.02, "mid"),
    "tree_mid_b": lambda: tree("TreeMidB", 23, 6.6, 400, 1.02, "mid"),
    "tree_tall": lambda: tree("TreeTall", 41, 8.6, 1750, 0.56, False, "tall"),
    "tree_tall_mid": lambda: tree("TreeTallMid", 41, 8.6, 430, 1.08, "mid", "tall"),
    "tree_old": lambda: tree("TreeOld", 52, 6.6, 1250, 0.52, False, "old"),
    "tree_old_mid": lambda: tree("TreeOldMid", 52, 6.6, 320, 1.02, "mid", "old"),
    "tree_speck": lambda: tree("TreeSpeck", 5, 6.0, 46, 2.7, "speck"),
    "willow": willow,
    "tree_far": lambda: tree("TreeFar", 5, 6.0, 130, 1.9, True),
    "poplar": poplar,
    "haystack": haystack,
    "bush": bush,
    "butterfly_wing": butterfly_wing,
    "hen": hen,
    "well": well,
    "tractor": tractor,
    "car": lambda: village_car.car(Builder),
    "sunflower": sunflower,
    "wattle": build_wattle,
    "wattle_far": build_wattle_far,
    "grass_near": lambda: grass_patch("GrassNear", 3, 100, 0.09, 0.25, 0.0145, 0.38, 2),
    "grass_far": lambda: grass_patch("GrassFar", 4, 34, 0.12, 0.27, 0.036, 0.40, 1),
    "grass_tall": lambda: grass_patch("GrassTall", 5, 40, 0.30, 0.62, 0.014, 0.16, 2),
    "poppies": lambda: wild_flowers("Poppies", 6, 6, 0.30, 0.50, poppy),
    "daisies": lambda: wild_flowers("Daisies", 7, 9, 0.18, 0.34, daisy, 0.2),
    "cornflowers": lambda: wild_flowers("Cornflowers", 8, 7, 0.28, 0.46, cornflower),
}

MODELS.update({name: lambda name=name: village_things.make(Builder, name) for name in village_things.SHAPES})
MODELS.update({name: lambda name=name: land_things.make(Builder, name) for name in land_things.SHAPES})
MODELS.update({name: lambda name=name: river_things.make(Builder, name) for name in river_things.SHAPES})
MODELS.update({name: lambda name=name: card_things.make(Builder, name) for name in card_things.SHAPES})
MODELS.update({name: lambda name=name: treasures.make(Builder, name) for name in treasures.SHAPES})
MODELS.update({name: lambda name=name: play_things.make(Builder, name) for name in play_things.SHAPES})


def export(name):
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_yup=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=False,
                              export_apply=True, export_image_format="JPEG")
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    points = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box]
    size = [round(max(p[i] for p in points) - min(p[i] for p in points), 2) for i in range(3)]
    print("BUILT %s tris=%d size=%s" % (name, tris, size))


def preview(name):
    """Clay and flat black silhouette from the front, three-quarter, side and the play camera."""
    folder = os.path.join(ROOT, "build", "art", name)
    os.makedirs(folder, exist_ok=True)
    points = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box]
    low = Vector([min(p[i] for p in points) for i in range(3)])
    high = Vector([max(p[i] for p in points) for i in range(3)])
    centre, reach = (low + high) / 2, max((high - low).length, 0.3)
    scene = bpy.context.scene
    camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = scene.render.resolution_y = 560
    shading = scene.display.shading
    shading.show_cavity = True
    shading.cavity_type = "BOTH"
    for view, angle, up in (("front", 0, 0.05), ("three", 40, 0.30), ("side", 90, 0.05)):
        a = math.radians(90 + angle)
        offset = Vector((math.cos(a), math.sin(a), up)).normalized() * reach * 1.45
        camera.location = centre + offset
        camera.rotation_euler = (-offset).to_track_quat("-Z", "Y").to_euler()
        for style in ("clay", "flat"):
            shading.light = "STUDIO" if style == "clay" else "FLAT"
            shading.color_type = "SINGLE"
            shading.single_color = (0.75, 0.72, 0.68) if style == "clay" else (0.02, 0.02, 0.02)
            scene.render.filepath = os.path.join(folder, "%s_%s.png" % (style, view))
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for model in [a for a in args if not a.startswith("--")] or list(MODELS):
        reset()
        MODELS[model]()
        export(model)
        if "--preview" in args:
            preview(model)
