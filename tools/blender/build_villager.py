"""The people of the village and the town, on the boy's body and face pipeline (character_*.py).
Run: Blender --background --factory-startup --python tools/blender/build_villager.py -- <person> <folder> [paint] [move] [export]"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boy  # noqa: E402
import character_face  # noqa: E402
import character_finish  # noqa: E402
import character_paint as paint  # noqa: E402
import character_rig  # noqa: E402
import character_wardrobe as w  # noqa: E402
from character_kit import *  # noqa: E402,F403

SKIN = ("E9B48E", "F5CBAA")
# eye: opening against the boy's; nose: how much bigger; jaw: longer and wider chin; brow: thickness.
PEOPLE = {
    "postman": {"wide": 1.36, "eye": 0.76, "nose": 1.0, "jaw": 1.0, "brow": 1.5, "iris": ("6E8FB8", "2E4A78"), "hair": ("2A1609", "50290F", "80491F"), "skin": ("DDA27C", "EEBE9B")},
    "grandma": {"wide": 1.34, "belly": 1.2, "eye": 0.78, "nose": 0.7, "jaw": 0.2, "brow": 1.1, "iris": ("7F9A6A", "3F5A3A"), "hair": ("8E8A86", "BDB9B4", "E8E5E0"), "old": 1.0},
    "girl": {"wide": 1.0, "high": 1.0, "eye": 1.0, "nose": 0.0, "jaw": 0.0, "brow": 0.8, "iris": ("6FA0D0", "2C5A94"), "hair": ("6A3F1A", "A56A30", "DDA45C"), "lash": 1.35},
    "farmer": {"wide": 1.46, "belly": 1.14, "eye": 0.75, "nose": 1.2, "jaw": 1.1, "brow": 1.7, "iris": ("8A6A3A", "4A3216"), "hair": ("5A3014", "8E5524", "C08444"), "skin": ("D99C74", "EBB88F")},
    "baker": {"wide": 1.42, "belly": 1.3, "eye": 0.81, "nose": 0.4, "jaw": 0.2, "brow": 1.0, "iris": ("6FA0C0", "2C587A"), "hair": ("6E3512", "A85A24", "DE9450"), "lash": 1.3},
    "toy_maker": {"wide": 1.28, "eye": 0.81, "nose": 0.5, "jaw": 0.1, "brow": 1.0, "iris": ("7FB07A", "2E6640"), "hair": ("9A8A70", "CDBB9A", "F0E4C8"), "lash": 1.3, "old": 0.4},
    "clock_maker": {"wide": 1.32, "belly": 1.12, "eye": 0.75, "nose": 1.3, "jaw": 0.8, "brow": 2.0, "iris": ("7A9CC4", "35567E"), "hair": ("A8A6A2", "D6D4D0", "F6F5F2"), "old": 1.0},
    "man": {"wide": 1.36, "eye": 0.76, "nose": 1.0, "jaw": 1.0, "brow": 1.4, "iris": ("8A7048", "4E3A1C"), "hair": ("22140C", "43291A", "6E4A30")},
    "woman": {"wide": 1.24, "eye": 0.82, "nose": 0.3, "jaw": 0.1, "brow": 0.9, "iris": ("7FA8A0", "2E6058"), "hair": ("5A2410", "94441C", "CC7A3C"), "lash": 1.35},
    # Only on the card "The king has a crown"; the crown is the game's own (Props), put on his head there.
    "king": {"wide": 1.44, "belly": 1.2, "eye": 0.80, "nose": 0.8, "jaw": 0.4, "brow": 1.5, "iris": ("6FA0C0", "2C587A"), "hair": ("4A2A12", "7E4C22", "B87C42"), "old": 0.3},
}
NAME = "man"
ME = PEOPLE["man"]
D = None
EYE = build_boy.EYE
SEAM = 555


def setup(name):
    global NAME, ME, D, EYE
    NAME, ME = name, {"high": 1.56, "belly": 1.0, "skin": SKIN, "lash": 0.8, "old": 0.0, "lid": 0.72} | PEOPLE[name]
    D = w.Tall(ME["high"], ME["wide"], 1 + (ME["wide"] - 1) * 0.8)
    build_boy.D = D
    EYE = (94, 431, 113, 61)
    w.hair_size()


def face():
    """The boy's landmarks, moved for a grown-up face."""
    e, nose, jaw = ME["eye"], ME["nose"], ME["jaw"]
    out = []
    for x, z, side, (gx, gy, gf) in build_boy.FACE:
        if side is None and 0.015 < x < 0.041 and 1.245 < z < 1.259:  # rim of the eye opening
            gx, gy, gf = lid(94 + (gx - 94) * (e * 0.5 + 0.5), 431 + (gy - 431) * e * (ME["lid"] / build_boy.LID if gy < 431 and e < 1 else 1.0))
        elif x == 0 and z == 1.222:
            gy, gf = gy + 5 * nose, gf + 17 * nose
        elif x == 0 and z in (1.235, 1.251):
            gf += (12 if z == 1.235 else 7) * nose
        elif x == 0 and z == 1.2105:
            gy, gf = gy + 4 * nose, gf + 4 * nose
        elif (x, z) == (0.015, 1.219):
            gx, gy, gf = gx + 7 * nose, gy + 4 * nose, gf + 6 * nose
        elif z in (1.168, 1.158, 1.152) and x == 0:
            gy, gf = gy + 12 * jaw, gf + 5 * jaw
        elif (x, z) in ((0.03, 1.153), (0.02, 1.166)):
            gx, gy = gx + 12 * jaw, gy + 10 * jaw
        elif (x, z) in ((0.05, 1.185), (0.063, 1.208)):
            gx, gy = gx + 9 * jaw, gy + 7 * jaw
        elif x >= 0.046 and z < 1.17 and ME["high"] > 1.2:
            gx *= 1.35
        out.append((x, z, side, (gx, gy, gf)))
    return out


def lid(x, y):
    ex, ey, ef, r = EYE
    return (x, y, ef + math.sqrt(max(0, r * r - (x - ex) ** 2 - (y - ey) ** 2)) + 3)


def body():
    grown = ME["high"] > 1.2
    ankle = 1520 - 90 * 1.25 / D.high if grown else 1430
    arm, leg = build_boy.ARM, [(66, 1110, -4), (66, 1262 if not grown else 1275, 2), (66, ankle, -8)]
    foot = lambda x, y, f: ((x * 1.0), 1520 - (1520 - y) * 1.25 / D.high if grown else y, f)  # noqa: E731
    k = D.wide
    joints = dict(build_boy.JOINTS)
    for bone, (a, b, size) in list(joints.items()):
        joints[bone] = (a, b, size * (k if bone not in ("head", "hand", "neck_01") else 1.0))
    joints["neck_01"] = (*joints["neck_01"][:2], 1.0 + (k - 1) * 0.8)
    joints["hand"] = (arm[2], (330, 1118 if grown else 1150, 40), 1.62 * (1.12 if grown else 1.0))
    joints |= {"thigh": (leg[0], leg[1], 0.9 * k), "calf": (leg[1], leg[2], 0.9 * k), "foot": (leg[2], foot(72, 1500, 85), k), "ball": (foot(72, 1500, 85), foot(74, 1503, 140), k)}
    b = Body(D, joints, face(), curl=0.42)
    b.torso(D.rows(build_boy.TORSO))
    b.limb(["upperarm", "lowerarm"], arm, [(t, x * k, y * k) for t, x, y in ((0, 48, 46), (0.25, 46, 45), (0.5, 42, 41), (0.7, 39, 37), (1, 33, 31))])
    b.limb(["thigh", "calf"], leg, [(t, x * k, y * k) for t, x, y in ((0, 60, 68), (0.25, 55, 60), (0.48, 45, 47), (0.62, 44, 48), (0.85, 39, 40), (1, 36, 38))])
    up = smooth(1.17, 1.20, b.src[:, 2])
    hand = sum(b.weights[n] for n in b.weights if n[:-2] == "hand" or n[:4] in ("inde", "midd", "ring", "pink", "thum"))
    b.co = relax(b.co, b.base.faces, (1 - up) * (1 - hand), 6, 0.62)
    legs = sum(b.weights[n + s] for n in ("thigh", "calf") for s in ("_l", "_r"))
    b.co = relax(b.co, b.base.faces, legs, 40, 0.6)
    x, y, f = np.abs(b.co[:, 0]) / PX, D.ground - b.co[:, 2] / PX, -b.co[:, 1] / PX
    e = ME["eye"]
    rim = np.sqrt(((x - 94) / (62 * (e * 0.5 + 0.5))) ** 2 + ((y - 431) / (60 * e * np.where(y < 431, ME["lid"] if e < 1 else build_boy.LID, 1.0))) ** 2)
    calm = smooth(0.8, 0.98, rim) * (f > -20) * (x < 190) * (x > 34) * (1 - smooth(520, 535, y) * (x < 85)) * up
    b.co = relax(b.co, b.base.faces, calm, 60, 0.62)
    front = up * (f > 20)
    full = 1.0 if not grown else 0.75 + 0.5 * (ME["belly"] - 1)
    b.co = swell(b.co, build_boy._normals(b.co, b.base.faces), D, [(128, 512, 48, 13 * full), (92, 497, 24, 6), (60, 512, 20, 5)], front)
    b.co = relax(b.co, b.base.faces, calm * 0.7, 4)
    low = smooth(0.8, 0.95, rim) * smooth(1.7, 1.3, rim) * (y > 431 + 21 * e) * (f > 20)
    b.co = relax(b.co, b.base.faces, low, 14)
    b.co += build_boy._normals(b.co, b.base.faces) * hand[:, None] * (5.0 if not grown else 6.0) * PX
    b.co = relax(b.co, b.base.faces, hand * 0.7, 2)
    character_face.learn(b, D, EYE, close=(3.25 * (e * 0.5 + 0.5), 6.2 * e if e < 1 else 5.7), lip=24, seam=SEAM)
    return b


# --- who wears what -----------------------------------------------------------------------------


def buttons(ob, b, spots, r, mat):
    at = onto(ob)
    for x, y in spots:
        w.bead(at, D, x, y, r, mat, b)


def lapels(ob, b, mat, low=850, out=74):
    at = onto(ob)
    for s in (1, -1):
        w.flat(at, D, [(q * s, y) for q, y in ((44, 712), (out, 742), (out + 6, 768), (out - 16, 776), (4, low), (3, low - 14), (28, 744))], mat, b)


def dress_postman(b):
    w.hair_size(182, 214, 200, 214)
    w.under_cap(b, D)
    w.short_hair()
    coat = w.trunk(D, b, 1160, 1.06)
    w.collar(D, b, "trim", 17, 10)
    w.cuffs(D, b, "trim", 8)
    w.trousers(D, b)
    w.shoes(D)
    buttons(coat, b, [(x * s, y) for s in (1, -1) for x, y in ((40, 772), (38, 838), (37, 904), (36, 970))], 13, "metal")
    w.sash(D, b, coat, 716, 1072, "leather_bag", 13, shoulder=-1)
    w.satchel(D, 1)
    w.lathe(D, [(1.0, 316, 0), (1.03, 312, 0), (1.03, 262, 0), (1.01, 258, 0), (1.06, 250, 2), (1.15, 222, 4), (1.16, 206, 5), (1.10, 180, 5), (0.86, 156, 3), (0.45, 146, 2), (0.05, 143, 2)], "hat", tilt=-18)
    w.lathe(D, [(1.045, 278, 0), (1.05, 276, 0), (1.05, 260, 0), (1.045, 258, 0)], "metal", tilt=-18, caps=(False, False))
    w.peak(D, 298, "peak")
    p = [(math.cos(t) * 21, 254 + math.sin(t) * 25) for t in np.linspace(0, 2 * math.pi, 20, endpoint=False)]
    hats = [o for o in bpy.context.scene.objects if o.name.startswith("Hat")]
    badge = patch("Hat", p, onto(hats[0]), D, 5.0, 8)
    w.paint_as(modify(badge, "SOLIDIFY", thickness=5 * PX, offset=0), "metal")


def dress_grandma(b):
    blouse = w.trunk(D, b, 1000, belly=ME["belly"], mat="linen")
    w.collar(D, b, "linen_band", 13, 8)
    w.cuffs(D, b, "linen_band", 12)
    w.skirt(D, b, 972, 1428, 232, pleats=20, depth=0.055, belly=ME["belly"])
    w.belt(D, b, 982, ME["belly"], "sash", 24)
    beads(b, blouse)
    w.shoes(D)
    w.scarf(D, b)
    w.basket(D, (330, 1118, 40))


def beads(b, ob):
    """Red coral beads."""
    at = onto(ob)
    for row, (y0, wide) in enumerate(((716, 58), (738, 70))):
        for t in np.linspace(-1, 1, 15 + row * 2):
            x, y = t * wide, y0 + 34 * (1 - t * t) - 18
            p, n = at(D, x, y, 5.0)
            if p is None:
                continue
            ball = loft("Bead", [ring(p + [0, 0, k * 7 * PX], [PX, 0, 0], [0, PX, 0], 7 * math.sqrt(1 - k * k), 7 * math.sqrt(1 - k * k), 10, 2.0) for k in (-0.95, -0.6, 0, 0.6, 0.95)], (True, True))
            w.paint_as(ball, "coral", rough=0.3)
            dress(ball, b, ["spine_03"], rounds=1)


def dress_girl(b):
    w.hair_size(212, 218, 200, 216)
    w.under_cap(b, D, low=545)
    w.swept_hair(build_boy.towards(0, 160, 40))
    blouse = w.trunk(D, b, 1000, mat="linen")
    w.collar(D, b, "linen_band", 11, 8)
    w.cuffs(D, b, "linen_band", 11)
    w.skirt(D, b, 966, 1292, 216, pleats=18, depth=0.06)
    w.belt(D, b, 976, 1.0, "sash", 20)
    beads(b, blouse)
    w.shoes(D, 34, "boot")
    for s in (1, -1):
        w.plait(D, b, s)
    w.wreath(D)


def dress_farmer(b):
    w.hair_size(182, 214, 200, 214)
    w.under_cap(b, D)
    w.short_hair()
    shirt = w.trunk(D, b, 1012, belly=ME["belly"])
    w.collar(D, b, "cloth_top_rib", 15, 10)
    w.trousers(D, b, belly=ME["belly"], rise=948, wide=1.04)
    w.shoes(D, 50, "boot")
    at = onto(shirt)
    w.flat(at, D, [(-84, 806), (84, 806), (92, 900), (124, 978), (-124, 978), (-92, 900)], "cloth_legs", b, 9.0)
    w.flat(at, D, [(-40, 846), (40, 846), (40, 912), (0, 926), (-40, 912)], "cloth_legs", b, 17.0)
    for s in (1, -1):
        w.sash_half(D, b, shirt, [(74 * s, 832), (76 * s, 780), (74 * s, 730), (70 * s, 706)], "cloth_legs", 13)
    buttons(shirt, b, [(74, 822), (-74, 822)], 24, "metal")
    straw_hat()


def straw_hat():
    wave = lambda a, i: 1 + (0.02 * np.sin(a * 2 + 0.4) + 0.012 * np.sin(a * 5) if i in (0, 1, 2) else 0)  # noqa: E731
    w.lathe(D, [(1.86, 330, 0), (1.87, 324, 0), (1.6, 312, 0), (1.25, 300, 0), (1.03, 294, 0), (1.0, 280, 0), (0.98, 215, 0), (0.9, 172, 0), (0.7, 152, 0), (0.35, 148, 0), (0.03, 150, 0)], "straw", wave=wave, tilt=-14)
    w.lathe(D, [(1.6, 322, 0), (1.25, 310, 0), (0.98, 304, 0)], "straw", tilt=-14, caps=(False, False))
    w.lathe(D, [(1.02, 298, 0), (1.045, 294, 0), (1.03, 256, 0), (1.0, 252, 0)], "ribbon", tilt=-14, caps=(False, False))


def dress_baker(b):
    w.hair_size(186, 212, 198, 212)
    w.under_cap(b, D)
    w.swept_hair(build_boy.towards(0, 262, -190))
    w.bun(D, 0, 470, -238, 62)
    w.earrings(D, b)
    coat = w.trunk(D, b, 1000, 1.0, ME["belly"])
    w.collar(D, b, "cloth_top_rib", 17, 10)
    w.cuffs(D, b, "cloth_top_rib", 14)
    w.skirt(D, b, 966, 1432, 200, "cloth_legs", 14, 0.03, belly=ME["belly"])
    w.apron(D, b, coat, ME["belly"])
    w.shoes(D)
    buttons(coat, b, [(x, y) for x in (34, -34) for y in (736, 772)], 8, "button")
    w.lathe(D, [(1.0, 304, 0), (1.02, 300, 0), (1.03, 238, 0), (1.0, 232, 0)], "hat", tilt=-12, caps=(False, False))
    puff = lambda a, i: 1 + 0.035 * np.sin(a * 16) * (1 if 1 < i < 8 else 0) + 0.05 * np.sin(a * 2 + 1) * (1 if i > 2 else 0)  # noqa: E731
    w.lathe(D, [(0.99, 244, 0), (1.0, 230, 0), (1.09, 196, 0), (1.2, 150, 4), (1.26, 106, 6), (1.2, 62, 6), (0.98, 34, 4), (0.7, 22, 0), (0.35, 20, 0), (0.03, 24, 0)], "hat", wave=puff, tilt=-12)


def dress_toy_maker(b):
    w.hair_size(190, 214, 200, 214)
    w.under_cap(b, D)
    w.bob()
    coat = w.trunk(D, b, 1235, 1.2)
    lapels(coat, b, "cloth_top_rib", 830)
    w.collar(D, b, "scarf", 26, 18, 662, 80)
    w.cuffs(D, b, "cloth_top_rib", 13)
    w.trousers(D, b)
    w.shoes(D)
    buttons(coat, b, [(0, 880), (0, 962), (0, 1044)], 21, "button")
    for s in (1, -1):
        w.flat(onto(coat), D, [(52 * s, 1090), (120 * s, 1084), (122 * s, 1164), (56 * s, 1172)], "cloth_top_rib", b, 9.0, only=("pelvis", "spine_01"))
    w.glasses(D, EYE)
    rib = lambda a, i: 1 + 0.012 * np.sin(a * 60)  # noqa: E731
    w.lathe(D, [(1.0, 316, 0), (1.05, 312, 0), (1.07, 290, 0), (1.06, 268, 0), (1.03, 262, 0)], "beanie_rib", n=128, wave=rib, tilt=-16, caps=(False, False))
    w.lathe(D, [(1.02, 272, 0), (1.04, 246, 0), (1.01, 200, 0), (0.9, 156, 0), (0.7, 126, 0), (0.4, 108, 0), (0.05, 102, 0)], "beanie", tilt=-16)
    rnd = np.random.default_rng(1)
    pom = []
    for _ in range(150):
        n = rnd.normal(size=3)
        n /= np.linalg.norm(n)
        c = np.array([0, 78, -10.0])
        path = [D.p(*(c + n * [1, -1, 1] * r)) for r in (8, 24, 40, 47)]
        pom.append(loft("Hat", clump(path, [5 * PX, 8 * PX, 7 * PX, 1.5 * PX], [5 * PX, 8 * PX, 7 * PX, 1.5 * PX], [np.cross(n, [0.3, 0.5, 0.8])] * 4, 3), (True, True)))
    w.paint_as(join("Hat", pom), "pompom")


def flat_cap():
    lean = lambda a, i: 1 + 0.10 * np.clip(np.sin(a), 0, 1) * (1 if 1 < i < 6 else 0)  # noqa: E731
    w.lathe(D, [(1.0, 312, 0), (1.03, 306, 0), (1.05, 290, 0), (1.12, 262, 4), (1.13, 238, 6), (1.06, 206, 6), (0.86, 174, 2), (0.45, 153, -2), (0.04, 149, -4)], "hat", wave=lean, tilt=2)
    w.peak(D, 306, "hat", 62, 0.6, 16, mid=2)
    w.paint_as(tube("Hat", [D.p(0, y, -14) for y in (156, 150, 144, 141)], [(15, 15), (15, 15), (10, 10), (2, 2)], 16, 2.0), "hat")


def dress_clock_maker(b):
    w.hair_size(182, 214, 200, 214)
    w.under_cap(b, D)
    w.short_hair(False)
    w.beard(D, b, 84)
    shirt = w.trunk(D, b, 1062, belly=ME["belly"])
    w.collar(D, b, "cloth_top_rib", 18, 9)
    w.cuffs(D, b, "cloth_top_rib", 14)
    w.vest(D, b, shirt, ME["belly"])
    w.trousers(D, b, belly=ME["belly"])
    w.shoes(D)
    w.glasses(D, EYE)
    flat_cap()


def dress_man(b):
    w.hair_size(182, 214, 200, 214)
    w.under_cap(b, D)
    w.short_hair(False)
    w.beard(D, b, moustache=True, full=False)
    coat = w.trunk(D, b, 1175, 1.08)
    at = onto(coat)
    w.flat(at, D, [(-46, 704), (46, 704), (30, 760), (2, 846), (-2, 846), (-30, 760)], "shirt_front", b, 4.0)
    w.flat(at, D, [(-13, 712), (13, 712), (9, 732), (17, 800), (0, 834), (-17, 800), (-9, 732)], "tie", b, 9.0)
    lapels(coat, b, "cloth_top_rib", 862)
    w.collar(D, b, "shirt_front", 15, 8)
    w.trousers(D, b)
    w.shoes(D)
    buttons(coat, b, [(0, 890), (0, 960)], 11, "button")
    for s in (1, -1):
        w.flat(onto(coat), D, [(56 * s, 1030), (122 * s, 1022), (122 * s, 1048), (56 * s, 1056)], "cloth_top_rib", b, 9.0)
    flat_cap()


def dress_woman(b):
    w.hair_size(200, 216, 200, 214)
    w.under_cap(b, D)
    w.bob()
    coat = w.trunk(D, b, 1270, 1.4)
    lapels(coat, b, "cloth_top_rib", 850, 82)
    w.collar(D, b, "scarf", 24, 17, 662, 80)
    w.cuffs(D, b, "cloth_top_rib", 14)
    w.belt(D, b, 962, 1.0, "cloth_top_rib", 15, 7, 6)
    w.trousers(D, b, wide=0.86)
    w.shoes(D, 60, "boot")
    buttons(coat, b, [(x, y) for x in (30, -30) for y in (884, 1016, 1080)], 13, "button")
    wave = lambda a, i: 1 + (0.03 * np.sin(a * 2 + 0.8) if i < 3 else 0)  # noqa: E731
    w.lathe(D, [(1.42, 318, 0), (1.43, 312, 0), (1.24, 300, 0), (1.04, 290, 0), (1.03, 270, 0), (1.02, 222, 0), (0.94, 172, 0), (0.74, 146, 0), (0.38, 134, 0), (0.03, 132, 0)], "hat", wave=wave, tilt=-20)
    w.lathe(D, [(1.24, 308, 0), (0.98, 300, 0)], "hat", tilt=-20, caps=(False, False))
    w.lathe(D, [(1.03, 292, 0), (1.06, 288, 0), (1.05, 254, 0), (1.02, 250, 0)], "ribbon", tilt=-20, caps=(False, False))


def dress_king(b):
    """A long red robe with a gold belt, white fur at the sleeves; fur cape and hem are painted on
    (a second shirt over the first let red spots through)."""
    w.hair_size(182, 214, 200, 214)
    w.under_cap(b, D)
    w.short_hair()
    w.beard(D, b, 72)
    w.trunk(D, b, 1000, belly=ME["belly"])
    w.skirt(D, b, 966, 1440, 226, "cloth_legs", 16, 0.045, belly=ME["belly"])
    w.belt(D, b, 976, ME["belly"], "metal", 20)
    w.cuffs(D, b, "fur", 24)
    w.collar(D, b, "fur", 24, 18, 668, 82)
    w.shoes(D)


def build():
    b = body()
    label, z, x = -0.05 - b.src[:, 1], b.src[:, 2], np.abs(b.src[:, 0])
    ear = (label > -0.019) & (label < 0.0135) & (z > 1.208) & (z < 1.262) & (x > 0.0665)
    y = D.ground - b.co[:, 2] / PX
    y = np.where(y <= 690, y, 690 + (y - 690) / D.high)
    arm = sum(b.weights[n] for n in b.weights if n[:-2] in ("upperarm", "lowerarm", "hand") or n[:5] in ("index", "middl", "ring_", "pinky", "thumb"))
    hidden = ((y > 700) & (arm < 0.5) & (y < (1225 if NAME == "girl" else 1500))) | ((arm >= 0.5) & (y < 985)) | (y > 1390) & (arm < 0.5)
    if NAME == "grandma":
        hidden |= ear | ((y > 640) & (arm < 0.5)) | ((np.abs(b.co[:, 0]) / PX > 150) & (y < 690) & (-b.co[:, 1] / PX < 84))
    skin = b.mesh("Body", ~hidden)
    skin.data.materials.append(material("skin", "F3C7A4", 0.55))
    modify(skin, "SUBSURF", levels=1, render_levels=1)
    e = ME["eye"]
    eyes(D, EYE, size=(42 if e == 1 else 37) * (0.35 + 0.65 * e), pupil=(23 if e == 1 else 17) * (0.35 + 0.65 * e))
    brows_and_lashes(D, EYE, b, (347 if e == 1 else 351) + 28 * (1 - e), rim=47.5 * (0.25 + 0.75 * e), bold=ME["brow"], lash_wide=ME["lash"], lash_from=168 if e == 1 else 150, lash_high=build_boy.LID + 0.02 if e == 1 else e * 0.84 / (0.25 + 0.75 * e) * 1.03)
    globals()["dress_" + NAME](b)
    character_face.follow(skin)
    character_face.mouth(D, b, SEAM, 63)
    return b


# --- paint --------------------------------------------------------------------------------------

CLOTHES = {
    "postman": {"cloth_top": ("wool", "24407E"), "cloth_legs": ("wool", "1B2C56"), "trim": ("wool", "C0272C"), "hat": ("wool", "C0272C"), "peak": ("shine", "16161C")},
    "grandma": {"skirt": ("plakhta", "A3202A"), "sash": ("weave", "2F6A3A"), "scarf": ("roses", "2350A4"), "leather": ("shine", "3A1F14")},
    "girl": {"skirt": ("ribbons", "B8242E"), "sash": ("weave", "B8242E"), "boot": ("shine", "A8242A"), "ribbon": ("silk", "D22A34"), "ribbon_blue": ("silk", "2E6FD0")},
    "farmer": {"cloth_top": ("tartan", "BC2E2A"), "cloth_top_rib": ("wool", "BC2E2A"), "cloth_legs": ("jeans", "35588F"), "boot": ("shine", "5A3A20"), "straw": ("straw", "E0B45A"), "ribbon": ("silk", "B8242E")},
    "baker": {"cloth_top": ("wool", "F1EDE4"), "cloth_top_rib": ("wool", "E9E3D6"), "cloth_legs": ("wool", "5C6E86"), "apron": ("stripes", "D9764A"), "hat": ("wool", "F7F4EE"), "button": ("shine", "D9764A")},
    "toy_maker": {"cloth_top": ("wool", "6B45A6"), "cloth_top_rib": ("wool", "7E58BA"), "cloth_legs": ("wool", "2C3252"), "scarf": ("rings", "2E9A8C"), "button": ("shine", "F5B81E"), "beanie": ("rings", "D83A30"), "beanie_rib": ("knit", "F2B62A"), "pompom": ("knit", "F2B62A")},
    "clock_maker": {"cloth_top": ("shirt", "EFE9DA"), "cloth_top_rib": ("wool", "F1ECDF"), "vest": ("tweed", "7A4A26"), "cloth_legs": ("wool", "35333E"), "hat": ("tweed", "4A586E"), "button": ("shine", "C79A3E")},
    "man": {"cloth_top": ("tweed", "3F6B46"), "cloth_top_rib": ("tweed", "35593B"), "cloth_legs": ("wool", "474654"), "shirt_front": ("wool", "F2EEE4"), "tie": ("stripes", "A8322E"), "hat": ("tweed", "866644"), "button": ("shine", "4A2E1A")},
    "king": {"cloth_top": ("cape", "B01E2A"), "cloth_legs": ("robe", "B01E2A"), "leather": ("shine", "4A2A5A")},
    "woman": {"cloth_top": ("wool", "2C56A8"), "cloth_top_rib": ("wool", "24488E"), "cloth_legs": ("wool", "2A2A34"), "scarf": ("rings", "E8E2D4"), "hat": ("wool", "F0B41E"), "ribbon": ("silk", "24488E"), "boot": ("shine", "3A1F14"), "button": ("shine", "F0B41E")},
}
COMMON = {
    "leather": ("shine", "33201A"), "leather_bag": ("shine", "8A5226"), "sole": ("shine", "241812"), "metal": ("gold", "D9A93C"), "paper": ("wool", "F4F0E6"),
    "wicker": ("wicker", "B07A3E"), "apple": ("apple", "C4242A"), "coral": ("shine", "C8202A"), "leaf": ("silk", "3F7A32"), "petal_poppy": ("silk", "DE2A22"),
    "petal_blue": ("silk", "2F5FD0"), "petal_daisy": ("silk", "FAF7F0"), "petal_gold": ("silk", "F2B01E"), "linen_band": ("cross", "F3EDE0"), "fur": ("ermine", "F6F2EA"),
}


def cloth(tx, q, kind, colour):
    p, x, y, f = tx.p[q], tx.x[q], tx.y[q], tx.f[q]
    c0 = paint.rgb(colour)
    around = np.arctan2(x, f - 4) * 150
    limb = np.abs(x) > 150 + 20 * (y > 1000)
    along = np.where(limb & (y < 1040), np.abs(x) * 0.62 + (y - 700) * 0.78, y)
    turn = np.where(limb & (y < 1040), f * 1.3, around)
    weave = np.sin(p[:, 0] * 1.9 + p[:, 1] * 1.9) * np.sin(p[:, 2] * 1.9 + p[:, 1] * 0.7)
    big, fine = paint.cloud(p / 45, 4), paint.noise(p / 2.1, 6)
    c = c0 * (1 + 0.09 * big + 0.05 * fine + 0.04 * weave)[:, None]
    high, rough = 0.5 * weave + 0.45 * fine, 0.86
    if kind == "tweed":
        fleck = paint.noise(p / 1.6, 11)
        bone = np.sin((np.abs((turn % 22) - 11) + along) * 1.25)
        c = c0 * (1 + 0.13 * bone + 0.08 * big)[:, None]
        c = paint.mix(c, paint.rgb("E8D9B8"), 0.28 * smooth(0.45, 0.8, fleck))
        high = 0.7 * bone + 0.5 * fine
    elif kind == "tartan":
        u, v = turn % 62, along % 62
        dark = 0.5 * ((u < 30).astype(float) + (v < 30))
        c = paint.mix(c0, paint.rgb("451016"), 0.75 * dark)
        for a, hue in ((u, "F2E3C4"), (v, "F2E3C4")):
            c = paint.mix(c, paint.rgb(hue), 0.65 * (np.abs(a - 46) < 2.4))
        c = c * (1 + 0.06 * big + 0.05 * weave)[:, None]
    elif kind == "plakhta":
        u, v = turn % 48, y % 44
        c = np.repeat(c0[None], len(q), 0)
        cell = (np.floor(turn / 48) + np.floor(y / 44)).astype(int) % 2 == 0
        dia = np.abs(u - 24) / 20 + np.abs(v - 22) / 18
        c[cell & (dia < 1)] = paint.rgb("D9A43A")
        c[cell & (dia < 0.62)] = paint.rgb("2F6A3A")
        c[cell & (dia < 0.28)] = paint.rgb("F0E2C0")
        c[~cell & (dia < 0.8)] = paint.rgb("6E1420")
        c[~cell & (dia < 0.4)] = paint.rgb("D9A43A")
        c[(u < 2.5) | (v < 2.5)] = paint.rgb("3A1016")
        hem = y > 1372
        c[hem] = paint.rgb("231A2A")
        for at, hue in ((1378, "D9A43A"), (1396, "B8242E"), (1412, "D9A43A")):
            c[np.abs(y - at) < 3.4] = paint.rgb(hue)
        c = c * (1 + 0.06 * big + 0.06 * weave)[:, None]
        high = 0.9 * weave + 0.4 * fine
    elif kind == "ribbons":
        for at, half, hue in ((1262, 5, "F2B01E"), (1244, 7, "2E6FD0"), (1226, 5, "F6F0E3"), (1204, 3, "F2B01E")):
            k = smooth(1.2, -1.2, np.abs(y - at) - half)
            c = paint.mix(c, paint.rgb(hue) * (1 + 0.05 * weave)[:, None], k)
            high = high + 1.2 * k
    elif kind == "stripes":
        u = turn % 26
        c = paint.mix(c, paint.rgb("F6EFE2"), smooth(1, -1, np.abs(u - 13) - 5))
    elif kind == "rings":
        a = (y + 0.25 * f) if y.mean() < 400 else np.arctan2(x, f + 13) * 80
        k = smooth(1.0, -1.0, np.abs(a % 44 - 22) - 11)
        c = paint.mix(c, paint.rgb("F2C23A") if NAME == "toy_maker" else paint.rgb("C8423A"), k)
        rib = np.cos(np.arctan2(x, f + 13) * 60)
        c = c * (1 + 0.10 * rib)[:, None]
        high = 1.4 * rib
    elif kind == "knit":
        rib = np.sin(p[:, 0] * 1.4) * np.sin(p[:, 2] * 1.4 + p[:, 1])
        c = c * (1 + 0.08 * rib)[:, None]
        high = 1.2 * rib + 0.5 * fine
    elif kind in ("ermine", "robe", "cape"):
        # White fur with the little black tail tips of a king's robe; on the robe only its hem, on the top a round cape.
        hair = paint.noise(p / np.array([1.4, 1.4, 4.0]), 9)
        if kind == "cape":
            along = np.hypot(x, (y - 640) * 1.05)
            turn = np.arctan2(x, y - 600) * 170
        row = np.floor(along / 34)
        u, v = (turn + 21 * (row % 2)) % 42 - 21, along % 34 - 17
        tip = smooth(1.4, -1.4, np.abs(u) - 4.2 * np.clip((v + 11) / 18, 0, 1)) * (v > -11) * (v < 8)
        fur = paint.mix(paint.rgb("F6F2EA") * (1 + 0.10 * hair)[:, None], paint.rgb("231C1E"), tip)
        k = {"ermine": np.ones(len(q)), "robe": smooth(1372, 1376, y), "cape": smooth(196, 192, along)}[kind]
        edge = np.abs(along - 200) - 5 if kind == "cape" else np.abs(y - 1362) - 6
        c = paint.mix(c, paint.rgb("D9A93C") * (1 + 0.1 * weave)[:, None], smooth(1.5, -1.5, edge) * (kind != "ermine"))
        c = paint.mix(c, fur, k)
        high, rough = high * (1 - k) + 1.6 * hair * k, 0.92
    elif kind == "shirt":
        c = paint.mix(c, paint.rgb("8FA6C8"), 0.55 * smooth(1, -1, np.abs(turn % 22 - 11) - 1.6))
    elif kind == "weave":
        u = np.floor(turn / 5) * 5 + 2.5
        k = np.abs((u + 16) % 32 - 16)
        c[k + np.abs(y - y.mean()) * 1.1 < 14] = paint.rgb("F2C23A")
        c[k + np.abs(y - y.mean()) * 1.1 < 6] = paint.rgb("F6EFE2")
        high = 1.0 * np.sin(turn * 1.3)
    elif kind == "roses":
        c, high = roses(tx, q, c)
        high = high + 0.35 * fine
        rough = 0.75
    elif kind == "straw":
        r = np.hypot(x, f + 14)
        a = np.arctan2(x, f + 14)
        flat_ = tx.n[q][:, 2] > 0.6
        lane = np.where(flat_, r, y * 1.2) / 9.0
        plait = np.sin(a * np.maximum(r, 60) * 0.42 + np.pi * np.floor(lane)) * np.sin(np.pi * (lane % 1))
        straw = paint.noise(np.stack([a * r * 0.05, lane * 3, lane * 0], 1), 3)
        c = paint.mix(paint.rgb("A8742E"), paint.rgb("F2D48A"), np.clip(0.55 + 0.35 * plait + 0.25 * straw + 0.15 * big, 0, 1))
        high, rough = 1.8 * plait, 0.7
    elif kind == "wicker":
        a = tx.u[q] * 2 * math.pi
        rows = np.sin(a * 20 + np.pi * np.floor(p[:, 2] / 9)) * np.abs(np.sin(np.pi * p[:, 2] / 9))
        c = paint.mix(paint.rgb("6A4018"), paint.rgb("D9A562"), np.clip(0.55 + 0.45 * rows + 0.15 * fine, 0, 1))
        high, rough = 3.0 * rows, 0.7
    elif kind == "apple":
        v, a = tx.v[q], tx.u[q] * 2 * math.pi
        c = paint.mix(paint.rgb("B81C22"), paint.rgb("E8B43A"), np.clip(0.75 * smooth(0.3, 0.02, v) + 0.25 * paint.noise(np.stack([np.cos(a) * 9, np.sin(a) * 9, v], 1), 2), 0, 1))
        c = paint.mix(c, paint.rgb("5A3A1A"), smooth(0.05, 0.015, v))
        high, rough = 0 * high, 0.25
    elif kind in ("shine", "gold", "silk"):
        c = c0 * (1 + 0.10 * big + 0.03 * fine)[:, None]
        rough = {"shine": 0.36, "gold": 0.26, "silk": 0.6}[kind]
        high = 0.25 * fine if kind != "gold" else 0 * fine
        if kind == "silk":
            c = c * (0.86 + 0.28 * np.clip(tx.rnd[q], 0, 1))[:, None]
    elif kind == "jeans":
        # The boy's shorts, their hem moved down to the shoes.
        tx.y[q] = np.where(y > 1180, 1180 + (y - 1180) * 0.27, y)
        paint.denim(tx, q)
        tx.y[q] = y
        return
    tx.colour[q], tx.high[q], tx.rough[q] = np.clip(c, 0, 1), high, rough


def roses(tx, q, c):
    """Red and white roses with leaves, scattered over the scarf, bigger towards the edge."""
    x, y, f = tx.x[q], tx.y[q], tx.f[q]
    d = np.stack([x, 400 - y, f + 14], 1)
    d /= np.linalg.norm(d, axis=1)[:, None]
    raised = np.zeros(len(q))
    n = 78
    for i in range(n):
        k = 1 - 2 * (i + 0.5) / n
        a = i * 2.39996
        m = np.array([math.sqrt(1 - k * k) * math.cos(a), k, math.sqrt(1 - k * k) * math.sin(a)])
        near = (d @ m > 0.97) & (y < 640)
        if not near.any():
            continue
        e = np.cross(m, [0.2, 1, 0.1])
        e /= np.linalg.norm(e)
        g = np.cross(m, e)
        u, v = d[near] @ e * 225, d[near] @ g * 225
        r, t = np.hypot(u, v), np.arctan2(v, u)
        out = c[near]
        for s in (0.6, 2.4, 4.3):
            lu, lv = u * math.cos(s) + v * math.sin(s), -u * math.sin(s) + v * math.cos(s)
            leaf = smooth(1.2, -1.2, np.abs(lv) - 7 * np.sin(np.clip((lu - 12) / 22, 0, 1) * math.pi))
            out = paint.mix(out, paint.rgb("5DA84A"), leaf * (lu > 12) * (lu < 34))
        size = 19 + 1.8 * np.cos(5 * t)
        rose = smooth(1.2, -1.2, r - size)
        hue = ("D8282E", "F4EEE2", "F0B43A")[i % 3]
        swirl = 0.5 + 0.5 * np.sin(r * 0.9 + 2 * t)
        out = paint.mix(out, paint.rgb(hue) * (0.72 + 0.3 * swirl)[:, None], rose)
        out = paint.mix(out, paint.rgb("7A1418" if i % 3 != 2 else "9A5A14"), smooth(1, -1, r - 4))
        c[near] = out
        raised[near] += 0.6 * rose
    return c, raised


def embroidered(tx, q, band):
    """White linen with red and black cross stitch: down the front, on the shoulders and sleeves."""
    p, x, y, f = tx.p[q], tx.x[q], tx.y[q], tx.f[q]
    cloth(tx, q, "wool", "F3EDE0")
    if band:
        a = np.arctan2(x, f + 10) * 80
        paint.diamonds(tx, q, a, (y - 684) if y.mean() < 750 else (np.abs(x) * 0.5 + y * 0.86 - 984) * 1.4, 9, np.ones(len(q), bool), 20)
        return
    ax = np.abs(x)
    sleeve = ax > 122 + np.clip(y - 740, 0, 60) * 0.5
    along = (ax - 106) * 0.55 + (y - 736) * 0.83
    turn = np.arctan2(f + 4, (ax - 150) * 0.83 - (y - 800) * 0.55) * 60
    front = ~sleeve & (f > 20)
    paint.diamonds(tx, q, y, x, 26, front, 44)
    paint.line(tx, q, y, ax - 33, front, paint.INK)
    paint.diamonds(tx, q, turn, along - 62, 24, sleeve, 34)
    paint.line(tx, q, turn, along - 32, sleeve, paint.INK)
    paint.line(tx, q, turn, along - 92, sleeve, paint.INK)
    paint.line(tx, q, turn, along - 104, sleeve, paint.RED)
    for at in (150, 178, 206, 234):
        dot = np.abs((turn + at) % 30 - 15) + np.abs(along - at) < 7
        paint.stitched(tx, q, sleeve & dot, paint.RED, turn, along)


def wrinkles(tx, q):
    """Laugh lines beside the eyes and mouth, two on the forehead."""
    x, y, f = np.abs(tx.x[q]), tx.y[q], tx.f[q]
    s = np.zeros(len(q))
    for a, b, wide, bend, k in (((62, 508), (88, 578), 2.6, -9, 1.0), ((152, 428), (182, 414), 1.7, 2, 0.8), ((152, 436), (184, 438), 1.7, 0, 0.8), ((150, 446), (178, 460), 1.7, -2, 0.8),
                                ((58, 484), (118, 488), 1.8, 8, 0.7), ((0, 322), (76, 326), 1.7, -5, 0.6), ((0, 340), (54, 343), 1.6, -4, 0.5)):
        s = np.maximum(s, k * paint.stroke(x, y, a, b, wide, wide * 0.7, bend) * (f > 20))
    s = s * ME["old"]
    tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("B0654C"), 0.42 * s)
    tx.high[q] -= 2.0 * s


def colours(tx, parts):
    tx.place(D.ground)
    D.back(tx)
    dark, mid, light = ME["hair"]
    for k, part in enumerate(parts):
        q = np.where(tx.id == k + 1)[0]
        if not len(q):
            continue
        if part == "skin":
            paint.skin(tx, q, ME["skin"], *((1.0, 1.0, build_boy.LID) if ME["high"] <= 1.2 else (0.62 if ME["lash"] > 1 or NAME == "grandma" else 0.42, ME["eye"])))
            if "lash" in PEOPLE[NAME]:
                lips = np.linalg.norm(tx.colour[q] - paint.rgb("C9605A"), axis=1)
                k = smooth(0.32, 0.08, lips) * (np.abs(tx.x[q]) < 64) * (tx.y[q] > 536) * (tx.y[q] < 576) * (tx.f[q] > 120)
                tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("C93A48"), 0.55 * k)
            if ME["old"]:
                wrinkles(tx, q)
        elif part in ("hair", "beard"):
            paint.strands(tx, q, dark, mid, light, 0.5)
        elif part == "hair_cap":
            paint.plain(tx, q, dark, 0.6, 0.25, 0.8)
        elif part == "brow":
            paint.strands(tx, q, dark, mid, mid, 0.6)
        elif part == "lash":
            paint.strands(tx, q, "2A150B", "3A2012", "4A2A18", 0.6)
        elif part in ("iris", "pupil", "eye_white"):
            paint.eye(tx, q, *ME["iris"], part, (EYE[0] - 3, EYE[1]), 0.35 + 0.65 * ME["eye"])
        elif part == "linen":
            embroidered(tx, q, False)
        elif part == "linen_band":
            embroidered(tx, q, True)
        elif part != "mouth":
            cloth(tx, q, *(CLOTHES[NAME].get(part) or COMMON[part]))


BUDGET = {"skin": 7000, "hair": 4500, "beard": 1800, "iris": 700, "pupil": 360, "eye_white": 900, "cloth_top": 3600, "linen": 3600, "cloth_legs": 2200, "skirt": 2200, "leaf": 900, "vest": 2000, "apron": 1600, "cloth_top_rib": 2600, "metal": 1700, "linen_band": 900, "petal_poppy": 1300, "petal_blue": 1500, "petal_daisy": 1500, "petal_gold": 500, "pompom": 1500, "sole": 500, "leather": 900, "boot": 1100, "fur": 4200}

if __name__ == "__main__":
    from character_shots import shoot

    args = sys.argv[sys.argv.index("--") + 1 :]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup(args[0])
    b = build()
    high = D.ground - 190
    character_shots = sys.modules["character_shots"]
    if ME["high"] > 1.2:
        middle = (D.ground + 60) / 2
        for view in ("front", "side", "back", "three"):
            way, _, _ = character_shots.VIEWS[view]
            character_shots.VIEWS[view] = (way, (0, middle, 0), D.ground + 160)
    character_shots.VIEWS["face"] = ((0, -1, 0), (0, 400, 0), 760)
    character_shots.VIEWS["face3"] = ((-0.75, -1, 0.05), (0, 400, 0), 760)
    if len(args) == 2:
        shoot(args[1], ["front", "side", "back", "three", "face", "face3"], size=1000, ground=D.ground)
    else:
        paint.SIZE, paint.COLOUR_EXT = 1024, "jpg"
        character_finish.CLOSE = False
        character_finish.CLOTH = ("cloth_top", "cloth_legs", "vest", "apron")
        character_rig.MOVES = ("idle", "walk", "wave")
        character_rig.GROWN = (0.82, 0.034 * D.wide / 1.36, 0.016) if ME["high"] > 1.2 else None
        grow = D.high * 0.94
        character_rig.STEP, character_rig.STAND, character_rig.WALK = 0.31 * grow, 0.58, 30 if grow > 1.2 else 26
        character_rig.BOB, character_rig.LIFT, character_rig.ARMS = (-0.03 * grow, 0.008 * grow, -1), 0.06 * grow, (20, 18)
        character_finish.run(NAME, b, D, colours, 700, args[1], args[2:], SEAM, BUDGET, 0.32)
