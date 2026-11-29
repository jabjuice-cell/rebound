"""Builds Knit's craft scissors and exports art/models/scissors.glb.

Run headless:
  blender.exe --background --factory-startup --python art/blender/build_scissors.py -- <project root>

Two halves, "half_a" and "half_b", each with its origin on the pivot screw so the game opens them by turning
each half about the screw (Godot +Y). In Godot space the blades point along +Z, the handle loops sit behind
(-Z), and the blades lie flat in the XZ plane. Unit size: about 0.2 m of blade (the game scales it up).
Each half crosses over at the pivot like real scissors: blade on one side, its finger loop on the other.
"""
import math
import sys

import bmesh
import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = argv[0] if argv else "."

bpy.ops.wm.read_factory_settings(use_empty=True)


def g(x, y, z):
    """Godot (x, y up, z forward) to Blender (x, y back, z up)."""
    return (x, -z, y)


def material(name, rgb, metal, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    return m


STEEL = material("scissors_steel", (0.82, 0.84, 0.88), 1.0, 0.22)
HANDLE = material("scissors_handle", (0.9, 0.12, 0.14), 0.0, 0.25)


def slab(name, outline, y0, y1, mat):
    """A flat piece from a 2D outline (x, z in Godot space), between heights y0 and y1, softly bevelled."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    lo = [bm.verts.new(g(x, y0, z)) for x, z in outline]
    face = bm.faces.new(lo)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    for v in [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.z += (y1 - y0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(mat)
    bev = ob.modifiers.new("bev", "BEVEL")
    bev.width = 0.0018
    bev.segments = 2
    return ob


def ring(name, cx, cz, rx, rz, tube, y, mat):
    """An oval finger loop lying flat."""
    bpy.ops.mesh.primitive_torus_add(major_segments=40, minor_segments=12, major_radius=1.0, minor_radius=tube / ((rx + rz) * 0.5),
                                     location=g(cx, y, cz))
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = (rx, rz, (rx + rz) * 0.5)
    ob.data.materials.append(mat)
    return ob


def shank(name, pts, r, mat):
    """A round plastic arm from the pivot out to the loop (a bevelled curve)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = r
    cu.bevel_resolution = 4
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(pts) - 1)
    for bp, p in zip(sp.bezier_points, pts):
        bp.co = g(*p)
        bp.handle_left_type = bp.handle_right_type = "AUTO"
    ob = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(ob)
    cu.materials.append(mat)
    return ob


def half(name, side, y):
    """side = +1: blade on +x, loop on -x (and the other way round for -1). y = this half's height (they overlap)."""
    t = 0.0065  # blade thickness
    blade = [(0.0, -0.012), (0.0, 0.206)]  # the straight cutting edge, out to the tip
    for f in (0.19, 0.16, 0.12, 0.08, 0.04, 0.0, -0.016):  # the curved back of the blade, wide at the pivot
        w = 0.034 * math.sin(min(max((0.21 - f) / 0.21, 0.0), 1.0) * math.pi * 0.5) ** 0.7
        blade.append((w, f))
    blade.append((0.012, -0.024))
    outline = [(side * x, z) for x, z in blade]
    if side < 0:
        outline.reverse()
    parts = [slab(name + "_blade", outline, y - t * 0.5, y + t * 0.5, STEEL)]
    loop_c = (-side * 0.05, -0.1)
    parts.append(shank(name + "_shank", [(side * 0.012, y, -0.018), (-side * 0.012, y, -0.045), (loop_c[0] * 0.75, y, loop_c[1] + 0.03)], 0.011, HANDLE))
    parts.append(ring(name + "_loop", loop_c[0], loop_c[1], 0.042 if side > 0 else 0.036, 0.032, 0.0115, y, HANDLE))
    if side > 0:  # the pivot screw goes through both halves
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.011, depth=0.02, location=g(0.0, 0.0, 0.0))
        screw = bpy.context.active_object
        screw.data.materials.append(STEEL)
        parts.append(screw)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    bpy.ops.object.shade_smooth()
    return ob


a = half("half_a", 1.0, 0.0038)
b = half("half_b", -1.0, -0.0038)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=ROOT + "/art/models/scissors.glb", export_format="GLB", export_yup=True, use_selection=True)
print("SCISSORS EXPORT OK", len(a.data.polygons), len(b.data.polygons))
