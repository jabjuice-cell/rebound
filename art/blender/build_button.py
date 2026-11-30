"""Builds the spare-button platforms (sewing buttons in several styles) and exports art/models/button.glb.

Run headless:
  blender.exe --background --factory-startup --python art/blender/build_button.py -- <project root>

Every style fits the game's collision (radius 0.85 m) with its top face at y = +0.15 (the collision top), so
Knit always stands at the same height; the thickness below varies. Origin at the collision centre, Y up in Godot.
Each style is its own mesh object, named btn_<style>. No materials: the game colours every button itself.
"""
import math
import sys

import bmesh
import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = argv[0] if argv else "."
R = 0.85
TOP = 0.15

bpy.ops.wm.read_factory_settings(use_empty=True)


def apply_all(obj):
    bpy.context.view_layer.objects.active = obj
    for m in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def boolean(obj, cutter, op="DIFFERENCE"):
    mod = obj.modifiers.new("b", "BOOLEAN")
    mod.operation = op
    mod.solver = "EXACT"
    mod.object = cutter
    apply_all(obj)
    bpy.data.objects.remove(cutter, do_unlink=True)


def outline(kind, n=128):
    """2D outline points (x, y in Blender = x, -z in Godot)."""
    pts = []
    for i in range(n):
        a = i / n * math.tau
        if kind == "square":  # a rounded square (superellipse)
            c, s = math.cos(a), math.sin(a)
            e = 4.0
            r = R * 0.9 / (abs(c) ** e + abs(s) ** e) ** (1.0 / e)
        elif kind == "flower":  # eight soft scallops
            r = R * (0.9 + 0.1 * math.cos(8 * a))
        else:
            r = R
        pts.append((r * math.cos(a), r * math.sin(a)))
    return pts


def prism(name, kind, thick):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, TOP - thick)) for x, y in outline(kind)]
    face = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.z = TOP
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def sphere(rx, rz, z):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=96, ring_count=48, radius=1.0, location=(0, 0, z))
    s = bpy.context.active_object
    s.scale = (rx, rx, rz)
    bpy.context.view_layer.update()
    return s


def style(name, kind="round", thick=0.3, dish=0.07, dish_r=0.64, dome=0.0, holes=4, hole_r=0.085, hole_off=0.19,
          edge=0.05, back_dish=0.035):
    ob = prism("btn_" + name, kind, thick)
    if dome > 0.0:  # a domed top: round the top edge off heavily
        bev = ob.modifiers.new("dome", "BEVEL")
        bev.width = dome
        bev.segments = 8
        bev.limit_method = "ANGLE"
        bev.profile = 0.5
        apply_all(ob)
    if dish > 0.0:  # a dished middle inside a raised rim
        boolean(ob, sphere(dish_r, 0.16, TOP + 0.16 - dish))
    if back_dish > 0.0:
        boolean(ob, sphere(dish_r, 0.16, TOP - thick - 0.16 + back_dish))
    if holes == 4:
        spots = [(-hole_off, -hole_off), (hole_off, -hole_off), (-hole_off, hole_off), (hole_off, hole_off)]
    else:
        spots = [(-hole_off, 0.0), (hole_off, 0.0)]
    for hx, hy in spots:
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=hole_r, depth=1.0, location=(hx, hy, TOP - thick * 0.5))
        boolean(ob, bpy.context.active_object)
    bev = ob.modifiers.new("soft", "BEVEL")
    bev.width = edge
    bev.segments = 5
    bev.limit_method = "ANGLE"
    bev.angle_limit = 0.6
    apply_all(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.shade_smooth()
    wn = ob.modifiers.new("wn", "WEIGHTED_NORMAL")
    apply_all(ob)
    return ob


made = [
    style("classic"),                                                              # four holes, rim and dish
    style("thin", thick=0.22, dish=0.03, dish_r=0.7, holes=2, hole_off=0.16, edge=0.04, back_dish=0.0),  # thin two-hole shirt button
    style("domed", thick=0.36, dish=0.0, dome=0.14, holes=4, hole_r=0.07, hole_off=0.16, back_dish=0.0),  # thick domed coat button
    style("rimmed", thick=0.32, dish=0.11, dish_r=0.58, holes=4, edge=0.06),        # wide rim, deep dish
    style("square", kind="square", thick=0.26, dish=0.05, dish_r=0.6, holes=4),    # rounded square
    style("flower", kind="flower", thick=0.28, dish=0.05, dish_r=0.55, holes=2, hole_off=0.15),  # scalloped flower
]
bpy.ops.object.select_all(action="DESELECT")
for ob in made:
    ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=ROOT + "/art/models/button.glb", export_format="GLB", export_yup=True,
                          use_selection=True, export_materials="NONE")
print("BUTTON EXPORT OK", [(o.name, len(o.data.polygons)) for o in made])
