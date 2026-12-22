"""The animals of the learning cards: a grey tabby cat, a lion with his mane and a small blue bird.
Built by build_england.py, which hands over its Builder; cat and lion face +Y and have bones."""
import math
import random

import animal_bones
import build_village as bv
import village_car as vc
from build_village import fbm
from farm_animals import hide
from mathutils import Vector


def mix(a, c, t):
    t = max(0.0, min(1.0, t))
    return tuple(p + (q - p) * t for p, q in zip(a, c))


def front_of(b, skin, x, z):
    """How far forward the skin (the rings that hide() returns) reaches at this spot of the face."""
    spots = [b.verts[v] for ring in skin for v in ring]
    near = sorted(spots, key=lambda p: (p[0] - x) ** 2 + (p[2] - z) ** 2 - 0.02 * max(0.0, p[1]))[:60]
    close = [p for p in near if (p[0] - x) ** 2 + (p[2] - z) ** 2 < 0.02 ** 2] or near[:6]
    return max(p[1] for p in close)


def seeing(b, skin, x, z, r, iris):
    """Eyes with a coloured ring, a big dark pupil and a dark rim, set into the skin of the face."""
    y = front_of(b, skin, x, z) - r * 0.30
    for s in (-1, 1):
        way = Vector((s * 0.22, 1.0, 0.06)).normalized()
        at = Vector((s * x, y, z))
        bv.ball(b, at - way * r * 0.10, r * 1.08, "soot", (1, 1, 1), (1, 0.8, 1), 20)
        bv.ball(b, at, r, iris, (1, 1, 1), (1, 0.85, 1), 22)
        bv.ball(b, at + way * r * 0.42, r * 0.60, "eye", (1, 1, 1), (0.92, 0.85, 1.05), 18)


def paws(b, spots, top, knee, r, tint, toes, hairs, long):
    """Soft legs that end in a round paw with toes; the fur hangs down (the skin starts at the foot)."""
    for x, y, front in spots:
        b.tag = "Leg" + ("F" if front else "B") + ("L" if x < 0 else "R")
        bend, thick = (0.0, 1.0) if front else (-r * 0.9, 1.35)
        hide(b, [(x, y + bend * 0.8, r * 0.35, r * 0.92, r * 1.0), (x, y + bend, knee * 0.55, r * 0.80, r * 0.86), (x, y + bend * 0.6, knee, r * 0.98, r * 1.10),
                 (x, y, (top + knee) / 2, r * 1.25 * thick, r * 1.65 * thick), (x * 0.92, y, top, r * 1.30 * thick, r * 1.9 * thick)], tint, 4, 18, "hide", hairs, long)
        bv.ball(b, (x, y + bend * 0.8 + r * 0.45, r * 0.50), r * 1.0, "hide", toes, (1.0, 1.35, 0.56), 18)
        for t in (-1.5, -0.5, 0.5, 1.5):
            bv.ball(b, (x + t * r * 0.44, y + bend * 0.8 + r * (1.55 - 0.10 * abs(t)), r * 0.36), r * 0.33, "hide", tuple(c * 0.97 for c in toes), (0.85, 1.1, 0.95), 12)


def cat(Builder):
    """A grey tabby, 0.8 m to the ears (big, like the dog): white chest and socks, green eyes, tail up."""
    random.seed(31)
    b = Builder("Cat")
    grey, dark, white, rose = (0.20, 0.185, 0.17), (0.030, 0.026, 0.023), (0.80, 0.77, 0.71), (0.62, 0.22, 0.20)

    def stripe(v, wide=0.0):
        return max(0.0, min(1.0, (math.sin(v) + wide) * 2.2))

    def coat(p):
        c = mix(grey, dark, stripe(p.y * 44 + 2.4 * fbm(p * 5) + 1.2 * abs(p.x) * 10, -0.25) * min(1.0, max(0.0, (p.z - 0.29) * 14)))
        chest = max(0.0, min(1.0, (p.y - 0.215) * 16)) * max(0.0, min(1.0, (0.105 - abs(p.x)) * 22)) * (1.0 if p.z < 0.50 else 0.0)
        return mix(c, white, max(chest, (0.285 - p.z) * 22))

    def face(p):
        c = mix(grey, dark, stripe(abs(p.x) * 105 + 1.2, -0.1) * max(0.0, min(1.0, (p.z - 0.640) * 30)))
        c = mix(c, dark, stripe(p.z * 105 + abs(p.x) * 30, -0.35) * max(0.0, min(1.0, (abs(p.x) - 0.092) * 40)) * (1.0 if p.z < 0.64 else 0.0))
        muzzle = 1.0 - ((p.x / 0.066) ** 2 + ((p.z - 0.535) / 0.056) ** 2) if p.y > 0.36 else -1.0
        blaze = (0.016 - abs(p.x)) * 40 if p.y > 0.36 and p.z < 0.66 else 0.0
        return mix(c, white, max(muzzle * 3, blaze))

    def sock(p):
        return mix(mix(grey, dark, stripe(p.z * 62, -0.3)), white, (0.095 - p.z) * 40)

    def ring(p):
        return mix(grey, dark, stripe(p.z * 48 - p.y * 20, -0.1) if p.z < 0.80 else 1.0)

    hide(b, [(0, -0.34, 0.36, 0.03, 0.04), (0, -0.315, 0.36, 0.090, 0.098), (0, -0.17, 0.350, 0.116, 0.124), (0, 0.0, 0.345, 0.110, 0.120), (0, 0.14, 0.358, 0.108, 0.126), (0, 0.23, 0.405, 0.092, 0.112),
             (0, 0.28, 0.465, 0.078, 0.086), (0, 0.30, 0.52, 0.066, 0.066)], coat, 8, 44, "hide", 1.6, 0.034)
    b.tag = "Head"
    skin = hide(b, [(0, 0.200, 0.590, 0.03, 0.03), (0, 0.225, 0.595, 0.100, 0.090), (0, 0.285, 0.600, 0.145, 0.122), (0, 0.350, 0.596, 0.142, 0.118), (0, 0.405, 0.578, 0.108, 0.092), (0, 0.445, 0.558, 0.066, 0.060), (0, 0.462, 0.552, 0.02, 0.02)],
         face, 9, 60, "hide", 0.8, 0.022)
    for s in (-1, 1):
        ear = [(s * 0.084, 0.292, 0.655, 0.068, 0.032), (s * 0.094, 0.288, 0.710, 0.049, 0.020), (s * 0.106, 0.284, 0.757, 0.021, 0.010), (s * 0.111, 0.283, 0.780, 0.003, 0.003)]
        hide(b, ear, lambda p: mix(grey, dark, (p.z - 0.74) * 12), 6, 18, "hide", 1, 0.02)
        hide(b, [(x - s * 0.002, y + 0.017, z + 0.012, w * 0.62, h * 0.55) for x, y, z, w, h in ear], lambda p: rose, 6, 14)
        bv.ball(b, (s * 0.027, 0.448, 0.541), 0.034, "hide", white, (1.05, 0.80, 0.82), 16)
        for k in (-1, 0, 1):
            b.tube([(s * 0.050, 0.462, 0.541 + k * 0.009), (s * 0.120, 0.470, 0.546 + k * 0.022), (s * 0.205, 0.448, 0.541 + k * 0.040)], [0.0026, 0.0022, 0.0008], "string", 5)
        b.tube([(0, 0.477, 0.541), (s * 0.014, 0.474, 0.527), (s * 0.034, 0.463, 0.526), (s * 0.047, 0.448, 0.533)], [0.0034] * 4, "soot", 6)
    bv.ball(b, (0, 0.438, 0.514), 0.028, "hide", white, (1.0, 0.8, 0.7), 14)
    bv.ball(b, (0, 0.474, 0.561), 0.0155, "hide", rose, (1.25, 0.7, 0.85), 14)
    seeing(b, skin, 0.066, 0.606, 0.034, "cat_eye")
    paws(b, [(s * 0.066, 0.18, True) for s in (-1, 1)] + [(s * 0.070, -0.22, False) for s in (-1, 1)], 0.34, 0.17, 0.040, sock, white, 1.2, 0.026)
    b.tag = "Tail"
    hide(b, [(0.03, -0.43, 0.915, 0.010, 0.010), (0.025, -0.455, 0.880, 0.033, 0.033), (0.01, -0.490, 0.77, 0.036, 0.036), (0, -0.485, 0.62, 0.035, 0.035), (0, -0.430, 0.49, 0.034, 0.034), (0, -0.32, 0.405, 0.036, 0.036)], ring, 7, 18, "hide", 2, 0.034)
    vc.tubes_out(b)
    animal_bones.rig(b, b.build())


def lion(Builder):
    """A golden lion, 1.6 m to the top of his mane: a pale muzzle, amber eyes, a tufted tail."""
    random.seed(32)
    b = Builder("Lion")
    gold, pale, brown, deep = (0.47, 0.215, 0.042), (0.72, 0.48, 0.24), (0.165, 0.050, 0.011), (0.055, 0.017, 0.006)

    def coat(p):
        return mix(mix(gold, tuple(c * 0.80 for c in gold), 0.5 + fbm(p * 3)), pale, (0.60 - p.z) * 5 if abs(p.x) < 0.07 else 0.0)

    def face(p):
        muzzle = 1.0 - ((p.x / 0.125) ** 2 + ((p.z - 1.055) / 0.085) ** 2) if p.y > 0.93 else -1.0
        brow = 1.0 - (((abs(p.x) - 0.088) / 0.055) ** 2 + ((p.z - 1.268) / 0.028) ** 2) if p.y > 0.8 else -1.0
        under = 1.0 - (((abs(p.x) - 0.095) / 0.055) ** 2 + ((p.z - 1.168) / 0.022) ** 2) if p.y > 0.8 else -1.0
        return mix(gold, pale, max(muzzle * 3, brow * 0.7, under * 0.7))

    hide(b, [(0, -0.73, 0.82, 0.05, 0.06), (0, -0.68, 0.81, 0.165, 0.185), (0, -0.44, 0.785, 0.205, 0.228), (0, -0.08, 0.765, 0.200, 0.228), (0, 0.26, 0.805, 0.215, 0.262), (0, 0.45, 0.89, 0.190, 0.240), (0, 0.56, 0.99, 0.160, 0.180), (0, 0.62, 1.06, 0.12, 0.12)],
         coat, 9, 50, "hide", 1.2, 0.045)
    b.tag = "Head"
    skin = hide(b, [(0, 0.50, 1.17, 0.05, 0.05), (0, 0.56, 1.18, 0.190, 0.175), (0, 0.69, 1.190, 0.222, 0.200), (0, 0.82, 1.170, 0.200, 0.176), (0, 0.92, 1.125, 0.150, 0.134), (0, 1.01, 1.085, 0.118, 0.104), (0, 1.075, 1.072, 0.090, 0.080), (0, 1.10, 1.068, 0.03, 0.03)],
         face, 9, 60, "hide", 0.7, 0.026)
    # The mane: a dark cushion behind the face, then locks that stand out all round it.
    cushion = hide(b, [(0, 0.24, 0.98, 0.10, 0.12), (0, 0.36, 1.00, 0.270, 0.310), (0, 0.52, 1.06, 0.335, 0.375), (0, 0.66, 1.12, 0.330, 0.345), (0, 0.735, 1.15, 0.262, 0.262), (0, 0.76, 1.155, 0.18, 0.18)], lambda p: mix(brown, deep, (0.60 - p.y) * 4), 8, 56)
    for _ in range(4200):
        at = Vector(b.verts[random.choice(cushion[random.randrange(4, len(cushion))])])
        u = max(0.0, min(1.0, (at.y - 0.28) / 0.48))
        out = Vector((at.x, 0, at.z - 0.98 - 0.18 * u)).normalized()
        at += Vector((random.gauss(0, 0.012), random.gauss(0, 0.012), random.gauss(0, 0.012)))
        lay = (out * (0.55 + 0.75 * u) + Vector((random.gauss(0, 0.16), -0.85 + 1.0 * u, -0.55 + random.gauss(0, 0.16)))).normalized()
        face_way = (out + Vector((0, 0.9 * u, 0))).normalized()
        tone = random.uniform(0.75, 1.25)
        tint = mix(deep, mix(brown, (0.30, 0.105, 0.022), u * 1.1), 0.25 + 0.9 * u)
        bv.feather(b, at - face_way * 0.012, lay, face_way, random.uniform(0.13, 0.22), 0.040, tuple(c * tone for c in tint), 0.30, "fur", 0.72)
    for s in (-1, 1):
        ear = Vector((s * 0.215, 0.755, 1.385))
        bv.ball(b, ear, 0.092, "hide", gold, (1.0, 0.36, 0.92), 22)
        bv.ball(b, ear + Vector((0, 0.022, -0.004)), 0.062, "hide", mix(gold, deep, 0.75), (1.0, 0.36, 0.92), 18)
        bv.ball(b, (s * 0.050, 1.072, 1.045), 0.060, "hide", pale, (1.05, 0.80, 0.82), 20)
        for k in (-1, 0, 1):
            b.tube([(s * 0.085, 1.095, 1.045 + k * 0.016), (s * 0.18, 1.115, 1.050 + k * 0.034), (s * 0.30, 1.08, 1.035 + k * 0.060)], [0.0036, 0.003, 0.001], "string", 5)
        b.tube([(0, 1.123, 1.052), (s * 0.022, 1.118, 1.022), (s * 0.058, 1.098, 1.012), (s * 0.090, 1.062, 1.024)], [0.0055] * 4, "soot", 6)
    bv.ball(b, (0, 1.050, 0.998), 0.052, "hide", pale, (1.0, 0.8, 0.7), 18)
    bv.ball(b, (0, 1.105, 1.112), 0.036, "horn", (0.20, 0.075, 0.055), (1.35, 0.62, 0.78), 18)
    seeing(b, skin, 0.098, 1.214, 0.043, "lion_eye")
    paws(b, [(s * 0.135, 0.34, True) for s in (-1, 1)] + [(s * 0.140, -0.52, False) for s in (-1, 1)], 0.74, 0.37, 0.076, coat, mix(gold, pale, 0.7), 1.0, 0.034)
    b.tag = "Tail"
    hide(b, [(0.06, -1.02, 0.40, 0.022, 0.022), (0.05, -1.08, 0.50, 0.026, 0.026), (0.02, -1.08, 0.68, 0.027, 0.027), (0, -0.96, 0.84, 0.032, 0.032), (0, -0.70, 0.90, 0.044, 0.044)], lambda p: gold, 6, 16, "hide", 1.5, 0.03)
    for _ in range(260):
        a = random.random() * math.tau
        out = Vector((math.cos(a), math.sin(a), 0))
        bv.feather(b, Vector((0.055, -1.045, random.uniform(0.36, 0.50))) + out * 0.020, Vector((0, 0.15, -1)), out, 0.16, 0.030, mix(deep, brown, random.random()), 0.22, "fur", 0.8)
    vc.tubes_out(b)
    animal_bones.rig(b, b.build())


BLUE, NAVY, PEACH, SNOW = (0.055, 0.20, 0.60), (0.022, 0.060, 0.21), (0.74, 0.26, 0.055), (0.92, 0.90, 0.85)


def bird_body(b, flying):
    """A small round songbird, 0.48 m tall: blue back, peach breast, white belly. Built facing +Y."""
    def tint(p):
        front = (p.y + 0.02) * 9 - (p.z - 0.30) * 7 if p.z < 0.345 else -1.0
        side = max(0.0, 1 - max(0.0, abs(p.x) - 0.085) * 26)
        belly = (0.150 - p.z) * 14
        return mix(mix(BLUE, PEACH, front * side), SNOW, belly)

    hide(b, [(0, -0.205, 0.180, 0.015, 0.012), (0, -0.165, 0.183, 0.060, 0.050), (0, -0.07, 0.195, 0.112, 0.108), (0, 0.030, 0.218, 0.126, 0.130), (0, 0.105, 0.275, 0.108, 0.116), (0, 0.140, 0.338, 0.098, 0.100), (0, 0.150, 0.395, 0.094, 0.090), (0, 0.150, 0.445, 0.062, 0.058), (0, 0.148, 0.470, 0.01, 0.01)],
         tint, 8, 48, "hide", 1.1, 0.030)
    b.tube([(0, 0.222, 0.392), (0, 0.262, 0.388), (0, 0.312, 0.380)], [0.027, 0.018, 0.002], "beak", 14)
    for s in (-1, 1):
        bv.ball(b, (s * 0.063, 0.198, 0.412), 0.027, "hide", SNOW, (1, 0.8, 1), 16)
        bv.ball(b, (s * 0.068, 0.208, 0.413), 0.0190, "eye", (1, 1, 1), (1, 0.85, 1), 18)
    for k in range(-3, 4):
        way = Vector((k * 0.10, -1, 0.05 - 0.02 * abs(k)))
        bv.feather(b, Vector((k * 0.012, -0.165, 0.198 + 0.003 * (3 - abs(k)))), way, Vector((0, 0, 1)), 0.235, 0.055, mix(NAVY, BLUE, 0.35), 0.0, "feather", 0.85)
    if flying:
        return
    for s in (-1, 1):
        # Folded wing: three rows of feathers from the shoulder back, the long dark ones lowest.
        for row, (count, long, wide, tone, low) in enumerate(((6, 0.24, 0.052, NAVY, -0.030), (6, 0.155, 0.050, mix(NAVY, BLUE, 0.6), 0.0), (6, 0.085, 0.045, BLUE, 0.022))):
            for i in range(count):
                u = i / (count - 1)
                at = Vector((s * (0.118 + 0.004 * row - 0.020 * u), 0.070 - 0.105 * u, 0.285 + low - 0.055 * u + 0.012 * row))
                bv.feather(b, at, Vector((-s * 0.16, -1, -0.34 + 0.14 * u)), Vector((s, 0, 0.28)), long, wide, tone, 0.02 + 0.02 * row, "feather", 0.85)
        leg = [(s * 0.045, 0.010, 0.105), (s * 0.048, 0.000, 0.055), (s * 0.050, 0.018, 0.010)]
        b.tube(leg, [0.011, 0.0085, 0.0085], "beak", 8)
        for t in (-0.5, 0.0, 0.5):
            b.tube([leg[-1], (s * 0.050 + t * 0.055, 0.075, 0.007)], [0.0085, 0.005], "beak", 8)
        b.tube([leg[-1], (s * 0.050, -0.028, 0.007)], [0.0085, 0.005], "beak", 8)


def face_out(b):
    """Things of the cards look at the viewer: -Y."""
    b.verts = [(-x, -y, z) for x, y, z in b.verts]
    b.normals = [n and Vector((-n[0], -n[1], n[2])) for n in b.normals]


def bird(Builder):
    random.seed(33)
    b = Builder("Bird")
    bird_body(b, False)
    vc.tubes_out(b)
    face_out(b)
    b.build()


def bird_flying(Builder):
    """The bird in the air, without its wings (they beat by themselves: bird_wing)."""
    random.seed(33)
    b = Builder("BirdFlying")
    bird_body(b, True)
    vc.tubes_out(b)
    face_out(b)
    b.build()


def bird_wing(Builder):
    """One spread wing, hinged at x = 0 and reaching out to +X, its front edge towards -Y."""
    random.seed(34)
    b = Builder("BirdWing")
    top = Vector((0, 0, 1))
    for row, (count, reach, long, wide, tone) in enumerate(((13, 0.30, 0.200, 0.062, NAVY), (11, 0.27, 0.125, 0.056, mix(NAVY, BLUE, 0.6)), (9, 0.24, 0.070, 0.052, BLUE))):
        for i in range(count):
            u = i / (count - 1)
            at = Vector((reach * u, -0.035 + 0.030 * u * u + 0.012 * row * 0, 0.004 * row + 0.020 * math.sin(u * 3)))
            way = Vector((-0.05 + 1.25 * u ** 1.6, 1.0 - 0.62 * u, 0))
            bv.feather(b, at, way, top, long * (0.86 + 0.30 * u), wide, tone, 0.0, "feather", 0.85)
    b.tube([(0, -0.030, 0.012), (0.12, -0.046, 0.028), (0.24, -0.028, 0.022), (0.315, 0.004, 0.008)], [0.026, 0.021, 0.015, 0.005], "hide", 12, BLUE)
    vc.tubes_out(b)
    b.build()


ANIMALS = {"cat": cat, "lion": lion, "bird": bird, "bird_flying": bird_flying, "bird_wing": bird_wing}
