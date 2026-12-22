"""The village river and yard things: the road bridge, the arched footbridge of the learning cards, a sail
boat, reeds and bank stones, the big yellow flower, the garden gate, the well sweep (zhuravel), pumpkins,
wheat, the stork's nest and a plank door. Used by build_village.py. Metres, z up. What he looks at from the
front (boat, flower) faces -Y; bridges carry their road along X."""
import math
import random

from mathutils import Matrix, Vector, noise

from village_car import lathe, tubes_out

ONE = (1.0, 1.0, 1.0)


def tone(low=0.78, high=1.06):
    t = random.uniform(low, high)
    return (t, t * 0.97, t * 0.93)


def log(b, path, radius, shade=None, rough=0.10, sides=12):
    """A peeled round log through the points, with sawn ends."""
    n = len(path)
    b.tube(path, [radius * (1 - 0.06 * i / max(1, n - 1)) for i in range(n)], "wood", sides, shade or tone(), "log_end", max(0.2, radius * 6), rough)


def ground_wood(z):
    """Wood is darker where it stands in the wet."""
    return (0.55, 0.52, 0.47) if z < 0.1 else ONE


# --- bridges -------------------------------------------------------------------------


def road_bridge(b):
    """Carries the cart road over the river: 7 m long, planks level with the road, log rails both sides."""
    half, wide = 3.5, 2.72
    for y in (-wide + 0.10, -1.0, 1.0, wide - 0.10):
        log(b, [(-half, y, -0.20), (0, y + 0.01, -0.19), (half, y, -0.20)], 0.13)
    x = -half + 0.02
    while x < half - 0.05:
        w = min(random.uniform(0.17, 0.24), half - x)
        reach = wide + random.uniform(-0.03, 0.05)
        b.box((x + w / 2, random.uniform(-0.02, 0.02), -0.02 + random.uniform(-0.006, 0.006)), (w - 0.014, reach * 2, 0.07), "wood",
              Matrix.Rotation(random.uniform(-0.004, 0.004), 3, "Z"), tone(0.70, 1.05), 0.012, 1, 0.004)
        x += w
    for s in (-1, 1):
        y = s * (wide - 0.06)
        # A kerb log for the wheels, posts and rails.
        log(b, [(-half + 0.06, y - s * 0.16, 0.085), (0, y - s * 0.16, 0.09), (half - 0.06, y - s * 0.16, 0.085)], 0.075)
        posts = [-3.30, -1.65, 0.0, 1.65, 3.30]
        for k, px in enumerate(posts):
            high = 1.14 if k in (0, 4) else 1.02
            log(b, [(px, y, -0.35), (px + 0.01, y, 0.4), (px, y, high)], 0.082 if k in (0, 4) else 0.066, tone(0.80, 0.98), 0.14)
        for k in range(4):
            a, c = posts[k], posts[k + 1]
            log(b, [(a - 0.12, y + s * 0.02, 0.94 + random.uniform(-0.015, 0.015)), ((a + c) / 2, y + s * 0.02, 0.955), (c + 0.12, y + s * 0.02, 0.94)], 0.052, tone(0.92, 1.12), 0.12, 10)
            up = k % 2 == 0
            log(b, [(a + 0.05, y, 0.16 if up else 0.84), (c - 0.05, y, 0.84 if up else 0.16)], 0.036, tone(0.84, 1.0), 0.12, 8)
    # Piles stand in the water, tied by cross beams.
    for px in (-1.35, 1.35):
        log(b, [(px, -wide - 0.12, -0.38), (px, 0, -0.37), (px, wide + 0.12, -0.38)], 0.12, tone(0.6, 0.75))
        for y in (-wide + 0.12, -0.9, 0.9, wide - 0.12):
            log(b, [(px, y, -1.35), (px, y, -0.36)], 0.13, (0.50, 0.47, 0.42), 0.16)
    # Stones hold the banks where the road meets the deck.
    for sx in (-1, 1):
        for k in range(9):
            y = -wide + 0.1 + k * (2 * wide - 0.2) / 8
            stone(b, Vector((sx * (half - 0.45 + random.uniform(-0.1, 0.1)), y, -0.36)), random.uniform(0.22, 0.34), k + sx * 20)


def bridge_wing(b):
    """The splayed end of a bridge rail, 2 m along +X from the bridge's corner post: it leads a wheel in."""
    long = 2.0
    for px, high in ((1.0, 0.94), (long, 0.80)):
        log(b, [(px, 0, -0.5), (px + 0.01, 0, 0.3), (px, 0, high)], 0.07, tone(0.80, 0.98), 0.14)
    log(b, [(-0.06, 0.02, 0.94), (1.0, 0.02, 0.86), (long + 0.12, 0.02, 0.70)], 0.052, tone(0.92, 1.12), 0.12, 10)
    log(b, [(-0.04, 0, 0.46), (1.0, 0, 0.42), (long + 0.1, 0, 0.34)], 0.040, tone(0.84, 1.0), 0.12, 8)


def arch(x):
    """Props.bridge_height() in the game: the deck of the card's bridge."""
    return 0.1 + 0.7 * max(0.0, math.cos(min(1.0, abs(x) / 3.0) * math.pi / 2))


def arched_bridge(b):
    """The card's bridge: an arched footbridge 6 m long, wide enough for his car."""
    wide = 1.12
    steps = 30
    for y in (-wide + 0.08, wide - 0.08):
        pts = [(-3.0 + 6.0 * i / 24, y, arch(-3.0 + 6.0 * i / 24) - 0.16) for i in range(25)]
        b.tube(pts, [0.115] * 25, "wood", 12, (0.80, 0.77, 0.72), "log_end", 0.6, 0.06)
    for i in range(steps):
        x = -3.0 + 6.0 * (i + 0.5) / steps
        tilt = math.atan2(arch(x + 0.1) - arch(x - 0.1), 0.2)
        b.box((x, random.uniform(-0.01, 0.01), arch(x) - 0.012), (6.0 / steps - 0.012, (wide + random.uniform(0.0, 0.05)) * 2, 0.06), "wood",
              Matrix.Rotation(-tilt, 3, "Y"), tone(0.76, 1.08), 0.012, 1, 0.003)
    for s in (-1, 1):
        y = s * (wide - 0.02)
        posts = [-2.85, -1.9, -0.95, 0.0, 0.95, 1.9, 2.85]
        for k, px in enumerate(posts):
            high = arch(px) + (0.98 if k in (0, 6) else 0.84)
            log(b, [(px, y, arch(px) - 0.22), (px, y, high)], 0.062 if k in (0, 6) else 0.048, tone(0.80, 0.98), 0.12, 10)
        for lift, r in ((0.80, 0.050), (0.44, 0.032)):
            pts = [(-2.95 + 5.9 * i / 24, y, arch(-2.95 + 5.9 * i / 24) + lift) for i in range(25)]
            b.tube(pts, [r] * 25, "wood", 10, tone(0.94, 1.10), "log_end", 0.4, 0.10)
    for px in (-0.95, 0.95):
        for y in (-wide + 0.10, wide - 0.10):
            log(b, [(px, y, -1.1), (px, y, arch(px) - 0.18)], 0.095, (0.55, 0.52, 0.47), 0.14)
        log(b, [(px, -wide, arch(px) - 0.30), (px, wide, arch(px) - 0.30)], 0.08, tone(0.65, 0.8))


# --- the banks -----------------------------------------------------------------------


def stone(b, at, size, seed, material="granite"):
    """A water-worn stone."""
    n, m = 14, 8
    shift = Vector((seed * 3.1, seed * 1.7, 0.3))
    flat = Vector((1.0, 0.78 + 0.2 * noise.noise(shift), 0.62))
    grey = 0.62 + 0.32 * abs(noise.noise(shift * 0.7))
    rows = []
    for i in range(m + 1):
        t = math.pi * i / m
        row = []
        for k in range(n):
            a = math.tau * k / n
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            r = size * (1 + 0.22 * noise.noise(d * 1.3 + shift) + 0.07 * noise.noise(d * 3.4 + shift))
            p = Vector((d.x * flat.x, d.y * flat.y, d.z * flat.z)) * r
            wet = 0.72 if p.z < -0.1 * size else 1.0
            row.append((b.vert(at + p, (grey * wet, grey * wet * 0.985, grey * wet * 0.94)), (a / math.tau * size * 6, t * size)))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            q = (r1[k], r1[(k + 1) % n], r0[(k + 1) % n], r0[k])
            uv = [list(c[1]) for c in q]
            if k == n - 1:
                uv[1][0] = uv[2][0] = size * 6
            b.face([c[0] for c in q], [tuple(u) for u in uv], material)


def bank_stones(b):
    """A few stones that lie together at the water's edge."""
    for k, (x, y, r) in enumerate(((0, 0, 0.26), (0.36, 0.10, 0.17), (-0.30, 0.16, 0.14), (0.16, -0.27, 0.11), (-0.14, -0.24, 0.09))):
        stone(b, Vector((x, y, r * 0.22)), r, k + 3)


def reeds(b):
    """A clump of reeds with brown bulrush heads."""
    for k in range(46):
        a, r = random.uniform(0, math.tau), random.uniform(0, 0.34) ** 1.0
        root = Vector((math.cos(a) * r, math.sin(a) * r, -0.25))
        lean = Vector((math.cos(a), math.sin(a), 0)) * random.uniform(0.05, 0.42)
        high, width, g = random.uniform(0.85, 1.55), random.uniform(0.018, 0.030), random.random()
        side = Vector((-math.sin(a + g), math.cos(a + g), 0))
        rows = []
        for u in (0.0, 0.35, 0.68, 0.88, 1.0):
            p = root + Vector((0, 0, high * (u - 0.16 * u * u * lean.length * 2))) + lean * u ** 2.2 * high
            w = width * (1.0 - u ** 3) + 0.001
            out = (lean + Vector((0, 0, 0.6))).normalized()
            rows.append([b.vert(p + side * s * w, (u, g, 0.62 + 0.38 * u), out) for s in (-1, 1)])
        for r0, r1 in zip(rows, rows[1:]):
            b.face((r0[0], r0[1], r1[1], r1[0]), [(0, 0)] * 4, "reed")
    for k in range(6):
        a, r = k * 1.1 + random.uniform(-0.2, 0.2), random.uniform(0.05, 0.28)
        foot = Vector((math.cos(a) * r, math.sin(a) * r, -0.25))
        top = foot + Vector((math.cos(a) * 0.10, math.sin(a) * 0.10, random.uniform(1.35, 1.75)))
        b.tube([foot, foot.lerp(top, 0.5), top], [0.007, 0.006, 0.004], "stem", 5, [(0.0, 0.5, 0.8), (0.5, 0.5, 0.9), (0.95, 0.5, 1.0)])
        way = (top - foot).normalized()
        low = top - way * 0.30
        pts = [low + way * d for d in (0.0, 0.015, 0.06, 0.13, 0.165, 0.18)]
        b.tube(pts, [0.006, 0.021, 0.026, 0.025, 0.018, 0.005], "florets", 9, [(0.85, 0.5, 1.5)] * 6)


# --- plants --------------------------------------------------------------------------


def leaf(b, start, out, size, broad=0.5, droop=0.5, shade=0.95, material="broadleaf"):
    """A soft pointed leaf with a fold along its middle."""
    up = Vector((0, 0, 1))
    across = up.cross(out).normalized()
    g = random.random()
    rows = []
    for u, w in ((0.0, 0.08), (0.12, 0.55), (0.34, 1.0), (0.62, 0.80), (0.85, 0.36), (1.0, 0.02)):
        line = []
        for s in (-1, 0, 1):
            p = start + out * size * u * (1 - 0.15 * u) + across * s * w * size * broad / 2
            p += up * size * (0.35 * u - droop * u * u + 0.10 * abs(s) * w)
            line.append(b.vert(p, (0.4 + 0.3 * u, g, shade * (0.78 if s == 0 else 1.0)), up * 0.9 + across * s * -0.35))
        rows.append(line)
    for r0, r1 in zip(rows, rows[1:]):
        for i in range(2):
            b.face((r0[i], r0[i + 1], r1[i + 1], r1[i]), [(0, 0)] * 4, material)


def bloom(b, centre, facing, size, count=9):
    """An open flower: two rings of rounded, softly ribbed petals round a warm domed heart."""
    facing = facing.normalized()
    side = facing.cross(Vector((0.2, 0.3, 0.9))).normalized()
    other = facing.cross(side)
    for ring, (scale, lift, turn) in enumerate(((1.0, 0.0, 0.0), (0.80, 0.045, 0.5))):
        for k in range(count):
            a = math.tau * (k + turn) / count + random.uniform(-0.05, 0.05)
            out = side * math.cos(a) + other * math.sin(a)
            across = facing.cross(out)
            long, g = size * scale * random.uniform(0.94, 1.04), random.random()
            rows = []
            for u, w in ((0.06, 0.16), (0.25, 0.50), (0.50, 0.86), (0.72, 1.0), (0.88, 0.86), (0.97, 0.52), (1.0, 0.20)):
                rise = size * (lift + 0.26 * u ** 1.4 - 0.26 * u ** 4) * (1.0 + 0.5 * ring)
                line = []
                for s in (-1, -0.5, 0, 0.5, 1):
                    rib = -0.018 * size * (abs(s) == 0.5) + 0.05 * size * abs(s) ** 2
                    p = centre + out * long * u + across * s * w * long * 0.30 + facing * (rise + rib)
                    # Deeper gold towards the heart (the plant shader mixes its two colours by R).
                    line.append(b.vert(p, (min(1.0, 0.30 + 1.1 * u), g, 0.92 + 0.12 * u), facing + out * 0.35 + across * s * 0.3))
                rows.append(line)
            for r0, r1 in zip(rows, rows[1:]):
                for i in range(4):
                    b.face((r0[i], r0[i + 1], r1[i + 1], r1[i]), [(0, 0)] * 4, "petal_gold")
    rings = []
    for i in range(6):
        t = i / 5 * math.pi / 2
        r, h = size * 0.24 * math.cos(t), size * (0.10 + 0.13 * math.sin(t))
        rings.append([b.vert(centre + (side * math.cos(math.tau * k / 18) + other * math.sin(math.tau * k / 18)) * r + facing * (h + size * 0.012 * ((k + i) % 2)),
                             (0.9, 0.5, 0.72 + 0.35 * ((k + i) % 2)), facing + (side * math.cos(math.tau * k / 18) + other * math.sin(math.tau * k / 18)) * math.cos(t)) for k in range(18)])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(18):
            b.face((r0[k], r0[(k + 1) % 18], r1[(k + 1) % 18], r1[k]), [(0, 0)] * 4, "heart")
    # The green cup behind.
    lathe(b, centre - facing * size * 0.12, facing, [(size * 0.04, 0.0), (size * 0.14, size * 0.05), (size * 0.17, size * 0.12)], "stem", 12, (0.7, 0.5, 0.9))


def flower(b):
    """The big yellow flower he can click: one large bloom, a smaller one and a bud."""
    for x, y, high, size, bow in ((0.0, 0.0, 1.12, 0.33, 0.10), (0.24, 0.10, 0.74, 0.20, 0.08)):
        foot = Vector((x * 0.25, y * 0.4, -0.03))
        top = Vector((x, y - bow, high))
        mid = foot.lerp(top, 0.55) + Vector((-0.03 if x == 0 else 0.03, 0.06, 0))
        path = [foot, foot.lerp(mid, 0.5) + Vector((0, 0.02, 0)), mid, mid.lerp(top, 0.6) + Vector((0, 0.03, 0.02)), top]
        b.tube(path, [0.017, 0.016, 0.014, 0.012, 0.013], "stem", 8, [(p.z / 1.4 * 0.6 + 0.1, 0.45, 0.95) for p in path])
        bloom(b, top, Vector((0.06, -1.0, 0.34)), size)
        for k in range(4 if x == 0 else 2):
            a = k * 2.3 + x * 9 + 0.7
            leaf(b, foot.lerp(mid, 0.25 + 0.30 * k), Vector((math.cos(a), math.sin(a), 0)), 0.40 - 0.045 * k, 0.42, 0.55)
    bud = Vector((-0.20, 0.02, 0.62))
    b.tube([Vector((-0.01, 0.0, 0.18)), Vector((-0.10, 0.02, 0.42)), bud], [0.010, 0.009, 0.009], "stem", 7, (0.4, 0.45, 0.95))
    lathe(b, bud, Vector((-0.15, -0.1, 1)), [(0.010, -0.01), (0.036, 0.015), (0.042, 0.05), (0.034, 0.08)], "stem", 12, (0.5, 0.5, 0.95))
    lathe(b, bud, Vector((-0.15, -0.1, 1)), [(0.033, 0.07), (0.030, 0.10), (0.014, 0.135), (0.001, 0.145)], "petal_gold", 12, (0.8, 0.5, 0.9))
    for k in range(7):
        a = k * 0.9
        leaf(b, Vector((0, 0, 0.02)), Vector((math.cos(a), math.sin(a), 0)), random.uniform(0.26, 0.38), 0.40, 0.42, 0.85)


def wheat(b):
    """A tuft of ripe wheat: thin stalks, bowed ears with long awns."""
    for k in range(17):
        a, r = random.uniform(0, math.tau), 0.42 * math.sqrt(random.random())
        foot = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        way = random.uniform(0, math.tau)
        lean = Vector((math.cos(way), math.sin(way), 0)) * random.uniform(0.03, 0.14)
        high, g = random.uniform(0.78, 1.04), random.random()
        neck = foot + lean + Vector((0, 0, high))
        b.tube([foot, foot + lean * 0.3 + Vector((0, 0, high * 0.55)), neck], [0.006, 0.005, 0.004], "wheat", 3, [(0.05, g, 0.75), (0.5, g, 0.9), (0.85, g, 1.0)])
        nod = (lean.normalized() * 0.75 + Vector((0, 0, 0.8))).normalized()
        ear = [neck + nod * d + Vector((0, 0, -d * d * 1.6)) for d in (0.0, 0.03, 0.08, 0.13, 0.17)]
        b.tube(ear, [0.005, 0.017, 0.020, 0.016, 0.003], "wheat", 5, [(0.9, g, 0.86), (0.95, g, 1.08), (1.0, g, 0.94), (1.0, g, 1.1), (1.0, g, 1.0)])
        for q in range(5):
            t = q * 1.26 + g
            fan = (nod + Vector((math.cos(t), math.sin(t), 0)) * 0.32).normalized()
            p = ear[1 + q % 3]
            side = fan.cross(Vector((0.3, 0.2, 0.9))).normalized() * 0.0022
            ids = [b.vert(v, (1.0, g, 1.05), Vector((0, 0, 1))) for v in (p - side, p + side, p + fan * 0.17)]
            b.face(ids, [(0, 0)] * 3, "wheat")


def pumpkin(b):
    """A ribbed pumpkin on the ground with its curly stalk."""
    ribs, n, m = 11, 88, 18
    rows = []
    for i in range(m + 1):
        t = math.pi * i / m
        row = []
        for k in range(n):
            a = math.tau * k / n
            groove = abs(math.cos(a * ribs / 2)) ** 0.45
            r = 0.34 * math.sin(t) ** 0.80 * (0.86 + 0.14 * groove) + 0.004
            z = 0.225 + 0.225 * math.cos(t) - 0.075 * math.exp(-((r / 0.10) ** 2)) * (1 if t < 1.5 else -0.6)
            lump = 1 + 0.03 * noise.noise(Vector((math.cos(a), math.sin(a), t)))
            c = 0.72 + 0.28 * groove
            pale = 0.10 * max(0.0, -math.cos(t))
            row.append(b.vert((r * math.cos(a) * lump, r * math.sin(a) * lump, z), (0.80 * c, (0.21 + pale) * c * c, 0.012)))
        rows.append(row)
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            b.face((r1[k], r1[(k + 1) % n], r0[(k + 1) % n], r0[k]), [(0, 0)] * 4, "gourd")
    b.tube([(0, 0, 0.36), (0.005, 0, 0.42), (0.035, 0.01, 0.48), (0.085, 0.02, 0.51)], [0.050, 0.030, 0.026, 0.032], "gourd", 9, (0.24, 0.27, 0.08), None, 1.0, 0.3)


# --- the yard ------------------------------------------------------------------------


def yard_gate(b):
    """The gateway of a yard: two posts under a small shingled roof, a blue picket leaf standing open."""
    for s in (-1, 1):
        log(b, [(s * 1.08, 0, -0.15), (s * 1.075, 0.01, 1.0), (s * 1.08, 0, 2.02)], 0.085, (0.86, 0.83, 0.78), 0.12)
        log(b, [(s * 1.06, 0, 1.52), (s * 0.70, 0, 1.96)], 0.042, tone(0.8, 0.95), 0.1, 9)
        log(b, [(s * 1.08, -0.42, 1.93), (s * 1.08, 0.42, 1.93)], 0.050, tone(0.75, 0.9), 0.1, 10)
    log(b, [(-1.32, 0, 2.00), (0, 0, 2.01), (1.32, 0, 2.00)], 0.072, (0.84, 0.81, 0.76))
    # The roof: shingles in rows, the ridge along the fence.
    slope = math.radians(36)
    for s in (-1, 1):
        for row in range(4):
            x = -1.40
            while x < 1.38:
                w = min(random.uniform(0.09, 0.15), 1.42 - x)
                d = 0.08 + row * 0.145
                b.box((x + w / 2, s * d * math.cos(slope), 2.44 - d * math.sin(slope) + 0.012 * (row % 2)), (w - 0.006, 0.20, 0.018), "wood",
                      Matrix.Rotation(-s * (slope - 0.07), 3, "X"), tone(0.62, 0.98), 0.005, 1, 0.003)
                x += w
        for x in (-1.08, 0.0, 1.08):
            b.box((x, s * 0.27 * math.cos(slope), 2.405 - 0.27 * math.sin(slope)), (0.05, 0.62, 0.05), "wood", Matrix.Rotation(-s * slope, 3, "X"), (0.74, 0.71, 0.66), 0.008, 1)
    b.box((0, 0, 2.475), (2.88, 0.08, 0.04), "wood", None, (0.70, 0.67, 0.62), 0.01, 0, 0.003)
    # The leaf hangs on the left post, open towards the house (+Y).
    swing = Matrix.Rotation(math.radians(64), 3, "Z")
    hinge = Vector((-0.97, 0.03, 0))

    def put(at, size, material, shade, along=None, turn=None):
        rot = swing @ turn if turn else swing
        b.box(hinge + swing @ Vector(at), size, material, rot, shade, 0.008, along, 0.002)

    count = 12
    for k in range(count):
        x = 0.07 + k * 1.76 / (count - 1)
        high = 1.02 + 0.20 * math.sin(math.pi * k / (count - 1))
        paint = "board_yellow" if k % 4 == 2 else "board_blue"
        put((x, 0, 0.08 + high / 2), (0.108, 0.026, high), paint, tone(0.86, 1.05), 2)
        put((x, 0, 0.08 + high), (0.077, 0.0255, 0.077), paint, tone(0.86, 1.05), None, Matrix.Rotation(math.pi / 4, 3, "Y"))
    for z in (0.32, 0.92):
        put((0.95, 0.034, z), (1.88, 0.04, 0.09), "board_blue", (0.90, 0.90, 0.90), 0)
    put((0.95, 0.036, 0.62), (1.80, 0.036, 0.075), "board_blue", (0.84, 0.84, 0.84), 0, Matrix.Rotation(-math.atan2(0.60, 1.72), 3, "Y"))
    for z in (0.32, 0.92):
        b.tube([hinge + Vector((-0.06, 0.02, z)), hinge + swing @ Vector((0.42, 0.060, z))], [0.012, 0.010], "iron", 7)


def well_sweep(b):
    """A zhuravel: a forked post, a long balanced pole with a log weight, and a bucket over a log well."""
    for course in range(5):
        z = 0.09 + course * 0.165
        for s in (-1, 1):
            for across in (0, 1):
                r = random.uniform(0.080, 0.092)
                high = z + across * 0.0825
                ends = [(-0.78, s * 0.56, high), (0.0, s * 0.565, high + 0.008), (0.78, s * 0.56, high)]
                b.tube([(p[1], p[0], p[2]) for p in ends] if across else ends, [r, r * 0.98, r * 0.96], "wood", 13, tone(0.60, 0.72) if course == 0 else tone(0.80, 1.04), "log_end", 0.55, 0.12)
    b.box((0, 0, 0.32), (0.98, 0.98, 0.02), "soot")
    for s in (-1, 1):
        b.box((0, s * 0.54, 0.93), (1.46, 0.24, 0.05), "wood", None, tone(0.88, 1.0), 0.012, 0, 0.005)
    # The post forks near its top; an iron pin carries the pole.
    px = 2.05
    log(b, [(px, 0, -0.3), (px + 0.03, 0.01, 1.2), (px, 0, 2.55)], 0.125, (0.84, 0.81, 0.76), 0.16, 14)
    for s in (-1, 1):
        log(b, [(px, s * 0.03, 2.40), (px, s * 0.15, 2.78), (px, s * 0.17, 3.18)], 0.068, tone(0.8, 0.92), 0.14, 10)
    b.tube([(px, -0.26, 2.98), (px, 0.26, 2.98)], [0.022, 0.022], "iron", 9, ONE, "iron")
    tip, butt = Vector((-0.02, 0, 4.42)), Vector((3.35, 0, 2.08))
    b.tube([butt, butt.lerp(tip, 0.38) + Vector((0, 0, 0.02)), butt.lerp(tip, 0.72) + Vector((0, 0, 0.03)), tip], [0.105, 0.085, 0.060, 0.036], "wood", 12, (0.92, 0.89, 0.83), "log_end", 0.6, 0.10)
    for k, (d, y) in enumerate(((0.10, -0.13), (0.16, 0.13), (0.30, 0.0))):
        at = butt.lerp(tip, d)
        way = (tip - butt).normalized()
        low = at + Vector((0, y, -0.12 if y else -0.2))
        log(b, [low - way * 0.34, low + way * 0.34], 0.095, tone(0.68, 0.85), 0.14, 11)
        ring = [at + Vector((0, math.cos(t) * 0.24, math.sin(t) * 0.24 - 0.06)) + way * (0.05 * k) for t in [math.tau * q / 14 for q in range(15)]]
        b.tube(ring, [0.012] * 15, "rope", 5)
    # A thin pole hangs from the tip and carries the bucket just above the rim.
    b.tube([tip + Vector((0, 0, 0.02)), Vector((0.0, 0.02, 2.9)), Vector((0.0, 0.0, 1.62))], [0.017, 0.019, 0.020], "wood", 8, (1.0, 0.96, 0.9), "log_end", 0.2, 0.08)
    handle = [Vector((math.cos(t) * 0.17, 0, 1.36 + math.sin(t) * 0.26)) for t in [math.pi * q / 12 for q in range(13)]]
    b.tube(handle, [0.010] * 13, "iron", 6)
    for k in range(14):
        a = math.tau * k / 14
        out = Vector((math.cos(a), math.sin(a), 0))
        b.box(Vector((0, 0, 1.20)) + out * 0.158, (0.024, 0.071, 0.34), "wood", Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(0.10, 3, "Y"), tone(0.8, 1.05), 0.004, 2)
    for z, r in ((1.09, 0.160), (1.30, 0.180)):
        b.tube([Vector((math.cos(math.tau * q / 24) * r, math.sin(math.tau * q / 24) * r, z)) for q in range(25)], [0.010] * 25, "iron", 6)
    lathe(b, (0, 0, 1.05), (0, 0, 1), [(0.0, 0.0), (0.14, 0.0)], "wood", 18, (0.6, 0.57, 0.52))


def stork_nest(b):
    """A stork on its nest of twigs, on an old cart wheel on top of a tall pole."""
    log(b, [(0, 0, -0.3), (0.03, 0.01, 2.4), (0, 0, 4.82)], 0.125, (0.84, 0.81, 0.76), 0.14, 14)
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        out = Vector((math.cos(a), math.sin(a), 0))
        log(b, [Vector((0, 0, 4.15)) + out * 0.08, Vector((0, 0, 4.72)) + out * 0.58], 0.042, tone(0.75, 0.9), 0.1, 8)
        log(b, [Vector((0, 0, 4.78)) - out * 0.68, Vector((0, 0, 4.78)) + out * 0.68], 0.040, tone(0.75, 0.9), 0.1, 8)
    b.tube([Vector((math.cos(math.tau * q / 28) * 0.66, math.sin(math.tau * q / 28) * 0.66, 4.80)) for q in range(29)], [0.048] * 29, "wood", 9, (0.78, 0.75, 0.70))
    for k in range(420):
        a, u = random.uniform(0, math.tau), random.random()
        r = 0.50 + 0.26 * u + random.uniform(-0.05, 0.05)
        at = Vector((math.cos(a) * r, math.sin(a) * r, 4.86 + 0.40 * u + random.uniform(-0.03, 0.03)))
        way = Vector((-math.sin(a), math.cos(a), random.uniform(-0.25, 0.25))) + Vector((math.cos(a), math.sin(a), 0)) * random.uniform(-0.45, 0.65)
        way = way.normalized() * random.uniform(0.18, 0.42)
        b.tube([at - way, at + Vector((0, 0, random.uniform(-0.02, 0.03))), at + way], [0.011, 0.012, 0.006], "wattle", 4, tone(0.45, 0.95))
    lathe(b, (0, 0, 4.86), (0, 0, 1), [(0.60, 0.0), (0.66, 0.30), (0.45, 0.26), (0.0, 0.18)], "straw", 24, (0.55, 0.48, 0.38))
    stork(b, Vector((0.05, 0, 5.08)))


def stork(b, at):
    white, black, red = (0.92, 0.91, 0.88), (0.035, 0.035, 0.042), (0.72, 0.075, 0.02)

    def body(rings, colour, sides=20):
        """Rings: centre, across, up: an egg-shaped loft along the bird."""
        rows = []
        for i, (c, w, h, lean) in enumerate(rings):
            way = Vector((math.cos(lean), 0, math.sin(lean)))
            up = Vector((-way.z, 0, way.x))
            rows.append([b.vert(at + Vector(c) + Vector((0, 1, 0)) * math.cos(math.tau * k / sides) * w + up * math.sin(math.tau * k / sides) * h, colour) for k in range(sides)])
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(sides):
                b.face((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]), [(0, 0)] * 4, "down")

    # Looking along +X, side-on from the village street; the neck an S, the bill down a little.
    body([((-0.36, 0, 0.50), 0.004, 0.004, 0.25), ((-0.30, 0, 0.525), 0.07, 0.05, 0.25), ((-0.16, 0, 0.57), 0.125, 0.115, 0.25), ((0.00, 0, 0.62), 0.145, 0.145, 0.3), ((0.14, 0, 0.67), 0.120, 0.130, 0.6),
          ((0.225, 0, 0.75), 0.070, 0.085, 1.0), ((0.255, 0, 0.85), 0.044, 0.050, 1.4), ((0.245, 0, 0.96), 0.036, 0.040, 1.6), ((0.25, 0, 1.06), 0.038, 0.042, 1.3), ((0.285, 0, 1.125), 0.048, 0.048, 0.6), ((0.34, 0, 1.14), 0.044, 0.042, 0.0), ((0.385, 0, 1.13), 0.022, 0.022, -0.1), ((0.39, 0, 1.13), 0.002, 0.002, -0.1)], white)
    for s in (-1, 1):
        for layer, (count, long, colour, drop) in enumerate(((8, 0.36, black, 0.0), (7, 0.22, white, 0.045))):
            for k in range(count):
                u = k / (count - 1)
                root = at + Vector((0.13 - 0.24 * u, s * (0.128 + 0.012 * layer - 0.02 * u), 0.685 - 0.10 * u + drop))
                way = Vector((-1.0, -s * 0.10, -0.42 + 0.10 * u)).normalized()
                up = Vector((-0.3, s * 0.95, 0.2)).normalized()
                side = way.cross(up).normalized() * 0.034
                ids = [b.vert(p, colour, up) for p in (root - side * 0.5, root + side * 0.5, root + way * long * 0.6 + side, root + way * long, root + way * long * 0.6 - side)]
                b.face(ids[::-1] if s > 0 else ids, [(0, 0)] * 5, "down")
        lathe(b, at + Vector((0.335, s * 0.040, 1.148)), Vector((0, s, 0)), [(0.011, 0.0), (0.008, 0.005), (0.0, 0.007)], "eye", 10)
        b.tube([at + Vector((-0.02, s * 0.055, 0.50)), at + Vector((-0.05, s * 0.055, 0.28)), at + Vector((-0.02, s * 0.055, 0.02))], [0.016, 0.013, 0.011], "gourd", 7, red)
    b.tube([at + Vector((0.375, 0, 1.13)), at + Vector((0.50, 0, 1.105)), at + Vector((0.64, 0, 1.065))], [0.019, 0.013, 0.003], "gourd", 8, red)


def plank_door(b):
    """The word door of the village house: hinge at x = 0, 1.6 m wide, front +Y (like shop_door)."""
    w, h = 1.6, 2.4
    count = 7
    for k in range(count):
        wide = w / count
        b.box((-(k + 0.5) * wide, 0, h / 2), (wide - 0.008, 0.06, h - 0.01), "board_blue", None, tone(0.82, 1.06), 0.010, 2, 0.002)
    for z in (0.34, h - 0.34):
        b.box((-w / 2, 0.045, z), (w - 0.10, 0.035, 0.17), "board_blue", None, (0.90, 0.90, 0.90), 0.010, 0)
        b.tube([(-0.02, 0.070, z), (-0.62, 0.070, z)], [0.020, 0.012], "iron", 8, ONE, "iron")
        for x in (0.10, 0.34, 0.56):
            lathe(b, (-x, 0.075, z), (0, 1, 0), [(0.026, 0.0), (0.020, 0.012), (0.0, 0.016)], "iron", 10)
    # A yellow diamond with a white heart, the way village doors are painted.
    for size, off, paint in ((0.52, 0.036, "board_yellow"), (0.30, 0.042, "trim"), (0.17, 0.048, "board_blue")):
        b.box((-w / 2, off, 1.22), (size, 0.02, size), paint, Matrix.Rotation(math.pi / 4, 3, "Y"), ONE, 0.004)
    b.box((-w + 0.13, 0.036, 1.10), (0.07, 0.015, 0.24), "iron", bevel=0.006)
    ring = [Vector((-w + 0.13 + math.sin(math.tau * q / 20) * 0.075, 0.075, 1.05 + math.cos(math.tau * q / 20) * 0.075)) for q in range(21)]
    b.tube(ring, [0.012] * 21, "iron", 7)


def sail_boat(b):
    """A small wooden sailing boat, 2.4 m, water line at z = 0; the bow looks to -Y."""
    n, m = 26, 9

    def hull(u, v, inset=0.0):
        # u: 0 bow to 1 stern; v: -1 left rail over 0 keel to 1 right rail
        full = math.sin(math.pi * min(1.0, 0.03 + u * 0.80)) ** 0.75
        half = (0.46 - inset) * full
        rail = 0.36 + 0.20 * (1 - u) ** 2.4 + 0.04 * u ** 2
        deep = (-0.20 + inset) * math.sin(math.pi * min(1.0, 0.12 + u * 0.72)) ** 0.5
        a = v * math.pi / 2
        x = half * math.copysign(abs(math.sin(a)) ** 0.75, a)
        z = deep + (rail - deep) * (1 - math.cos(a)) ** 0.85
        rake = -0.10 * (1 - u) ** 3 * max(0.0, z)
        return Vector((x, -1.18 + 2.34 * u + rake, z))

    for inset, flip in ((0.0, False), (0.035, True)):
        rows = [[hull(i / n, -1 + 2 * k / (2 * m), inset) for k in range(2 * m + 1)] for i in range(n + 1)]
        ids = [[b.vert(p) for p in row] for row in rows]
        for i in range(n):
            for k in range(2 * m):
                q = (ids[i][k], ids[i + 1][k], ids[i + 1][k + 1], ids[i][k + 1])
                z = (rows[i][k].z + rows[i + 1][k + 1].z) / 2
                paint = "wood" if flip else ("gloss_white" if abs(k + 0.5 - m) > m - 2 else "gloss_red")
                uv = [(k * 0.08, i * 0.09), (k * 0.08, (i + 1) * 0.09), ((k + 1) * 0.08, (i + 1) * 0.09), ((k + 1) * 0.08, i * 0.09)]
                b.face(q[::-1] if flip else q, uv[::-1] if flip else uv, paint)
        # The flat stern.
        if not flip:
            b.face(ids[n], [(p.x, p.z) for p in rows[n]], "varnish", False)
    for s in (-1, 1):
        rail = [hull(i / n, s, 0.015) + Vector((0, 0, 0.012)) for i in range(n + 1)]
        b.tube(rail, [0.026] * (n + 1), "varnish", 8)
    b.tube([hull(1.0, v / 6, 0.01) for v in range(-6, 7)], [0.02] * 13, "varnish", 7)
    b.tube([Vector((0, -1.30, 0.60)), hull(0, 0), Vector((0, -1.05, -0.12))], [0.028, 0.030, 0.026], "varnish", 8)
    for y, half in ((-0.38, 0.38), (0.28, 0.43), (0.80, 0.36)):
        b.box((0, y, 0.24), (half * 2, 0.20, 0.035), "wood", None, tone(0.95, 1.1), 0.01, 0)
    b.box((0, 0.1, -0.04), (0.44, 1.5, 0.03), "wood", None, (0.85, 0.82, 0.78), 0.01, 1)
    # Mast, boom, a full white sail with a red stripe, a small jib and a pennant.
    b.tube([(0, -0.38, -0.05), (0, -0.38, 2.25)], [0.034, 0.018], "varnish", 10)
    b.tube([(0, -0.40, 0.62), (0, 0.95, 0.68)], [0.022, 0.017], "varnish", 9)

    def sheet(corners, belly, paint):
        a, c, top = [Vector(p) for p in corners]
        size, ids = 14, []
        for i in range(size + 1):
            t = i / size
            line = []
            for k in range(size + 1):
                u = k / size
                p = a.lerp(c, u).lerp(top, t)
                p.x += belly * math.sin(math.pi * min(1, u * 0.9 + 0.05)) * math.sin(math.pi * min(1.0, 0.12 + t * 0.85)) * (1 - t * 0.6)
                line.append(b.vert(p, paint(t)))
            ids.append(line)
        for i in range(size):
            for k in range(size):
                b.face((ids[i][k], ids[i][k + 1], ids[i + 1][k + 1], ids[i + 1][k]), [(0, 0)] * 4, "party_cloth")

    canvas = (0.93, 0.91, 0.85)
    sheet(((0, -0.36, 0.68), (0, 0.93, 0.74), (0, -0.37, 2.16)), 0.20, lambda t: (0.72, 0.05, 0.04) if 0.28 < t < 0.46 else canvas)
    sheet(((0, -1.26, 0.62), (0, -0.44, 0.62), (0, -0.40, 1.85)), 0.13, lambda t: canvas)
    b.tube([(0, -1.27, 0.61), (0, -0.40, 1.98)], [0.005, 0.005], "rope", 5)
    ids = [b.vert(p, (0.95, 0.68, 0.06)) for p in ((0, -0.37, 2.24), (0, -0.37, 2.10), (0.05, -0.02, 2.17))]
    b.face(ids, [(0, 0)] * 3, "party_cloth")


SHAPES = {
    "road_bridge": road_bridge,
    "bridge_wing": bridge_wing,
    "bridge": arched_bridge,
    "boat": sail_boat,
    "bank_stones": bank_stones,
    "reeds": reeds,
    "flower": flower,
    "wheat": wheat,
    "pumpkin": pumpkin,
    "gate": yard_gate,
    "zhuravel": well_sweep,
    "stork_nest": stork_nest,
    "plank_door": plank_door,
}


def make(Builder, name):
    random.seed(len(name) * 7 + 3)
    b = Builder("".join(part.capitalize() for part in name.split("_")))
    SHAPES[name](b)
    tubes_out(b)
    b.build()
