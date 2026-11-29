"""Builds the spare-button platform (a classic four-hole sewing button) and exports art/models/button.glb.

Run headless:
  blender.exe --background --factory-startup --python art/blender/build_button.py -- <project root>

Real size, matching the game's collision (radius 0.85 m, 0.3 m thick), origin at the centre, Y up in Godot.
A rounded outer edge, a raised rim round a dished middle and four thread holes with softened lips.
No material: the game gives every button a shiny colour of its own.
"""
import sys
import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = argv[0] if argv else "."

R = 0.85  # outer radius
H = 0.3  # thickness
DISH_R = 0.66  # the raised rim starts here
DISH_DEPTH = 0.075
HOLE_R = 0.085
HOLE_OFF = 0.19

bpy.ops.wm.read_factory_settings(use_empty=True)


def apply_all(obj):
    bpy.context.view_layer.objects.active = obj
    for m in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def boolean(obj, cutter):
    mod = obj.modifiers.new("cut", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = "EXACT"
    mod.object = cutter
    apply_all(obj)
    bpy.data.objects.remove(cutter, do_unlink=True)


bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=R, depth=H, location=(0, 0, 0))
btn = bpy.context.active_object
btn.name = "button"

# the dish on both faces: a squashed sphere pressed into each side, leaving a rim round the edge
for side in (1.0, -1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=96, ring_count=48, radius=1.0, location=(0, 0, 0))
    dish = bpy.context.active_object
    depth = DISH_DEPTH if side > 0 else DISH_DEPTH * 0.5
    dish.scale = (DISH_R, DISH_R, 0.16)
    dish.location = (0, 0, side * (H * 0.5 + 0.16 - depth))
    bpy.context.view_layer.update()
    boolean(btn, dish)

# four thread holes straight through
for hx in (-HOLE_OFF, HOLE_OFF):
    for hy in (-HOLE_OFF, HOLE_OFF):
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=HOLE_R, depth=H * 3.0, location=(hx, hy, 0))
        boolean(btn, bpy.context.active_object)

# soften every hard edge (outer edge, rim lip, hole lips), then smooth the shading
bev = btn.modifiers.new("bevel", "BEVEL")
bev.width = 0.035
bev.segments = 5
bev.limit_method = "ANGLE"
bev.angle_limit = 0.6
bev.harden_normals = False
apply_all(btn)
bpy.ops.object.select_all(action="DESELECT")
btn.select_set(True)
bpy.context.view_layer.objects.active = btn
bpy.ops.object.shade_smooth()
wn = btn.modifiers.new("wn", "WEIGHTED_NORMAL")
wn.keep_sharp = False
apply_all(btn)

bpy.ops.export_scene.gltf(
    filepath=ROOT + "/art/models/button.glb",
    export_format="GLB",
    export_yup=True,
    use_selection=True,
    export_materials="NONE",
)
print("BUTTON EXPORT OK", len(btn.data.polygons), "faces")
