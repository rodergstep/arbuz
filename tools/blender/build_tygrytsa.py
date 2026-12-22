"""Tygrytsa, from build/art/characters/brief.md (drawing: tygrytsa_front.svg)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import character_face  # noqa: E402
from character_kit import *  # noqa: E402,F403

D = Draw(1515)
EYE = (102, 395, 108, 68)
RIM = 52


def lid(x, y):
    ex, ey, ef, r = EYE
    return (x, y, ef + math.sqrt(max(0, r * r - (x - ex) ** 2 - (y - ey) ** 2)) + 3)


FACE = [
    (0, 1.357, -0.005, (0, 186, -15)), (0, 1.333, None, (0, 224, 92)), (0, 1.29, None, (0, 300, 162)),
    (0, 1.265, None, (0, 350, 180)), (0, 1.251, None, (0, 392, 190)), (0, 1.235, None, (0, 425, 216)),
    (0, 1.222, None, (0, 450, 262)), (0, 1.2105, 0.1, (0, 490, 252)), (0, 1.197, None, (0, 511, 246)),
    (0, 1.1905, 0.093, (0, 522, 238)), (0, 1.186, None, (0, 537, 231)), (0, 1.179, None, (0, 552, 216)),
    (0, 1.168, None, (0, 584, 186)), (0, 1.158, 0.075, (0, 631, 128)), (0, 1.152, 0.042, (0, 641, 50)),
    (0, 1.29, -0.089, (0, 370, -206)), (0, 1.335, -0.065, (0, 240, -148)), (0, 1.245, -0.082, (0, 495, -178)),
    (0, 1.212, -0.055, (0, 590, -110)), (0, 1.17, -0.056, (0, 650, -92)), (0, 1.135, 0.028, (0, 690, 70)),
    (0.0155, 1.2495, None, lid(48, 400)), (0.0405, 1.2505, None, lid(149, 387)),
    (0.029, 1.2585, None, lid(102, 345)), (0.029, 1.2458, None, lid(102, 446)),
    (0.02, 1.2565, None, lid(68, 358)), (0.0375, 1.2565, None, lid(137, 358)),
    (0.021, 1.2465, None, lid(69, 435)), (0.037, 1.247, None, lid(136, 432)),
    (0.03, 1.272, None, (100, 305, 172)), (0.052, 1.268, None, (172, 325, 112)), (0.047, 1.25, None, (180, 392, 112)),
    (0.03, 1.236, None, (108, 468, 176)), (0.04, 1.215, None, (142, 512, 150)), (0.02, 1.236, None, (56, 436, 208)),
    (0.055, 1.235, None, (190, 462, 88)), (0.015, 1.219, None, (37, 452, 247)), (0.02, 1.207, None, (62, 490, 238)),
    (0.03, 1.2, None, (98, 512, 204)), (0.008, 1.198, None, (20, 512, 246)), (0.0205, 1.189, None, (62, 515, 222)),
    (0.01, 1.184, None, (28, 541, 226)), (0.01, 1.1905, 0.092, (30, 528, 234)), (0.03, 1.182, None, (92, 556, 180)), (0.02, 1.166, None, (62, 596, 160)),
    (0.044, 1.18, None, (122, 582, 92)), (0.071, 1.28, 0.0, (233, 385, -12)),
    (0.0705, 1.303, 0.0, (224, 328, -14)), (0.06, 1.331, 0.0, (188, 258, -14)),
    (0.036, 1.349, 0.0, (114, 203, -14)), (0.063, 1.208, 0.012, (203, 498, -12)),
    (0.05, 1.185, 0.02, (134, 576, 0)), (0.03, 1.153, 0.03, (76, 624, 40)),
    (0.05, 1.29, -0.065, (160, 385, -148)), (0.055, 1.318, 0.06, (164, 272, 82)),
    (0.05, 1.23, -0.05, (160, 512, -120)), (0.046, 1.165, 0.0, (76, 650, -12)),
    (0.05, 1.145, -0.01, (80, 680, -14)), (0.0695, 1.236, 0.016, (229, 445, 0)),
]
ARM = [(115, 740, -4), (218, 885, -6), (299, 1010, 8)]
LEG = [(82, 1120, -4), (82, 1270, 4), (80, 1440, -8)]
JOINTS = {
    "pelvis": ((0, 1110, 0), (0, 1045, 0), 1.0), "spine_01": ((0, 1045, 0), (0, 980, 0), 1.0),
    "spine_02": ((0, 980, 0), (0, 910, 0), 1.0), "spine_03": ((0, 910, 0), (0, 765, -10), 1.0),
    "neck_01": ((0, 705, -10), (0, 632, -12), 1.2), "head": ((0, 632, -12), (0, 230, -12), 2.4),
    "clavicle": ((16, 718, -4), ARM[0], 0.9), "upperarm": (ARM[0], ARM[1], 1.0),
    "lowerarm": (ARM[1], ARM[2], 1.0), "hand": (ARM[2], (350, 1130, 40), 1.2),
    "thigh": (LEG[0], LEG[1], 0.9), "calf": (LEG[1], LEG[2], 0.9),
    "foot": (LEG[2], (88, 1490, 85), 1.0), "ball": ((88, 1490, 85), (90, 1495, 140), 1.0),
}
TORSO = [(690, 76, 58, -74), (715, 108, 70, -88), (760, 130, 92, -100), (850, 138, 106, -102),
         (950, 142, 114, -98), (1050, 146, 112, -108), (1120, 146, 104, -112)]
SHIRT = [(640, 80, 66, -84), (656, 112, 82, -96), (676, 142, 94, -106), (704, 150, 102, -112), (730, 150, 108, -114), (800, 152, 118, -118),
         (880, 157, 126, -118), (945, 161, 128, -114), (985, 162, 126, -112), (1060, 175, 134, -124),
         (1120, 182, 138, -132), (1165, 188, 140, -136), (1196, 184, 136, -134), (1220, 172, 128, -126)]
SLEEVE = [(60, 706, -8), (122, 732, -6), (176, 804, -5), (226, 884, -4), (259, 933, -4)]
SLEEVE_SIZE = [(48, 60), (63, 68), (68, 70), (67, 68), (68, 67)]
FOLDS = []
for _s in (1, -1):
    FOLDS += [
        ((142 * _s, 812, 66), (72 * _s, 868, 122), 14, 7), ((148 * _s, 850, 56), (92 * _s, 930, 118), 15, 7),
        ((150 * _s, 900, 30), (140 * _s, 960, 60), 13, 5), ((112 * _s, 946, 112), (96 * _s, 880, 112), 12, 5),
        ((150 * _s, 1190, 90), (112 * _s, 1030, 108), 18, 9), ((96 * _s, 1190, 124), (70 * _s, 1030, 122), 18, 9),
        ((36 * _s, 1190, 138), (28 * _s, 1034, 130), 18, 7), ((188 * _s, 1190, 20), (166 * _s, 1030, 16), 18, 8),
        ((150 * _s, 1190, -94), (124 * _s, 1030, -92), 18, 9), ((92 * _s, 1190, -124), (72 * _s, 1030, -112), 18, 9),
        ((30 * _s, 1190, -136), (26 * _s, 1030, -118), 18, 8), ((140 * _s, 820, -70), (70 * _s, 900, -114), 15, 7),
        ((130 * _s, 752, 58), (190 * _s, 822, 60), 13, 6), ((176 * _s, 880, 56), (230 * _s, 850, 44), 12, 6),
        ((196 * _s, 915, 58), (244 * _s, 890, 44), 11, 5), ((140 * _s, 770, -62), (204 * _s, 850, -64), 13, 6),
    ]
TAIL = [(0, 1160, -60), (56, 1186, -84), (116, 1210, -114), (174, 1240, -130), (232, 1280, -134), (298, 1297, -124),
        (358, 1282, -116), (394, 1246, -110), (404, 1212, -106), (404, 1196, -105)]


def body():
    b = Body(D, JOINTS, FACE, curl=0.42)
    b.torso(TORSO)
    b.limb(["upperarm", "lowerarm"], ARM, [(0, 56, 54), (0.3, 54, 52), (0.5, 50, 49), (0.75, 48, 46), (1, 45, 43)])
    b.limb(["thigh", "calf"], LEG, [(0, 74, 84), (0.25, 68, 76), (0.48, 63, 65), (0.7, 60, 62), (1, 56, 58)])
    face = smooth(1.17, 1.20, b.src[:, 2])
    b.co = relax(b.co, b.base.faces, 1 - face, 40, 0.61)
    x, y, f = np.abs(b.co[:, 0]) / PX, 1515 - b.co[:, 2] / PX, -b.co[:, 1] / PX
    rim = np.sqrt(((x - EYE[0]) / 66) ** 2 + ((y - EYE[1]) / 66) ** 2)
    calm = smooth(0.95, 1.2, rim) * (y > 200) * (f > -20) * (x > 6) * (1 - smooth(507, 515, y) * (x < 72) * (y < 548)) * face
    b.co = relax(b.co, b.base.faces, calm * 0.8, 20)
    character_face.learn(b, D, EYE, lip=30, seam=522)
    return b


def fur_lock(root, tip, normal, wide, thick, sag=0.0, steps=9):
    a, c = D.p(*root), D.p(*tip)
    path, widths, deep = [], [], []
    for t in np.linspace(0, 1, steps):
        path.append(a + (c - a) * t + np.array([0, 0, -sag * PX * math.sin(t * math.pi)]) + np.asarray(normal) * PX * 5 * math.sin(t * math.pi))
        widths.append(max(0.5, wide * (0.75 + 0.5 * t if t < 0.4 else 0.95 * (1 - ((t - 0.4) / 0.6) ** 1.5))) * PX)
        deep.append(max(0.5, thick * (1 - 0.9 * t**2)) * PX)
    return loft("Fur", clump(path, widths, deep, [normal] * steps), (True, True))


def ruff(b):
    """Cheek fur: locks that start flat on the cheek, overlap like tiles and end in the drawn points."""
    at = surface(D, b)
    out = []
    # root x, y; tip x, y, f; width; back rows first
    rows = [
        ((196, 392), (240, 404, -60), 26), ((198, 424), (258, 456, -62), 32), ((190, 462), (258, 500, -66), 34),
        ((176, 500), (212, 530, -62), 34), ((150, 540), (158, 574, -50), 32), ((112, 574), (114, 606, -20), 28),
        ((184, 404), (252, 422, -26), 26), ((178, 424), (265, 438, -14), 32), ((180, 448), (258, 470, -28), 30),
        ((168, 472), (262, 503, -10), 34), ((160, 500), (236, 528, -24), 32), ((140, 522), (228, 551, 0), 34),
        ((122, 548), (152, 584, 6), 32), ((90, 580), (100, 616, 26), 28),
        ((160, 440), (226, 452, 18), 24), ((150, 476), (222, 494, 22), 26), ((134, 508), (202, 532, 30), 26),
        ((112, 540), (146, 568, 40), 26),
    ]
    for s in (1, -1):
        for (x0, y0), (x1, y1, f1), w in rows:
            p, n = at(x0 * s, y0, -5.0)
            tip = D.p(x1 * s, y1, f1)
            path, widths, deep = [], [], []
            for t in np.linspace(0, 1, 11):
                bulge = 11 * PX * math.sin(math.pi * min(1, t * 1.15)) if t < 0.87 else 0
                path.append(p + (tip - p) * t + n * bulge)
                widths.append(max(0.5, w * (math.sin(math.pi / 2 * min(1, 0.12 + t * 2.4)) if t < 0.42 else 1 - ((t - 0.42) / 0.58) ** 1.7)) * PX)
                deep.append(max(0.4, 13 * (1 - t**2.2) * min(1, 0.15 + t * 3)) * PX)
            out.append(loft("Fur", clump(path, widths, deep, [n] * 11), (True, True)))
    ob = join("Ruff", out)
    ob.data.materials.append(material("fur_ruff", "F4DEC0", 0.85))
    return ob


def ears():
    out = []
    for s in (1, -1):
        mid = np.array([158, 208, -22.0])
        up = np.array([0.52, -0.85, 0.0])  # drawing: out and up
        wide = np.array([0.85, 0.52, 0.0])
        fwd = np.array([0.30, 0.0, 0.95])
        rings = []
        a = np.linspace(0, 2 * math.pi, 40, endpoint=False)
        c, q = np.cos(a), np.sin(a)
        ox = c * 70 * (1 - 0.06 * q)
        oy = np.where(q > 0, q * 74, q * 88)
        # Back of the ear, over the rounded rim, then down into the bowl.
        for grow, deep in ((0.05, -34), (0.4, -32), (0.7, -25), (0.9, -13), (0.985, -3), (1.0, 4), (0.95, 11), (0.87, 12), (0.77, 6), (0.62, -7), (0.4, -16), (0.05, -19)):
            pts = []
            for xi, yi in zip(ox, oy):
                p = mid + wide * xi * grow + up * yi * grow + fwd * deep
                pts.append(D.p(p[0] * s, p[1], p[2]))
            rings.append(np.array(pts))
        back = loft("Ear", rings[:8], (True, False))
        back.data.materials.append(material("fur", "E8842A", 0.85))
        bowl = loft("EarIn", rings[7:], (False, True))
        bowl.data.flip_normals() if bowl.data.polygons[len(bowl.data.polygons) // 2].normal.y > 0 else None
        bowl.data.materials.append(material("fur_ear", "F2DFC2", 0.9))
        out += [back, bowl]
        for k, (dx, dy, tx, ty) in enumerate(((-30, -56, -8, 4), (-8, -64, 4, 16), (16, -62, 14, 12), (34, -50, 24, -6))):
            r = mid + wide * dx + up * dy + fwd * 2
            t = mid + wide * tx + up * ty + fwd * 12
            n = np.array([0.3 * s, -0.95, 0.0])
            tuft = fur_lock((r[0] * s, r[1], r[2]), (t[0] * s, t[1], t[2]), n, 15, 9, 0)
            tuft.data.materials.append(material("fur_ruff", "F4DEC0", 0.85))
            out.append(tuft)
    return out


def collar():
    out = []
    rnd = np.random.default_rng(3)
    for row, (y0, y1, r0, r1) in enumerate(((616, 678, 78, 106), (604, 654, 76, 98))):
        n = 17
        for i in range(n):
            a = (i + row * 0.5) / n * 2 * math.pi
            c, q = math.cos(a), math.sin(a)
            j = rnd.uniform(-5, 6)
            front = 14 * max(0, q) ** 3
            nor = np.array([c, -q, 0.15])
            out.append(fur_lock((c * r0, y0, q * r0 * 0.92 - 14), (c * r1 + j, y1 + front + j, q * r1 * 0.96 - 14), nor / np.linalg.norm(nor), 30, 17, 0))
    ob = join("FurCollar", out)
    ob.data.materials.append(material("fur_ruff", "F4DEC0", 0.85))
    return ob


def shirt(b):
    parts = [rows_tube(D, "trunk", SHIRT)]
    for s in (1, -1):
        parts.append(tube("sleeve", [D.p(x * s, y, f) for x, y, f in SLEEVE], SLEEVE_SIZE))
    ob = melt("Shirt", parts)
    well = tube("well", [D.p(0, 610, -9), D.p(0, 668, -9), D.p(0, 706, -9)], [(82, 72)] * 3, power=2.0)
    for v in well.data.vertices:
        v.co.z -= (-v.co.y / PX + 9) * 0.25 * PX
    carve(ob, well)
    ob.data.materials.clear()
    folds(ob, FOLDS, D)
    cut(ob, D.p(0, 1192), (0, 0, -1), lambda v: abs(v.x) < 215 * PX)
    for s in (1, -1):
        cut(ob, D.p(247 * s, 921), (0.55 * s, 0, -0.84), lambda v, s=s: v.x * s > 170 * PX and v.z > D.p(0, 1000)[2])
    ob.data.materials.append(material("linen", "F3EEE2", 0.85))
    modify(ob, "SOLIDIFY", thickness=5 * PX, offset=0, use_rim=True, use_rim_only=True)
    dress(ob, b, legs=0.45, rounds=60)
    a = np.linspace(0, 2 * math.pi, 72, endpoint=False)
    line = [D.p(math.cos(t) * 169, 980 + 20 * max(0, math.sin(t)) ** 2, 7 + math.sin(t) * 129) for t in a]
    belt = hoop("Belt", line, 27, 6)
    belt.data.materials.append(material("belt", "7A1A22", 0.9))
    dress(belt, b, ["spine_01", "spine_02", "pelvis"])
    return ob


def paws(b):
    out = []
    for s in (1, -1):
        # Hand: a broad palm that parts into three soft fingers and a thumb.
        side = (0.25 * s, -1, 0)
        parts = [pod("palm", D, [(x * s, y, f) for x, y, f in ((276, 982, 6), (294, 1012, 10), (306, 1046, 15), (311, 1080, 21), (314, 1118, 27))],
                     [(44, 43), (55, 47), (65, 49), (67, 46), (58, 38)], 40, side, 2.3)]
        for dx, y1, f1, w in ((-42, 1128, 40, 25), (2, 1139, 44, 27), (45, 1128, 38, 24)):
            m = 309 + dx
            parts.append(pod("finger", D, [(x * s, y, f) for x, y, f in ((m - dx * 0.2, 1060, 22), (m, 1094, 36), (m, y1, f1))], [(w - 1, w), (w, w + 3), (w, w)], 28, side))
        parts.append(pod("thumb", D, [(x * s, y, f) for x, y, f in ((286, 1034, 24), (258, 1050, 42), (247, 1074, 50), (250, 1102, 50))],
                         [(22, 22), (24, 25), (24, 25), (20, 21)], 28, (0.8 * s, -0.6, 0)))
        hand = melt("Paw", parts, 5.0, 5)
        # Foot: a high, round cat's paw with three toes.
        parts = [pod("foot", D, [(x * s, y, f) for x, y, f in ((84, 1450, -92), (84, 1446, -30), (85, 1449, 40), (86, 1462, 122))],
                     [(52, 50), (62, 66), (72, 66), (70, 50)], 40, (0, 0, 1), 2.3, True)]
        parts.append(tube("ankle", [D.p(84 * s, y, -8) for y in (1376, 1390, 1420, 1450)], [(52, 56), (58, 62), (62, 66), (60, 62)], power=2.0))
        for dx, f1, w in ((-49, 156, 30), (1, 170, 32), (50, 156, 29)):
            parts.append(pod("toe", D, [((86 + dx * k) * s, y, f) for k, y, f in ((0.85, 1462, 74), (1.0, 1468, 116), (1.02, 1478, f1))], [(w, 40), (w, 42), (w, 34)], 28, (0, 0, 1)))
        foot = melt("PawFoot", parts, 5.5, 5)
        for v in foot.data.vertices:  # flat where it stands
            v.co.z = max(v.co.z, 0.0) if v.co.z > 3 * PX else v.co.z * 0.1
        for ob in (hand, foot):
            ob.data.materials.append(material("fur_paw", "F6E6CB", 0.85))
            out.append(ob)
    return out


def tail(b):
    d = np.array(TAIL, float)
    t = np.linspace(0, len(d) - 1, 40)
    pts = [D.p(*[np.interp(k, range(len(d)), d[:, i]) for i in range(3)]) for k in t]
    for _ in range(6):
        pts = [pts[0]] + [(pts[i - 1] + 2 * pts[i] + pts[i + 1]) / 4 for i in range(1, len(pts) - 1)] + [pts[-1]]
    b.tail_path = pts
    u = t / t[-1]
    size = 41 - 9 * u + 6 * np.exp(-(((u - 0.86) / 0.1) ** 2))
    size *= np.sqrt(np.clip((1.012 - u) / 0.07, 0.0, 1))
    ob = tube("Tail", pts, [(k, k) for k in size], 32, 2.0, across=(0.2, 0.3, 1))
    ob.data.materials.append(material("fur", "E8842A", 0.85))
    return ob


def nose_and_mouth(b):
    at = surface(D, b)
    line = []
    for x, y in ((-34, 446), (-18, 443), (0, 442), (18, 443), (34, 446), (39, 453), (35, 464), (22, 479), (9, 490), (0, 494), (-9, 490), (-22, 479), (-35, 464), (-39, 453)):
        line.append((x, y))
    line = np.array(line, float)
    rings = []
    for grow, lift in ((1.06, -4), (1.04, 3), (0.94, 8), (0.75, 11), (0.45, 13), (0.05, 14)):
        rings.append(np.array([at(x * grow, 466 + (y - 466) * grow, 0)[0] + np.array([0, -lift * PX, 0]) for x, y in line]))
    # Rounder than its fourteen corners.
    nose = loft("Nose", rings, (False, True))
    modify(nose, "SUBSURF", levels=2, render_levels=2)
    nose.data.materials.append(material("nose", "DE7480", 0.3))
    # The smile: two soft curves from under the nose, and a small open mouth.
    for s in (1, -1):
        line = [(0, 490), (0, 503), (4, 515), (16, 527), (33, 531), (50, 526), (63, 514)]
        fine = np.array([[np.interp(t, range(7), [q[i] for q in line]) for i in (0, 1)] for t in np.linspace(0, 6, 40)])
        for _ in range(8):
            fine[1:-1] = (fine[:-2] + 2 * fine[1:-1] + fine[2:]) / 4
        thick = [3.4 * (1 - 0.6 * max(0, t - 0.7) / 0.3) for t in np.linspace(0, 1, 40)]
        cord("Lip", [at(x * s, y, 0.6)[0] for x, y in fine], thick).data.materials.append(material("lash", "1E1210", 0.6))
    pts = [at(0, y, 1.0)[0] for y in np.linspace(488, 512, 7)]
    cord("Lip", pts, 2.6).data.materials.append(material("lash", "1E1210", 0.6))


def build():
    b = body()
    label, z, x = -0.05 - b.src[:, 1], b.src[:, 2], np.abs(b.src[:, 0])
    human_ear = (label > -0.019) & (label < 0.0135) & (z > 1.208) & (z < 1.262) & (x > 0.0665)
    y = 1515 - b.co[:, 2] / PX
    arm = sum(b.weights[n] for n in b.weights if n[:-2] in ("upperarm", "lowerarm", "hand") or n[:5] in ("index", "middl", "ring_", "pinky", "thumb"))
    hidden = ((y > 700) & (arm < 0.5) & (y < 1150)) | ((arm >= 0.5) & ((y < 850) | (y > 1030))) | ((y > 1440) & (arm < 0.5))
    skin = b.mesh("Body", ~hidden & ~human_ear)
    bm = bmesh.new()
    bm.from_mesh(skin.data)
    mid = [e for e in bm.edges if e.is_boundary and e.verts[0].co.z > D.p(0, 560)[2] and abs(e.verts[0].co.x) > 180 * PX]
    bmesh.ops.triangle_fill(bm, use_beauty=True, edges=mid)
    bm.to_mesh(skin.data)
    bm.free()
    face_out(skin)
    skin.data.polygons.foreach_set("use_smooth", [True] * len(skin.data.polygons))
    skin.data.materials.append(material("fur", "E8842A", 0.85))
    modify(skin, "SUBSURF", levels=1, render_levels=1)
    ruff(b)
    ears()
    collar()
    eyes(D, EYE, "6FA33A", 38, 19)
    brows_and_lashes(D, EYE, b, 312, (54, 150), RIM, ((28, 26), (8, 26)))
    nose_and_mouth(b)
    shirt(b)
    paws(b)
    tail(b)
    character_face.follow(skin)
    character_face.mouth(D, b, 522, 48)
    return b


def colours(tx, parts):
    import character_paint as paint

    tx.place(1515)
    x, y, f = tx.x, tx.y, tx.f
    for k, part in enumerate(parts):
        q = np.where(tx.id == k + 1)[0]
        if not len(q):
            continue
        ax, side = np.abs(x[q]), np.sign(x[q])
        if part == "fur":
            # Head and ears, arms, legs, tail: each with its own direction of hair.
            is_tail = (f[q] < -55) & (y[q] > 1140) & (x[q] > -45) & ((x[q] > 146) | (f[q] < -66))
            head = y[q] < 720
            leg = (y[q] > 1100) & ~is_tail
            arm = ~head & ~leg & ~is_tail
            paint.fur_head(tx, q[head])
            ear = q[head & (np.hypot(ax - 158, y[q] - 208) < 92) & (y[q] < 292) & (f[q] < 0)]
            ey = y[ear]
            tx.colour[ear] = paint.mix(tx.colour[ear], paint.rgb(paint.DARK), 0.85 * smooth(176, 158, ey + 6 * paint.cloud(tx.p[ear] / 12, 3)) * (f[ear] < -24))
            r = q[leg]
            turn = np.degrees(np.arctan2(np.abs(x[r]) - 82, f[r]))
            paint.fur_limb(tx, r, y[r], np.stack([x[r], f[r]], 1) * 0.42, [(1206, 11, 100), (1270, 11, 100), (1334, 11, 100), (1240, 9, -90), (1303, 9, -90), (1385, 9, 100)], turn)
            r = q[arm]
            ex, ey, ef = np.abs(x[r]) - 218, y[r] - 885, f[r] + 6
            u = np.array([81, 125.0]) / math.hypot(81, 125)
            along, across = ex * u[0] + ey * u[1], ex * u[1] - ey * u[0]
            paint.fur_limb(tx, r, along, np.stack([across, ef], 1) * 0.42, [(38, 9, 90), (82, 10, 90), (120, 9, 90), (60, 7, -90), (102, 7, -90)], np.degrees(np.arctan2(across, ef)))
            r = q[is_tail]
            v = tx.v[r] * 520
            a = tx.u[r] * 2 * math.pi
            paint.fur_limb(tx, r, v, np.stack([np.cos(a), np.sin(a)], 1) * 15, [(k2, 12, 90 * i) for i, k2 in enumerate((70, 130, 190, 250, 310, 370, 425))], np.degrees(a))
            tx.colour[r] = paint.mix(tx.colour[r], paint.rgb(paint.DARK), 0.94 * smooth(462, 474, v + 6 * paint.cloud(tx.p[r] / 9, 3)))
        elif part == "fur_ruff":
            paint.strands(tx, q, "E3BE90", "F8E3C2", "FFF6E6", 0.8)
            v = tx.v[q]
            cheek = (ax > 100) & (y[q] < 625) & (y[q] > 370)
            roots = np.clip(smooth(0.75, 0.1, v) * smooth(520, 420, y[q]) + smooth(0.32, 0.05, v) * smooth(590, 500, y[q]), 0, 1)
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb(paint.ORANGE) * (0.9 + 0.2 * tx.rnd[q])[:, None], roots * cheek * 0.95)
            e = 4 * paint.cloud(tx.p[q] / 10, 5)
            s = np.zeros(len(q))
            for a, b2, w in (((272, 446), (176, 454), 9), ((270, 504), (164, 494), 9), ((236, 552), (136, 536), 8)):
                s = np.maximum(s, paint.stroke(ax + e, y[q] + e, a, b2, w, w * 0.6))
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb(paint.DARK), 0.9 * s * cheek)
        elif part == "fur_paw":
            paint.fur_pale(tx, q)
            foot = y[q] > 1300
            mark = np.zeros(len(q))
            for d in (-25, 25):
                mark = np.maximum(mark, paint.stroke(ax, y[q], (86 + d, 1512), (86 + d, 1466), 3.0, 2.0) * foot * (f[q] > 60))
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("A9774C"), 0.7 * mark)
        elif part == "fur_ear":
            paint.fur_pale(tx, q, "F7DCC4")
            tx.colour[q] = paint.mix(tx.colour[q], paint.rgb("E9A890"), 0.55 * smooth(60, 20, np.hypot(ax - 158, y[q] - 214)))
        elif part == "linen":
            sx, sy = ax - 247, y[q] - 921
            up = -(sx * 0.548 + sy * 0.836)
            across = sx * 0.836 - sy * 0.548
            on = (ax > 132) & (sx * 0.836 * 0 + ax > 150 + (y[q] - 700) * 0.06) & (up > -12) & (y[q] < 985)
            around = np.arctan2(across + 4, f[q] + 4) * 66
            paint.linen(tx, q, (around, up, on))
        elif part == "belt":
            paint.belt(tx, q)
        elif part == "nose":
            paint.plain(tx, q, "D9707C", 0.28, 0.1, 0.8)
        elif part in ("brow", "lash"):
            paint.strands(tx, q, "1C100C", "3A2016", "4A2A1C", 0.55)
        elif part in ("iris", "pupil", "eye_white"):
            paint.eye(tx, q, "8CC04A", "2F6A24", part, (EYE[0] - 3, EYE[1]))


if __name__ == "__main__":
    from character_shots import shoot

    args = sys.argv[sys.argv.index("--") + 1 :]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b = build()
    if len(args) == 1:
        shoot(args[0], ground=1515)
    else:
        import character_finish

        character_finish.run("Tygrytsa", b, D, colours, 700, args[0], args[1:], 522, {"fur": 12500, "iris": 800, "pupil": 400, "eye_white": 1600, "fur_ruff": 8000, "linen": 7000, "fur_paw": 5000}, 0.45)
