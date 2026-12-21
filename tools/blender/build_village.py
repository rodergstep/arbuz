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
    ex, ey, ridge = HX + 0.60, HY + 0.60, 0.95
    hx, hy = ex + (ridge - ex) * t, max(ey * (1 - t), 0.03)
    ring, _ = rounded_rect(hx, hy, 0.55 * (1 - t) + 0.02, count)
    return ring


def hata_roof(root):
    b = Builder("Thatch")
    count, rows = 200, 34
    eave, rise = 2.22, 2.65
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
    path = [(-1.22 + 2.44 * i / 12, 0.0, top - 0.06 + 0.035 * math.sin(i * 1.3) - (0.12 if i in (0, 12) else 0)) for i in range(13)]
    r.tube(path, [0.03] + [0.215 + 0.018 * math.sin(i * 2.1) for i in range(1, 12)] + [0.03], "thatch", 14, (0.86, 0.85, 0.83), None, 1.3, 0.12)
    for i in range(6):
        x = -0.95 + 0.38 * i
        for s in (-1, 1):
            foot = Vector((x + random.uniform(-0.04, 0.04), s * 0.62, top - 0.46))
            head = Vector((x + 0.05 * s, -s * 0.16, top + 0.36))
            r.tube([foot, foot.lerp(head, 0.5) + Vector((0, 0, 0.03)), head], [0.034, 0.032, 0.026], "wood", 7, (0.8, 0.76, 0.7), "wood", 0.25)
    r.build(root)
    c = Builder("Chimney")
    c.box((1.05, -0.62, 4.75), (0.52, 0.52, 1.9), "whitewash", bevel=0.05, jitter=0.008)
    c.box((1.05, -0.62, 5.66), (0.64, 0.64, 0.12), "whitewash", bevel=0.03, col=(0.9, 0.88, 0.84), jitter=0.006)
    c.box((1.05, -0.62, 5.40), (0.545, 0.545, 0.10), "band", bevel=0.02)
    c.box((1.05, -0.62, 5.73), (0.40, 0.40, 0.03), "soot", bevel=0.01)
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


def tree(name, seed, height, cards, card_size, far=False):
    random.seed(seed)
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    wood = Builder("Wood")
    tips = []
    path, radii = grow(wood, (0, 0, -0.12), (0.04, 0.02, 1), height * 0.46, 0.21, 0, tips, 0.0)
    # Root flare.
    if not far:
        for k in range(6):
            a = math.tau * k / 6 + random.uniform(-0.25, 0.25)
            out = Vector((math.cos(a), math.sin(a), 0))
            reach = random.uniform(0.34, 0.52)
            wood.tube([Vector((0, 0, 0.5)) + out * 0.08, Vector((0, 0, 0.18)) + out * 0.19, out * reach + Vector((0, 0, -0.07))],
                      [0.09, 0.105, 0.035], "bark", 7, (0.0, 0.5, 0.85), None, 0.5, 0.2)
    limbs = 6
    for k in range(limbs):
        i = 3 + k % 4 if k < limbs - 1 else 6
        i = min(i, 6)
        a = math.tau * k * 0.382 + random.uniform(-0.3, 0.3)
        climb = random.uniform(0.35, 0.85) if k < limbs - 1 else 2.5
        out = Vector((math.cos(a), math.sin(a), climb))
        grow(wood, path[i], out, height * random.uniform(0.30, 0.38), radii[i] * 0.66, 1, tips, 0.12)
    wood.build(root)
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
    "tree_a": lambda: tree("TreeA", 5, 6.0, 1650, 0.52),
    "tree_b": lambda: tree("TreeB", 23, 6.6, 1650, 0.52),
    "tree_far": lambda: tree("TreeFar", 5, 6.0, 130, 1.9, True),
    "poplar": poplar,
    "haystack": haystack,
    "wattle": build_wattle,
    "wattle_far": build_wattle_far,
    "grass_near": lambda: grass_patch("GrassNear", 3, 100, 0.09, 0.25, 0.0145, 0.38, 2),
    "grass_far": lambda: grass_patch("GrassFar", 4, 34, 0.12, 0.27, 0.036, 0.40, 1),
    "grass_tall": lambda: grass_patch("GrassTall", 5, 40, 0.30, 0.62, 0.014, 0.16, 2),
    "poppies": lambda: wild_flowers("Poppies", 6, 6, 0.30, 0.50, poppy),
    "daisies": lambda: wild_flowers("Daisies", 7, 9, 0.18, 0.34, daisy, 0.2),
    "cornflowers": lambda: wild_flowers("Cornflowers", 8, 7, 0.28, 0.46, cornflower),
}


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
