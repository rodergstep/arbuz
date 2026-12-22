"""Shared parts for the boy and Tygrytsa: reshapes the CC0 human base by its joints, limb widths and
face points, so the body stays one continuous mesh. Drawing units: x right of the middle, y down
(ground at 0 after `ground`), f forward; P() turns them into metres (Z up, facing -Y)."""
import math

import bmesh
import bpy
import numpy as np
from human_base import CHILD, HumanBase
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

PX = 1.26 / 1412.0


class Draw:
    def __init__(self, ground):
        self.ground = ground

    def p(self, x, y, f=0.0):
        return np.array([x * PX, -f * PX, (self.ground - y) * PX])


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def spline_warp(src, dst, pts, stiff=1e-5):
    """Thin plate warp: moves src points onto dst and everything between smoothly."""
    n = len(src)
    k = np.linalg.norm(src[:, None] - src[None], axis=2) + np.eye(n) * stiff
    q = np.hstack([np.ones((n, 1)), src])
    a = np.block([[k, q], [q.T, np.zeros((4, 4))]])
    w = np.linalg.solve(a, np.vstack([dst, np.zeros((4, 3))]))
    d = np.linalg.norm(pts[:, None] - src[None], axis=2)
    return d @ w[:n] + np.hstack([np.ones((len(pts), 1)), pts]) @ w[n:]


class Body:
    """points: head landmarks (x, z, label or None, (x, y, f)); joints: {bone: (head, tail)}."""

    def __init__(self, draw, joints, face_points, curl=0.45, hand=1.0):
        self.d = draw
        self.base = HumanBase(CHILD)
        self.src = self.base.verts[:13380].copy()
        self.w = self.base.weights
        self.tree = BVHTree.FromPolygons([Vector(v) for v in self.src], self.base.faces)
        self.bones = {}
        self._pose(joints, curl, hand)
        self._head(face_points)

    def _pose(self, joints, curl, hand):
        out = np.zeros_like(self.src)
        total = np.zeros(len(self.src))
        turn = {}
        order = list(self.base.bones)
        depth = {}

        def deep(b):
            if b not in depth:
                p = self.base.bones[b]["parent"]
                depth[b] = 0 if not p else deep(p) + 1
            return depth[b]

        for bone in sorted(order, key=deep):
            if bone == "Root":
                continue
            a, b = (Vector(v) for v in self.base.bone_ends(bone))
            parent = self.base.bones[bone]["parent"]
            side = 1 if bone.endswith("_l") else -1
            key = bone[:-2] if bone[-2:] in ("_l", "_r") else bone
            if key == "hand":
                # The hand's own bone is short and points forward; aim by the middle finger.
                b = Vector(self.base.bone_ends("middle_03" + bone[-2:])[1])
            if key in joints:
                ends = [Vector(self.d.p(p[0] * side, p[1], p[2])) for p in joints[key][:2]]
                rot = (b - a).rotation_difference(ends[1] - ends[0]).to_matrix()
                along = (ends[1] - ends[0]).length / (b - a).length
                size = joints[key][2]
                axis = (ends[1] - ends[0]).normalized()
                m = _stretch(axis, along, size) @ rot
                head = ends[0]
            else:
                pm, pa, phead, palong = turn[parent]
                head = phead + pm @ (a - pa)
                bend = curl if not key.startswith("thumb") else -curl * 0.5
                if key.endswith("_01"):
                    bend *= 0.6
                across = turn["hand" + bone[-2:]][0] @ Vector(
                    self._knuckles(bone[-2:])
                )
                # Same turn as the parent, then closing a little more towards the palm.
                m = Matrix.Rotation(-bend * side, 3, across.normalized()) @ pm
            turn[bone] = (m, a, head, 1.0)
            b = Vector(self.base.bone_ends(bone)[1])
            self.bones[bone] = (np.array(head), np.array(head + m @ (b - a)))
            w = self.w[bone]
            idx = w > 0
            moved = (self.src[idx] - np.array(a)) @ np.array(m).T + np.array(head)
            out[idx] += moved * w[idx, None]
            total[idx] += w[idx]
        self.co = out / np.maximum(total, 1e-6)[:, None]
        self.weights = {b: w / np.maximum(total, 1e-6) for b, w in self.w.items()}

    def _knuckles(self, side):
        a = self.base.bone_ends("index_01" + side)[0]
        b = self.base.bone_ends("pinky_01" + side)[0]
        return a - b

    def front_hit(self, x, z):
        hit = self.tree.ray_cast(Vector((x, -2, z)), Vector((0, 1, 0)))
        return np.array(hit[0]) if hit[0] else np.array([x, -0.1, z])

    def _head(self, points):
        src, dst = [], []
        for x, z, label, goal in points:
            p = self.front_hit(x, z) if label is None else np.array([x, -0.05 - label, z])
            for s in (1, -1) if x > 0 else (1,):
                src.append(p * [s, 1, 1])
                dst.append(self.d.p(goal[0] * s, goal[1], goal[2]))
        self.head_warp = lambda pts: spline_warp(np.array(src), np.array(dst), np.asarray(pts))
        # The warp takes over from the shoulders' pose up the neck.
        mix = smooth(1.10, 1.14, self.src[:, 2]) * (np.abs(self.src[:, 0]) < 0.1)
        near = mix > 0
        warped = self.head_warp(self.src[near])
        self.co[near] += (warped - self.co[near]) * mix[near, None]
        self.is_head = smooth(1.14, 1.17, self.src[:, 2]) * (np.abs(self.src[:, 0]) < 0.1)

    def limb(self, bones, path, widths):
        """Gives a limb the wanted half width along its path. widths: [(t 0..1, x half, depth half)]"""
        for s, end in ((1, "_l"), (-1, "_r")):
            pts = np.array([self.d.p(p[0] * s, p[1], p[2]) for p in path])
            seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
            start = np.concatenate([[0], np.cumsum(seg)]) / seg.sum()
            w = sum(self.weights[b + end] for b in bones)
            idx = np.where(w > 0.02)[0]
            co = self.co[idx]
            best, t, foot = np.full(len(idx), 1e9), np.zeros(len(idx)), np.zeros((len(idx), 3))
            for i in range(len(seg)):
                u = (pts[i + 1] - pts[i]) / seg[i]
                k = np.clip((co - pts[i]) @ u, 0, seg[i])
                q = pts[i] + k[:, None] * u
                d = np.linalg.norm(co - q, axis=1)
                hit = d < best
                best[hit], foot[hit] = d[hit], q[hit]
                t[hit] = start[i] + (k[hit] / seg[i]) * (start[i + 1] - start[i])
            off = co - foot
            # Straighten: the middle of every slice goes onto the path.
            cuts = np.linspace(0, 1, 26)
            mid = np.array([off[np.abs(t - g) < 0.05][:, :].mean(0) if (np.abs(t - g) < 0.05).sum() > 6 else [np.nan] * 3 for g in cuts])
            mid = np.stack([np.interp(t, cuts, _fill(mid[:, i])) for i in range(3)], 1)
            off = off - mid * smooth(0.12, 0.25, t)[:, None]
            ts, hx, hd = (np.array(c, float) for c in zip(*widths))
            side = np.linalg.norm(off[:, [0, 2]], axis=1)
            deep = off[:, 1]
            new = off.copy()
            grid = np.linspace(0, 1, 26)
            mx, md = [], []
            for g in grid:
                near = np.abs(t - g) < 0.05
                mx.append(np.percentile(side[near], 92) if near.sum() > 6 else np.nan)
                md.append(np.percentile(np.abs(deep[near]), 92) if near.sum() > 6 else np.nan)
            mx, md = (_fill(np.array(v)) for v in (mx, md))
            sx = np.interp(t, ts, hx) * PX / np.interp(t, grid, mx)
            sd = np.interp(t, ts, hd) * PX / np.interp(t, grid, md)
            new[:, [0, 2]] *= sx[:, None]
            new[:, 1] *= sd
            self.co[idx] += (foot + new - co) * smooth(0.1, 0.9, w[idx])[:, None]

    def torso(self, rows):
        """rows: [(y, half width, front f, back f)]; the trunk is fitted to them."""
        names = [b for b in self.weights if b.startswith("spine") or b in ("pelvis", "clavicle_l", "clavicle_r")]
        w = sum(self.weights[b] for b in names) * (1 - self.is_head)
        idx = np.where(w > 0.02)[0]
        co = self.co[idx]
        core = w[idx] > 0.75
        rows = sorted(rows, key=lambda r: -r[0])
        z = [self.d.p(0, r[0])[2] for r in rows]
        want = np.array([[r[1] * PX, -r[2] * PX, -r[3] * PX] for r in rows])
        grid = np.linspace(z[0], z[-1], 24)
        now = []
        for g in grid:
            near = core & (np.abs(co[:, 2] - g) < 0.014)
            now.append(
                [np.abs(co[near, 0]).max(), co[near, 1].min(), co[near, 1].max()] if near.sum() > 5 else [np.nan] * 3
            )
        now = np.array(now)
        has = [_fill(now[:, i]) for i in range(3)]
        cur = np.stack([np.interp(co[:, 2], grid, has[i]) for i in range(3)], 1)
        goal = np.stack([np.interp(co[:, 2], z, want[:, i]) for i in range(3)], 1)
        new = co.copy()
        new[:, 0] *= goal[:, 0] / cur[:, 0]
        u = (co[:, 1] - cur[:, 1]) / (cur[:, 2] - cur[:, 1])
        new[:, 1] = goal[:, 1] + u * (goal[:, 2] - goal[:, 1])
        self.co[idx] += (new - co) * smooth(0.2, 0.95, w[idx])[:, None]

    def mesh(self, name, keep=None):
        """The body as an object with uv and weights; keep(vertex index array) -> bool array."""
        ok = np.ones(len(self.co), bool) if keep is None else keep
        index = -np.ones(len(self.co), int)
        index[ok] = np.arange(ok.sum())
        faces, uvs = [], []
        for f, t in zip(self.base.faces, self.base.face_uvs):
            if all(ok[i] for i in f):
                faces.append([int(index[i]) for i in f])
                uvs.extend(self.base.uvs[t].tolist())
        ob = new_object(name, self.co[ok], faces, uvs)
        for bone, w in self.weights.items():
            wk = w[ok]
            if (wk > 0.01).any():
                g = ob.vertex_groups.new(name=bone)
                for i in np.where(wk > 0.01)[0]:
                    g.add([int(i)], float(wk[i]), "REPLACE")
        ob["source"] = np.where(ok)[0].tolist()
        for key, v in getattr(self, "face_moves", {}).items():
            ob.data.attributes.new(key, "FLOAT_VECTOR", "POINT").data.foreach_set("vector", v[ok].ravel())
        return ob


def _fill(v):
    ok = ~np.isnan(v)
    return np.interp(np.arange(len(v)), np.where(ok)[0], v[ok])


def _stretch(axis, along, size):
    a = np.array(axis)
    outer = np.outer(a, a)
    return Matrix((size * (np.eye(3) - outer) + along * outer).tolist())


def new_object(name, verts, faces, uvs=None):
    m = bpy.data.meshes.new(name)
    m.from_pydata(np.asarray(verts).tolist(), [], faces)
    m.polygons.foreach_set("use_smooth", [True] * len(m.polygons))
    if uvs is not None:
        layer = m.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", np.asarray(uvs).ravel())
    m.update()
    ob = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def loft(name, rings, caps=(False, False), closed=True):
    """Rings of equal length joined into a surface, with uv (u around, v along)."""
    n = len(rings[0])
    verts = np.concatenate(rings)
    faces, uvs = [], []
    span = n if closed else n - 1
    for r in range(len(rings) - 1):
        for i in range(span):
            j = (i + 1) % n
            faces.append([r * n + i, r * n + j, (r + 1) * n + j, (r + 1) * n + i])
            v0, v1 = r / (len(rings) - 1), (r + 1) / (len(rings) - 1)
            uvs += [[i / span, v0], [(i + 1) / span, v0], [(i + 1) / span, v1], [i / span, v1]]
    for want, r in zip(caps, (0, len(rings) - 1)):
        if want:
            mid = len(verts)
            verts = np.vstack([verts, rings[r].mean(0)])
            for i in range(n):
                j = (i + 1) % n
                faces.append([mid, r * n + j, r * n + i] if r == 0 else [mid, r * n + i, r * n + j])
                ends = [[0.5 + 0.1 * math.cos(k / n * 2 * math.pi), 0.5 + 0.1 * math.sin(k / n * 2 * math.pi)] for k in (i, j)]
                uvs += [[0.5, 0.5], ends[1], ends[0]] if r == 0 else [[0.5, 0.5], ends[0], ends[1]]
    ob = new_object(name, verts, faces, uvs)
    face_out(ob)
    return ob


def face_out(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def ring(centre, across, deep, half_w, half_d, n=48, power=2.3):
    """A rounded-box ring round centre."""
    a = np.arange(n) / n * 2 * math.pi
    c, s = np.cos(a), np.sin(a)
    x = np.sign(c) * np.abs(c) ** (2 / power) * half_w
    y = np.sign(s) * np.abs(s) ** (2 / power) * half_d
    return np.asarray(centre) + x[:, None] * np.asarray(across) + y[:, None] * np.asarray(deep)


def material(name, colour, rough=0.7):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    rgb = [int(colour[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [c / 12.92 if c < 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = rough
    m.diffuse_color = (*lin, 1)
    return m


def neighbours(n, faces):
    """Edge list as two index arrays, both ways."""
    e = {(min(a, b), max(a, b)) for f in faces for a, b in zip(f, list(f[1:]) + [f[0]])}
    e = np.array(sorted(e))
    return np.concatenate([e[:, 0], e[:, 1]]), np.concatenate([e[:, 1], e[:, 0]])


def relax(co, faces, amount, rounds, back=0.0):
    """Laplacian smoothing, amount per vertex 0..1; back > 0 undoes the shrinking (Taubin)."""
    a, b = neighbours(len(co), faces)
    count = np.maximum(np.bincount(a, minlength=len(co)), 1)[:, None]
    co = co.copy()
    for k in range(rounds * (2 if back else 1)):
        mean = np.stack([np.bincount(a, co[b, i], len(co)) for i in range(3)], 1) / count
        f = 0.6 if not back or k % 2 == 0 else -back
        co += (mean - co) * f * np.asarray(amount)[:, None]
    return co


def cut(ob, point, normal, inside=None):
    """Cuts the object with a plane and removes the side the normal points to."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    geom = list(bm.faces) + list(bm.edges) + list(bm.verts)
    if inside is not None:
        faces = [f for f in bm.faces if all(inside(v.co) for v in f.verts)]
        geom = list({*faces, *(e for f in faces for e in f.edges), *(v for f in faces for v in f.verts)})
    n = Vector(normal).normalized()
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(point), plane_no=n, clear_outer=True, dist=1e-6)
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()


def modify(ob, kind, **kw):
    m = ob.modifiers.new(kind, kind)
    for k, v in kw.items():
        setattr(m, k, v)
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


def clump(path, widths, thick, normals, across=9):
    """A lock of hair: a tapering, slightly arched blade with thickness along a path."""
    path, normals = np.array(path), np.array(normals)
    tang = np.gradient(path, axis=0)
    tang /= np.linalg.norm(tang, axis=1)[:, None]
    side = np.cross(tang, normals)
    side /= np.linalg.norm(side, axis=1)[:, None]
    up = np.cross(side, tang)
    a = np.linspace(0, 2 * math.pi, across * 2, endpoint=False)
    c, s = np.cos(a), np.sin(a)
    rings = []
    for i in range(len(path)):
        w = widths[i]
        # Arched on top, flat below, with a ridge so light breaks along the lock.
        h = np.where(s > 0, np.abs(s) ** 0.8 * (1 - 0.35 * np.abs(c)), 0.25 * s) * thick[i]
        rings.append(path[i] + (c * w)[:, None] * side[i] + (h - 0.35 * thick[i] * c * c)[:, None] * up[i])
    return rings


def join(name, obs):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    obs[0].name = name
    return obs[0]


def tube(name, path, sizes, n=48, power=2.3, across=None, caps=(True, True)):
    """A closed tube along a path; sizes: (half width, half depth) at each point."""
    path = np.array(path)
    tang = np.gradient(path, axis=0)
    rings = []
    for p, t, (w, d) in zip(path, tang, sizes):
        t = t / np.linalg.norm(t)
        fwd = np.array([0, -1.0, 0]) if across is None else np.asarray(across, float)
        fwd = fwd - t * (fwd @ t)
        fwd /= np.linalg.norm(fwd)
        rings.append(ring(p, np.cross(fwd, t) * PX, fwd * PX, w, d, n, power))
    return loft(name, rings, caps)


def melt(name, parts, voxel=6.5, rounds=12):
    """Joins closed parts into one even surface (sleeves grow out of the shirt)."""
    ob = join(name, parts)
    modify(ob, "REMESH", mode="VOXEL", voxel_size=voxel * PX, use_smooth_shade=True)
    modify(ob, "SMOOTH", factor=0.5, iterations=rounds)
    return ob


def dress(ob, b, only=None, legs=1.0, rounds=12, still=None):
    """Skin weights for a garment, taken from the nearest body points. `still(co)` says which points never
    follow the arms (a skirt, the hem of a coat), however near the hands hang."""
    from mathutils.kdtree import KDTree

    tree = KDTree(len(b.co))
    for i, c in enumerate(b.co):
        tree.insert(c, i)
    tree.balance()
    co = [v.co for v in ob.data.vertices]
    near = [tree.find_n(c, 6) for c in co]
    names = [n for n in b.weights if only is None or n in only]
    table = np.zeros((len(co), len(names)))
    for v, hits in enumerate(near):
        k = np.array([1 / (h[2] + 0.004) for h in hits])
        for j, n in enumerate(names):
            table[v, j] = sum(ki * b.weights[n][h[1]] for ki, h in zip(k, hits)) / k.sum()
    if still:
        arm = [j for j, n in enumerate(names) if n.startswith(("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"))]
        calm = np.array([bool(still(c)) for c in co])
        loose = table[:, arm].sum(1) * calm
        table[np.ix_(calm, arm)] = 0
        table[:, names.index("spine_01")] += loose
    faces = [list(p.vertices) for p in ob.data.polygons]
    e0, e1 = neighbours(len(co), faces)
    count = np.maximum(np.bincount(e0, minlength=len(co)), 1)
    # A skirt or long shirt follows the thighs only partly; the hips take the rest.
    for j, n in enumerate(names):
        if legs < 1 and n[:-2] in ("thigh", "calf"):
            table[:, names.index("pelvis")] += table[:, j] * (1 - legs)
            table[:, j] *= legs
    # Long rounds are for skirts; above the waist they would tie the sleeves to the ribs.
    waist = b.bones["spine_02"][0][2]
    low = np.array([float(smooth(waist, waist - 0.08, c[2])) for c in co])[:, None]
    for i in range(rounds):
        soft = 0.5 if i < 12 else 0.5 * low
        table = (1 - soft) * table + soft * np.stack([np.bincount(e0, table[e1, j], len(co)) / count for j in range(len(names))], 1)
    table /= np.maximum(table.sum(1), 1e-6)[:, None]
    ob.vertex_groups.clear()
    for j, n in enumerate(names):
        if table[:, j].max() > 0.02:
            g = ob.vertex_groups.new(name=n)
            for i in np.where(table[:, j] > 0.01)[0]:
                g.add([int(i)], float(table[i, j]), "REPLACE")


def folds(ob, lines, draw):
    """Presses soft folds into cloth. lines: [(a, b, width, height)], ends as drawing spots (x, y, f)."""
    me = ob.data
    n = len(me.vertices)
    co, no = np.zeros(n * 3), np.zeros(n * 3)
    me.vertices.foreach_get("co", co)
    me.vertices.foreach_get("normal", no)
    co, no = co.reshape(-1, 3), no.reshape(-1, 3)
    push = np.zeros(n)
    for a, b, wide, high in lines:
        a, b = draw.p(*a), draw.p(*b)
        u = (b - a) / np.linalg.norm(b - a)
        length = np.linalg.norm(b - a)
        k = (co - a) @ u / length
        off = co - a - np.clip(k, 0, 1)[:, None] * length * u
        d = np.linalg.norm(off, axis=1) / (wide * PX)
        ends = smooth(-0.15, 0.3, k) * (1 - smooth(0.6, 1.1, k))
        # A ridge with a valley on both sides, only on the side of the body it was drawn on.
        push += high * PX * ends * (np.exp(-(d**2)) - 0.45 * np.exp(-((d - 1.7) ** 2) * 1.6))
    me.vertices.foreach_set("co", (co + no * push[:, None]).ravel())
    me.update()


def onto(ob):
    """Finds the front of an object at a drawing spot: point and normal."""
    me = ob.data
    tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])

    def at(draw, x, y, lift=0.0, way=(0, 1, 0), start=None):
        o = Vector(draw.p(x, y)) if start is None else Vector(start)
        w = Vector(way).normalized()
        hit = tree.ray_cast(o - w * 2 if start is None else o, w)
        if hit[0] is None:
            return None, None
        n = np.array(hit[1])
        n *= -np.sign(n @ np.array(w)) or 1
        return np.array(hit[0]) + n * lift * PX, n

    return at


def patch(name, outline, at, draw, lift=1.6, step=6.0):
    """A thin piece lying on a surface (a print, a badge): outline in drawing units, filled and draped."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, 0)) for x, y in outline]
    es = [bm.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
    bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=es)
    x0, y0 = np.min(outline, 0)
    x1, y1 = np.max(outline, 0)
    for lo, hi, no in ((x0, x1, (1, 0, 0)), (y0, y1, (0, 1, 0))):
        for c in np.arange(lo + step, hi, step):
            geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=[c * n for n in no], plane_no=no, dist=1e-5)
    m = bpy.data.meshes.new(name)
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for l in f.loops:
            l[uv].uv = ((l.vert.co.x - x0) / (x1 - x0), 1 - (l.vert.co.y - y0) / (y1 - y0))
    for v in bm.verts:
        p, _ = at(draw, v.co.x, v.co.y, lift)
        v.co = Vector(p if p is not None else draw.p(v.co.x, v.co.y))
    bm.to_mesh(m)
    bm.free()
    ob = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(ob)
    m.polygons.foreach_set("use_smooth", [True] * len(m.polygons))
    face_out(ob)
    if m.polygons[0].normal.y > 0:
        m.flip_normals()
    return ob


def cord(name, points, radius, n=10):
    """A round string through points (metres), radius in drawing units."""
    points = np.array(points)
    tang = np.gradient(points, axis=0)
    rings = []
    up = np.array([0, 0, 1.0])
    for i, (p, t) in enumerate(zip(points, tang)):
        t = t / np.linalg.norm(t)
        a = np.cross(t, up if abs(t @ up) < 0.95 else [1, 0, 0])
        a /= np.linalg.norm(a)
        r = radius[i] if np.ndim(radius) else radius
        rings.append(ring(p, a * PX, np.cross(a, t) * PX, r, r, n, 2.0))
    return loft(name, rings, (True, True))


def carve(ob, tool):
    """Takes the tool's volume out of the object."""
    modify(ob, "BOOLEAN", operation="DIFFERENCE", object=tool, solver="EXACT")
    bpy.data.objects.remove(tool)


def rows_tube(draw, name, rows, n=64, power=2.4):
    path = [draw.p(0, y, (f + k) / 2) for y, _, f, k in rows]
    rings = [ring(p, [PX, 0, 0], [0, -PX, 0], w, (f - k) / 2, n, power) for p, (y, w, f, k) in zip(path, rows)]
    return loft(name, rings, (True, True))


def hoop(name, line, high, deep, n=14):
    """A closed band with a rounded section along a closed line."""
    line = np.array(line)
    mid = line.mean(0)
    tang = np.roll(line, -1, 0) - np.roll(line, 1, 0)
    tang /= np.linalg.norm(tang, axis=1)[:, None]
    out = line - mid
    out -= tang * (out * tang).sum(1)[:, None]
    out[:, 2] *= 0.3
    out /= np.linalg.norm(out, axis=1)[:, None]
    up = np.cross(out, tang)
    a = np.arange(n) / n * 2 * math.pi
    rings = [line + (math.cos(t) * deep * PX) * out + (math.sin(t) * high * PX) * up for t in a]
    rings.append(rings[0])
    return loft(name, rings)


def ball_f(EYE, dx, dy):
    return EYE[2] + math.sqrt(EYE[3] ** 2 - dx * dx - dy * dy) + 0.4


def eyes(draw, EYE, iris="8A5A2E", size=36, pupil=20):
    out = []
    for s in (1, -1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, radius=EYE[3] * PX, location=draw.p(EYE[0] * s, EYE[1], EYE[2]))
        bpy.ops.object.shade_smooth()
        ball = bpy.context.object
        ball.name = "Eye"
        ball.data.materials.append(material("eye_white", "F6F3EC", 0.2))
        for name, colour, half, push in (("iris", iris, size, 0.2), ("pupil", "17100C", pupil, 0.8)):
            rings = []
            for k in (0.03, 0.25, 0.5, 0.7, 0.85, 1.0):
                h = half * k
                a = np.linspace(0, 2 * math.pi, 40, endpoint=False)
                rings.append(np.array([draw.p((EYE[0] - 3) * s + math.cos(t) * h, EYE[1] + math.sin(t) * h * 1.08, ball_f(EYE, math.cos(t) * h - 3 * s, math.sin(t) * h * 1.08) + push) for t in a]))
            disc = loft(name, rings, (True, False))
            disc.data.materials.append(material(name, colour, 0.15))
            out.append(disc)
        out.append(ball)
    return out


def surface(draw, b):
    """Finds the skin at a drawing spot, from the front."""
    tree = BVHTree.FromPolygons([Vector(v) for v in b.co], b.base.faces)

    def at(x, y, lift=0.0):
        o = draw.p(x, y)
        hit = tree.ray_cast(Vector((o[0], -2, o[2])), Vector((0, 1, 0)))
        return np.array(hit[0]) + np.array(hit[1]) * lift * PX, np.array(hit[1])

    return at


def brows_and_lashes(draw, EYE, b, brow_y=351, brow_x=(52, 150), rim=47.5, flicks=(), bold=1.0, lash_wide=1.0, lash_from=168, lash_high=1.0):
    at = surface(draw, b)
    for s in (1, -1):
        rows = []
        for t in np.linspace(0, 1, 14):
            x, y = brow_x[0] + (brow_x[1] - brow_x[0]) * t, brow_y - 40 * t * (1 - t) * (1.15 - 0.3 * t) + 2 * t
            p, n = at(x * s, y, 1.0)
            rows.append((p, n, (4.0 + 5.5 * math.sin(math.pi * min(1, t * 1.25 + 0.08)) ** 0.7 * (1 - 0.35 * t)) * PX * bold))
        path, nor, wide = zip(*rows)
        brow = loft("Brow", clump(path, wide, [3.5 * PX] * len(path), nor), (True, True))
        brow.data.materials.append(material("brow", "4A2A14", 0.6))
        # Lashes: one dark, thickening edge on the upper lid, ending in a small flick.
        path, nor, wide = [], [], []
        for t in np.linspace(0, 1, 18):
            a = math.radians(lash_from - (lash_from + 4) * t)
            r = rim
            x, y = EYE[0] - 3 + math.cos(a) * r, EYE[1] - math.sin(a) * r * lash_high
            if t > 0.9:
                x, y = x + (t - 0.9) * 60, y - (t - 0.9) * 10
            d2 = (x - EYE[0]) ** 2 + (y - EYE[1]) ** 2
            f = EYE[2] + math.sqrt(max(0, (EYE[3] + 4) ** 2 - d2))
            path.append(draw.p(x * s, y, f))
            v = path[-1] - draw.p(EYE[0] * s, EYE[1], EYE[2])
            nor.append(v / np.linalg.norm(v))
            wide.append(lash_wide * (1.2 + 5.6 * math.sin(math.pi * min(1, 0.1 + t * 0.95)) ** 0.8) * PX)
        lash = loft("Lash", clump(path, wide, [5 * PX] * len(path), nor), (True, True))
        lash.data.materials.append(material("lash", "1E1210", 0.6))
        for a, long in flicks:
            a = math.radians(a)
            pts, nor = [], []
            for t in np.linspace(0, 1, 7):
                k = rim + long * t
                x, y = EYE[0] + math.cos(a) * k, EYE[1] - math.sin(a) * k - 5 * t * t
                q, n = at(x * s, y, 2.0)
                pts.append(q)
                nor.append(n)
            flick = loft("Lash", clump(pts, [(3.6 * (1 - 0.8 * t)) * PX for t in np.linspace(0, 1, 7)], [4 * PX] * 7, nor), (True, True))
            flick.data.materials.append(material("lash", "1E1210", 0.6))


def pod(name, draw, points, sizes, n=28, across=None, power=2.0, round_start=False):
    """A tube with a round end (fingers, toes): points in drawing units, sizes (half width, half depth)."""
    pts = np.array([draw.p(*p) for p in points])
    seg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    total = seg[-1]
    end = sizes[-1][0] * PX
    ds = np.concatenate([np.linspace(0, total - end, 14)[:-1], total - end * np.cos(np.linspace(0, math.pi / 2, 9))])
    if round_start:
        k = sizes[0][0] * PX
        ds = np.concatenate([k * (1 - np.cos(np.linspace(0, math.pi / 2, 7)))[:-1], ds[ds > k]])
    path = [np.array([np.interp(d, seg, pts[:, i]) for i in range(3)]) for d in ds]
    for _ in range(3):
        path = [path[0]] + [(path[i - 1] + 2 * path[i] + path[i + 1]) / 4 for i in range(1, len(path) - 1)] + [path[-1]]
    out = []
    for d in ds:
        w, h = (np.interp(d, seg, [q[i] for q in sizes]) for i in (0, 1))
        k = math.sqrt(max(0.0, 1 - max(0, (d - total + end) / end) ** 2))
        if round_start:
            r0 = sizes[0][0] * PX
            k *= math.sqrt(max(0.0, 1 - max(0, (r0 - d) / r0) ** 2))
        out.append((max(0.4, w * k), max(0.4, h * k)))
    return tube(name, path, out, n, power, across)


def swell(co, normals, draw, spots, only):
    """Soft round fullness on both sides: spots (x, y, radius, height) in drawing units."""
    x, y = np.abs(co[:, 0]) / PX, draw.ground - co[:, 2] / PX
    for sx, sy, r, h in spots:
        co += normals * (np.exp(-(((x - sx) ** 2 + (y - sy) ** 2) / r**2)) * h * PX * only)[:, None]
    return co
