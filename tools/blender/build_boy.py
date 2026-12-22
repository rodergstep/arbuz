"""The boy, from build/art/characters/brief.md (drawing: boy_front.svg)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import character_face  # noqa: E402
from character_kit import *  # noqa: E402,F403

D = Draw(1520)
EYE = (94, 431, 113, 61)
LID = 0.8  # how high the upper lid stands over the middle of the eye, against wide open


def lid(x, y):
    """A spot on the rim of the eye opening, just over the eyeball."""
    ex, ey, ef, r = EYE
    return (x, y, ef + math.sqrt(max(0, r * r - (x - ex) ** 2 - (y - ey) ** 2)) + 3)


# x, z on the base (metres); side label or None (found on the surface); where it goes (x, y, f).
FACE = [
    (0, 1.357, -0.005, (0, 190, -15)), (0, 1.333, None, (0, 232, 105)), (0, 1.29, None, (0, 315, 176)),
    (0, 1.265, None, (0, 372, 187)), (0, 1.251, None, (0, 430, 183)), (0, 1.235, None, (0, 463, 197)),
    (0, 1.222, None, (0, 486, 209)), (0, 1.2105, 0.1, (0, 507, 194)), (0, 1.197, None, (0, 541, 192)),
    (0, 1.1905, 0.093, (0, 555, 186)), (0, 1.186, None, (0, 570, 189)), (0, 1.179, None, (0, 584, 180)),
    (0, 1.168, None, (0, 610, 170)), (0, 1.158, 0.075, (0, 635, 128)), (0, 1.152, 0.042, (0, 640, 45)),
    (0, 1.29, -0.089, (0, 370, -212)), (0, 1.335, -0.065, (0, 245, -150)), (0, 1.245, -0.082, (0, 500, -180)),
    (0, 1.212, -0.055, (0, 590, -100)), (0, 1.17, -0.056, (0, 650, -72)), (0, 1.135, 0.028, (0, 690, 48)),
    (0.0155, 1.2495, None, lid(45, 436)), (0.0405, 1.2505, None, lid(136, 426)),
    (0.029, 1.2585, None, lid(94, 395)), (0.029, 1.2458, None, lid(95, 475)),
    (0.02, 1.2565, None, lid(64, 405)), (0.0375, 1.2565, None, lid(125, 404)),
    (0.021, 1.2465, None, lid(66, 466)), (0.037, 1.247, None, lid(125, 464)),
    (0.03, 1.272, None, (98, 342, 176)), (0.052, 1.268, None, (160, 352, 122)), (0.047, 1.25, None, (160, 428, 124)), (0.028, 1.205, None, (80, 531, 177)),
    (0.03, 1.236, None, (96, 502, 165)), (0.04, 1.215, None, (118, 538, 160)),
    (0.055, 1.235, None, (172, 478, 104)), (0.015, 1.219, None, (25, 491, 188)),
    (0.008, 1.198, None, (21, 540, 190)), (0.0205, 1.189, None, (66, 535, 166)),
    (0.01, 1.184, None, (29, 565, 184)), (0.02, 1.166, None, (66, 617, 146)),
    (0.044, 1.18, None, (142, 582, 84)), (0.071, 1.28, 0.0, (204, 390, -12)),
    (0.0705, 1.303, 0.0, (199, 332, -15)), (0.06, 1.331, 0.0, (170, 266, -15)),
    (0.036, 1.349, 0.0, (100, 207, -15)), (0.063, 1.208, 0.012, (186, 522, -12)),
    (0.05, 1.185, 0.02, (152, 576, 0)), (0.03, 1.153, 0.03, (88, 618, 40)), (0.05, 1.29, -0.065, (140, 385, -152)),
    (0.055, 1.318, 0.06, (150, 275, 88)), (0.05, 1.23, -0.05, (140, 520, -120)),
    (0.046, 1.165, 0.0, (40, 648, -12)), (0.05, 1.145, -0.01, (46, 676, -14)),
    (0.069, 1.236, 0.014, (199, 446, -2)), (0.078, 1.258, -0.004, (226, 394, -26)), (0.0815, 1.254, -0.012, (242, 404, -42)),
    (0.0825, 1.245, -0.013, (244, 428, -42)), (0.08, 1.225, -0.004, (232, 474, -32)),
    (0.076, 1.2115, 0.003, (206, 503, -14)),
]
ARM = [(102, 735, -4), (190, 880, -6), (274, 1022, 10)]
LEG = [(66, 1110, -4), (65, 1262, 2), (63, 1430, -8)]
JOINTS = {
    "pelvis": ((0, 1100, 0), (0, 1035, 0), 1.0), "spine_01": ((0, 1035, 0), (0, 970, 0), 1.0),
    "spine_02": ((0, 970, 0), (0, 900, 0), 1.0), "spine_03": ((0, 900, 0), (0, 760, -10), 1.0),
    "neck_01": ((0, 700, -10), (0, 632, -12), 1.0), "head": ((0, 632, -12), (0, 230, -12), 2.4),
    "clavicle": ((16, 715, -4), ARM[0], 0.9), "upperarm": (ARM[0], ARM[1], 1.0),
    "lowerarm": (ARM[1], ARM[2], 1.0), "hand": (ARM[2], (338, 1150, 40), 1.62),
    "thigh": (LEG[0], LEG[1], 0.9), "calf": (LEG[1], LEG[2], 0.9),
    "foot": (LEG[2], (72, 1500, 85), 1.0), "ball": ((72, 1500, 85), (74, 1503, 140), 1.0),
}


TORSO = [(690, 54, 42, -60), (715, 98, 58, -78), (760, 118, 82, -94), (850, 124, 96, -96),
         (950, 124, 104, -88), (1050, 130, 104, -96), (1110, 130, 96, -104)]
SHIRT = [(656, 40, 34, -52), (670, 72, 58, -78), (682, 104, 72, -92), (700, 122, 84, -100), (720, 130, 93, -106), (780, 137, 106, -110), (840, 131, 112, -108),
         (930, 131, 116, -105), (985, 142, 118, -105), (1030, 147, 118, -110), (1080, 153, 118, -118), (1130, 154, 116, -120)]
SHORTS = [(1010, 134, 104, -108), (1080, 146, 106, -114), (1130, 146, 104, -116), (1180, 146, 100, -112)]
HAIR = (np.array([0, 366, -14.0]), (220, 226, 202, 222))  # middle; half width, up, front, back


def body():
    b = Body(D, JOINTS, FACE, curl=0.42)
    b.torso(TORSO)
    b.limb(["upperarm", "lowerarm"], ARM, [(0, 48, 46), (0.25, 46, 45), (0.5, 43, 42), (0.7, 41, 39), (1, 34, 32)])
    b.limb(["thigh", "calf"], LEG, [(0, 62, 70), (0.25, 58, 62), (0.48, 47, 48), (0.62, 46, 50), (0.85, 43, 43), (1, 40, 42)])
    # Even out where the pieces meet, and give the hands soft, short, round fingers.
    face = smooth(1.17, 1.20, b.src[:, 2])
    hand = sum(b.weights[n] for n in b.weights if n[:-2] in ("hand",) or n[:4] in ("inde", "midd", "ring", "pink", "thum"))
    b.co = relax(b.co, b.base.faces, (1 - face) * (1 - hand), 6, 0.62)
    leg = b.weights['thigh_l'] + b.weights['thigh_r'] + b.weights['calf_l'] + b.weights['calf_r']
    b.co = relax(b.co, b.base.faces, leg, 40, 0.6)
    x, y, f = np.abs(b.co[:, 0]) / PX, 1520 - b.co[:, 2] / PX, -b.co[:, 1] / PX
    rim = np.sqrt(((x - 94) / 62) ** 2 + ((y - 431) / np.where(y < 431, 60 * LID, 60)) ** 2)
    calm = smooth(0.8, 0.98, rim) * (f > -20) * (x < 190) * (x > 34) * (1 - smooth(520, 535, y) * (x < 85)) * face
    b.co = relax(b.co, b.base.faces, calm, 60, 0.62)
    front = face * (f > 20)
    b.co = swell(b.co, _normals(b.co, b.base.faces), D, [(128, 503, 48, 15), (92, 497, 24, 6), (60, 512, 20, 5)], front)
    b.co = relax(b.co, b.base.faces, calm * 0.7, 4)
    low = smooth(0.8, 0.95, rim) * smooth(1.7, 1.3, rim) * (y > 452) * (f > 20)
    b.co = relax(b.co, b.base.faces, low, 14)
    fat = _normals(b.co, b.base.faces) * hand[:, None]
    b.co += fat * 5.0 * PX
    b.co = relax(b.co, b.base.faces, hand * 0.7, 2)
    character_face.learn(b, D, EYE, close=(3.25, 5.7), lip=24, seam=555)
    return b


def _normals(co, faces):
    m = bpy.data.meshes.new("n")
    m.from_pydata(co.tolist(), [], faces)
    out = np.zeros(len(co) * 3)
    m.vertices.foreach_get("normal", out)
    bpy.data.meshes.remove(m)
    return out.reshape(-1, 3)


SHIRT_FOLDS = []
for _s in (1, -1):
    SHIRT_FOLDS += [
        ((128 * _s, 800, 60), (70 * _s, 850, 108), 13, 6), ((134 * _s, 830, 50), (84 * _s, 905, 106), 14, 6),
        ((136 * _s, 850, 20), (112 * _s, 960, 84), 13, 5), ((120 * _s, 960, 84), (66 * _s, 1010, 116), 16, 6),
        ((130 * _s, 1000, 70), (80 * _s, 1052, 114), 15, 6), ((104 * _s, 1096, 96), (92 * _s, 1000, 104), 15, 7),
        ((36 * _s, 1098, 118), (30 * _s, 1020, 118), 17, 5), ((146 * _s, 1096, 20), (138 * _s, 980, 24), 15, 6),
        ((128 * _s, 800, -70), (64 * _s, 870, -106), 14, 6), ((132 * _s, 840, -60), (70 * _s, 940, -104), 15, 6),
        ((112 * _s, 1096, -90), (96 * _s, 990, -96), 16, 7), ((40 * _s, 1096, -118), (34 * _s, 1000, -106), 17, 6),
        ((108 * _s, 742, 48), (160 * _s, 800, 52), 11, 5), ((150 * _s, 846, 48), (190 * _s, 800, 40), 10, 5),
        ((128 * _s, 760, -58), (176 * _s, 830, -58), 11, 5), ((56 * _s, 700, 70), (100 * _s, 760, 92), 14, 3),
    ]
SHORTS_FOLDS = []
for _s in (1, -1):
    SHORTS_FOLDS += [
        ((14 * _s, 1160, 98), (80 * _s, 1128, 104), 12, 6), ((20 * _s, 1180, 90), (100 * _s, 1168, 90), 12, 5),
        ((30 * _s, 1252, 84), (40 * _s, 1200, 88), 12, 5), ((106 * _s, 1252, 72), (112 * _s, 1190, 76), 13, 5),
        ((140 * _s, 1250, 0), (140 * _s, 1180, 0), 13, 5), ((60 * _s, 1190, -100), (120 * _s, 1160, -90), 13, 6),
        ((40 * _s, 1250, -86), (50 * _s, 1200, -92), 13, 5),
    ]


SLEEVE = [(56, 710, -8), (106, 736, -6), (147, 798, -5), (185, 864, -4), (204, 900, -4)]


def shirt(b):
    parts = [rows_tube(D, "trunk", SHIRT)]
    for s in (1, -1):
        path = [D.p(x * s, y, f) for x, y, f in SLEEVE]
        parts.append(tube("sleeve", path, [(44, 54), (55, 60), (59, 62), (62, 63), (63, 64)]))
    ob = melt("Shirt", parts)
    well = tube("well", [D.p(0, 620, -9), D.p(0, 677, -9), D.p(0, 712, -9)], [(70, 64)] * 3, power=2.0)
    for v in well.data.vertices:
        v.co.z -= (-v.co.y / PX + 9) * 0.3 * PX
    carve(ob, well)
    ob.data.materials.clear()
    cut(ob, D.p(0, 1094), (0, 0, -1), lambda v: abs(v.x) < 172 * PX)
    for s in (1, -1):
        cut(ob, D.p(188 * s, 851), (0.47 * s, 0, -0.88), lambda v, s=s: v.x * s > 139.5 * PX and v.z > D.p(0, 930)[2])
    folds(ob, SHIRT_FOLDS, D)
    ob.data.materials.append(material("knit", "F2BE36", 0.85))
    modify(ob, "SOLIDIFY", thickness=5 * PX, offset=0, use_rim=True, use_rim_only=True)
    dress(ob, b)
    # The ribbed collar.
    a = np.linspace(0, 2 * math.pi, 64, endpoint=False)
    line = [D.p(math.cos(t) * 74, 680 + math.sin(t) * 12, -13 + math.sin(t) * 71) for t in a]
    collar = hoop("Collar", line, 11, 9)
    collar.data.materials.append(material("knit_rib", "DFA823", 0.9))
    star(ob, b)
    dress(collar, b, ["spine_03", "neck_01"])
    return ob


def star(shirt_ob, b):
    pts = []
    for i in range(10):
        t = math.radians(-90 + 36 * i)
        far = 91 if i % 2 == 0 else 43
        pts.append(np.array([math.cos(t) * far, 861 + math.sin(t) * far]))
    outline = []
    for i in range(10):  # rounded points
        a, p, c = pts[i - 1], pts[i], pts[(i + 1) % 10]
        cutoff = 0.16 if i % 2 == 0 else 0.06
        q0, q2 = p + (a - p) * cutoff, p + (c - p) * cutoff
        for t in np.linspace(0, 1, 5):
            outline.append((1 - t) ** 2 * q0 + 2 * t * (1 - t) * p + t * t * q2)
    ob = patch("Star", outline, onto(shirt_ob), D)
    ob.data.materials.append(material("star", "2F6FC6", 0.7))
    dress(ob, b, ["spine_01", "spine_02", "spine_03", "pelvis"])


def shorts(b):
    parts = [rows_tube(D, "hips", [(1010, 130, 100, -98), (1060, 140, 106, -106), (1130, 140, 106, -114), (1172, 138, 100, -108), (1190, 134, 92, -100)])]
    for s in (1, -1):
        path = [D.p(72 * s, y, -4) for y in (1120, 1180, 1225, 1262, 1285)]
        parts.append(tube("leg", path, [(58, 86), (65, 90), (67, 89), (63, 86), (52, 80)]))
    ob = melt("Shorts", parts, 5.5, 4)
    cut(ob, D.p(0, 1040), (0, 0, 1))
    cut(ob, D.p(0, 1254), (0, 0, -1))
    folds(ob, SHORTS_FOLDS, D)
    ob.data.materials.append(material("denim", "3E66AE", 0.8))
    modify(ob, "SOLIDIFY", thickness=5 * PX, offset=0, use_rim=True, use_rim_only=True)
    dress(ob, b)
    return ob


def socks_and_shoes():
    out = []
    for s in (1, -1):
        rings = []
        for i, y in enumerate(np.linspace(1372, 1450, 16)):
            half = 46.5 + (2.0 if i < 5 else 0) + math.sin(i * 2.1) * 0.6
            rings.append(ring(D.p(64 * s, y, -8), [PX, 0, 0], [0, -PX, 0], half, half * 1.02, 48, 2.0))
        inner = ring(D.p(64 * s, 1376, -8), [PX, 0, 0], [0, -PX, 0], 43, 43, 48, 2.0)
        sock = loft("Sock", [inner] + rings)
        sock.data.materials.append(material("sock", "E8E8EC", 0.9))
        # The upper: rings along the foot. f, half width, top y, middle x
        rows = [(-84, 20, 1470, 72), (-80, 40, 1432, 72), (-66, 54, 1412, 73), (-40, 60, 1405, 75), (0, 63, 1405, 78),
                (32, 66, 1412, 81), (62, 70, 1428, 84), (95, 74, 1446, 86), (130, 71, 1455, 86), (152, 60, 1461, 85),
                (168, 44, 1469, 84), (177, 22, 1480, 83)]
        rings = []
        for f, half, top, mid in rows:
            a = np.linspace(0, 2 * math.pi, 40, endpoint=False)
            c, q = np.cos(a), np.sin(a)
            x = np.sign(c) * np.abs(c) ** 0.8 * half
            y = np.where(q > 0, 1492 - (1492 - top) * np.abs(q) ** 0.85, 1492 + 6 * np.abs(q))
            rings.append(np.array([D.p((mid + xi * (1 - 0.08 * float(smooth(1474, 1488, yi)))) * s, yi, f) for xi, yi in zip(x, y)]))
        upper = loft("Shoe", rings, (True, True))
        upper.data.materials.append(material("canvas", "C8322E", 0.75))
        a = np.linspace(0, 2 * math.pi, 56, endpoint=False)
        c, q = np.cos(a), np.sin(a)
        mid_f, half_f = 50, 140
        f = mid_f + np.sign(q) * np.abs(q) ** 0.85 * half_f
        wide = 68 + 10 * smooth(-40, 90, f)
        x = 78 + 7 * smooth(-60, 90, f) + np.sign(c) * np.abs(c) ** 0.72 * wide
        rings = []
        for y, grow in ((1520, 0.955), (1518, 0.985), (1512, 1.0), (1494, 1.0), (1488, 0.985), (1486, 0.93)):
            rings.append(np.array([D.p((84 + (xi - 84) * grow) * s, y, mid_f + (fi - mid_f) * grow) for xi, fi in zip(x, f)]))
        sole = loft("Sole", rings, (True, True))
        sole.data.materials.append(material("rubber", "DEDCD4", 0.6))
        at = onto(upper)
        for y0, half in ((26, 30), (50, 31), (74, 30)):
            pts = []
            for t in np.linspace(-1, 1, 13):
                start = D.p((82 + t * half) * s, 1360, y0 + 5 * t)
                p, _ = at(D, 0, 0, 2.2, (0, 0, -1), start)
                pts.append(p)
            pts[0], pts[-1] = pts[0] - [0, 0, 3 * PX], pts[-1] - [0, 0, 3 * PX]
            lace = cord("Lace", pts, 4.2)
            lace.data.materials.append(material("lace", "F4F2EE", 0.8))
            out.append(lace)
        out += [sock, upper, sole]
    return out


def hair_spot(d, lift=1.0):
    """A point on the hair's shape in direction d (x, up, forward), drawing units, and its normal."""
    c, (hw, up, front, back) = HAIR
    size = np.array([hw, up if d[1] > 0 else 232, front if d[2] > 0 else back])
    r = lift / math.sqrt(((d / size) ** 2).sum())
    p = d * r
    n = p / size**2
    n /= np.linalg.norm(n)
    return D.p(c[0] + p[0], c[1] - p[1], c[2] + p[2]), np.array([n[0], -n[2], n[1]])


def towards(x, y, f=None):
    """Direction from the hair's middle to a drawing spot on its front (or back) surface."""
    c, (hw, up, front, back) = HAIR
    u, v = x - c[0], c[1] - y
    if f is None:
        f = front * math.sqrt(max(0.02, 1 - (u / hw) ** 2 - (v / (up if v > 0 else 232)) ** 2))
    d = np.array([u, v, f], float)
    return d / np.linalg.norm(d)


WHORL = towards(14, 130, -40)


def lock(end, width, lift=1.0, thick=20, bend=0.0, start=0.0, steps=16, tip=1.0):
    a = WHORL
    ang = math.acos(np.clip(a @ end, -1, 1))
    side = np.cross(a, end)
    side /= np.linalg.norm(side) + 1e-9
    path, normals, widths, deep = [], [], [], []
    for i in range(steps):
        t = start + (1 - start) * i / (steps - 1)
        d = (math.sin((1 - t) * ang) * a + math.sin(t * ang) * end) / math.sin(ang)
        d = d + side * bend * math.sin(t * math.pi)
        d /= np.linalg.norm(d)
        u = i / (steps - 1)
        p, n = hair_spot(d, lift + 0.035 * math.sin(u * math.pi) * tip)
        path.append(p)
        normals.append(n)
        full = min(1.0, 0.35 + u * 1.6) * (1 - max(0, (u - 0.62) / 0.38) ** 1.7)
        widths.append(max(0.6, width * full) * PX)
        deep.append(max(0.5, thick * (1 - 0.96 * max(0, (u - 0.55) / 0.45) ** 1.4)) * PX)
    return loft("Lock", clump(path, widths, deep, normals), (True, True))


def hair(b):
    rnd = np.random.default_rng(5)
    ends = []
    # Fringe: the drawing's points; then the sides with the two long points before the ears; then the back.
    for x, y, w in ((-132, 334, 56), (-54, 328, 58), (40, 325, 60), (118, 329, 56), (-172, 345, 40), (172, 335, 42), (-94, 312, 44), (-8, 304, 44), (80, 306, 44)):
        ends.append((towards(x, y), w, 1.0, 22))
    for s in (1, -1):
        ends.append((towards(204 * s, 432, 62), 40, 0.985, 20))
        ends.append((towards(214 * s, 372, 30), 48, 1.0, 22))
        ends.append((towards(224 * s, 392, -30), 46, 1.0, 22))
        ends.append((towards(212 * s, 452, -78), 46, 0.995, 22))
        ends.append((towards(190 * s, 498, -120), 46, 0.995, 22))
        ends.append((towards(146 * s, 535, -160), 48, 0.995, 22))
        ends.append((towards(96 * s, 556, -185), 48, 0.995, 22))
        ends.append((towards(40 * s, 566, -200), 46, 0.995, 22))
        for x, y, f in ((215, 330, -60), (196, 400, -130), (150, 450, -170), (90, 480, -190), (30, 490, -200)):
            ends.append((towards(x * s, y, f), 56, 1.02, 20))
    obs = []
    for i, (e, w, lift, thick) in enumerate(ends):
        lift += (0.014, -0.012, 0.0)[i % 3]
        obs.append(lock(e, w, lift, thick, bend=rnd.uniform(-0.12, 0.12)))
    # Two soft bumps on top, as drawn.
    obs.append(lock(towards(-120, 210), 66, 1.0, 22, 0.1))
    obs.append(lock(towards(150, 230), 74, 1.02, 30, -0.16))
    # A cap below them, so no skin shows between the locks.
    keep = b.is_head > 0.5
    y = 1520 - b.co[:, 2] / PX
    f = -b.co[:, 1] / PX
    line = 300 + 178 * smooth(80, -110, f) + 70 * smooth(150, 200, np.abs(b.co[:, 0]) / PX) * smooth(-10, 60, f)
    keep &= (y < line) & ~((np.abs(b.co[:, 0]) / PX > 186) & (y > 380) & (f > -75))
    cap = b.mesh("Cap", keep)
    modify(cap, "SMOOTH", iterations=3)
    n = np.zeros(len(cap.data.vertices) * 3)
    cap.data.vertices.foreach_get("normal", n)
    co = np.zeros_like(n)
    cap.data.vertices.foreach_get("co", co)
    cap.data.vertices.foreach_set("co", co + n * 9 * PX)
    cap.name = "Hair"
    cap.data.materials.append(material("hair_cap", "3E210F", 0.6))
    ob = join("Hair", obs)
    ob.data.materials.clear()
    ob.data.materials.append(material("hair", "5B3216", 0.45))
    return ob


def build():
    b = body()
    y = 1520 - b.co[:, 2] / PX
    f = -b.co[:, 1] / PX
    arm = sum(b.weights[n] for n in b.weights if n[:-2] in ('upperarm', 'lowerarm', 'hand') or n[:5] in ('index', 'middl', 'ring_', 'pinky', 'thumb'))
    trunk = ((y > 696) & (arm < 0.5) & (y < 1225)) | ((arm >= 0.5) & (y < 822))
    skin = b.mesh("Body", ~trunk & (y < 1425))
    skin.data.materials.append(material("skin", "F3C7A4", 0.55))
    modify(skin, "SUBSURF", levels=1, render_levels=1)
    hair(b)
    eyes(D, EYE, size=42, pupil=23)
    brows_and_lashes(D, EYE, b, 347, lash_high=LID + 0.02)
    shirt(b)
    shorts(b)
    socks_and_shoes()
    character_face.follow(skin)
    character_face.mouth(D, b, 555, 63)
    return b


def colours(tx, parts):
    import character_paint as paint

    tx.place(1520)
    for k, part in enumerate(parts):
        q = np.where(tx.id == k + 1)[0]
        if not len(q):
            continue
        if part == "skin":
            paint.skin(tx, q, ("EFB78F", "F8CFAE"), lid=LID)
        elif part == "hair":
            paint.strands(tx, q, "3A1D0C", "66381A", "A5662F", 0.5)
        elif part == "hair_cap":
            paint.plain(tx, q, "46260F", 0.6, 0.25, 0.8)
        elif part in ("brow", "lash"):
            paint.strands(tx, q, "2A150B", "4A2A14", "5E381E", 0.6)
        elif part == "knit":
            paint.knit(tx, q, "F0B92E")
            y, x = tx.y[q], tx.x[q]
            paint.seam(tx, q, np.where(np.abs(x) < 160, y - 1080, 99), "B98312", 7, x + tx.f[q])
            t = (np.abs(x) - 184) * 0.47 + (y - 849) * 0.88
            paint.seam(tx, q, np.where(np.abs(x) > 141, t + 12, 99), "B98312", 7, x - y + tx.f[q])
        elif part == "knit_rib":
            paint.knit(tx, q, "DFA521", True)
        elif part == "star":
            paint.plain(tx, q, "2C6BC4", 0.62, 0.1, 0.5)
            crack = paint.noise(tx.p[q] / 5, 21)
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("6FA0E0"), 0.35 * smooth(0.45, 0.8, crack))
        elif part == "denim":
            paint.denim(tx, q)
        elif part == "sock":
            paint.knit(tx, q, "F0F0F2")
            th = np.arctan2(np.abs(tx.x[q]) - 63, tx.f[q] + 8)
            rib = np.cos(th * 40)
            y = tx.y[q]
            tx.high[q] += 1.2 * rib
            tx.colour[q] *= (1 + 0.05 * rib)[:, None]
            for at in (1391, 1404):
                tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("4C86C6"), smooth(4.2, 3.0, np.abs(y - at)))
        elif part == "canvas":
            paint.canvas(tx, q, "C62F2B")
            y, f = tx.y[q], tx.f[q]
            paint.seam(tx, q, y - 1476, "F0D9CF", 7, f + tx.x[q])
            paint.seam(tx, q, np.where(y < 1476, f - 112, 99), "F0D9CF", 7, tx.x[q])
            paint.seam(tx, q, np.where(y < 1476, f + 38, 99), "F0D9CF", 7, y)
        elif part == "rubber":
            paint.plain(tx, q, "E9E5DA", 0.55, 0.05, 0.25)
            y = tx.y[q]
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("C62F2B"), smooth(2.6, 1.8, np.abs(y - 1497)))
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("B5A78C"), 0.5 * smooth(1510, 1520, y))
            tx.high[q] += 1.2 * np.sin((tx.f[q] + tx.x[q]) * 0.9) * smooth(1502, 1505, y) * smooth(1518, 1514, y)
        elif part == "lace":
            paint.plain(tx, q, "F6F3EC", 0.8, 0.08, 0.6)
        elif part in ("iris", "pupil", "eye_white"):
            paint.eye(tx, q, "A8713A", "5A3216", part, (EYE[0] - 3, EYE[1]))


if __name__ == "__main__":
    from character_shots import shoot

    args = sys.argv[sys.argv.index("--") + 1 :]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b = build()
    if len(args) == 1:
        shoot(args[0])
    else:
        import character_finish

        character_finish.run("Boy", b, D, colours, 700, args[0], args[1:], 555, {"skin": 12500, "hair": 8000, "iris": 800, "pupil": 400, "eye_white": 1600, "knit": 6500, "denim": 3500}, 0.42)
