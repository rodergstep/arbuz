"""The English harbour's own things: crags and blocks for the headland and the breakwater, the lighthouse, a
dry-stone garden wall and what grows in the gardens and on the cliffs. Used by build_england.py. Metres,
z up, fronts face +Y."""
import math
import random

from mathutils import Matrix, Vector, noise

import build_village as bv


def grey(k, warm=0.05):
    return (k, k * (1 - warm * 0.5), k * (1 - warm * 1.4))


def flat(b, points, material, tone):
    """One flat face of rock, its scan laid on along the face's main direction."""
    p = [Vector(q) for q in points]
    n = (p[2] - p[0]).cross(p[3 % len(p)] - p[1])
    if n.length < 1e-4:
        return
    axis = max(range(3), key=lambda i: abs(n[i]))
    u, v = [(1, 2), (0, 2), (0, 1)][axis]
    b.face([b.vert(q, tone) for q in p], [(q[u], q[v]) for q in p], material, False)


def crag(b, wide, deep, high, seed):
    """A standing face of layered rock with cracks from top to bottom, ledges, and turf on its head."""
    random.seed(seed)
    n = 44
    joints = sorted(random.uniform(0, math.tau) for _ in range(11))
    push = [random.uniform(-0.10, 0.12) for _ in joints]
    # How far each block of each layer stands out: no ledge runs all the way round.
    ledge = [[random.uniform(-0.11, 0.10) for _ in joints] for _ in range(24)]
    levels, z, layer = [], -0.8, 0
    while z < high:
        thick = random.uniform(0.28, 0.75)
        levels += [(z, layer, 0.0), (min(z + thick * 0.90, high), layer, random.uniform(0.0, 0.03)), (min(z + thick * 0.94, high), layer, 0.05)]
        z += thick
        layer += 1
    rings = []
    for z, layer, worn in levels:
        ring = []
        for k in range(n):
            a = math.tau * k / n
            block = sum(1 for j in joints if j < a) % len(joints)
            crack = min(abs((a - j + math.pi) % math.tau - math.pi) for j in joints)
            lean = 0.26 * max(z, 0) / high
            top = high * (0.86 + 0.10 * (block % 3 - 1) + 0.12 * noise.noise(Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, seed))))
            r = 1 - lean + push[block] - worn - ledge[layer][block] + 0.10 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, z * 0.8 + seed)))
            r -= 0.10 * max(0, 1 - crack / 0.05)
            ring.append(Vector((math.cos(a) * r * wide / 2, math.sin(a) * r * deep / 2, min(z + 0.10 * math.cos(a + seed) * wide / 2, top))))
        rings.append(ring)
    for i, (r0, r1) in enumerate(zip(rings, rings[1:])):
        layer = 0.74 + 0.26 * abs(noise.noise(Vector((i // 3 * 1.7, seed, 0.5))))
        shade = layer * (0.70 if i % 3 == 2 else 1.0)
        for k in range(n):
            q = (k + 1) % n
            t = shade * random.uniform(0.92, 1.04)
            flat(b, (r0[k], r0[q], r1[q], r1[k]), "stone", grey(t, 0.09))
    # Turf hangs a little over the brow.
    brow = [Vector((p.x * 1.03, p.y * 1.03, p.z + 0.02)) for p in rings[-1]]
    inner = [Vector((p.x * 0.55, p.y * 0.55, (p.z + high * 0.93) / 2 + 0.12)) for p in rings[-1]]
    middle = Vector((0, 0, high * 0.93 + 0.14))
    up = Vector((0, 0, 1))
    rows = [[b.vert(p, grey(k), up + p * 0.05) for p in ring] for ring, k in ((brow, 0.75), (inner, 1.0))]
    tip = b.vert(middle, grey(1.0), up)
    flat_uv = lambda i: (b.verts[i][0], b.verts[i][1])
    for k in range(n):
        q = (k + 1) % n
        ids = (rows[0][k], rows[0][q], rows[1][q], rows[1][k])
        b.face(ids, [flat_uv(i) for i in ids], "turf")
        ids = (rows[1][k], rows[1][q], tip)
        b.face(ids, [flat_uv(i) for i in ids], "turf")


def block(b, at, size, seed, turn=0.0):
    """One quarried block: a few cleaved planes with worn edges, never two alike."""
    random.seed(seed)
    planes = []
    for axis in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
        d = (Vector(axis) + Vector([random.uniform(-0.28, 0.28) for _ in range(3)])).normalized()
        planes.append((d, random.uniform(0.80, 1.0)))
    for _ in range(5):
        d = Vector([random.uniform(-1, 1) for _ in range(3)]).normalized()
        planes.append((d, random.uniform(0.92, 1.12)))
    rot = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(random.uniform(-0.3, 0.3), 3, "X")
    tone = random.uniform(0.66, 1.0)
    warm = random.uniform(0.0, 0.10)
    n, m, rows = 20, 11, []
    for i in range(m + 1):
        t = math.pi * i / m
        row = []
        for k in range(n):
            a = math.tau * k / n
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            near = sorted(h / max(d.dot(p), 0.01) for p, h in planes)
            r = near[0] - 0.05 * max(0, 1 - (near[1] - near[0]) / 0.12) + 0.02 * noise.noise(d * 5 + Vector((seed, 0, 0)))
            row.append(Vector(at) + rot @ Vector((d.x * r * size[0] / 2, d.y * r * size[1] / 2, d.z * r * size[2] / 2)))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            q = (k + 1) % n
            points = (r1[k], r1[q], r0[q], r0[k])
            low = min(1.0, 0.70 + 0.5 * max(0.0, points[0].z))
            edge = random.uniform(0.96, 1.03)
            points = [p for j, p in enumerate(points) if (p - points[j - 1]).length > 1e-5]
            if len(points) > 2:
                flat(b, points, "stone", grey(tone * low * edge, warm))


def armour(b, seed):
    """Three great blocks that rolled together: the breakwater's skin."""
    for k, (x, y, z, w) in enumerate(((0, 0, 0.30, 1.5), (1.05, 0.45, 0.18, 1.1), (-0.65, 0.85, 0.12, 0.95))):
        random.seed(seed * 9 + k)
        size = (w * random.uniform(0.9, 1.2), w * random.uniform(0.7, 1.0), w * random.uniform(0.6, 0.85))
        block(b, (x, y, z), size, seed * 7 + k, random.uniform(0, 3))


def turned(b, profile, material, n=28, tone=(1, 1, 1)):
    """A turned shape round z: [(radius, height)], every step with its own flat band of light."""
    for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
        out = Vector((z1 - z0, r0 - r1))
        out = out.normalized() if out.length else Vector((1, 0))
        ring = []
        for k in range(n + 1):
            a = math.tau * k / n
            normal = Vector((math.cos(a) * out.x, math.sin(a) * out.x, out.y))
            ring.append([b.vert((math.cos(a) * r, math.sin(a) * r, z), tone, normal) for r, z in ((r0, z0), (r1, z1))])
        for k in range(n):
            u = [math.tau * r0 * k / n, math.tau * r0 * (k + 1) / n]
            b.face((ring[k][0], ring[k + 1][0], ring[k + 1][1], ring[k][1]), [(u[0], z0), (u[1], z0), (u[1], z1 + r0 - r1), (u[0], z1 + r0 - r1)], material)


def lighthouse(b):
    """The harbour light, 6.4 m: a white tower with one red band, a gallery and a glass lantern."""
    turned(b, [(1.45, -0.6), (1.45, 0.28), (1.38, 0.34), (0, 0.34)], "granite")
    wide = lambda z: 1.05 - 0.36 * (z / 4.4) ** 0.85
    for z0, z1, m in ((0.30, 1.75, "whitewash"), (1.75, 2.95, "painted_red"), (2.95, 4.4, "whitewash")):
        steps = [z0 + (z1 - z0) * k / 5 for k in range(6)]
        turned(b, [(wide(z), z) for z in steps], m)
    turned(b, [(0.69, 4.4), (0.95, 4.52), (1.0, 4.52), (1.0, 4.62), (0, 4.62)], "granite")
    turned(b, [(0.52, 4.62), (0.52, 4.86)], "whitewash")
    turned(b, [(0.44, 4.86), (0.44, 5.50)], "glass")
    turned(b, [(0.12, 4.86), (0.17, 5.05), (0.17, 5.25), (0.10, 5.42)], "brass", 14)
    turned(b, [(0.62, 5.48), (0.62, 5.55), (0.50, 5.72), (0.26, 5.94), (0.10, 6.02), (0.10, 6.14), (0, 6.2)], "painted_red")
    for k in range(8):
        a = math.tau * k / 8
        b.tube([(math.cos(a) * 0.46, math.sin(a) * 0.46, z) for z in (4.86, 5.52)], [0.022] * 2, "gloss_white", 6)
    for k in range(14):
        a = math.tau * k / 14
        b.tube([(math.cos(a) * 0.93, math.sin(a) * 0.93, z) for z in (4.60, 5.12)], [0.014] * 2, "iron_black", 5)
    for z in (4.86, 5.12):
        b.tube([(math.cos(a) * 0.93, math.sin(a) * 0.93, z) for a in [math.tau * k / 28 for k in range(29)]], [0.016] * 29, "iron_black", 5)
    b.tube([(0, 0, 6.15), (0, 0, 6.55)], [0.015, 0.008], "iron_black", 5)
    # A door with a stone frame, a window above it.
    b.box((0, 1.0, 1.10), (0.86, 0.20, 1.60), "sandstone", bevel=0.03)
    b.box((0, 1.08, 1.07), (0.64, 0.10, 1.42), "gloss_blue", bevel=0.01)
    for x in (-0.16, 0, 0.16):
        b.box((x, 1.135, 1.07), (0.02, 0.012, 1.36), "gloss_blue", bevel=0.003)
    b.box((0, 1.40, 0.20), (1.0, 0.5, 0.30), "sandstone", bevel=0.03)
    b.box((0, wide(3.55) - 0.01, 3.55), (0.44, 0.12, 0.66), "sandstone", bevel=0.02)
    b.box((0, wide(3.55) + 0.05, 3.55), (0.28, 0.03, 0.50), "glass", bevel=0.004)


def garden_wall(b):
    """Two metres of dry-stone wall, 0.85 m high, with a row of stones on edge along the top."""
    z = -0.25
    for row in range(6):
        high = (0.19, 0.18, 0.17, 0.15, 0.14, 0.12)[row]
        wide = 0.46 - row * 0.025
        for side in (-1, 1):
            x = -1.0
            while x < 0.99:
                w = random.uniform(0.18, 0.42)
                w = 1.0 - x if 1.0 - x - w < 0.12 else w
                b.box((x + w / 2, side * wide / 4 + random.uniform(-0.015, 0.015), z + high / 2), (w - 0.012, wide / 2 + 0.02, high - 0.010), "sandstone",
                      Matrix.Rotation(random.uniform(-0.03, 0.03), 3, "Y"), grey(random.uniform(0.62, 1.0), 0.07), 0.022, 0, 0.012)
                x += w
        z += high
    x = -1.0
    while x < 0.96:
        w = random.uniform(0.10, 0.17)
        b.box((x + w / 2, 0, z + 0.08), (w - 0.008, 0.36, random.uniform(0.17, 0.23)), "sandstone", Matrix.Rotation(random.uniform(-0.10, 0.10), 3, "Y"), grey(random.uniform(0.66, 1.0), 0.07), 0.025, 1, 0.012)
        x += w


def spire(b, base, high, material, thick):
    """A tall stalk set with bells from half its height up."""
    top = base + Vector((random.uniform(-0.05, 0.05), random.uniform(-0.05, 0.05), high))
    bv.stem(b, base, top, 0.008)
    for k in range(15):
        u = k / 14
        a = k * 2.4
        out = Vector((math.cos(a), math.sin(a), 0.15))
        at = base.lerp(top, 0.42 + 0.58 * u)
        bv.small_petals(b, at + out * 0.012, out, 4, thick * (1.1 - 0.7 * u), thick * 0.9, 0.5, material)


def border(b):
    """A cottage garden border, 2 m by 0.7 m: spires at the back (-Y), daisies and pinks in front."""
    for _ in range(130):
        base = Vector((random.uniform(-1.0, 1.0), random.uniform(-0.34, 0.36), -0.02))
        back = 1 - (base.y + 0.34) / 0.7
        a = random.uniform(0, math.tau)
        bv.blade(b, base, Vector((math.cos(a), math.sin(a), 0)) * random.uniform(0.4, 1.0), random.uniform(0.18, 0.34) + 0.24 * back, 0.045, random.random(), 2)
    for k in range(9):
        base = Vector((random.uniform(-0.92, 0.92), random.uniform(-0.32, -0.08), -0.02))
        spire(b, base, random.uniform(0.42, 0.88), "lilac" if k % 3 else "petal_pink", 0.045)
    for k in range(26):
        base = Vector((random.uniform(-0.98, 0.98), random.uniform(0.0, 0.36), -0.02))
        top = base + Vector((random.uniform(-0.05, 0.05), random.uniform(0, 0.08), random.uniform(0.18, 0.40)))
        bv.stem(b, base, top, 0.006)
        facing = Vector((random.uniform(-0.4, 0.4), random.uniform(0.1, 0.8), 1.0))
        kind = random.choice(("daisy", "daisy", "petal_yellow", "petal_pink", "lilac"))
        bv.small_petals(b, top, facing, 9, 0.052, 0.030, 0.2, kind)
        bv.dome(b, top, facing, 0.016, "pollen")


def thrift(b):
    """A cushion of sea pinks, as they grow on the cliffs."""
    for _ in range(46):
        a, r = random.uniform(0, math.tau), 0.26 * math.sqrt(random.random())
        lean = Vector((math.cos(a), math.sin(a), 0))
        bv.blade(b, lean * r + Vector((0, 0, -0.01)), lean * random.uniform(0.3, 0.8), random.uniform(0.07, 0.13), 0.014, random.random(), 1)
    for _ in range(15):
        a, r = random.uniform(0, math.tau), 0.27 * math.sqrt(random.random())
        base = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        top = base + Vector((base.x * 0.3, base.y * 0.3, random.uniform(0.14, 0.24)))
        bv.stem(b, base, top, 0.004)
        for tilt in (0.2, 0.9):
            bv.small_petals(b, top, Vector((random.uniform(-0.3, 0.3), random.uniform(-0.3, 0.3), 1)), 7, 0.030, 0.026, tilt, "petal_pink")


def gorse(b):
    """A gorse bush, 1.1 m high: dark spiny green, thick with yellow flowers."""
    for k in range(5):
        a = math.tau * k / 5
        b.tube([(0, 0, -0.1), (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.35), (math.cos(a) * 0.45, math.sin(a) * 0.45, 0.7)], [0.04, 0.03, 0.01], "bark", 5)
    centre = Vector((0, 0, 0.30))
    for _ in range(190):
        a, t = random.uniform(0, math.tau), math.acos(random.uniform(-0.15, 1))
        out = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
        lump = 1 + 0.22 * noise.noise(out * 2.2)
        at = centre + Vector((out.x * 0.68, out.y * 0.68, out.z * 0.62)) * lump * random.uniform(0.75, 0.95)
        bv.leaf_card(b, at, (out + Vector((0, 0, 0.5))).normalized(), random.uniform(0.26, 0.36), centre, centre, random.randrange(4), 0.45 + 0.4 * max(out.z, 0))
        if out.z > 0.0:
            for _ in range(2):
                p = centre + Vector((out.x * 0.76, out.y * 0.76, out.z * 0.72)) * lump + Vector([random.uniform(-0.09, 0.09) for _ in range(3)])
                bv.small_petals(b, p, out + Vector((0, 0, 0.3)), 4, 0.040, 0.040, 0.5, "petal_yellow")


def cross_gable(r, walls, half, deep, eaves, rise, sash):
    """A small gable over the front's middle window, with its own roof running back into the big one."""
    front = Matrix.Identity(3)
    top = lambda x: eaves + rise * (1 - abs(x) / half)
    steps = 8
    for i in range(steps):
        a, c = -half + 2 * half * i / steps, -half + 2 * half * (i + 1) / steps
        points = [(c, deep, eaves - 0.1), (a, deep, eaves - 0.1), (a, deep, top(a)), (c, deep, top(c))]
        ids = [walls.vert(p, grey(0.92), Vector((0, 1, 0))) for p in points]
        walls.face(ids, [(-p[0], p[2]) for p in points], walls.main)
    sash(walls, front, deep + 0.14, 0, eaves + 0.12, 0.55, 0.62, "sandstone", 0)
    for s in (-1, 1):
        low, high = Vector((s * (half + 0.16), 0, eaves - 0.12)), Vector((0, 0, eaves + rise + 0.10))
        n = Vector((s * rise, 0, half)).normalized()
        rows = [[r.vert(p + Vector((0, y, 0)), grey(k), n) for y in (deep + 0.22, deep - 2.1)] for p, k in ((low, 0.85), (high, 1.0))]
        run = (high - low).length
        r.face((rows[0][0], rows[0][1], rows[1][1], rows[1][0]), [(0, 0), (2.3, 0), (2.3, run), (0, run)], "slate")
        along = high - low
        r.box((low + high) / 2 + Vector((0, deep + 0.20, -0.06)), (along.length, 0.05, 0.16), "gloss_white", Matrix.Rotation(-math.atan2(along.z, along.x), 3, "Y"), bevel=0.008)


SHAPES = {
    "crag_a": lambda b: crag(b, 5.2, 3.2, 3.6, 3),
    "crag_b": lambda b: crag(b, 4.0, 2.8, 2.6, 8),
    "armour_a": lambda b: armour(b, 1),
    "armour_b": lambda b: armour(b, 2),
    "armour_c": lambda b: armour(b, 5),
    "lighthouse": lighthouse,
    "garden_wall": garden_wall,
    "border": border,
    "thrift": thrift,
    "gorse": gorse,
}


def make(Builder, name):
    random.seed(len(name) * 7 + 3)
    b = Builder("".join(part.capitalize() for part in name.split("_")))
    SHAPES[name](b)
    b.build()
