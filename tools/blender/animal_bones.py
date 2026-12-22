"""A few bones inside the animals, so that the game can move their legs, neck, head and tail
(game/art/animal_moves.gd). The builders tag every point with the part it belongs to (`b.tag`);
here the parts get their bones. Everything faces +Y, metres, z up; all bones stand upright, so that
they share one rest direction."""
import bpy

BODY = "Body"


def smooth(low, high, v):
    t = max(0.0, min(1.0, (v - low) / (high - low)))
    return t * t * (3 - 2 * t)


# neck / head / tail: where they turn; bend(x, y, z): how much a point of the body's skin follows the neck
# (or the head, for those without a neck of their own); knee: height; legs: (name, x, y, top).
RIGS = {
    "Cow": {"neck": (0, 0.62, 1.04), "head": (0, 1.00, 1.36), "tail": (0, -0.92, 1.17), "bend": lambda x, y, z: smooth(0.48, 1.00, y), "knee": 0.42,
            "legs": [("FL", -0.185, 0.44, 0.80), ("FR", 0.185, 0.44, 0.80), ("BL", -0.20, -0.66, 0.80), ("BR", 0.20, -0.66, 0.80)]},
    "Sheep": {"neck": (0, 0.40, 0.80), "head": (0, 0.59, 1.00), "tail": (0, -0.61, 0.75), "bend": lambda x, y, z: smooth(0.32, 0.60, y), "knee": 0.27,
              "legs": [("FL", -0.145, 0.27, 0.50), ("FR", 0.145, 0.27, 0.50), ("BL", -0.15, -0.38, 0.50), ("BR", 0.15, -0.38, 0.50)]},
    "Pig": {"head": (0, 0.42, 0.52), "tail": (0, -0.62, 0.55), "bend": lambda x, y, z: smooth(0.30, 0.56, y), "knee": 0.20,
            "legs": [("FL", -0.145, 0.30, 0.38), ("FR", 0.145, 0.30, 0.38), ("BL", -0.15, -0.42, 0.38), ("BR", 0.15, -0.42, 0.38)]},
    "Dog": {"neck": (0, 0.26, 0.47), "head": (0, 0.33, 0.60), "tail": (0, -0.33, 0.46), "bend": lambda x, y, z: smooth(0.45, 0.60, z) * smooth(0.12, 0.27, y), "knee": 0.19,
            "legs": [("FL", -0.082, 0.20, 0.42), ("FR", 0.082, 0.20, 0.42), ("BL", -0.082, -0.24, 0.42), ("BR", 0.082, -0.24, 0.42)]},
    "Cat": {"neck": (0, 0.24, 0.42), "head": (0, 0.29, 0.54), "tail": (0, -0.32, 0.40), "bend": lambda x, y, z: smooth(0.38, 0.52, z) * smooth(0.12, 0.27, y), "knee": 0.17,
            "legs": [("FL", -0.066, 0.18, 0.34), ("FR", 0.066, 0.18, 0.34), ("BL", -0.07, -0.22, 0.34), ("BR", 0.07, -0.22, 0.34)]},
    "Lion": {"neck": (0, 0.42, 0.92), "head": (0, 0.52, 1.10), "tail": (0, -0.70, 0.90), "bend": lambda x, y, z: smooth(0.36, 0.60, y), "knee": 0.37,
             "legs": [("FL", -0.135, 0.34, 0.74), ("FR", 0.135, 0.34, 0.74), ("BL", -0.14, -0.52, 0.74), ("BR", 0.14, -0.52, 0.74)]},
    "Duck": {"head": (0, 0.155, 0.36), "bend": lambda x, y, z: smooth(0.31, 0.44, z) * smooth(0.04, 0.13, y),
             "legs": [("FL", -0.07, 0.0, 0.14), ("FR", 0.07, 0.0, 0.14)]},
}


def rig(b, obj):
    """Puts the bones of RIGS[b.name] into the finished mesh."""
    plan = RIGS[b.name]
    bones = [(BODY, None, (0, 0, 0))]
    if "neck" in plan:
        bones.append(("Neck", BODY, plan["neck"]))
    bones.append(("Head", "Neck" if "neck" in plan else BODY, plan["head"]))
    if "tail" in plan:
        bones.append(("Tail", BODY, plan["tail"]))
    for name, x, y, top in plan["legs"]:
        bones.append(("Leg" + name, BODY, (x, y, top)))
        if "knee" in plan:
            bones.append(("Shin" + name, "Leg" + name, (x, y, plan["knee"])))
    frame = bpy.data.objects.new("Bones", bpy.data.armatures.new("Bones"))
    bpy.context.collection.objects.link(frame)
    bpy.context.view_layer.objects.active = frame
    bpy.ops.object.mode_set(mode="EDIT")
    made = {}
    for name, parent, at in bones:
        bone = made[name] = frame.data.edit_bones.new(name)
        bone.head, bone.tail, bone.roll = at, (at[0], at[1], at[2] + 0.1), 0.0
        bone.parent = made.get(parent)
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = {name: obj.vertex_groups.new(name=name) for name, _, _ in bones}
    follows = "Neck" if "neck" in plan else "Head"
    for i, (tag, (x, y, z)) in enumerate(zip(b.tags, b.verts)):
        shares = {tag: 1.0}
        if tag == BODY:
            k = plan["bend"](x, y, z)
            shares = {BODY: 1 - k, follows: k}
        elif tag.startswith("Leg") and "knee" in plan:
            k = 1 - smooth(plan["knee"] - 0.05, plan["knee"] + 0.05, z)
            shares = {tag: 1 - k, tag.replace("Leg", "Shin"): k}
        for name, share in shares.items():
            if share > 0.001:
                groups[name].add([i], share, "REPLACE")
    obj.parent = frame
    obj.modifiers.new("Bones", "ARMATURE").object = frame
