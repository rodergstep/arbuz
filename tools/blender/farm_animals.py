"""The farm's animals for the realistic look, and the loaf on the cards. Built by build_england.py, which
hands over its Builder; everything faces +Y, metres, z up."""
import math
import random

import animal_bones
import build_village as bv
import village_car as vc
from build_village import fbm
from mathutils import Vector, noise

WHITE = (0.90, 0.87, 0.81)


def curve(points, steps):
    """A smooth line through rows of numbers (Catmull-Rom), each step cut into `steps`."""
    out = []
    for i in range(len(points) - 1):
        p0, p1, p2, p3 = (points[max(0, min(len(points) - 1, i + k))] for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)])
    return [*out, list(points[-1])]


def hide(b, spine, tint, steps=5, around=36, material="hide", hairs=0, length=0.03, lump=0.0):
    """Skin over (x, y, z, half width, half height); tint(point) colours it. `hairs` short tufts on each
    patch lie towards the start of the line."""
    rows = [[*r[:3], max(r[3], 0.002), max(r[4], 0.002)] for r in curve(spine, steps)]
    mids = [Vector(r[:3]) for r in rows]
    rings, last = [], Vector((1, 0, 0))
    for i, r in enumerate(rows):
        axis = (mids[min(i + 1, len(rows) - 1)] - mids[max(i - 1, 0)]).normalized()
        side = (last - axis * last.dot(axis)).normalized()
        last, up = side, side.cross(axis)
        ring = []
        for k in range(around):
            a = math.tau * k / around
            out = side * math.cos(a) * r[3] + up * math.sin(a) * r[4]
            p = mids[i] + out * (1 + lump * fbm(mids[i] * 3 + out * 5))
            ring.append(b.vert(p, tint(p)))
        rings.append(ring)
    for i, (r0, r1) in enumerate(zip(rings, rings[1:])):
        for k in range(around):
            m = (k + 1) % around
            ids = (r0[k], r1[k], r1[m], r0[m])
            p = [Vector(b.verts[v]) for v in ids]
            normal = (p[2] - p[0]).cross(p[3] - p[1])
            if normal.dot(p[0] + p[2] - mids[i] - mids[i + 1]) < 0:
                ids, normal = ids[::-1], -normal
            b.face(ids, [(0, 0)] * 4, material)
            normal = normal.normalized() if normal.length > 1e-9 else Vector((0, 0, 1))
            for _ in range(int(hairs) + (random.random() < hairs % 1)):
                at = p[0].lerp(p[2], random.random()).lerp(p[1].lerp(p[3], random.random()), 0.5)
                back = mids[i] - mids[i + 1] + Vector((random.gauss(0, 0.01), random.gauss(0, 0.01), -0.02))
                tone = random.uniform(0.9, 1.08)
                bv.feather(b, at - normal * 0.003, back.normalized(), normal, length * random.uniform(0.7, 1.2), length * 0.35, tuple(c * tone for c in tint(at)), 0.05, "fur", 0.85)
    for ring, turn in ((rings[0], 1), (rings[-1], -1)):
        b.face(ring[::turn], [(0, 0)] * around, material)
    return rings


def fleece(b, spine, steps, around, wool, size=1.0):
    """A woolly coat: locks packed side by side, each a soft lump with a dark crease round it and fine
    curls on top; short wisps break the outline."""
    rows = [[*r[:3], max(r[3], 0.002), max(r[4], 0.002)] for r in curve(spine, steps)]
    mids = [Vector(r[:3]) for r in rows]
    rings, last = [], Vector((1, 0, 0))
    for i, r in enumerate(rows):
        axis = (mids[min(i + 1, len(rows) - 1)] - mids[max(i - 1, 0)]).normalized()
        side = (last - axis * last.dot(axis)).normalized()
        last, up = side, side.cross(axis)
        ring = []
        for k in range(around):
            a = math.tau * k / around
            out = side * math.cos(a) * r[3] + up * math.sin(a) * r[4]
            at = mids[i] + out
            way = out.normalized()
            bend = Vector((fbm(at * 9), fbm(at * 9 + Vector((7, 0, 0))), fbm(at * 9 + Vector((0, 7, 0))))) * 0.02
            near = noise.voronoi((at + bend) * 21)[0]
            lock = min(1.0, (near[1] - near[0]) * 2.4)
            curl = 0.5 + 0.5 * math.sin(near[0] * 26 + 5 * fbm(at * 30))
            full = min(1.0, min(r[3], r[4]) / 0.06) * size
            p = at + way * (0.034 * lock ** 0.6 + 0.007 * curl * lock + 0.02 * fbm(at * 5)) * full
            low = 0.80 + 0.20 * min(1.0, max(0.0, (p.z - 0.42) / 0.35))
            tone = (0.50 + 0.44 * lock ** 0.5 + 0.10 * curl) * low * (0.96 + 0.08 * fbm(at * 14))
            ring.append((b.vert(p, tuple(c * tone for c in wool)), p, way, lock))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(around):
            m = (k + 1) % around
            ids = (r0[k], r1[k], r1[m], r0[m])
            normal = (ids[2][1] - ids[0][1]).cross(ids[3][1] - ids[1][1])
            if normal.dot(ids[0][2] + ids[2][2]) < 0:
                ids = ids[::-1]
            b.face([v[0] for v in ids], [(0, 0)] * 4, "fleece")
            if random.random() < 0.10 and r0[k][3] > 0.5:
                _, at, way, _ = r0[k]
                turn = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(-0.4, 1))).normalized()
                bv.feather(b, at - way * 0.004, turn, way, 0.028 * size, 0.010, tuple(c * random.uniform(0.94, 1.05) for c in wool), 0.30, "fur", 0.85)


def eyes(b, x, y, z, r, lid):
    for s in (-1, 1):
        bv.ball(b, (s * x, y, z), r, "eye", (1, 1, 1), (0.7, 1, 1.05), 18)
        bv.ball(b, (s * (x - r * 0.12), y - r * 0.10, z + r * 0.78), r * 1.10, "hide", lid, (0.8, 1.1, 0.70), 16)


def legs(b, spots, top, knee, r, tint, hoof, split=True):
    """Four legs: (x, y, front) each, from `top` down; thigh, knee, slim shin and a hoof."""
    for x, y, front in spots:
        b.tag = "Leg" + ("F" if front else "B") + ("L" if x < 0 else "R")
        bend = 0.012 if front else -0.045
        thick = 1.0 if front else 1.35
        hide(b, [(x * 0.92, y, top, r * 1.5 * thick, r * 2.1 * thick), (x, y, (top + knee) / 2, r * 1.15 * thick, r * 1.5 * thick), (x, y + bend, knee, r * 1.0, r * 1.12), (x, y + bend * 0.9, knee * 0.62, r * 0.72, r * 0.78),
                 (x, y + bend * 0.5, hoof * 1.5, r * 0.86, r * 0.95), (x, y + bend * 0.4, hoof * 0.8, r * 0.9, r * 1.0)], tint, 4, 18)
        for s in (-1, 1) if split else (0,):
            hide(b, [(x + s * r * 0.45, y + bend * 0.4, hoof, r * 0.52, r * 0.95), (x + s * r * 0.48, y + bend * 0.4 + 0.012, hoof * 0.4, r * 0.58, r * 1.12), (x + s * r * 0.48, y + bend * 0.4 + 0.016, 0.0, r * 0.60, r * 1.18)], lambda p: (0.060, 0.045, 0.035), 2, 14, "horn")


def cow(Builder):
    """A black and white dairy cow, 1.45 m tall and 2.4 m long, with a bell; four legs well apart to count."""
    random.seed(14)
    b = Builder("Cow")
    black, pink = (0.022, 0.019, 0.018), (0.80, 0.44, 0.38)

    def patch(p):
        k = fbm(Vector((p.x * 1.15 + 4.2, p.y * 1.5 + 1.7, p.z * 1.4 + 0.6))) + (0.16 if p.z > 1.05 else 0.0) - (0.5 if p.z < 0.62 else 0.0)
        t = max(0.0, min(1.0, (k - 0.02) * 22))
        return tuple(w + (d - w) * t for w, d in zip(WHITE, black))

    def face(p):
        if p.y > 1.375:
            t = min(1.0, (p.y - 1.375) * 30)
            return tuple(w + (d - w) * t for w, d in zip(WHITE, pink))
        t = max(0.0, min(1.0, (abs(p.x) - 0.042 - 0.02 * fbm(p * 9)) * 60)) * max(0.0, min(1.0, (1.34 - p.y) * 30))
        return tuple(w + (d - w) * t for w, d in zip(WHITE, black))

    hide(b, [(0, -0.93, 1.02, 0.07, 0.09), (0, -0.89, 1.00, 0.22, 0.24), (0, -0.72, 0.97, 0.30, 0.335), (0, -0.35, 0.92, 0.345, 0.365), (0, 0.10, 0.91, 0.345, 0.365), (0, 0.45, 0.95, 0.285, 0.345), (0, 0.66, 1.03, 0.215, 0.295),
             (0, 0.84, 1.15, 0.150, 0.215), (0, 0.99, 1.27, 0.122, 0.165), (0, 1.08, 1.33, 0.09, 0.11)], patch, 15, 96, hairs=0.25, length=0.045)
    b.tag = "Head"
    hide(b, [(0, 0.955, 1.395, 0.05, 0.05), (0, 0.985, 1.390, 0.128, 0.110), (0, 1.07, 1.355, 0.148, 0.138), (0, 1.19, 1.275, 0.125, 0.128), (0, 1.32, 1.175, 0.094, 0.100), (0, 1.40, 1.120, 0.105, 0.092), (0, 1.455, 1.080, 0.098, 0.080), (0, 1.485, 1.060, 0.055, 0.045)], face, 12, 64)
    for s in (-1, 1):
        bv.ball(b, (s * 0.052, 1.472, 1.105), 0.017, "soot", (1, 1, 1), (1.0, 0.6, 0.8), 12)
        hide(b, [(s * 0.115, 1.015, 1.415, 0.022, 0.03), (s * 0.19, 1.005, 1.430, 0.062, 0.022), (s * 0.27, 1.00, 1.415, 0.058, 0.018), (s * 0.335, 1.005, 1.385, 0.012, 0.008)], lambda p, s=s: black if p.z > 1.412 else tuple(c * 0.8 for c in pink), 5, 16)
        b.tube([(s * 0.070, 0.985, 1.470), (s * 0.115, 0.985, 1.530), (s * 0.120, 1.010, 1.585), (s * 0.100, 1.030, 1.620)], [0.026, 0.022, 0.014, 0.004], "horn", 12, (0.72, 0.62, 0.46))
    eyes(b, 0.126, 1.150, 1.355, 0.036, black)
    b.tube([(-0.070, 1.425, 1.045), (-0.045, 1.468, 1.034), (0, 1.484, 1.030), (0.045, 1.468, 1.034), (0.070, 1.425, 1.045)], [0.004] * 5, "soot", 6)
    legs(b, [(s * 0.185, 0.44, True) for s in (-1, 1)] + [(s * 0.200, -0.66, False) for s in (-1, 1)], 0.80, 0.42, 0.066, patch, 0.10)
    # Udder, tail with its tuft, a collar with a brass bell.
    b.tag = "Body"
    hide(b, [(0, -0.60, 0.62, 0.04, 0.03), (0, -0.55, 0.585, 0.14, 0.11), (0, -0.40, 0.575, 0.155, 0.12), (0, -0.25, 0.60, 0.09, 0.07), (0, -0.20, 0.62, 0.02, 0.02)], lambda p: pink, 4, 22)
    for s in (-1, 1):
        for y in (-0.50, -0.36):
            b.tube([(s * 0.062, y, 0.49), (s * 0.065, y, 0.425)], [0.022, 0.016], "hide", 10, pink)
            bv.ball(b, (s * 0.065, y, 0.425), 0.016, "hide", pink, (1, 1, 1), 10)
    b.tag = "Tail"
    hide(b, [(0, -0.90, 1.18, 0.030, 0.034), (0, -0.98, 1.14, 0.026, 0.028), (0.01, -1.01, 0.95, 0.019, 0.020), (0.02, -1.00, 0.74, 0.016, 0.016), (0.02, -1.00, 0.66, 0.026, 0.026)], patch, 4, 12)
    for _ in range(90):
        a = random.random() * math.tau
        out = Vector((math.cos(a), math.sin(a), 0))
        bv.feather(b, Vector((0.02, -1.00, random.uniform(0.60, 0.70))) + out * 0.018, Vector((0, 0, -1)), out, 0.17, 0.022, black, 0.10, "fur", 0.8)
    b.tag = "Body"
    ring = [Vector((math.cos(a) * 0.155, 0.90 + math.sin(a) * 0.115, 1.195 - math.sin(a) * 0.17)) for a in [math.tau * k / 36 for k in range(37)]]
    b.tube(ring, [0.022] * 37, "gloss_red", 10)
    vc.lathe(b, (0, 1.055, 1.02), (0, 0.15, -1), [(0.0, -0.075), (0.045, -0.07), (0.058, -0.03), (0.070, 0.03), (0.082, 0.045), (0.074, 0.045), (0.05, 0.0), (0.0, 0.0)], "brass", 22)
    vc.tubes_out(b)
    animal_bones.rig(b, b.build())


def sheep(Builder):
    """A white sheep in a thick curly fleece, 1.1 m tall, with a soft pale face."""
    random.seed(15)
    b = Builder("Sheep")
    wool, skin = (0.86, 0.82, 0.74), (0.72, 0.56, 0.44)
    shape = [(0, -0.62, 0.72, 0.05, 0.06), (0, -0.57, 0.70, 0.20, 0.21), (0, -0.40, 0.68, 0.285, 0.275), (0, -0.05, 0.67, 0.315, 0.295), (0, 0.26, 0.69, 0.280, 0.280), (0, 0.44, 0.76, 0.205, 0.225), (0, 0.55, 0.86, 0.155, 0.165), (0, 0.61, 0.95, 0.08, 0.09)]
    fleece(b, shape, 14, 170, wool)
    b.tag = "Head"
    hide(b, [(0, 0.575, 1.015, 0.05, 0.05), (0, 0.61, 1.015, 0.098, 0.100), (0, 0.69, 0.985, 0.106, 0.108), (0, 0.79, 0.925, 0.082, 0.088), (0, 0.875, 0.870, 0.060, 0.062), (0, 0.915, 0.845, 0.046, 0.044), (0, 0.930, 0.838, 0.018, 0.018)], lambda p: tuple(c * (1.0 if p.y < 0.88 else 0.86) for c in skin), 5, 28, hairs=1, length=0.022)
    fleece(b, [(0, 0.545, 1.06, 0.03, 0.02), (0, 0.565, 1.075, 0.082, 0.045), (0, 0.615, 1.092, 0.095, 0.050), (0, 0.665, 1.082, 0.070, 0.036), (0, 0.690, 1.066, 0.02, 0.012)], 9, 60, wool, 0.55)
    for s in (-1, 1):
        hide(b, [(s * 0.080, 0.630, 1.030, 0.018, 0.022), (s * 0.135, 0.625, 1.025, 0.045, 0.018), (s * 0.195, 0.625, 0.990, 0.040, 0.013), (s * 0.235, 0.630, 0.955, 0.010, 0.007)], lambda p: skin, 5, 14, hairs=1, length=0.02)
        b.tube([(s * 0.012, 0.931, 0.862), (s * 0.026, 0.922, 0.872)], [0.006, 0.004], "soot", 8)
    eyes(b, 0.094, 0.735, 0.992, 0.027, skin)
    b.tube([(-0.036, 0.895, 0.822), (0, 0.928, 0.815), (0.036, 0.895, 0.822)], [0.003] * 3, "soot", 6)
    legs(b, [(s * 0.145, 0.27, True) for s in (-1, 1)] + [(s * 0.150, -0.38, False) for s in (-1, 1)], 0.50, 0.27, 0.042, lambda p: skin, 0.065)
    b.tag = "Tail"
    fleece(b, [(0, -0.60, 0.76, 0.03, 0.03), (0, -0.655, 0.735, 0.052, 0.050), (0, -0.69, 0.66, 0.050, 0.048), (0, -0.70, 0.57, 0.036, 0.036), (0, -0.70, 0.52, 0.006, 0.006)], 9, 44, wool, 0.6)
    vc.tubes_out(b)
    animal_bones.rig(b, b.build())


def pig(Builder):
    """A pink pig, 0.8 m tall: a round belly, floppy ears, a flat snout and a curly tail."""
    random.seed(16)
    b = Builder("Pig")
    pink, rosy, pale = (0.86, 0.44, 0.38), (0.80, 0.30, 0.28), (0.92, 0.58, 0.50)

    def skin(p):
        k = 0.5 + 0.5 * fbm(p * 4)
        low = max(0.0, min(1.0, (0.36 - p.z) * 3))
        return tuple((c + (q - c) * (0.35 * k + 0.4 * low)) for c, q in zip(pink, pale))

    hide(b, [(0, -0.62, 0.50, 0.06, 0.08), (0, -0.59, 0.49, 0.18, 0.19), (0, -0.44, 0.465, 0.250, 0.255), (0, -0.12, 0.435, 0.280, 0.275), (0, 0.16, 0.445, 0.265, 0.265), (0, 0.36, 0.485, 0.215, 0.225), (0, 0.48, 0.525, 0.175, 0.190),
             (0, 0.60, 0.540, 0.160, 0.170), (0, 0.71, 0.515, 0.120, 0.130), (0, 0.785, 0.485, 0.082, 0.088), (0, 0.845, 0.470, 0.076, 0.078)], skin, 6, 42, hairs=1, length=0.022)
    b.tag = "Head"
    vc.lathe(b, (0, 0.840, 0.470), (0, 1, 0.12), [(0.070, -0.02), (0.084, 0.0), (0.088, 0.016), (0.080, 0.030), (0.060, 0.032), (0.0, 0.030)], "hide", 30, rosy)
    for s in (-1, 1):
        vc.lathe(b, (s * 0.032, 0.872, 0.478), (0, 1, 0.12), [(0.017, -0.004), (0.015, 0.004), (0.0, 0.003)], "soot", 16)
        hide(b, [(s * 0.085, 0.545, 0.665, 0.050, 0.030), (s * 0.125, 0.560, 0.725, 0.084, 0.026), (s * 0.160, 0.600, 0.750, 0.078, 0.022), (s * 0.190, 0.655, 0.725, 0.046, 0.018), (s * 0.200, 0.690, 0.690, 0.010, 0.008)], lambda p: tuple(c * 0.96 for c in rosy) if p.z < 0.70 else skin(p), 5, 18)
    eyes(b, 0.108, 0.690, 0.588, 0.028, skin(Vector((0, 0.7, 0.6))))
    b.tube([(-0.082, 0.735, 0.428), (-0.058, 0.775, 0.421), (0, 0.805, 0.397), (0.058, 0.775, 0.421), (0.082, 0.735, 0.428), (0.090, 0.715, 0.440)], [0.0035] * 6, "soot", 6)
    legs(b, [(s * 0.145, 0.30, True) for s in (-1, 1)] + [(s * 0.150, -0.42, False) for s in (-1, 1)], 0.38, 0.20, 0.052, skin, 0.055)
    b.tag = "Tail"
    b.tube([(0.045 * math.sin(a) * min(1, a / 2), -0.625 - 0.012 * a, 0.555 + 0.045 * math.cos(a) * min(1, a / 2)) for a in [k * 0.42 for k in range(27)]], [0.015 - 0.0004 * k for k in range(27)], "hide", 10, pink)
    vc.tubes_out(b)
    animal_bones.rig(b, b.build())


def bread(Builder):
    """The loaf on the cards, 1.1 m long: a golden crust with three pale floury cuts."""
    random.seed(17)
    b = Builder("Bread")
    n, m, long, wide = 72, 96, 1.10, 0.60
    rows = []
    for i in range(m + 1):
        t = i / m
        x = (t - 0.5) * long
        r = wide / 2 * max(0.0004, 1 - abs(2 * t - 1) ** 2.7) ** 0.5
        ring = []
        for k in range(n):
            a = math.tau * k / n
            y, up = math.cos(a) * r, math.sin(a)
            high = max(0.0, up)
            # Three slanting cuts, opened by the oven: a pale floor and a raised, darker lip.
            cut = min(abs(x - c + y * 0.42) for c in (-0.27, 0.0, 0.27))
            top = max(0.0, min(1.0, (up - 0.45) * 5))
            floor, lip = top * max(0.0, 1 - (cut / 0.045) ** 2), top * math.exp(-(((cut - 0.062) / 0.016) ** 2))
            z = (max(up * r * 1.02, -r * 0.42) + r * 0.42) * (1 + 0.02 * fbm((x * 6, y * 6, up)))
            z += -0.022 * floor + 0.016 * lip + 0.004 * fbm((x * 40, y * 40, up * 9))
            brown = 0.60 + 0.42 * high + 0.14 * fbm((x * 7, y * 7, z * 7)) - 0.30 * lip
            flour = 0.35 * max(0.0, fbm((x * 22, y * 22, 3.0))) * high
            crust = (0.62 * brown + flour, 0.30 * brown + flour * 0.9, 0.085 * brown + flour * 0.7)
            crumb = (0.88, 0.66, 0.38)
            ring.append(b.vert((x, y, z), tuple(c + (q - c) * min(1.0, floor * 1.3) for c, q in zip(crust, crumb))))
        rows.append(ring)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            q = (k + 1) % n
            b.face((r0[k], r1[k], r1[q], r0[q])[::-1], [(0, 0)] * 4, "bread")
    b.build()
