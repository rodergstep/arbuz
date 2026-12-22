"""The festival's things for the realistic look: balloons, the cake and its table, a flag and a pole.
Built by build_england.py, which hands over its Builder; everything faces +Y, metres, z up."""
import math
import random

import build_village as bv
import village_car as vc
from build_village import fbm

WHITE = (0.94, 0.93, 0.90)
RED, BLUE, YELLOW, GREEN = (0.72, 0.030, 0.035), (0.035, 0.150, 0.62), (0.95, 0.60, 0.015), (0.045, 0.36, 0.085)


def turned(b, profile, material, tint, n=48, at=(0, 0, 0)):
    """A turned shape from bottom to top; tint(angle, height) colours it."""
    rows = [[b.vert((at[0] + math.cos(math.tau * k / n) * r, at[1] + math.sin(math.tau * k / n) * r, at[2] + z), tint(math.tau * k / n, z)) for k in range(n)] for r, z in profile]
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            q = (k + 1) % n
            b.face((r0[k], r0[q], r1[q], r1[k]), [(0, 0)] * 4, material)


def balloon(Builder, name, colour):
    """A rubber balloon on a string, 2.4 m to its top. Every colour has its own pattern, as in Props:
    red has dots, blue has stripes, yellow has plus signs, green has upright rings."""
    b = Builder("Balloon_" + name)

    def pattern(a, z):
        up = (z - 1.90) / 0.50
        turn = (a / math.tau * 4 + 0.5) % 1 - 0.5  # one stands in front
        side = turn * math.tau / 4 * 0.45
        if name == "red":
            row = round((z - 1.90) / 0.25)
            off = ((a / math.tau * 6 + 0.5 * (row % 2)) % 1 - 0.5) * math.tau / 6 * 0.45 * max(0.2, math.cos(up))
            return math.hypot(off, z - 1.90 - row * 0.25) < 0.062 and abs(up) < 0.8
        if name == "blue":
            return any(abs(z - 1.90 - y) < 0.045 for y in (-0.24, 0.0, 0.24))
        if name == "yellow":
            y = z - 1.92
            return (abs(side) < 0.15 and abs(y) < 0.045) or (abs(side) < 0.045 and abs(y) < 0.15)
        return abs(side) < 0.045 and abs(up) < 0.97

    def tint(a, z):
        # Soft edges: how much of the little patch round this point is white.
        near = [pattern(a + i * 0.010, z + j * 0.0045) for i in (-1.5, -0.5, 0.5, 1.5) for j in (-1.5, -0.5, 0.5, 1.5)]
        k = sum(near) / 16
        return tuple(c + (w - c) * k for c, w in zip(colour, WHITE))

    profile = []
    for k in range(73):
        t = math.pi * (k / 72)
        z = -math.cos(t)
        r = 0.45 * math.sin(t) ** 0.94 * (1.0 + 0.10 * z)
        profile.append((max(r, 0.012), 1.90 + (0.50 if z > 0 else 0.57) * z))
    turned(b, profile, "balloon", tint, 160)
    turned(b, [(0.040, 1.275), (0.046, 1.285), (0.020, 1.315), (0.022, 1.345)], "balloon", lambda a, z: colour, 20)
    line = [(0.018 * math.sin(k * 0.9), 0.018 * math.cos(k * 0.7), 1.29 - 1.24 * k / 16) for k in range(17)]
    b.tube(line, [0.006] * 17, "string", 6)
    vc.tubes_out(b)
    b.build()


def swirl(b, x, y, z, r, colour):
    """One piped rosette of cream: a ridged cone that turns as it rises."""
    n, m = 28, 9
    rows = []
    for j in range(m + 1):
        t = j / m
        rows.append([])
        for k in range(n):
            a = math.tau * k / n
            ridge = 1 + 0.16 * math.cos(7 * a + t * 5)
            rr = r * (1 - t) ** 0.62 * ridge * (1 + 0.10 * math.sin(t * 19))
            rows[-1].append(b.vert((x + math.cos(a) * rr, y + math.sin(a) * rr, z + r * 1.25 * t), tuple(c * (0.86 + 0.14 * ridge) for c in colour)))
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n):
            q = (k + 1) % n
            b.face((r0[k], r0[q], r1[q], r1[k]), [(0, 0)] * 4, "icing")


def cake(Builder):
    """The baker's cake: two tiers of cream with pink glaze running down, rosettes, cherries, three candles."""
    random.seed(18)
    b = Builder("Cake")
    cream, pink, cherry = (0.90, 0.80, 0.64), (0.84, 0.30, 0.36), (0.42, 0.008, 0.012)
    turned(b, [(0.0, 0.0), (0.34, 0.0), (0.36, 0.012), (0.62, 0.030), (0.635, 0.040), (0.625, 0.046), (0.0, 0.040)], "china", lambda a, z: WHITE, 72)
    for radius, low, high, base, glaze in ((0.52, 0.045, 0.36, cream, pink), (0.35, 0.36, 0.64, cream, pink)):
        smear = [(math.cos(k * 1.7) * 0.004, k) for k in range(30)]

        def body(a, z, base=base):
            return tuple(c * (0.95 + 0.05 * fbm((math.cos(a) * 3, math.sin(a) * 3, z * 26))) for c in base)

        turned(b, [(0.0, low), (radius - 0.01, low)] + [(radius + smear[k][0], low + 0.012 + (high - low - 0.03) * k / 12) for k in range(13)] + [(radius - 0.015, high - 0.004), (radius - 0.05, high), (0.0, high)], "icing", body, 96)
        # The glaze: a smooth cap whose edge runs down in drops of different lengths.
        n, drops = 180, 17 if radius > 0.4 else 12
        lengths = [random.uniform(0.05, 0.17) for _ in range(drops)]
        rows = [[] for _ in range(12)]
        for k in range(n):
            a = math.tau * k / n
            u = k / n * drops
            run = 0.035 + lengths[int(u)] * max(0.0, math.cos((u % 1 - 0.5) * math.pi * 1.25)) ** 1.5
            shape = [(0.0, high + 0.014), (radius * 0.5, high + 0.014), (radius - 0.05, high + 0.013), (radius - 0.012, high + 0.006), (radius + 0.010, high - 0.012)]
            shape += [(radius + 0.013 + 0.007 * math.sin(math.pi * j / 6) ** 2 * (j / 6), high - 0.012 - run * j / 6) for j in range(1, 6)]
            shape += [(radius + 0.010, high - 0.012 - run), (radius - 0.006, high - 0.016 - run)]
            for row, (r, z) in zip(rows, shape):
                row.append(b.vert((math.cos(a) * r, math.sin(a) * r, z), glaze))
        for r0, r1 in zip(rows, rows[1:]):
            for k in range(n):
                q = (k + 1) % n
                b.face((r0[k], r1[k], r1[q], r0[q]), [(0, 0)] * 4, "glaze")
    for count, ring, z, r in ((14, 0.445, 0.374, 0.050), (26, 0.545, 0.044, 0.036), (9, 0.275, 0.654, 0.046)):
        for k in range(count):
            a = math.tau * (k + 0.5) / count
            x, y = math.cos(a) * ring, math.sin(a) * ring
            swirl(b, x, y, z, r, cream)
            if count == 9 or (count == 14 and k % 2 == 0):
                bv.ball(b, (x, y, z + r * 1.35), 0.036, "berry", cherry, (1, 1, 0.94), 18)
    for k in range(3):
        a = math.tau * k / 3 + math.pi / 2
        x, y = math.cos(a) * 0.12, math.sin(a) * 0.12
        turned(b, [(0.0, 0.650), (0.020, 0.650), (0.020, 0.835), (0.012, 0.842), (0.0, 0.842)], "icing", lambda a, z: (0.12, 0.36, 0.72) if (a / math.tau + z * 9) % 1 < 0.4 else WHITE, 40, (x, y, 0))
        b.tube([(x, y, 0.84), (x, y, 0.858)], [0.0025, 0.0025], "soot", 6)
        turned(b, [(0.0, 0.850), (0.011, 0.862), (0.014, 0.876), (0.008, 0.900), (0.0, 0.922)], "flame", lambda a, z: WHITE, 16, (x, y, 0))
    vc.tubes_out(b)
    b.build()


def cake_table(Builder):
    """A round table under a white cloth that falls in folds, with a red and black stitched border."""
    b = Builder("CakeTable")
    n, top = 220, 0.90
    red, ink = (0.50, 0.015, 0.022), (0.03, 0.022, 0.026)
    # Cross-stitch border: twelve threads a repeat, as on the cards.
    rows, m = [], 64
    for j in range(m + 1):
        t = j / m
        rows.append([])
        for k in range(n * 2):
            a = math.tau * k / (n * 2)
            fold = 0.5 + 0.5 * math.cos(a * 15 + 0.6 * math.sin(a * 3))
            if t < 0.3:
                r, z = 1.0 * t / 0.3, top
            else:
                d = (t - 0.3) / 0.7
                r = 1.0 + 0.02 * min(1.0, d * 8) + d * (0.03 + 0.115 * fold)
                z = top - 0.012 * min(1.0, d * 8) - 0.64 * d
            shade = 1.0 if t < 0.3 else 0.80 + 0.20 * fold ** 0.6
            colour = tuple(c * shade for c in WHITE)
            y = (z - 0.32) / 0.013
            if -6.5 < y < 6.5 and t > 0.3:
                yy, xx = round(y), (k // 2) % 12 - 6
                near, far = abs(xx) + abs(yy), 6 - abs(xx) + abs(yy)
                if abs(yy) == 6 or near in (3, 4):
                    colour = tuple(c * shade for c in red)
                elif near <= 1 or (far <= 1 and abs(yy) < 5):
                    colour = tuple(c * shade for c in ink)
            rows[-1].append(b.vert((math.cos(a) * r, math.sin(a) * r, z), colour))
    for r0, r1 in zip(rows, rows[1:]):
        for k in range(n * 2):
            q = (k + 1) % (n * 2)
            b.face((r0[k], r1[k], r1[q], r0[q]), [(0, 0)] * 4, "party_cloth")
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        b.tube([(math.cos(a) * 0.62, math.sin(a) * 0.62, 0.86), (math.cos(a) * 0.68, math.sin(a) * 0.68, 0.0)], [0.045, 0.032], "wood", 12)
    vc.tubes_out(b)
    b.build()


def flag(Builder):
    """One cloth flag hanging from its top edge at 0, 0: 0.36 m wide, a folded hem, softly curled."""
    b = Builder("Flag")
    rows = []
    for j in range(13):
        t = j / 12
        wide = 0.18 * (1 - t) + 0.004
        rows.append([])
        for i in range(9):
            s = i / 4 - 1
            hem = t < 0.12 or abs(s) > 0.86
            y = 0.070 * math.cos(s * 2.2 + 0.4) * t * (1 - t) + 0.03 * t * t
            rows[-1].append(b.vert((s * wide, y, 0.012 - 0.44 * t), (0.86, 0.86, 0.86) if hem else (1, 1, 1)))
    for r0, r1 in zip(rows, rows[1:]):
        for i in range(8):
            b.face((r0[i], r0[i + 1], r1[i + 1], r1[i]), [(0, 0)] * 4, "party_cloth")
    b.build()


def party_pole(Builder):
    """A painted pole, 2.9 m, with a red ribbon wound round it and a brass ball."""
    b = Builder("PartyPole")

    def tint(a, z):
        return RED if (a / math.tau + z * 1.5) % 1 < 0.28 else WHITE

    turned(b, [(0.0, 0.0), (0.17, 0.0), (0.17, 0.06), (0.12, 0.09), (0.075, 0.14)], "icing", lambda a, z: WHITE, 32)
    turned(b, [(0.062 - 0.012 * k / 90, 0.12 + 2.66 * k / 90) for k in range(91)], "icing", tint, 48)
    vc.lathe(b, (0, 0, 2.77), (0, 0, 1), [(0.0, 0.0), (0.072, 0.0), (0.075, 0.02), (0.045, 0.04), (0.045, 0.05), (0.075, 0.08), (0.088, 0.115), (0.075, 0.155), (0.040, 0.185), (0.0, 0.195)], "brass", 28)
    b.build()
