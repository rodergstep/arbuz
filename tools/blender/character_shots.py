"""Clay pictures of whatever is in the scene: front, side, back, three quarter, face, hand."""
import bpy
from mathutils import Vector

PX = 1.26 / 1412.0
VIEWS = {
    # name: direction to the camera, middle (x, y drawing, f), height shown in drawing units
    "front": ((0, -1, 0), (0, 720, 0), 1600), "side": ((-1, 0, 0), (0, 720, 0), 1600),
    "back": ((0, 1, 0), (0, 720, 0), 1600), "three": ((-0.7, -1, 0.25), (0, 720, 0), 1600),
    "face": ((0.0, -1, 0.0), (0, 400, 0), 640), "face3": ((-0.75, -1, 0.05), (0, 400, 0), 640),
    "hand": ((-0.3, -1, 0.1), (-300, 1050, 0), 330), "feet": ((-0.7, -1, 0.5), (0, 1400, 40), 480),
}


def shoot(folder, names=None, engine="BLENDER_WORKBENCH", size=1600, ground=1520):
    s = bpy.context.scene
    s.render.engine = engine
    s.view_settings.view_transform = "Standard"
    if engine == "BLENDER_WORKBENCH":
        s.display.shading.light = "STUDIO"
        s.display.shading.color_type = "MATERIAL"
        s.display.shading.show_cavity = True
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = size * 3 // 4, size
    c = bpy.data.cameras.new("shot")
    c.type = "ORTHO"
    o = bpy.data.objects.new("shot", c)
    s.collection.objects.link(o)
    s.camera = o
    for name in names or VIEWS:
        d, t, high = VIEWS[name]
        d = Vector(d).normalized()
        t = Vector((t[0] * PX, -t[2] * PX, (ground - (t[1] + (80 if high == 1600 else 0))) * PX))
        o.location = t + d * 6
        o.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        c.ortho_scale = high * PX
        s.render.filepath = f"{folder}/{name}.png"
        bpy.ops.render.render(write_still=True)
