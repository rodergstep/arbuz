"""Skeleton, skin weights and movements (idle, walk, point, celebrate, sit), then the .glb.
Movements are written as turns around the world's axes; the walk plants its feet by solving each leg."""
import math

import bpy
import numpy as np
from character_kit import PX, smooth
from mathutils import Matrix, Quaternion, Vector

FPS = 30
STEP = 0.29  # metres one foot travels while it stands
STAND = 0.32  # share of the walk a foot stands
WALK = 16  # frames
# A calm grown-up walk (build_villager.py) sets these: bob (depth, height, 1 = highest between two steps,
# -1 = highest over the standing foot), lift of the foot, swing and bend of the arms, and the movements.
BOB = (-0.047, 0.012, 1)
LIFT = 0.085
ARMS = (34, 38)
WAVE = (24, -34, 96)  # upper arm sideways and forwards, forearm up: low, so the shoulder stays smooth
MOVES = ("idle", "walk", "point", "celebrate", "sit")


# Grown-up proportions, put on the finished, skinned model (build_villager.py): the size of the head, and how
# far the arms move out and up (metres). Everything worn moves along by its own weights.
GROWN = None


def grow_up(pieces, b):
    """A smaller head on broader, squarer shoulders. The bones move by the same rule as the skin."""
    head, out, up = GROWN
    pivot = np.array(b.bones["head"][0], float)
    arm = ("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb")

    def shift(group):
        if group == "head":
            return "head"
        side = {"_l": 1.0, "_r": -1.0}.get(group[-2:], 0.0)
        share = 1.0 if group.startswith(arm) else 0.45 if group.startswith("clavicle") else 0.0
        return np.array([out * side, 0.0, up]) * share

    for ob in pieces:
        groups = {g.index: shift(g.name) for g in ob.vertex_groups}
        n = len(ob.data.vertices)
        skull, move = np.zeros(n), np.zeros((n, 3))
        for v in ob.data.vertices:
            whole = sum(g.weight for g in v.groups) or 1.0
            for g in v.groups:
                what = groups[g.group]
                if isinstance(what, str):
                    skull[v.index] += g.weight / whole
                else:
                    move[v.index] += what * g.weight / whole
        keys = ob.data.shape_keys
        for data in [ob.data.vertices, *([k.data for k in keys.key_blocks] if keys else [])]:
            co = np.zeros(n * 3)
            data.foreach_get("co", co)
            co = co.reshape(-1, 3)
            co += move + skull[:, None] * (co - pivot) * (head - 1)
            data.foreach_set("co", co.ravel())
        ob.data.update()
    for bone, (a, z) in list(b.bones.items()):
        a, z = np.array(a, float), np.array(z, float)
        what = shift(bone)
        if isinstance(what, str):
            z = pivot + (z - pivot) * head
        elif bone.startswith("clavicle"):
            z = z + what / 0.45
        else:
            a, z = a + what, z + what
        b.bones[bone] = (a, z)


def rig(name, pieces, b):
    if GROWN:
        grow_up(pieces, b)
    arm = bpy.data.armatures.new(name + "Rig")
    rigged = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(rigged)
    bpy.context.view_layer.objects.active = rigged
    bpy.ops.object.mode_set(mode="EDIT")
    root = arm.edit_bones.new("Root")
    root.head, root.tail = (0, 0, 0), (0, 0.1, 0)
    for bone in b.bones:
        e = arm.edit_bones.new(bone)
        e.head, e.tail = (Vector(v) for v in b.bones[bone])
        if (e.tail - e.head).length < 0.004:
            e.tail = e.head + Vector((0, 0, 0.02))
    for bone in b.bones:
        arm.edit_bones[bone].parent = arm.edit_bones[b.base.bones[bone]["parent"] or "Root"]
    tail = getattr(b, "tail_path", None)
    if tail:
        last = arm.edit_bones["pelvis"]
        for i in range(4):
            e = arm.edit_bones.new(f"tail_0{i + 1}")
            n = len(tail) - 1
            e.head, e.tail = Vector(tail[n * i // 4]), Vector(tail[n * (i + 1) // 4])
            e.parent = last
            last = e
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob, label in zip(pieces, ("Body", "Face")):
        ob.name = ob.data.name = label
        ob.parent = rigged
        ob.modifiers.new("Rig", "ARMATURE").object = rigged
        for o in bpy.context.selected_objects:
            o.select_set(False)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
        bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
        bare = sum(1 for v in ob.data.vertices if not v.groups)
        print("rig:", label, "bones", len(arm.bones), "vertices without a bone", bare)
    bpy.context.scene.render.fps = FPS
    bpy.context.scene.frame_set(0)
    moves = Moves(rigged, bool(tail))
    moves.all()
    return rigged


class Moves:
    def __init__(self, rigged, has_tail):
        self.o = rigged
        self.has_tail = has_tail
        for p in rigged.pose.bones:
            p.rotation_mode = "QUATERNION"
        self.rest = {p.name: p.bone.matrix_local.to_3x3() for p in rigged.pose.bones}
        bones = rigged.data.bones
        self.hip = {s: bones["thigh" + s].head_local.copy() for s in ("_l", "_r")}
        self.knee = {s: bones["calf" + s].head_local.copy() for s in ("_l", "_r")}
        self.ball = {s: bones["ball" + s].head_local.copy() for s in ("_l", "_r")}
        self.ankle = {s: bones["foot" + s].head_local.copy() for s in ("_l", "_r")}

    def pose(self, frame, turns, move=(0, 0, 0)):
        """turns: {bone: [(axis, degrees), ...]} around the world's axes, seen from the parent."""
        for p in self.o.pose.bones:
            q = Quaternion()
            for axis, deg in turns.get(p.name, ()):
                q = Quaternion(axis, math.radians(deg)) @ q
            m = self.rest[p.name]
            p.rotation_quaternion = (m.inverted() @ q.to_matrix() @ m).to_quaternion()
            p.keyframe_insert("rotation_quaternion", frame=frame)
        p = self.o.pose.bones["pelvis"]
        p.location = self.rest["pelvis"].inverted() @ Vector(move)
        p.keyframe_insert("location", frame=frame)

    def leg(self, side, target, bob):
        """Turns of thigh and knee that put the ankle at target (y, z), the hip raised by bob."""
        h, k, a = (Vector((0, v.y, v.z)) for v in (self.hip[side], self.knee[side], self.ankle[side]))
        l1, l2 = (k - h).length, (a - k).length
        hip = h + Vector((0, 0, bob))
        d = Vector((0, *target)) - hip
        reach = min(d.length, (l1 + l2) * 0.9995)
        bend = math.acos(max(-1, min(1, (l1 * l1 + reach * reach - l2 * l2) / (2 * l1 * reach))))
        base = math.atan2(d.y, -d.z)  # forward (-y) is negative
        th = base - bend
        knee = Vector((0, hip.y + l1 * math.sin(th), hip.z - l1 * math.cos(th)))
        got = hip + d.normalized() * reach
        sh = math.atan2(got.y - knee.y, -(got.z - knee.z))
        rest1 = math.atan2(k.y - h.y, -(k.z - h.z))
        rest2 = math.atan2(a.y - k.y, -(a.z - k.z))
        return math.degrees(th - rest1), math.degrees(sh - rest2) - math.degrees(th - rest1)

    X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)

    def arms(self, swing=(0, 0), close=13, elbow=14):
        out = {}
        for s, side, sw in (("_l", 1, swing[0]), ("_r", -1, swing[1])):
            out["upperarm" + s] = [(self.Y, close * side), (self.X, sw)]
            out["lowerarm" + s] = [(self.X, -elbow)]
        return out

    def tail(self, t, swing=10, lift=0):
        if not self.has_tail:
            return {}
        return {f"tail_0{i + 1}": [(self.Z, swing * math.sin(t - i * 0.7)), (self.Y, lift - 4 * math.sin(t * 2 - i * 0.6))] for i in range(4)}

    def start(self, name):
        self.o.animation_data_create()
        act = bpy.data.actions.new(name)
        self.o.animation_data.action = act
        self.actions = getattr(self, "actions", []) + [act]

    def all(self):
        for name in MOVES:
            getattr(self, name)()
        self.o.animation_data.action = None
        for act in self.actions:
            t = self.o.animation_data.nla_tracks.new()
            t.name = act.name
            t.strips.new(act.name, int(act.frame_range[0]), act)
        for p in self.o.pose.bones:
            p.rotation_quaternion = Quaternion()
            p.location = (0, 0, 0)

    def idle(self):
        self.start("idle")
        n = 120
        for f in range(0, n + 1, 5):
            t = f / n * 2 * math.pi
            breath = math.sin(t * 2)
            shift = math.sin(t)
            turns = self.arms((1.5 * math.sin(t * 2 - 0.5), 1.5 * math.sin(t * 2 - 0.9)), 14 + 1.2 * breath, 14)
            turns |= {
                "spine_02": [(self.X, -1.4 * breath)], "spine_03": [(self.X, -1.0 * breath)],
                "neck_01": [(self.X, 1.2 * breath)], "head": [(self.Y, 2.4 * math.sin(t - 0.4)), (self.Z, 5 * math.sin(t))],
            }
            for s in ("_l", "_r"):
                th, kn = self.leg(s, (self.ankle[s].y, self.ankle[s].z), -0.003 + 0.0015 * breath)
                turns["thigh" + s], turns["calf" + s], turns["foot" + s] = [(self.X, th)], [(self.X, kn)], [(self.X, -th - kn)]
            turns |= self.tail(t * 2, 9)
            self.pose(f, turns, (0, 0, -0.003 + 0.0015 * breath))
            _ = shift

    def foot_at(self, phase):
        """Where a foot is in its cycle: (forward offset, height, pitch)."""
        p = phase % 1
        if p < STAND:
            k = p / STAND
            return STEP / 2 - STEP * k, 0.0, 0.0 if k < 0.75 else (k - 0.75) / 0.25 * 16
        k = (p - STAND) / (1 - STAND)
        ease = k * k * (3 - 2 * k)
        return -STEP / 2 + STEP * ease, LIFT * math.sin(math.pi * k), 16 + 26 * math.sin(math.pi * min(1, k * 1.5)) * (k < 0.67) - 32 * k if k < 0.67 else -8 * (1 - (k - 0.67) / 0.33)

    def walk(self):
        self.start("walk")
        for f in range(WALK + 1):
            ph = f / WALK
            t = ph * 2 * math.pi
            # Lowest over the standing foot, highest in the little flight between two steps.
            bob = BOB[0] - BOB[2] * BOB[1] * math.cos(2 * t - 2 * math.pi * STAND)
            swing = ARMS[0] * math.cos(t - 0.4)
            turns = self.arms((swing, -swing), 13, ARMS[1])
            for s, off in (("_l", 0.0), ("_r", 0.5)):
                fwd, high, pitch = self.foot_at(ph + off)
                # The heel comes up round the ball of the foot, which stays where it is.
                up = math.radians(max(0, pitch))
                back, tall = self.ankle[s].y - self.ball[s].y, self.ankle[s].z - self.ball[s].z
                fwd += back * (1 - math.cos(up)) + tall * math.sin(up)
                high += back * math.sin(up) - tall * (1 - math.cos(up))
                th, kn = self.leg(s, (self.ankle[s].y - fwd, self.ankle[s].z + high), bob)
                turns["thigh" + s], turns["calf" + s] = [(self.X, th)], [(self.X, kn)]
                turns["foot" + s] = [(self.X, pitch - th - kn)]
            side = math.cos(t - 0.3)
            turns |= {
                "pelvis": [], "spine_01": [(self.X, 3), (self.Z, 5 * side)], "spine_03": [(self.X, 2), (self.Z, -9 * side)],
                "neck_01": [(self.X, -3), (self.Z, 3 * side)], "head": [(self.X, -1.5 + 1.5 * math.cos(2 * t)), (self.Y, 1.8 * side)],
            }
            turns |= self.tail(t, 15, 6)
            self.pose(f, turns, (0, 0, bob))

    def point(self):
        self.start("point")
        for f, k in ((0, 0), (5, 0.15), (11, 1.08), (15, 1.0), (40, 1.0), (50, 0.1), (56, 0)):
            turns = self.arms((0, 0), 14, 14)
            turns["upperarm_r"] = [(self.Y, -14 * (1 - k) + 12 * k), (self.X, -82 * k), (self.Z, 14 * k)]
            turns["lowerarm_r"] = [(self.X, -14 * (1 - k))]
            turns |= {"spine_03": [(self.Z, 9 * k), (self.X, -2 * k)], "head": [(self.Z, -4 * k), (self.X, -4 * k)]}
            for finger in ("middle", "ring", "pinky"):
                for i in (1, 2, 3):
                    turns[f"{finger}_0{i}_r"] = [(self.X, 0)]
            turns |= self.tail(f / 9, 12, 5 * k)
            self.pose(f, turns)

    def wave(self):
        """The right hand goes up beside the head and waves; loops."""
        self.start("wave")
        n = 48
        for f in range(0, n + 1, 3):
            t = f / n * 2 * math.pi
            turns = self.arms((0, 0), 14, 14)
            turns["upperarm_r"] = [(self.Y, WAVE[0]), (self.X, WAVE[1])]
            turns["lowerarm_r"] = [(self.Y, WAVE[2] + 17 * math.sin(t * 2))]
            turns["hand_r"] = [(self.Y, 9 * math.sin(t * 2 - 0.7))]
            turns |= {"head": [(self.Y, 3 * math.sin(t)), (self.X, -2)], "spine_03": [(self.Y, -2.5 + 1.2 * math.sin(t * 2))]}
            for s in ("_l", "_r"):
                th, kn = self.leg(s, (self.ankle[s].y, self.ankle[s].z), -0.003)
                turns["thigh" + s], turns["calf" + s], turns["foot" + s] = [(self.X, th)], [(self.X, kn)], [(self.X, -th - kn)]
            self.pose(f, turns, (0, 0, -0.003))

    def celebrate(self):
        self.start("celebrate")
        n = 36
        for f in range(0, n + 1, 2):
            ph = f / n * 2  # two hops
            up = max(0.0, math.sin((ph % 1) * 2 * math.pi - 0.9))
            crouch = max(0.0, -math.sin((ph % 1) * 2 * math.pi - 0.9))
            bob = 0.11 * up - 0.035 * crouch
            wave = 9 * math.sin(ph * 2 * math.pi)
            turns = {}
            for s, side in (("_l", 1), ("_r", -1)):
                turns["upperarm" + s] = [(self.Y, (-86 + wave * side) * side), (self.X, -10)]
                turns["lowerarm" + s] = [(self.Y, -16 * side)]
                lift = max(0.0, bob) * 0.92
                th, kn = self.leg(s, (self.ankle[s].y, self.ankle[s].z + lift), bob)
                turns["thigh" + s], turns["calf" + s] = [(self.X, th)], [(self.X, kn)]
                turns["foot" + s] = [(self.X, -th - kn + 26 * up)]
            turns |= {"spine_02": [(self.X, 5 * crouch - 3 * up)], "head": [(self.X, -7 * up + 3 * crouch), (self.Y, 4 * math.sin(ph * math.pi))]}
            turns |= self.tail(ph * 2 * math.pi, 18, 10)
            self.pose(f, turns, (0, 0, bob))

    def sit(self):
        self.start("sit")
        n = 90
        for f in range(0, n + 1, 5):
            t = f / n * 2 * math.pi
            turns = {}
            for s, side in (("_l", 1), ("_r", -1)):
                turns["thigh" + s] = [(self.Y, -5 * side), (self.X, -84)]
                turns["calf" + s] = [(self.X, 72)]
                turns["foot" + s] = [(self.X, 6)]
                turns["upperarm" + s] = [(self.Y, 16 * side), (self.X, -48 + 2 * math.sin(t + side))]
                turns["lowerarm" + s] = [(self.X, -28)]
            turns |= {"spine_02": [(self.X, -1.2 * math.sin(t * 2))], "head": [(self.Z, 6 * math.sin(t)), (self.Y, 2 * math.sin(t - 0.5))]}
            turns |= self.tail(t * 2, 8)
            self.pose(f, turns, (0, 0, 0))


def check_walk(rigged):
    """How far a standing foot slides over the ground, and the speed the walk is made for."""
    speed = STEP / (STAND * WALK / FPS)
    s = bpy.context.scene
    worst, low = 0.0, 1.0
    first = None
    for f in range(0, int(STAND * WALK) + 1):
        s.frame_set(f)
        bpy.context.view_layer.update()
        p = rigged.pose.bones["ball_l"].head
        ground = p.y - speed * f / FPS
        first = ground if first is None else first
        worst = max(worst, abs(ground - first))
        low = min(low, p.z)
    print(f"rig: walk made for {speed:.2f} m/s, standing foot slides {worst * 1000:.1f} mm at most")


def clear(rigged):
    """Takes a rigged character out of the scene, movements too."""
    for o in [*rigged.children, rigged]:
        bpy.data.objects.remove(o)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)


def export(rigged, path, pictures):
    # Our models look along -Z in the game; the file format turns Blender's front to +Z.
    rigged.rotation_euler = (0, 0, math.pi)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    rigged.select_set(True)
    for c in rigged.children:
        c.select_set(True)
    bpy.context.view_layer.objects.active = rigged
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_apply=False, export_animations=True,
        export_animation_mode="NLA_TRACKS", export_skins=True, export_all_influences=False, export_yup=True,
        export_image_format="AUTO" if pictures else "NONE", export_morph=True, export_morph_normal=True, export_tangents=False, export_force_sampling=True, export_optimize_animation_size=True,
    )
    rigged.rotation_euler = (0, 0, 0)
