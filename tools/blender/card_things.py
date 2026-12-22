"""The things of the learning cards: food, the sun, a door, a letter, a clock, a toy train, a cup, arrows,
the red shoes of the goal sign and a butterfly's body. Used by build_village.py. They face -Y (towards
the viewer), stand on z = 0 and keep the old things' sizes, because the scenes are laid out for them."""
import math
import random

import bpy
from mathutils import Matrix, Vector, noise

from treasures import blob
from village_car import lathe, tubes_out

WHITE, PAPER = (0.90, 0.89, 0.85), (0.86, 0.80, 0.66)


def mix(a, c, t):
    t = max(0.0, min(1.0, t))
    return tuple(p + (q - p) * t for p, q in zip(a, c))


def skin(b, rows, material, closed=True):
    """Faces between rows of vertices; every row runs round the same way (anticlockwise from above when
    the rows go up)."""
    n = len(rows[0])
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n if closed else n - 1):
            m = (k + 1) % n
            b.face((r0[k], r0[m], r1[m], r1[k]), [(0, 0)] * 4, material)


def round_shape(b, at, line, material, tint, n=48, bend=None):
    """A turned shape from its foot up: line gives (radius, height); tint(angle, height) its colour."""
    rows = []
    for r, z in line:
        row = []
        for k in range(n):
            a = math.tau * k / n
            p = Vector((math.cos(a) * r, math.sin(a) * r, z))
            row.append(b.vert(Vector(at) + (bend(p, a) if bend else p), tint(a, z) if callable(tint) else tint))
        rows.append(row)
    skin(b, rows, material)
    return rows


def smooth_line(points, steps=6):
    """The line through these points, rounded (Catmull-Rom)."""
    out = []
    for i in range(len(points) - 1):
        p0, p1, p2, p3 = [Vector(points[max(0, min(len(points) - 1, i + k))]) for k in (-1, 0, 1, 2)]
        for q in range(steps):
            t = q / steps
            p = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
            out.append((max(0.0, p[0]), p[1]))
    return [*out, tuple(points[-1])]


def slab(b, outline, y0, y1, material, tint=(1, 1, 1), bevel=0.02, front=True):
    """A flat shape cut from a board: outline in (x, z), from y0 (front) to y1, with rounded edges."""
    area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(outline, outline[1:] + outline[:1]))
    pts = [Vector(p) for p in (outline if area > 0 else outline[::-1])]
    n = len(pts)

    def inset(by):
        out = []
        for i in range(n):
            u, v = (pts[i] - pts[i - 1]).normalized(), (pts[(i + 1) % n] - pts[i]).normalized()
            m0, m1 = Vector((-u.y, u.x)), Vector((-v.y, v.x))
            way = m0 + m1
            out.append(pts[i] + way / max(0.35, way.dot(m0)) * by)
        return out

    rows = []
    for by, y in ((bevel, y0), (bevel * 0.3, y0 + bevel * 0.3), (0.0, y0 + bevel), (0.0, y1 - bevel), (bevel * 0.3, y1 - bevel * 0.3), (bevel, y1)):
        rows.append([b.vert((p.x, y, p.y), tint) for p in inset(by)])
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            m = (k + 1) % n
            b.face((r0[k], r1[k], r1[m], r0[m]), [(0, 0)] * 4, material)
    b.face(rows[0], [(0, 0)] * n, material)
    b.face(rows[-1][::-1], [(0, 0)] * n, material)


def corners(points, r, steps=5):
    """The outline with round corners, also at inner corners."""
    out = []
    for i in range(len(points)):
        p, a, c = Vector(points[i]), Vector(points[i - 1]), Vector(points[(i + 1) % len(points)])
        reach = min(r, (a - p).length * 0.45, (c - p).length * 0.45)
        start, end = p + (a - p).normalized() * reach, p + (c - p).normalized() * reach
        for k in range(steps + 1):
            t = k / steps
            q = start * (1 - t) ** 2 + p * 2 * t * (1 - t) + end * t * t
            out.append((q.x, q.y))
    return out


def ring(b, at, rx, rz, thick, material, tint=(1, 1, 1), n=40, turn=None):
    path = [Vector((math.cos(math.tau * k / n) * rx, 0, math.sin(math.tau * k / n) * rz)) for k in range(n + 1)]
    b.tube([Vector(at) + (turn @ p if turn else p) for p in path], [thick] * (n + 1), material, 10, tint)


# --- food ----------------------------------------------------------------------------


def apple(b):
    """A shiny red apple with a dimple, a stalk and one leaf."""
    line = []
    for i in range(41):
        t = math.pi * (1 - i / 40)
        z = 0.305 + 0.285 * math.cos(t) - 0.115 * math.exp(-((t / 0.40) ** 2)) + 0.055 * math.exp(-(((math.pi - t) / 0.34) ** 2))
        line.append((0.325 * math.sin(t) ** 0.88 * (1 + 0.10 * math.cos(t)), z))

    def tint(a, z):
        streak = noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, z * 1.4)))
        warm = max(0.0, streak - 0.20) * 0.35 + max(0.0, z - 0.52) * 2.2
        return mix(mix((0.56, 0.012, 0.014), (0.40, 0.006, 0.012), 0.5 + streak), (0.80, 0.34, 0.05), warm)

    def lobes(p, a):
        k = 1 + 0.030 * math.cos(5 * a) * (1.0 - min(1.0, p.z / 0.42)) + 0.012 * math.cos(3 * a + 1)
        return Vector((p.x * k, p.y * k, p.z))

    round_shape(b, (0, 0, 0), line, "glaze", tint, 60, lobes)
    b.tube([(0, 0, 0.455), (0.008, 0, 0.55), (0.030, 0, 0.645), (0.045, 0, 0.675)], [0.017, 0.014, 0.016, 0.021], "hide", 12, (0.13, 0.060, 0.022))
    rows = []
    for i in range(13):
        u = i / 12
        half = 0.078 * math.sin(math.pi * u ** 0.85) ** 0.9 + 0.001
        middle = Vector((0.022 + 0.235 * u, -0.030 * u, 0.590 + 0.120 * math.sin(u * 2.0)))
        rows.append([b.vert(middle + Vector((0.02 * abs(s), s * half, 0.032 * abs(s))), mix((0.070, 0.22, 0.030), (0.16, 0.36, 0.06), abs(s) * 0.8)) for s in (-1, -0.5, 0, 0.5, 1)])
    for flip in (False, True):
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(4):
                q = (r0[k], r1[k], r1[k + 1], r0[k + 1])
                b.face(q[::-1] if flip else q, [(0, 0)] * 4, "leaf_skin")
        if not flip:
            rows = [[b.vert(Vector(b.verts[v]) - Vector((0, 0, 0.004)), b.cols[v]) for v in row] for row in rows]


def egg(b):
    """A white hen's egg, blunt end down."""
    line = [(0.222 * math.sin(t) * (1 + 0.16 * math.cos(t)), 0.29 - 0.29 * math.cos(t)) for t in [math.pi * i / 36 for i in range(37)]]
    round_shape(b, (0, 0, 0), line, "eggshell", lambda a, z: mix((0.93, 0.91, 0.86), (0.90, 0.86, 0.79), 0.5 + noise.noise(Vector((math.cos(a) * 5, math.sin(a) * 5, z * 14)))), 48)


def flour(b):
    """An open linen sack of white flour, heaped high, with a wooden scoop in it."""
    random.seed(41)
    linen, shade = (0.52, 0.35, 0.17), (0.34, 0.21, 0.09)

    def fold(p, a):
        up = p.z / 0.56
        k = 1 + 0.040 * math.sin(a * 7 + 3 * up) * up + 0.050 * noise.noise(Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, p.z * 5)))
        square = 1 + 0.10 * abs(math.sin(2 * a)) * (1 - up * 0.7)
        return Vector((p.x * k * square * 1.06, p.y * k * square * 0.90, p.z + 0.012 * math.sin(a * 5) * up))

    side = smooth_line([(0.0, 0.0), (0.27, 0.0), (0.325, 0.05), (0.345, 0.17), (0.330, 0.32), (0.295, 0.44), (0.285, 0.50)], 5)
    round_shape(b, (0, 0, 0), side, "sackcloth", lambda a, z: mix(shade, linen, 0.35 + z * 1.6 + 0.35 * math.sin(a * 7 + 5 * z)), 64, fold)
    # The top is rolled down once: a thick soft cuff.
    cuff = [(0.290 + 0.040 * math.cos(t), 0.515 + 0.052 * math.sin(t)) for t in [-2.2 + 5.2 * i / 14 for i in range(15)]]
    round_shape(b, (0, 0, 0), cuff, "sackcloth", linen, 64, fold)

    def heap(p, a):
        lump = 0.020 * noise.noise(p * 9) + 0.010 * noise.noise(p * 24)
        return Vector((p.x * 1.05 * 1, p.y * 0.92, p.z + lump * (1 - p.length * 0.2)))

    round_shape(b, (0, 0, 0), [(0.285, 0.485), (0.265, 0.545), (0.225, 0.615), (0.170, 0.685), (0.105, 0.735), (0.045, 0.757), (0.0, 0.762)], "flour", WHITE, 56, heap)
    # A little of it has fallen beside the sack.
    round_shape(b, (0.30, -0.33, 0), [(0.17, 0.0), (0.135, 0.022), (0.085, 0.052), (0.035, 0.070), (0.0, 0.073)], "flour", WHITE, 36, heap)
    # An ear of wheat sewn on the front.
    for k in range(9):
        z = 0.150 + k * 0.024
        for s in ((-1, 1) if k < 8 else (0,)):
            at = Vector((s * 0.022, -0.322 - 0.010 * math.sin(z * 6), z))
            blob(b, at, (0.011, 0.009, 0.021), "gourd", (0.78, 0.46, 0.06), Matrix.Rotation(s * 0.55, 3, "Y"), 12, 8)
    b.tube([(0, -0.317, 0.065), (0, -0.324, 0.15), (0, -0.326, 0.33)], [0.005] * 3, "gourd", 8, (0.60, 0.34, 0.05))
    # The scoop: a handle and a half-round bowl.
    way = Vector((0.55, -0.10, 0.80)).normalized()
    at = Vector((0.085, -0.05, 0.690))
    b.tube([at + way * d for d in (0.0, 0.06, 0.12, 0.20, 0.27, 0.30)], [0.020, 0.018, 0.016, 0.019, 0.024, 0.014], "varnish", 14)
    lathe(b, at - way * 0.10, way, [(0.0, 0.11), (0.050, 0.105), (0.068, 0.07), (0.070, 0.0), (0.062, 0.0), (0.058, 0.06), (0.0, 0.09)], "varnish", 24)


def milk(b):
    """A glass bottle of milk with a blue top and a full glass beside it."""
    white = (0.93, 0.92, 0.88)
    x = -0.10
    inner = smooth_line([(0.0, 0.012), (0.145, 0.014), (0.158, 0.05), (0.158, 0.36), (0.130, 0.455), (0.074, 0.545), (0.064, 0.600), (0.0, 0.602)], 5)
    round_shape(b, (x, 0, 0), inner, "milk", white, 44)
    outer = smooth_line([(0.0, 0.0), (0.150, 0.0), (0.168, 0.03), (0.168, 0.37), (0.138, 0.468), (0.080, 0.555), (0.072, 0.620), (0.074, 0.665), (0.082, 0.672), (0.082, 0.690)], 5)
    round_shape(b, (x, 0, 0), outer, "pane", (1, 1, 1), 44)
    round_shape(b, (x, 0, 0), [(0.088, 0.655), (0.091, 0.672), (0.089, 0.712), (0.078, 0.722), (0.0, 0.724)], "enamel_blue", (1, 1, 1), 44)
    g = (0.215, -0.10, 0)
    round_shape(b, g, [(0.0, 0.016), (0.074, 0.018), (0.080, 0.04), (0.094, 0.262), (0.0, 0.264)], "milk", white, 40)
    round_shape(b, g, [(0.0, 0.0), (0.080, 0.0), (0.086, 0.02), (0.104, 0.330), (0.100, 0.334)], "pane", (1, 1, 1), 40)


def cup(b):
    """A china tea cup on its saucer, from the same set as the teapot, full of tea."""
    white, blue = (0.92, 0.91, 0.87), (0.045, 0.17, 0.55)
    plate = smooth_line([(0.0, 0.006), (0.105, 0.0), (0.120, 0.004), (0.200, 0.026), (0.285, 0.056), (0.290, 0.062), (0.282, 0.064), (0.200, 0.038), (0.120, 0.020), (0.0, 0.018)], 5)
    round_shape(b, (0, 0, 0), plate, "china", lambda a, z: white, 56)
    ring(b, (0, 0, 0.0605), 0.272, 0.272, 0.0045, "china", blue, 56, Matrix.Rotation(math.pi / 2, 3, "X"))
    side = smooth_line([(0.0, 0.022), (0.085, 0.022), (0.092, 0.036), (0.084, 0.050), (0.130, 0.090), (0.178, 0.165), (0.198, 0.260), (0.206, 0.335), (0.203, 0.341), (0.196, 0.335), (0.188, 0.26), (0.176, 0.24)], 5)
    round_shape(b, (0, 0, 0), side, "china", lambda a, z: blue if 0.278 < z < 0.302 or z > 0.334 else white, 56)
    round_shape(b, (0, 0, 0), [(0.194, 0.300), (0.0, 0.301)], "tea", (0.30, 0.085, 0.012), 48)
    grip = [Vector((0.180 + 0.115 * math.sin(t) ** 0.8, 0, 0.205 + 0.085 * math.cos(t))) for t in [0.12 + (math.pi - 0.24) * q / 16 for q in range(17)]]
    b.tube(grip, [0.019] + [0.016] * 15 + [0.019], "china", 12, white)
    for a, r in ((-0.55, 0.026), (0.0, 0.034), (0.55, 0.026)):
        z = 0.200
        at = Vector((math.sin(a) * 0.190, -math.cos(a) * 0.190, z))
        look = Matrix((Vector((math.cos(a), math.sin(a), 0)), Vector((0, 0, 1)), Vector((math.sin(a), -math.cos(a), 0)))).transposed()
        for k in range(5):
            t = math.tau * k / 5
            blob(b, at + look @ Vector((math.sin(t) * r * 0.7, math.cos(t) * r * 0.7, 0)), (r * 0.5, r * 0.5, 0.007), "china", (0.74, 0.05, 0.05) if a == 0 else blue, look, 12, 6)
        blob(b, at + look @ Vector((0, 0, 0.004)), (r * 0.36, r * 0.36, 0.007), "china", (0.95, 0.66, 0.05), look, 10, 6)


# --- things --------------------------------------------------------------------------


def sun(b):
    """A round golden sun with a kind face; its rays are thick and soft, long and short by turns."""
    gold, amber = (1.0, 0.60, 0.004), (1.0, 0.36, 0.002)
    blob(b, (0, 0, 0), (0.56, 0.40, 0.56), "sunshine", gold, None, 56, 32)
    for k in range(14):
        a = math.tau * k / 14
        out, side = Vector((math.sin(a), 0, math.cos(a))), Vector((math.cos(a), 0, -math.sin(a)))
        far = 1.00 if k % 2 == 0 else 0.86
        rows = []
        for i in range(12):
            u = i / 11
            w = 0.115 * (1 - u ** 1.7) ** 0.75 + 0.004
            at = out * (0.50 + (far - 0.50) * u)
            rows.append([b.vert(at + side * math.cos(math.tau * q / 16) * w + Vector((0, 1, 0)) * math.sin(math.tau * q / 16) * w * 0.62, mix(gold, amber, u * 1.3)) for q in range(16)])
        for r0, r1 in zip(rows, rows[1:]):
            for q in range(16):
                m = (q + 1) % 16
                b.face((r0[q], r0[m], r1[m], r1[q]), [(0, 0)] * 4, "sunshine")
        b.face(rows[-1], [(0, 0)] * 16, "sunshine")

    def on(x, z, lift=0.0):
        return Vector((x, -0.40 * math.sqrt(max(0.0, 1 - (x / 0.56) ** 2 - (z / 0.56) ** 2)) - lift, z))

    for s in (-1, 1):
        blob(b, on(s * 0.175, 0.100), (0.050, 0.030, 0.068), "eye", (1, 1, 1), None, 20, 14)
        blob(b, on(s * 0.315, -0.055), (0.072, 0.022, 0.050), "blush", (1, 1, 1), None, 18, 12)
    b.tube([on(math.sin(t) * 0.160, -0.045 - math.cos(t) * 0.100, 0.004) for t in [-1.35 + 2.7 * q / 18 for q in range(19)]], [0.017] * 19, "eye", 10)


def door(b):
    """The way in: a whitewashed piece of wall with a carved frame and a stone step; the leaf is apart."""
    for s in (-1, 1):
        b.box((s * 0.865, 0.0, 1.33), (0.39, 0.30, 2.66), "whitewash", bevel=0.02)
        b.box((s * 0.865, -0.004, 0.16), (0.40, 0.316, 0.32), "band", bevel=0.02)
        b.box((s * 0.640, -0.115, 1.16), (0.12, 0.13, 2.32), "trim", bevel=0.014)
    b.box((0, 0.0, 2.48), (1.40, 0.30, 0.36), "whitewash", bevel=0.02)
    b.box((0, -0.120, 2.345), (1.52, 0.14, 0.16), "trim", bevel=0.016)
    b.box((0, -0.140, 2.455), (1.66, 0.20, 0.06), "board_blue", bevel=0.012)
    for s in (-1, 1):
        blob(b, (s * 0.50, -0.185, 2.345), (0.045, 0.018, 0.045), "enamel_blue", (1, 1, 1), None, 20, 10)
    blob(b, (0, -0.185, 2.345), (0.058, 0.018, 0.058), "enamel_red", (1, 1, 1), None, 20, 10)
    b.box((0, -0.30, 0.035), (1.50, 0.62, 0.09), "stone", bevel=0.02, jitter=0.004)
    # A little roof of boards.
    b.box((0, -0.10, 2.70), (2.24, 0.74, 0.07), "wood", Matrix.Rotation(-0.24, 3, "X"), (0.8, 0.8, 0.8), 0.014)


def door_leaf(b):
    """The door itself, hinged at x = 0: blue boards, two battens, iron straps and a brass knob."""
    random.seed(42)
    for k in range(6):
        x = 0.10 + k * 0.196
        t = random.uniform(0.86, 1.08)
        b.box((x, 0, 1.135), (0.190, 0.055, 2.18), "board_blue", None, (t, t, t), 0.010)
    for y in (-0.045, 0.045):
        for z in (0.42, 1.86):
            b.box((0.59, y, z), (1.10, 0.040, 0.15), "board_blue", None, (0.80, 0.80, 0.80), 0.012, 0)
    for z in (0.42, 1.86):
        b.box((0.33, -0.070, z), (0.62, 0.014, 0.055), "iron", bevel=0.004)
        for x in (0.10, 0.33, 0.56):
            blob(b, (x, -0.080, z), (0.014, 0.008, 0.014), "iron", (1, 1, 1), None, 10, 6)
    slab(b, corners([(0.42, 1.18), (0.59, 1.36), (0.76, 1.18), (0.59, 1.00)], 0.03), -0.052, -0.028, "enamel_yellow", bevel=0.008)
    for s in (-1, 1):
        lathe(b, (1.075, s * 0.028, 1.10), (0, s, 0), [(0.050, 0.0), (0.050, 0.010), (0.020, 0.016), (0.018, 0.045), (0.040, 0.058), (0.054, 0.082), (0.044, 0.106), (0.0, 0.114)], "brass", 26)


def letter(b):
    """A letter in its envelope, standing up to be seen: the pointed flap and a red heart that seals it."""
    w, h = 0.37, 0.50
    lean = Matrix.Rotation(-0.16, 3, "X")
    before = len(b.verts)
    slab(b, corners([(-w, 0.0), (w, 0.0), (w, h), (-w, h)], 0.018, 3), -0.014, 0.014, "paper", (0.92, 0.88, 0.78), 0.006)
    # Three folded sides under the flap, each a little higher than the last.
    for shape, y, tone in (([(-w + 0.006, 0.008), (-w + 0.006, h - 0.01), (-0.02, 0.23)], -0.0165, 0.86), ([(w - 0.006, 0.008), (0.02, 0.23), (w - 0.006, h - 0.01)], -0.0165, 0.86),
                           ([(-w + 0.01, 0.006), (w - 0.01, 0.006), (0.02, 0.265), (-0.02, 0.265)], -0.0205, 0.94)):
        slab(b, corners(shape, 0.012, 3), y - 0.003, y + 0.005, "paper", tuple(c * tone for c in (0.92, 0.88, 0.78)), 0.002)
    slab(b, corners([(-w + 0.004, h - 0.004), (0.0, 0.185), (w - 0.004, h - 0.004)], 0.035, 5), -0.034, -0.022, "paper", (0.95, 0.91, 0.82), 0.004)
    heart = [(0.0052 * 16 * math.sin(t) ** 3, 0.215 + 0.0052 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in [math.tau * k / 48 for k in range(48)]]
    slab(b, heart, -0.052, -0.030, "enamel_red", bevel=0.008)
    b.verts[before:] = [tuple(lean @ Vector(v)) for v in b.verts[before:]]


CLOCK = 0.98  # the middle of its face


def numeral(b, text, at, size, material):
    """A number cut from thin card, set flat on the clock's face."""
    curve = bpy.data.curves.new("numeral", "FONT")
    curve.body, curve.size, curve.extrude = text, size, 0.004
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    curve.offset = 0.004
    obj = bpy.data.objects.new("numeral", curve)
    bpy.context.collection.objects.link(obj)
    mesh = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    first = len(b.verts)
    for v in mesh.vertices:
        b.vert((at[0] + v.co.x, at[1] - v.co.z, at[2] + v.co.y), (1, 1, 1))
    for poly in mesh.polygons:
        b.face([first + i for i in poly.vertices], [(0, 0)] * len(poly.vertices), material, False)
    bpy.data.objects.remove(obj)


def clock(b):
    """A big red alarm clock: two bells and a hammer, all twelve numbers, two feet. Its long hand is apart."""
    front, r = Vector((0, -1, 0)), 0.66
    at = Vector((0, 0.13, CLOCK))
    lathe(b, at, front, [(0.0, -0.05), (0.50, -0.05), (0.62, 0.0), (r, 0.06), (r, 0.20), (r + 0.030, 0.225), (r + 0.036, 0.255), (r + 0.018, 0.285), (0.600, 0.290), (0.585, 0.270), (0.585, 0.225)], "enamel_red", 72)
    lathe(b, at, front, [(0.590, 0.222), (0.0, 0.222)], "clock_face", 72)
    lathe(b, at, front, [(0.612, 0.284), (0.604, 0.300), (0.590, 0.300), (0.583, 0.284)], "brass", 72)
    y = at.y - 0.224
    for k in range(60):
        a = math.tau * k / 60
        long = 0.045 if k % 5 == 0 else 0.020
        out = Vector((math.sin(a), 0, math.cos(a)))
        b.box(Vector((0, y - 0.002, CLOCK)) + out * (0.565 - long / 2), (0.018 if k % 5 == 0 else 0.007, 0.006, long), "soot", Matrix.Rotation(a, 3, "Y"), (1, 1, 1), 0.001)
    for k in range(1, 13):
        a = math.tau * k / 12
        numeral(b, str(k), (math.sin(a) * 0.435, y - 0.002, CLOCK + math.cos(a) * 0.435), 0.165, "soot")
    # The short hand points at three.
    slab(b, [(0.0, CLOCK - 0.024), (0.235, CLOCK - 0.030), (0.310, CLOCK), (0.235, CLOCK + 0.030), (0.0, CLOCK + 0.024)], y - 0.022, y - 0.012, "soot", bevel=0.002)
    for s in (-1, 1):
        way = Vector((s * 0.52, 0, 0.85)).normalized()
        foot = Vector((s * 0.52, 0, -0.85)).normalized()
        middle = Vector((0, 0.02, CLOCK))
        b.tube([middle + foot * d for d in (0.60, 0.76, 0.95, 1.10)], [0.050, 0.046, 0.052, 0.066], "brass", 18)
        blob(b, middle + foot * 1.10, (0.070, 0.070, 0.060), "brass", (1, 1, 1), None, 20, 12)
        b.tube([middle + way * 0.60, middle + way * 0.80], [0.026, 0.026], "brass", 12)
        lathe(b, middle + way * 0.735, way, [(0.225, 0.0), (0.235, 0.012), (0.228, 0.050), (0.195, 0.115), (0.130, 0.165), (0.050, 0.188), (0.0, 0.190)], "brass", 40)
        lathe(b, middle + way * 0.735, way, [(0.0, 0.10), (0.20, 0.06), (0.225, 0.0)], "brass", 40)
        blob(b, middle + way * 0.940, (0.030, 0.030, 0.030), "brass", (1, 1, 1), None, 14, 8)
    b.tube([(0, 0.02, CLOCK + 0.62), (0, 0.02, CLOCK + 0.80)], [0.018, 0.018], "brass", 10)
    blob(b, (0, 0.02, CLOCK + 0.835), (0.062, 0.050, 0.050), "brass", (1, 1, 1), None, 20, 12)
    ring(b, (0, 0.02, CLOCK + 0.86), 0.30, 0.20, 0.020, "brass", n=36)


def clock_hand(b):
    """The long hand, pointing up from the middle of the face, with a red cap over the pin."""
    slab(b, [(-0.018, -0.07), (0.018, -0.07), (0.026, 0.36), (0.0, 0.475), (-0.026, 0.36)], -0.034, -0.024, "soot", bevel=0.002)
    lathe(b, (0, -0.010, 0), (0, -1, 0), [(0.046, 0.0), (0.046, 0.026), (0.034, 0.038), (0.0, 0.041)], "enamel_red", 28)


def toy(b):
    """A wooden toy train engine: blue boiler, red cab, yellow wheels; it looks to the right."""
    b.box((0, 0, 0.215), (0.92, 0.34, 0.085), "enamel_green", bevel=0.022)
    lathe(b, (-0.12, 0, 0.415), (1, 0, 0), [(0.0, 0.0), (0.160, 0.0), (0.166, 0.02), (0.166, 0.42), (0.172, 0.425), (0.172, 0.47), (0.160, 0.49), (0.095, 0.50), (0.0, 0.50)], "enamel_blue", 48)
    for x in (0.03, 0.20):
        lathe(b, (x, 0, 0.415), (1, 0, 0), [(0.160, 0.0), (0.1715, 0.003), (0.1715, 0.030), (0.160, 0.033)], "enamel_yellow", 48)
    blob(b, (0.385, 0, 0.415), (0.022, 0.052, 0.052), "enamel_yellow", (1, 1, 1), None, 20, 12)
    # The cab: four posts, a floor-high wall, a round roof.
    b.box((-0.285, 0, 0.375), (0.33, 0.35, 0.245), "enamel_red", bevel=0.016)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box((-0.285 + sx * 0.140, sy * 0.150, 0.590), (0.050, 0.050, 0.22), "enamel_red", bevel=0.010)
    rows = []
    for x in (-0.50, -0.488, -0.082, -0.070):
        tight = 0.94 if x in (-0.50, -0.070) else 1.0
        rows.append([b.vert((x, -math.cos(t) * 0.215 * tight, 0.690 + math.sin(t) * 0.085 * tight)) for t in [math.pi * k / 16 for k in range(17)]] + [b.vert((x, -c * 0.215 * tight, 0.672)) for c in (-1, 1)])
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(19):
            b.face((r0[k], r1[k], r1[(k + 1) % 19], r0[(k + 1) % 19]), [(0, 0)] * 4, "enamel_yellow")
    b.face(rows[0][::-1], [(0, 0)] * 19, "enamel_yellow")
    b.face(rows[-1], [(0, 0)] * 19, "enamel_yellow")
    lathe(b, (0.235, 0, 0.56), (0, 0, 1), [(0.050, 0.0), (0.050, 0.15), (0.082, 0.21), (0.086, 0.235), (0.066, 0.24), (0.050, 0.20), (0.0, 0.18)], "enamel_red", 32)
    blob(b, (0.055, 0, 0.590), (0.058, 0.058, 0.062), "brass", (1, 1, 1), None, 24, 14)
    for s in (-1, 1):
        for x, r in ((-0.285, 0.155), (0.055, 0.115), (0.325, 0.115)):
            at = Vector((x, s * 0.175, r))
            lathe(b, at, (0, s, 0), [(r * 0.55, -0.01), (r, 0.0), (r, 0.048), (r * 0.90, 0.060), (r * 0.80, 0.060), (r * 0.76, 0.050), (0.0, 0.050)], "enamel_yellow", 40)
            lathe(b, at, (0, s, 0), [(r * 0.40, 0.048), (r * 0.38, 0.066), (r * 0.20, 0.076), (0.0, 0.078)], "enamel_red", 28)
            for k in range(6):
                a = math.tau * k / 6 + 0.3
                blob(b, at + Vector((math.cos(a) * r * 0.60, s * 0.050, math.sin(a) * r * 0.60)), (r * 0.085, 0.006, r * 0.085), "varnish", (1, 1, 1), None, 10, 6)
    b.box((0.490, 0, 0.150), (0.05, 0.30, 0.10), "enamel_red", bevel=0.014)


def arrow(b, side):
    """A thick orange arrow with a white border, like a friendly road sign."""
    shape = [(-0.62, -0.165), (0.10, -0.165), (0.10, -0.385), (0.66, 0.0), (0.10, 0.385), (0.10, 0.165), (-0.62, 0.165)]
    shape = [(x * side, z) for x, z in shape]
    slab(b, corners(shape, 0.07), -0.055, 0.055, "enamel_white", bevel=0.024)
    inner = [(-0.555, -0.100), (0.165, -0.100), (0.165, -0.262), (0.545, 0.0), (0.165, 0.262), (0.165, 0.100), (-0.555, 0.100)]
    for y0, y1 in ((-0.085, -0.045), (0.045, 0.085)):
        slab(b, corners([(x * side, z) for x, z in inner], 0.05), y0, y1, "enamel_orange", bevel=0.014)


def shoes(b):
    """His red shoes, side by side, toes to the front: "come and stand here"."""
    red, white = (0.58, 0.018, 0.016), (0.90, 0.88, 0.83)
    n = 40
    for s in (-1, 1):
        def at(t, u, w, h, z0, s=s):
            # A foot seen from above: a round toe, a slim heel; u runs from the heel (0) to the toe (1).
            return Vector((s * 0.195 + t * w, 0.27 - 0.60 * u, z0 + h))

        def half(u):
            return 0.150 * math.sin(math.pi * min(1.0, max(0.0, u * 0.94 + 0.03))) ** 0.42 * (0.84 + 0.22 * u)

        # The sole.
        outline = []
        for k in range(n):
            a = math.tau * k / n
            u = 0.5 - 0.5 * math.cos(a)
            outline.append((s * 0.195 + math.copysign(half(u), math.sin(a)) * min(1.0, abs(math.sin(a)) * 6) + s * 0.012 * u, 0.27 - 0.60 * u))
        rows = []
        for grow, z in ((0.88, 0.0), (1.05, 0.010), (1.08, 0.035), (1.08, 0.070), (1.04, 0.084), (0.86, 0.086)):
            rows.append([b.vert((s * 0.195 + (x - s * 0.195) * grow, -0.03 + (y + 0.03) * (1 + (grow - 1) * 0.6), z), (1, 1, 1)) for x, y in outline])
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(n):
                m = (k + 1) % n
                b.face((r0[k], r0[m], r1[m], r1[k])[::-1], [(0, 0)] * 4, "enamel_white")
        # The upper: low and round at the toe, high at the ankle.
        tops = [(0.02, 0.215), (0.10, 0.300), (0.26, 0.315), (0.40, 0.285), (0.56, 0.225), (0.74, 0.180), (0.90, 0.150), (0.985, 0.105)]
        rows = []
        for i in range(29):
            u = 0.012 + 0.976 * i / 28
            for (u0, h0), (u1, h1) in zip(tops, tops[1:]):
                if u0 <= u <= u1:
                    k = (u - u0) / (u1 - u0)
                    h = h0 + (h1 - h0) * k * k * (3 - 2 * k)
                    break
            else:
                h = tops[0][1] if u < 0.1 else tops[-1][1]
            w = half(u) * 1.0
            row = []
            for q in range(17):
                t = math.pi * q / 16
                row.append(b.vert(at(math.cos(t), u, w, (h - 0.075) * math.sin(t) ** 0.62, 0.075) + Vector((s * 0.012 * u, 0, 0)), white if u > 0.945 else red))
            rows.append(row)
        for r0, r1 in zip(rows, rows[1:]):
            for q in range(16):
                b.face((r0[q], r0[q + 1], r1[q + 1], r1[q]), [(0, 0)] * 4, "shoe")
        b.face(rows[0][::-1], [(0, 0)] * 17, "shoe")
        b.face(rows[-1], [(0, 0)] * 17, "shoe")
        # The opening with its padded rim, the tongue, two rows of laces and a bow.
        x = s * 0.195
        blob(b, (x, 0.130, 0.300), (0.088, 0.125, 0.022), "soot", (1, 1, 1), None, 28, 10)
        b.tube([Vector((x + math.cos(a) * 0.093, 0.130 + math.sin(a) * 0.130, 0.306)) for a in [math.tau * k / 32 for k in range(33)]], [0.020] * 33, "shoe", 10, red)
        for k in range(3):
            y, z = -0.035 - 0.062 * k, 0.288 - 0.030 * k
            b.tube([(x - 0.072, y, z - 0.022), (x, y - 0.012, z + 0.010), (x + 0.072, y, z - 0.022)], [0.0125] * 3, "string", 8)
        for t in (-1, 1):
            loop = [Vector((x + t * 0.075 * math.sin(a) * math.sin(a / 2 + 0.3), -0.020 - 0.045 * (1 - math.cos(a)) * 0.6, 0.318 + 0.012 * math.sin(a))) for a in [math.tau * k / 18 for k in range(19)]]
            b.tube(loop, [0.010] * 19, "string", 7)


def newspaper(b):
    """An open newspaper held up to read, 0.84 wide; its outside pages are towards the viewer. Middle at 0."""
    ink, grey = (0.05, 0.05, 0.055), (0.34, 0.33, 0.31)
    for s in (-1, 1):
        turn = Matrix.Rotation(s * 0.30, 3, "Z")

        def on(x, z, y=0.0, s=s, turn=turn):
            return turn @ Vector((s * x, y, z))

        for k in range(3):
            b.box(on(0.21, 0.0, k * 0.006), (0.42 - k * 0.012, 0.004, 0.60 - k * 0.012), "paper", turn, (0.80, 0.78, 0.70), 0.001)
        rows = [(0.21, 0.245, 0.35, 0.050, ink), (0.21, 0.200, 0.35, 0.006, ink)]
        for column in (0.075, 0.21, 0.345):
            for k in range(15):
                z = 0.170 - k * 0.029
                if s > 0 and column < 0.3 and k < 7:
                    continue
                rows.append((column, z, 0.115 if k % 5 != 4 else 0.07, 0.010, grey))
        if s > 0:
            rows.append((0.1425, 0.080, 0.245, 0.185, (0.20, 0.36, 0.55)))
        for x, z, w, h, tint in rows:
            b.box(on(x, z, -0.0035), (w, 0.002, h), "paper", turn, tint, 0.0004)
        if s > 0:
            blob(b, on(0.10, 0.115, -0.005), (0.030, 0.002, 0.030), "paper", (0.95, 0.72, 0.12), turn, 20, 6)
            b.box(on(0.1425, 0.018, -0.0048), (0.245, 0.002, 0.06), "paper", turn, (0.16, 0.36, 0.10), 0.0004)


def butterfly_body(b):
    """What carries the wings: a furry chest, a slim tail end, a head with eyes and two feelers. Head -Y."""
    ink, brown = (0.030, 0.024, 0.022), (0.11, 0.065, 0.035)
    blob(b, (0, -0.010, 0.004), (0.024, 0.044, 0.024), "hide", brown, None, 18, 12)
    for k in range(6):
        u = k / 5
        blob(b, (0, 0.045 + 0.105 * u, 0.0 - 0.010 * u), (0.0175 - 0.009 * u, 0.017, 0.0175 - 0.009 * u), "hide", ink if k % 2 else brown, None, 14, 8)
    blob(b, (0, -0.066, 0.006), (0.019, 0.018, 0.018), "hide", ink, None, 16, 10)
    for s in (-1, 1):
        blob(b, (s * 0.0145, -0.072, 0.009), (0.009, 0.010, 0.010), "eye", (1, 1, 1), None, 12, 8)
        path = [(s * 0.006, -0.080, 0.016), (s * 0.026, -0.118, 0.030), (s * 0.050, -0.150, 0.036), (s * 0.068, -0.166, 0.036)]
        b.tube(path, [0.0028, 0.0024, 0.0024, 0.0030], "soot", 6)
        blob(b, path[-1], (0.0075, 0.0075, 0.0075), "soot", (1, 1, 1), None, 10, 6)


SHAPES = {
    "apple": apple,
    "egg": egg,
    "flour": flour,
    "milk": milk,
    "cup": cup,
    "sun": sun,
    "door": door,
    "door_leaf": door_leaf,
    "letter": letter,
    "clock": clock,
    "clock_hand": clock_hand,
    "toy": toy,
    "arrow_left": lambda b: arrow(b, -1),
    "arrow_right": lambda b: arrow(b, 1),
    "shoes": shoes,
    "newspaper": newspaper,
    "butterfly_body": butterfly_body,
}


def make(Builder, name):
    random.seed(8)
    b = Builder("".join(part.capitalize() for part in name.split("_")))
    SHAPES[name](b)
    tubes_out(b)
    b.build(recalc=True)
