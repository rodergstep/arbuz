"""Small things round the village: three hats, four paint pots, a ball, a bulb horn and a bicycle bell.
Used by build_village.py. They face -Y (towards the player), stand on z = 0 and keep the old things' sizes."""
import math

from mathutils import Matrix, Vector, noise

from village_car import lathe, tubes_out

ONE = (1.0, 1.0, 1.0)


def grid(b, rows, material, closed=False, tone=None):
    """Joins rows of points into a smooth surface (seen from the side where rows x columns point)."""
    ids = [[b.vert(p, tone(i, k) if tone else ONE) for k, p in enumerate(row)] for i, row in enumerate(rows)]
    n = len(rows[0])
    for r0, r1 in zip(ids, ids[1:]):
        for k in range(n if closed else n - 1):
            m = (k + 1) % n
            b.face((r0[k], r0[m], r1[m], r1[k]), [(0, 0)] * 4, material)


def spin(a, r, z=0.0):
    """A point round the middle; a = 0 is the front."""
    return Vector((math.sin(a) * r, -math.cos(a) * r, z))


def cap(b):
    """A child's peaked cap: six stitched panels, a button, a curved peak."""
    n, m = 60, 14

    def dome(a, u, grow=0.0):
        # u: 0 at the rim, 1 at the button
        t = u * math.pi / 2
        seam = abs((a / math.tau * 6 + 0.5) % 1.0 - 0.5) * 2
        puff = 1 + 0.022 * (1 - seam**3) * math.sin(t * 2)
        r = (0.33 + grow) * math.cos(t) ** 0.80 * puff
        long = 1.06 if math.cos(a) < 0 else 1.03
        return Vector((math.sin(a) * r, -math.cos(a) * r * long, 0.02 + (0.30 + grow) * math.sin(t) ** 0.92 - 0.02 * math.cos(a) * u))

    grid(b, [[dome(math.tau * k / n, i / m) for k in range(n)] for i in range(m + 1)], "cloth_blue", True)
    grid(b, [[dome(math.tau * k / n, i / 4 * 0.5, -0.012) for k in range(n)][::-1] for i in range(5)], "cloth_navy", True)
    b.tube([dome(math.tau * k / n, 0.0) for k in range(n + 1)], [0.010] * (n + 1), "cloth_navy", 8)
    for k in range(6):
        a = math.tau * (k + 0.5) / 6
        for off in (-0.022, 0.022):
            b.tube([dome(a + off / max(0.25, math.cos(i / 10 * 1.45)), i / 10 * 0.92, 0.0015) for i in range(11)], [0.0028] * 11, "cloth_navy", 5)
    lathe(b, dome(0, 1.0) - Vector((0, 0, 0.004)), (0, 0, 1), [(0.036, 0.0), (0.034, 0.012), (0.020, 0.020), (0.0005, 0.022)], "cloth_navy", 18)
    # The peak: curved down at its sides, a finger thick, with two rows of stitching.
    wide = math.radians(66)

    def peak(s, u, up):
        a = s * wide
        root = dome(a, 0.0)
        reach = 0.215 * (1 - abs(s) ** 2.6)
        p = root + Vector((math.sin(a) * reach * u * 0.45, -reach * u, 0))
        p.z = 0.030 - 0.070 * (p.x / 0.30) ** 2 * (0.5 + 0.5 * u) - 0.020 * u + up
        return p

    cols, rows = 33, 7
    for up, flip, cloth in ((0.007, False, "cloth_blue"), (-0.007, True, "cloth_navy")):
        rows_ = [[peak(-1 + 2 * k / (cols - 1), i / (rows - 1), up) for k in range(cols)] for i in range(rows)]
        grid(b, [r[::-1] for r in rows_] if flip else rows_, cloth)
    b.tube([peak(-1 + 2 * k / (cols - 1), 1.0, 0) for k in range(cols)], [0.009] * cols, "cloth_blue", 8)
    for u in (0.80, 0.55):
        b.tube([peak(-0.93 + 1.86 * k / (cols - 1), u, 0.0072) for k in range(cols)], [0.0022] * cols, "cloth_navy", 5)
    # A small white star badge in front, so the front is easy to find.
    spot = dome(0.0, 0.34, 0.004)
    look = Vector((0, -0.86, 0.50)).normalized()
    side, rise = Vector((1, 0, 0)), Vector((1, 0, 0)).cross(look) * -1
    ring = [spot + (side * math.sin(math.tau * k / 10) + rise * math.cos(math.tau * k / 10)) * (0.060 if k % 2 == 0 else 0.026) for k in range(10)]
    lift = [p + look * 0.010 for p in ring]
    ids = [b.vert(p) for p in lift] + [b.vert(spot + look * 0.016)]
    for k in range(10):
        b.face((ids[k], ids[(k + 1) % 10], ids[10])[::-1], [(0, 0)] * 3, "enamel_white", False)
    low = [b.vert(p - look * 0.012) for p in ring]
    for k in range(10):
        b.face((low[k], low[(k + 1) % 10], ids[(k + 1) % 10], ids[k]), [(0, 0)] * 4, "enamel_white", False)


def sun_hat(b):
    """A plaited straw hat with a red ribbon: every round of the plait shows."""
    n, steps = 64, 78
    outline = [(0.575, 0.030), (0.50, 0.016), (0.40, 0.020), (0.325, 0.034), (0.305, 0.060), (0.300, 0.12), (0.290, 0.19), (0.262, 0.245), (0.20, 0.272), (0.10, 0.268), (0.012, 0.262)]
    lengths = [0.0]
    for p, q in zip(outline, outline[1:]):
        lengths.append(lengths[-1] + math.dist(p, q))

    def at(u):
        d = u * lengths[-1]
        i = max(k for k in range(len(lengths) - 1) if lengths[k] <= d + 1e-9)
        t = (d - lengths[i]) / (lengths[i + 1] - lengths[i])
        p0, p1, p2, p3 = (outline[max(0, min(len(outline) - 1, i + k))] for k in (-1, 0, 1, 2))
        return [0.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t**3) for c in (0, 1)]

    def point(i, k, sink=0.0):
        u, a = i / steps, math.tau * k / n
        r, z = at(u)
        r1, z1 = at(min(1.0, u + 0.004))
        r0, z0 = at(max(0.0, u - 0.004))
        away = Vector((z1 - z0, -(r1 - r0))).normalized()
        bump = 0.0045 * abs(math.sin(u * math.pi * 26)) + 0.0016 * math.sin(a * 64 + (int(u * 26) % 2) * math.pi) - sink
        r, z = r + away.x * bump, z + away.y * bump
        wave = max(0.0, (r - 0.31) / 0.27)
        return spin(a, r, z + 0.018 * wave**2 * math.sin(a * 3 + 0.6) + 0.012 * wave * math.cos(a * 2))

    def tone(i, k):
        shade = 0.80 + 0.30 * abs(math.sin(i / steps * math.pi * 26)) + 0.10 * noise.noise(Vector((k * 0.7, i * 0.5, 2.0)))
        return (shade, shade, shade * 0.97)

    grid(b, [[point(i, k) for k in range(n)] for i in range(steps + 1)], "straw", True, tone)
    grid(b, [[point(i, k, 0.010) for k in range(n)][::-1] for i in range(0, 45, 3)], "straw", True)
    b.tube([point(0, k, 0.004) for k in range(n + 1)], [0.009] * (n + 1), "straw", 7)

    def ribbon(a, u):
        return spin(a, 0.322 - 0.010 * u + 0.002 * math.sin(a * 9 + u * 2), 0.050 + 0.062 * u)

    grid(b, [[ribbon(math.tau * k / 72, i / 4) for k in range(72)] for i in range(5)], "ribbon_red", True)
    # The knot and two tails at the side.
    for sway, long in ((-0.05, 0.16), (0.07, 0.13)):
        rows = [[ribbon(1.15 + 0.10 * (s - 0.5) + sway * t, 0.45) + Vector((0.34 * t * long / 0.16, -0.10 * t, -0.030 * t + 0.010 * math.sin(t * 5))) * 0.5 + Vector((0, 0, 0.045 * (s - 0.5))) for s in (0.0, 0.5, 1.0)] for t in [i / 8 for i in range(9)]]
        grid(b, rows, "ribbon_red")
        grid(b, [r[::-1] for r in rows], "ribbon_red")
    b.box(ribbon(1.15, 0.5) + spin(1.15, 0.008), (0.05, 0.030, 0.075), "ribbon_red", Matrix.Rotation(1.15, 3, "Z"), ONE, 0.012)


def crown(b):
    """A golden crown: eight points with pearls, a jewelled band between two beaded edges."""
    n = 128

    def height(a):
        t = (a / math.tau * 8) % 1.0
        near = abs(t - 0.5) * 2  # 0 at a point's middle, 1 in the valley
        return 0.200 + 0.205 * (1 - near) ** 1.35 + 0.012 * math.cos(near * math.pi)

    def wall(a, u, inner):
        h = height(a) * u
        return spin(a, 0.335 + 0.045 * h / 0.4 + 0.06 * max(0, h - 0.2) ** 1.5 - (0.014 if inner else 0.0), h)

    outer = [[wall(math.tau * k / n, i / 8, False) for k in range(n)] for i in range(9)]
    grid(b, outer, "gold", True)
    grid(b, [[wall(math.tau * k / n, i / 8, True) for k in range(n)][::-1] for i in range(9)], "gold", True)
    b.tube([(wall(math.tau * k / n, 1, False) + wall(math.tau * k / n, 1, True)) / 2 for k in range(n + 1)], [0.0095] * (n + 1), "gold", 7)
    for z, r in ((0.014, 0.018), (0.165, 0.011)):
        b.tube([spin(math.tau * k / 72, 0.337 + 0.045 * z / 0.4, z) for k in range(73)], [r] * 73, "gold", 9)
    for k in range(48):
        a = math.tau * k / 48
        lathe(b, spin(a, 0.352, 0.036), spin(a, 1), [(0.0095, -0.004), (0.007, 0.005), (0.0005, 0.0085)], "gold", 8)
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        tip = wall(a, 1, False)
        pearl = [(0.036 * math.sin(math.pi * i / 9) + 0.0005, -0.036 * math.cos(math.pi * i / 9)) for i in range(10)]
        lathe(b, tip + Vector((0, 0, 0.034)), (0, 0, 1), pearl, "pearl", 18)
        # Cut stones in golden settings: red ovals under the points, blue ones between, smaller.
        for turn, size, stone in ((0.0, 0.044, "gem_red"), (0.5, 0.030, "gem_blue")):
            q = a + math.tau * turn / 8
            spot, out = spin(q, 0.340, 0.098), spin(q, 1)
            lathe(b, spot, out, [(size + 0.010, 0.0), (size + 0.009, 0.014), (size, 0.018)], "gold", 24)
            lathe(b, spot, out, [(size, 0.014), (size * 0.78, 0.028), (size * 0.5, 0.032), (0.0005, 0.032)], stone, 8)


def ball(b):
    """A rubber playground ball: red and white panels with a pressed seam between them."""
    n, m = 72, 40
    middle, r = Vector((0, 0, 0.40)), 0.40
    tilt = Matrix.Rotation(math.radians(24), 3, "Y") @ Matrix.Rotation(math.radians(-14), 3, "X")

    def point(i, k, d=0.0):
        t, a = math.pi * i / m, math.tau * k / n
        return middle + tilt @ Vector((math.sin(t) * math.sin(a), -math.sin(t) * math.cos(a), math.cos(t))) * (r + d)

    ids = {}
    for i in range(m + 1):
        for k in range(n):
            seam = min(k % 12, 12 - k % 12)
            ids[i, k] = b.vert(point(i, k, -0.006 if seam == 0 and 2 < i < m - 2 else 0.0))
    for i in range(m):
        for k in range(n):
            quad = (ids[i, k], ids[i + 1, k], ids[i + 1, (k + 1) % n], ids[i, (k + 1) % n])
            b.face(quad, [(0, 0)] * 4, "ball_white" if (k // 12) % 2 or i < 3 or i >= m - 3 else "ball_red")
    top = tilt @ Vector((0, 0, 1))
    lathe(b, middle + top * (r - 0.002), top, [(0.022, 0.0), (0.020, 0.005), (0.008, 0.006), (0.0005, 0.001)], "ball_white", 16)


def paint_pot(b, colour, sign):
    """A big enamel pail of paint: a wire handle, paint to the brim and running over, a brush in it."""
    coat = "enamel_" + colour
    n = 64

    def side(z):
        return 0.355 + 0.062 * z / 0.80

    lathe(b, (0, 0, 0), (0, 0, 1), [(0.0005, 0.012), (0.345, 0.012), (0.350, 0.0), (0.364, 0.0), (0.368, 0.016), (0.360, 0.030)] + [(side(z), z) for z in (0.06, 0.2, 0.4, 0.6, 0.76)], coat, n)
    lathe(b, (0, 0, 0), (0, 0, 1), [(side(0.76), 0.76), (0.432, 0.768), (0.440, 0.785), (0.432, 0.802), (0.412, 0.806), (0.400, 0.795), (0.396, 0.70)], "tin", n)
    # The paint: a glossy skin with a soft swirl.
    rows = []
    for i in range(13):
        r = 0.398 * i / 12 + 0.0005
        rows.append([spin(math.tau * k / n, r, 0.742 + 0.010 * math.sin(r * 26 + math.tau * k / n) * (1 - r / 0.40)) for k in range(n)][::-1])
    grid(b, rows, "wet_" + colour, True)
    # Runs down the outside, each ending in a heavy drop.
    for a, width, long in ((0.62, 0.052, 0.34), (0.86, 0.034, 0.17), (2.7, 0.045, 0.28), (4.4, 0.040, 0.22), (5.05, 0.055, 0.40)):
        rows = []
        for i in range(17):
            u = i / 16
            half = width * (1.25 - 0.45 * min(1, u * 3)) * (1 + 0.35 * math.exp(-((u - 0.88) / 0.10) ** 2)) * math.sqrt(max(0.0, 1 - max(0, (u - 0.86) / 0.14) ** 2)) + 0.0004
            z = 0.812 - long * u
            deep = 0.012 + 0.014 * math.exp(-((u - 0.88) / 0.12) ** 2)
            row = []
            for k in range(9):
                s = -1 + 2 * k / 8
                over = 0.440 if z > 0.765 else max(side(z), 0.440 - (0.765 - z) * 1.4)
                row.append(spin(a + s * half / 0.42, over + deep * math.sqrt(max(0, 1 - s * s)) - 0.003, z))
            rows.append(row[::-1])
        grid(b, rows, "wet_" + colour)
    # A wire handle, lying on the rim at the back, with ears.
    for s in (-1, 1):
        lathe(b, (s * 0.408, 0, 0.70), (s, 0, 0), [(0.045, 0.0), (0.045, 0.014), (0.020, 0.020), (0.018, 0.034), (0.0005, 0.036)], "tin", 20)
    wire = [Vector((-math.cos(t) * 0.435, math.sin(t) * 0.40, 0.70 + math.sin(t) * 0.150)) for t in [math.pi * k / 28 for k in range(29)]]
    b.tube(wire, [0.0095] * 29, "tin", 8)
    # The colour's own sign in white enamel, all round, so he sees it from every side.
    def patch(outline, a0, z0):
        """A flat shape (x sideways, z up, metres) laid on the pail's side."""
        mid = sum((Vector(p) for p in outline), Vector((0, 0))) / len(outline)
        rows = []
        for lift, grow in ((-0.003, 1.0), (0.006, 1.0), (0.009, 0.93)):
            rows.append([spin(a0 + (mid.x + (p[0] - mid.x) * grow) / 0.39, side(z0 + p[1]) + lift, z0 + mid.y + (p[1] - mid.y) * grow) for p in outline])
        ids = [[b.vert(p) for p in row] for row in rows]
        c = len(outline)
        for r0, r1 in zip(ids, ids[1:]):
            for k in range(c):
                b.face((r0[k], r0[(k + 1) % c], r1[(k + 1) % c], r1[k]), [(0, 0)] * 4, "enamel_white", False)
        return ids[-1]

    def disc(r, c=28):
        return [(math.cos(math.tau * k / c) * r, math.sin(math.tau * k / c) * r) for k in range(c)]

    if sign == "dots":
        for k in range(12):
            top = patch(disc(0.062), math.tau * k / 12, 0.26 if k % 2 else 0.50)
            b.face(top, [(0, 0)] * len(top), "enamel_white", False)
    elif sign == "bands":
        for z in (0.24, 0.50):
            lathe(b, (0, 0, 0), (0, 0, 1), [(side(z - 0.035) - 0.002, z - 0.036), (side(z - 0.035) + 0.007, z - 0.030), (side(z + 0.035) + 0.007, z + 0.030), (side(z + 0.035) - 0.002, z + 0.036)], "enamel_white", n)
    elif sign == "plus":
        for k in range(4):
            for wide, high in ((0.155, 0.043), (0.043, 0.155)):
                strip = [(wide * (-1 + 2 * i / 10), -high) for i in range(11)] + [(wide * (1 - 2 * i / 10), high) for i in range(11)]
                rows = [[spin(math.tau * k / 4 + x / 0.39, side(0.38 + z) + 0.0075, 0.38 + z) for x in [wide * (-1 + 2 * i / 10) for i in range(11)]] for z in [high * (-1 + 2 * j / 6) for j in range(7)]]
                patch(strip, math.tau * k / 4, 0.38)
                grid(b, rows, "enamel_white")
    else:
        for k in range(4):
            a0 = math.tau * k / 4
            c = 40
            rows = []
            for r, lift in ((0.098, -0.002), (0.100, 0.007), (0.148, 0.007), (0.150, -0.002)):
                rows.append([spin(a0 + math.cos(math.tau * i / c) * r / 0.39, side(0.38 + math.sin(math.tau * i / c) * r) + lift, 0.38 + math.sin(math.tau * i / c) * r) for i in range(c)][::-1])
            grid(b, rows, "enamel_white", True)
    # The brush: a wooden handle, a tin ferrule, bristles down in the paint.
    foot = Vector((-0.10, 0.02, 0.74))
    way = Vector((-0.30, 0.10, 1.0)).normalized()
    lathe(b, foot, way, [(0.052, -0.02), (0.050, 0.05), (0.044, 0.10)], "bristle", 18)
    lathe(b, foot, way, [(0.046, 0.085), (0.048, 0.090), (0.048, 0.165), (0.044, 0.17)], "tin", 20)
    lathe(b, foot, way, [(0.040, 0.165), (0.043, 0.19), (0.030, 0.25), (0.021, 0.34), (0.020, 0.44), (0.026, 0.54), (0.027, 0.58), (0.016, 0.605), (0.0005, 0.61)], "varnish", 16)


def bulb_horn(b):
    """An old bulb horn: a brass trumpet with one coil, a black rubber bulb."""
    axis = Vector((1, 0, 0))
    lathe(b, (-0.02, 0, 0.27), axis, [(0.030, -0.13), (0.030, 0.10), (0.036, 0.22), (0.055, 0.34), (0.095, 0.44), (0.165, 0.505), (0.235, 0.53), (0.246, 0.535), (0.246, 0.545), (0.234, 0.545), (0.160, 0.515), (0.088, 0.445), (0.048, 0.34), (0.020, 0.22), (0.0005, 0.18)], "gold", 40)
    coil = [Vector((-0.02 + 0.10 * k / 40, 0.0, 0.27)) + Vector((0, -math.sin(math.tau * k / 40) * 0.12, -(1 - math.cos(math.tau * k / 40)) * 0.12)) for k in range(41)]
    b.tube(coil, [0.028] * 41, "gold", 14)
    for x in (-0.135, 0.09):
        lathe(b, (x, 0, 0.27), axis, [(0.030, -0.014), (0.041, -0.010), (0.041, 0.010), (0.030, 0.014)], "gold", 24)
    lathe(b, (-0.35, 0, 0.27), axis, [(0.0005, -0.205), (0.075, -0.190), (0.140, -0.135), (0.172, -0.05), (0.170, 0.03), (0.135, 0.105), (0.080, 0.155), (0.045, 0.180), (0.036, 0.215)], "ribbon_red", 36)
    lathe(b, (0.02, 0, 0.0), (0, 0, 1), [(0.0005, 0.0), (0.12, 0.0), (0.12, 0.018), (0.03, 0.030), (0.022, 0.06)], "varnish", 28)


def bicycle_bell(b):
    """A bicycle bell: a chrome dome with a stepped edge, a thumb lever, a clamp."""
    lathe(b, (0, 0, 0.12), (0, 0, 1), [(0.262, 0.0), (0.284, 0.0), (0.290, 0.010), (0.284, 0.024), (0.272, 0.034), (0.262, 0.085), (0.232, 0.145), (0.180, 0.195), (0.110, 0.226), (0.050, 0.234), (0.046, 0.246), (0.030, 0.252), (0.0005, 0.253)], "chrome", 56)
    lathe(b, (0, 0, 0), (0, 0, 1), [(0.0005, 0.0), (0.20, 0.0), (0.21, 0.012), (0.20, 0.03), (0.10, 0.05), (0.09, 0.11), (0.25, 0.125)], "soot", 40)
    arm = [Vector((0.16, -0.10, 0.085)), Vector((0.26, -0.15, 0.085)), Vector((0.35, -0.17, 0.10)), Vector((0.40, -0.17, 0.125))]
    b.tube(arm, [0.022, 0.024, 0.026, 0.022], "chrome", 12)
    lathe(b, (0.395, -0.17, 0.115), (0.35, 0, 1), [(0.0005, -0.018), (0.052, -0.014), (0.060, 0.0), (0.052, 0.014), (0.0005, 0.020)], "ribbon_red", 24)


def hat_stand(b):
    """A turned wooden stand, 1.6 m, with a round head for a hat."""
    lathe(b, (0, 0, 0), (0, 0, 1), [(0.0005, 0.0), (0.27, 0.0), (0.285, 0.02), (0.27, 0.05), (0.16, 0.075), (0.07, 0.11), (0.05, 0.16), (0.045, 0.30), (0.062, 0.34), (0.045, 0.38),
                                    (0.036, 0.80), (0.036, 1.20), (0.056, 1.25), (0.036, 1.30), (0.040, 1.46), (0.13, 1.54), (0.17, 1.60), (0.17, 1.68), (0.12, 1.75), (0.0005, 1.78)], "varnish", 28)


SIGNS = {"red": "dots", "blue": "bands", "yellow": "plus", "green": "ring"}
SHAPES = {"cap": cap, "sun_hat": sun_hat, "crown": crown, "ball": ball, "bulb_horn": bulb_horn, "bell": bicycle_bell, "hat_stand": hat_stand}
for _colour, _sign in SIGNS.items():
    SHAPES["paint_pot_" + _colour] = lambda b, c=_colour, s=_sign: paint_pot(b, c, s)


def make(Builder, name):
    b = Builder(name.title().replace("_", ""))
    SHAPES[name](b)
    tubes_out(b)
    b.build(recalc=True)
