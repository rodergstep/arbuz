"""The hidden treasures of both towns: teddy, kite, star, umbrella and teapot. Used by build_village.py.
They face -Y (towards the player) and keep the old things' sizes."""
import math
import random

from mathutils import Matrix, Vector, noise

from village_car import lathe, tubes_out

ONE = (1.0, 1.0, 1.0)


def blob(b, at, size, material, shade=ONE, turn=None, n=30, m=18, fuzz=0.0):
    """A soft egg; `fuzz` roughens it like plush."""
    rows = []
    for i in range(m + 1):
        t = math.pi * i / m
        row = []
        for k in range(n):
            a = math.tau * k / n
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            r = 1 + fuzz * noise.noise(d * 9 + Vector(at) * 7)
            p = Vector((d.x * size[0], d.y * size[1], d.z * size[2])) * r
            row.append(b.vert(Vector(at) + (turn @ p if turn else p), shade))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            b.face((r1[k], r1[(k + 1) % n], r0[(k + 1) % n], r0[k]), [(0, 0)] * 4, material)


def plush(b, at, size, tint, count, long=0.026, turn=None, keep=None):
    """Short tufts standing on an egg: the pile of the plush."""
    for _ in range(count):
        z, a = random.uniform(-1, 1), random.uniform(0, math.tau)
        d = Vector((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z))
        if keep and not keep(d):
            continue
        p = Vector((d.x * size[0], d.y * size[1], d.z * size[2]))
        out = Vector((d.x / size[0], d.y / size[1], d.z / size[2])).normalized()
        if turn:
            p, out = turn @ p, turn @ out
        lay = (out + Vector((random.uniform(-0.5, 0.5), random.uniform(-0.5, 0.5), random.uniform(-0.8, 0.1)))).normalized()
        side = out.cross(lay).normalized() * 0.009 if out.cross(lay).length > 0.01 else Vector((0.009, 0, 0))
        t = random.uniform(0.80, 1.18)
        root = Vector(at) + p * 0.985
        ids = [b.vert(q, tuple(c * t * f for c in tint), out) for q, f in ((root - side, 0.94), (root + side, 0.94), (root + lay * long, 1.1))]
        b.face(ids, [(0, 0)] * 3, "fur")


BROWN, CREAM = (0.42, 0.22, 0.085), (0.78, 0.58, 0.34)


def furry(b, at, size, tint=BROWN, count=900, turn=None, keep=None):
    blob(b, at, size, "fur", tuple(c * 0.92 for c in tint), turn)
    plush(b, at, size, tint, count, 0.028, turn, keep)


def teddy(b):
    furry(b, (0, 0.02, 0.33), (0.27, 0.23, 0.30), count=2600, keep=lambda d: d.y > -0.72)
    furry(b, (0, -0.035, 0.31), (0.20, 0.20, 0.215), CREAM, 1100, keep=lambda d: d.y < -0.2)
    furry(b, (0, 0, 0.77), (0.245, 0.215, 0.215), count=2300)
    furry(b, (0, -0.165, 0.715), (0.115, 0.095, 0.085), CREAM, 700)
    for s in (-1, 1):
        furry(b, (s * 0.185, 0.02, 0.945), (0.090, 0.050, 0.090), count=500)
        blob(b, (s * 0.185, -0.022, 0.942), (0.056, 0.022, 0.056), "fur", (0.62, 0.40, 0.22))
        blob(b, (s * 0.088, -0.193, 0.815), (0.027, 0.018, 0.029), "eye", n=18, m=12)
        arm = Matrix.Rotation(s * 0.62, 3, "Y") @ Matrix.Rotation(0.35, 3, "X")
        furry(b, (s * 0.285, -0.075, 0.43), (0.082, 0.082, 0.170), count=700, turn=arm)
        leg = Matrix.Rotation(s * 0.28, 3, "Z")
        furry(b, (s * 0.165, -0.20, 0.095), (0.098, 0.185, 0.095), count=900, turn=leg)
        blob(b, (s * 0.215, -0.362, 0.105), (0.066, 0.026, 0.068), "fur", (0.74, 0.54, 0.32), leg)
    blob(b, (0, -0.258, 0.750), (0.036, 0.020, 0.026), "eye", n=18, m=12)
    mouth = [Vector((math.sin(t) * 0.052, -0.262 + abs(math.sin(t)) * 0.022, 0.704 - math.cos(t) * 0.020)) for t in [(-1.3 + 2.6 * q / 12) for q in range(13)]]
    b.tube(mouth, [0.0055] * 13, "eye", 6)
    b.tube([(0, -0.262, 0.728), (0, -0.264, 0.686)], [0.0055, 0.0055], "eye", 6)
    # A red bow under the chin.
    collar = [Vector((math.sin(a) * 0.190, -math.cos(a) * 0.172 + 0.005, 0.578)) for a in [math.tau * q / 32 for q in range(33)]]
    b.tube(collar, [0.024] * 33, "ribbon_red", 8)
    for s in (-1, 1):
        rows = []
        for i in range(9):
            u = i / 8
            half = 0.022 + 0.062 * math.sin(math.pi * min(1, u * 0.80 + 0.03)) ** 0.8
            deep = 0.012 + 0.030 * math.sin(math.pi * u) ** 0.7
            centre = Vector((s * (0.015 + 0.145 * u), -0.205 - 0.008 * math.sin(math.pi * u), 0.566 + 0.012 * u))
            rows.append([b.vert(centre + Vector((0, math.cos(math.tau * k / 14) * deep, math.sin(math.tau * k / 14) * half))) for k in range(14)])
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(14):
                q = (r0[k], r0[(k + 1) % 14], r1[(k + 1) % 14], r1[k])
                b.face(q if s < 0 else q[::-1], [(0, 0)] * 4, "ribbon_red")
        b.face(rows[-1] if s < 0 else rows[-1][::-1], [(0, 0)] * 14, "ribbon_red")
    blob(b, (0, -0.212, 0.566), (0.030, 0.026, 0.030), "ribbon_red", n=16, m=10)


def kite(b):
    """A red diamond kite with a yellow border on two sticks, its tail of bows curling to the grass."""
    top, low, wide, mid = 1.40, 0.24, 0.46, 0.96
    red, yellow = (0.74, 0.045, 0.035), (0.95, 0.66, 0.04)
    corners = [Vector((0, 0, top)), Vector((wide, 0, mid)), Vector((0, 0, low)), Vector((-wide, 0, mid))]
    centre = Vector((0, -0.03, mid))
    for k in range(4):
        a, c = corners[k], corners[(k + 1) % 4]
        size, ids = 14, []
        for i in range(size + 1):
            line = []
            for j in range(size + 1):
                u, v = i / size, j / size
                p = centre.lerp(a.lerp(c, v), u)
                # The cloth bellies back between the sticks; its hem is pulled in a little.
                p += Vector((0, 0.055 * math.sin(math.pi * u) * math.sin(math.pi * v), 0)) + (centre - p) * 0.05 * math.sin(math.pi * v) * u
                line.append(b.vert(p, yellow if u > 0.80 else red))
            ids.append(line)
        for i in range(size):
            for j in range(size):
                b.face((ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j]), [(0, 0)] * 4, "party_cloth")
    b.tube([(0, 0.012, top + 0.02), (0, -0.012, mid), (0, 0.012, low - 0.02)], [0.011] * 3, "varnish", 8)
    b.tube([(-wide - 0.02, 0.03, mid), (0, 0.004, mid + 0.01), (wide + 0.02, 0.03, mid)], [0.010] * 3, "varnish", 8)
    tail = [Vector((0.10 * math.sin(q * 0.55), -0.02 * q * 0.2, low - q * 0.012)) if q < 8 else Vector((0.10 * math.sin(q * 0.55) + (q - 8) * 0.035, -0.032 - (q - 8) * 0.018, max(0.05, low - 0.096 - (q - 8) * 0.025))) for q in range(20)]
    b.tube(tail, [0.006] * 20, "string", 6)
    for k, q in enumerate((3, 7, 11, 15, 19)):
        paint = (0.05, 0.22, 0.70) if k % 2 == 0 else yellow
        for s in (-1, 1):
            at = tail[q]
            ids = [b.vert(p, paint) for p in (at, at + Vector((s * 0.095, -0.01, 0.052)), at + Vector((s * 0.082, 0.012, 0.0)), at + Vector((s * 0.095, -0.01, -0.052)))]
            b.face(ids, [(0, 0)] * 4, "party_cloth")
        blob(b, tail[q], (0.016, 0.016, 0.016), "party_cloth", paint, n=10, m=6)


def star(b):
    """A plump golden star with a kind face, standing on two of its points."""
    middle = Vector((0, 0, 0.46))
    n, m = 100, 10

    def rim(a):
        # Five rounded points, one straight up.
        k = (a / math.tau * 5) % 1.0
        near = min(k, 1 - k) * 2
        return 0.235 + 0.225 * (1 - near) ** 1.45 / (1 + 0.10 * math.exp(-(near * 9) ** 2))

    for side in (-1, 1):
        rows = []
        for i in range(m + 1):
            t = i / m * math.pi / 2
            row = []
            for k in range(n):
                a = math.tau * k / n
                out, deep = rim(a) * math.sin(t) ** 0.85, 0.155 * math.cos(t) ** 0.9
                row.append(b.vert(middle + Vector((math.sin(a) * out, side * deep, math.cos(a) * out))))
            rows.append(row)
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(n):
                q = (r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k])
                b.face(q if side < 0 else q[::-1], [(0, 0)] * 4, "star_gold")
    for s in (-1, 1):
        blob(b, (s * 0.075, -0.138, 0.50), (0.024, 0.020, 0.034), "eye", n=18, m=12)
        blob(b, (s * 0.145, -0.118, 0.435), (0.030, 0.012, 0.020), "blush", n=16, m=10)
    b.tube([Vector((math.sin(t) * 0.058, -0.152 + abs(math.sin(t)) * 0.006, 0.452 - math.cos(t) * 0.030)) for t in [(-1.35 + 2.7 * q / 14) for q in range(15)]], [0.0075] * 15, "eye", 7)


def umbrella(b):
    """An open umbrella: eight panels, red and white by turns, on steel ribs, with a hooked wooden handle."""
    ribs, rim, top, hem = 8, 0.80, 1.60, 1.20

    def cloth(a, u, inside=0.0):
        k = (a / math.tau * ribs) % 1.0
        between = math.sin(math.pi * k)
        r = rim * math.sin(u * math.pi / 2 * 0.98) ** 0.95 * (1 - 0.050 * between * u)
        z = hem + (top - hem) * math.cos(u * math.pi / 2) ** 0.85 + 0.045 * between * u * u - inside
        return Vector((math.sin(a) * r, -math.cos(a) * r, z))

    around, down = ribs * 8, 14
    for panel in range(ribs):
        paint = (0.72, 0.04, 0.035) if panel % 2 == 0 else (0.93, 0.91, 0.86)
        ids = []
        for i in range(down + 1):
            ids.append([b.vert(cloth(math.tau * (panel * 8 + j) / around, i / down), tuple(c * (0.84 if i == down else 1) for c in paint)) for j in range(9)])
        for i in range(down):
            for j in range(8):
                b.face((ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1]), [(0, 0)] * 4, "party_cloth")
        a = math.tau * panel / ribs
        b.tube([cloth(a, u / 8, 0.008) for u in range(9)], [0.006] * 9, "tin", 6)
        b.tube([Vector((0, 0, 1.20)), cloth(a, 0.52, 0.010)], [0.005, 0.005], "tin", 6)
        blob(b, cloth(a, 1.0) + Vector((0, 0, -0.004)), (0.014, 0.014, 0.014), "gold", n=10, m=6)
    b.tube([(0, 0, 0.22), (0, 0, 1.66)], [0.012, 0.012], "tin", 10)
    lathe(b, (0, 0, 1.58), (0, 0, 1), [(0.040, 0.0), (0.030, 0.025), (0.014, 0.04), (0.010, 0.13), (0.0, 0.14)], "gold", 16)
    lathe(b, (0, 0, 1.16), (0, 0, 1), [(0.0, 0.0), (0.024, 0.0), (0.024, 0.06), (0.0, 0.06)], "gold", 16)
    hook = [Vector((0, 0, 0.34)), Vector((0, 0, 0.22))] + [Vector((0.075 - 0.075 * math.cos(t), 0, 0.12 - 0.075 * math.sin(t))) for t in [math.pi * q / 12 for q in range(13)]] + [Vector((0.15, 0, 0.16))]
    b.tube(hook, [0.019, 0.021] + [0.021] * 13 + [0.018], "varnish", 12)
    blob(b, hook[-1], (0.019, 0.019, 0.019), "varnish", n=12, m=8)


def teapot(b):
    """A round china teapot, white with a blue band and little flowers."""
    white, blue = (0.92, 0.91, 0.87), (0.045, 0.17, 0.55)
    n = 56
    body = [(0.0, 0.0), (0.15, 0.0), (0.165, 0.018), (0.150, 0.034), (0.205, 0.075), (0.262, 0.15), (0.285, 0.235), (0.268, 0.325), (0.215, 0.405), (0.155, 0.452), (0.150, 0.470), (0.140, 0.474)]
    lid = [(0.150, 0.470), (0.142, 0.486), (0.105, 0.520), (0.052, 0.542), (0.022, 0.550), (0.018, 0.565), (0.034, 0.582), (0.036, 0.602), (0.022, 0.620), (0.0, 0.625)]

    def turned(profile, tones):
        # Finer than the profile, so the bands have sharp edges and the belly stays round.
        fine = []
        for i in range(len(profile) - 1):
            p0, p1, p2, p3 = [Vector(profile[max(0, min(len(profile) - 1, i + k))]) for k in (-1, 0, 1, 2)]
            for q in range(6):
                t = q / 6
                fine.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
        fine.append(Vector(profile[-1]))
        rows = [[b.vert((max(0.0, p.x) * math.cos(math.tau * k / n), max(0.0, p.x) * math.sin(math.tau * k / n), p.y), tones(p.y)) for k in range(n)] for p in fine]
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(n):
                b.face((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]), [(0, 0)] * 4, "china")

    turned(body, lambda z: blue if 0.345 < z < 0.378 or z < 0.02 or z > 0.460 else white)
    turned(lid, lambda z: blue if z > 0.553 or z < 0.482 else white)
    spout = [Vector(p) for p in ((0.22, 0, 0.17), (0.32, 0, 0.19), (0.385, 0, 0.27), (0.42, 0, 0.36), (0.475, 0, 0.425))]
    b.tube(spout, [0.070, 0.056, 0.042, 0.033, 0.030], "china", 18, white)
    b.tube([spout[-1] + Vector((-0.004, 0, -0.006)), spout[-1] + Vector((0.006, 0, 0.006))], [0.033, 0.033], "china", 18, blue)
    b.tube([spout[-1] + Vector((0.004, 0, 0.005)), spout[-1] + Vector((0.0085, 0, 0.0095))], [0.024, 0.001], "soot", 14)
    grip = [Vector((-0.235 - 0.17 * math.sin(t), 0, 0.245 + 0.135 * math.cos(t))) for t in [math.pi * q / 14 for q in range(15)]]
    b.tube(grip, [0.026, 0.024] + [0.021] * 11 + [0.022, 0.026], "china", 12, white)

    def belly(a, z):
        for (r0, z0), (r1, z1) in zip(body[4:], body[5:]):
            if z0 <= z <= z1:
                r = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
                return Vector((math.sin(a) * r, -math.cos(a) * r, z)), Vector((math.sin(a), -math.cos(a), 0.12)).normalized()
        raise ValueError(z)

    for a, z, size, paint in ((0.0, 0.215, 0.040, (0.74, 0.05, 0.05)), (-0.55, 0.255, 0.030, blue), (0.55, 0.255, 0.030, blue), (-1.0, 0.205, 0.024, (0.74, 0.05, 0.05)), (1.0, 0.205, 0.024, (0.74, 0.05, 0.05))):
        at, out = belly(a, z)
        side = Vector((math.cos(a), math.sin(a), 0))
        up = out.cross(side)
        up = up if up.z > 0 else -up
        look = Matrix((side, up, out)).transposed()
        for k in range(5):
            t = math.tau * k / 5
            blob(b, at + (side * math.sin(t) + up * math.cos(t)) * size * 0.72 + out * 0.004, (size * 0.50, size * 0.50, 0.007), "china", paint, look, 14, 6)
        blob(b, at + out * 0.008, (size * 0.36, size * 0.36, 0.007), "china", (0.95, 0.66, 0.05), look, 12, 6)
        for s in (-1, 1):
            blob(b, at + side * s * size * 1.35 - up * size * 1.05 + out * 0.003, (size * 0.62, size * 0.26, 0.005), "china", (0.10, 0.36, 0.11), look @ Matrix.Rotation(-s * 0.5, 3, "Z"), 12, 6)


SHAPES = {"teddy": teddy, "kite": kite, "star": star, "umbrella": umbrella, "teapot": teapot}


def make(Builder, name):
    random.seed(9)
    b = Builder(name.capitalize())
    SHAPES[name](b)
    tubes_out(b)
    b.build(recalc=True)
