"""Builds Knit, the crocheted yarn creature, in Blender and exports art/models/knit.glb.

Run headless:
  blender.exe --background --factory-startup --python art/blender/build_knit.py -- <project root> [preview.png]

Knit is made of rigid parts, each with its origin at its joint, so the game's own
deterministic procedural animation (walk cycle, tuck, squash, blink, the curl into a ball)
drives them exactly as before:
  knit_body   crocheted body          -> Player._body          (body centre)
  knit_smile  stitched smile          -> Player._body
  knit_eyes   two four-hole buttons   -> Player._iris          (eyes node, body (0, 0.1, 0.5))
  knit_thigh  upper leg               -> Player._hips[i]       (hip joint)
  knit_shin   lower leg + chunky foot -> Player._knees[i]      (knee joint)
  knit_arm    arm + mitt              -> Player._shoulders[i]  (shoulder joint)
  knit_ball   wound ball of yarn      -> Player._spin          (shown while curled)
Yarn meshes use greyscale stitch textures; the game tints them with the chosen yarn colour.
Coordinates below are written in Godot space (x right, y up, +z = the way Knit faces).
"""
import math
import random
import sys

import bpy
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = argv[0] if argv else "."
PREVIEW = argv[1] if len(argv) > 1 else ""
TEX = ROOT + "/art/models/"
random.seed(11)


def g(x, y, z):
    """Godot space -> Blender space (the glTF exporter converts back)."""
    return Vector((x, -z, y))


# ---------------------------------------------------------------- scene
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def link(obj):
    scene.collection.objects.link(obj)
    return obj


def mesh_obj(name, verts, faces, uvs=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    if uvs is not None:
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    me.update()
    for p in me.polygons:
        p.use_smooth = True
    return link(bpy.data.objects.new(name, me))


# ---------------------------------------------------------------- materials
def yarn_mat(name, tex):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.92
    img = nt.nodes.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(TEX + tex + "_albedo.png")
    nt.links.new(img.outputs["Color"], bsdf.inputs["Base Color"])
    nimg = nt.nodes.new("ShaderNodeTexImage")
    nimg.image = bpy.data.images.load(TEX + tex + "_normal.png")
    nimg.image.colorspace_settings.name = "Non-Color"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 1.0
    nt.links.new(nimg.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def flat_mat(name, rgb, rough, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m


M_YARN = yarn_mat("knit_yarn", "crochet")
M_WOUND = yarn_mat("knit_wound", "wound")
M_BUTTON = flat_mat("knit_button", (0.22, 0.11, 0.05), 0.3)
M_HOLE = flat_mat("knit_hole", (0.03, 0.015, 0.01), 0.6)
M_THREAD = flat_mat("knit_thread", (0.9, 0.82, 0.62), 0.85)
M_STITCH = flat_mat("knit_stitch", (0.2, 0.09, 0.04), 0.9)


def set_mat(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


# ---------------------------------------------------------------- shapes
def lathe(name, profile, seg=28, u_rep=2.0, v_rep=1.0, wobble=0.0):
    """Surface of revolution round Godot's y axis. profile = [(radius, y), ...] top to bottom.
    UVs tile the crochet texture: u_rep tiles round, v_rep tiles down."""
    verts, uvs, faces = [], [], []
    rings = len(profile)
    for i, (r, y) in enumerate(profile):
        for j in range(seg + 1):
            a = j / seg * math.tau
            rr = r * (1.0 + wobble * math.sin(a * 3 + i * 1.7) * math.sin(i * 0.9))
            verts.append(g(rr * math.sin(a), y, rr * math.cos(a)))
            uvs.append((j / seg * u_rep, 1.0 - i / (rings - 1) * v_rep))
    for i in range(rings - 1):
        for j in range(seg):
            a = i * (seg + 1) + j
            b = a + seg + 1
            faces.append((a, a + 1, b + 1, b))
    return mesh_obj(name, verts, faces, uvs)


def dome(r_top, y_top, r, y_mid, r_bot, y_bot, n=10):
    """Profile for a rounded capsule-ish blob."""
    prof = []
    for k in range(n + 1):  # top cap
        t = k / n * math.pi * 0.5
        prof.append((r * math.sin(t) + 1e-4, y_mid + (y_top - y_mid) * math.cos(t)))
    for k in range(1, n + 1):  # bottom cap
        t = k / n * math.pi * 0.5
        prof.append((r * math.cos(t) + 1e-4, y_mid - (y_mid - y_bot) * math.sin(t)))
    return prof


def tube(r0, r1, length, n=12, cap=0.6):
    """A chunky knitted limb hanging down from its joint, rounded at both ends."""
    prof = []
    for k in range(5):
        t = k / 4 * math.pi * 0.5
        prof.append((r0 * math.sin(t) + 1e-4, r0 * cap * math.cos(t)))
    for k in range(1, n):
        f = k / n
        prof.append((r0 + (r1 - r0) * f, -length * f))
    for k in range(5):
        t = k / 4 * math.pi * 0.5
        prof.append((r1 * math.cos(t) + 1e-4, -length - r1 * cap * math.sin(t)))
    return prof


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


def prim_cyl(r, depth, seg=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=depth)
    return bpy.context.active_object


def prim_box(sx, sy, sz):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.active_object
    o.scale = (sx, sy, sz)
    bpy.ops.object.transform_apply(scale=True)
    return o


def aim(o, normal_godot, pos_godot, spin=0.0):
    """Point the object's local +Z (cylinder axis) along a Godot-space normal, at a Godot position."""
    n = g(*normal_godot).normalized()
    rot = Vector((0, 0, 1)).rotation_difference(n).to_matrix().to_4x4()
    o.matrix_world = Matrix.Translation(g(*pos_godot)) @ rot @ Matrix.Rotation(spin, 4, "Z")


def apply_all(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


# ---------------------------------------------------------------- body
BODY_R = 0.475
body = lathe("knit_body", dome(0, BODY_R * 0.96, BODY_R, 0.0, 0, -BODY_R * 0.9, 14), seg=40, u_rep=2.0, v_rep=1.0, wobble=0.025)
set_mat(body, M_YARN)
sub = body.modifiers.new("smooth", "SUBSURF")
sub.levels = 1

# stitched smile: short dark stitches along an arc on the front, below the eyes
stitches = []
for k in range(7):
    t = (k - 3) / 3.0
    x = t * 0.15
    y = -0.06 - 0.055 * (1.0 - t * t)
    z = math.sqrt(max(BODY_R * BODY_R - x * x - y * y, 0.0)) + 0.02
    s = prim_cyl(0.017, 0.055, 8)
    tangent = Vector((1.0, 0.11 * t * 2.0, 0.0)).normalized()
    s.rotation_mode = "QUATERNION"
    s.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(g(*tangent).normalized())
    s.location = g(x, y, z)
    apply_all(s)
    stitches.append(s)
smile = join(stitches, "knit_smile")
set_mat(smile, M_STITCH)

# ---------------------------------------------------------------- button eyes (relative to the eyes node)
EYE_NODE = Vector((0.0, 0.1, 0.5))
eye_parts = []
for side in (-1, 1):
    ex, ey = 0.19 * side, 0.1
    ez = math.sqrt(BODY_R * BODY_R - ex * ex - ey * ey)
    nrm = (ex / BODY_R, ey / BODY_R, ez / BODY_R)
    centre = Vector((ex, ey, ez)) + Vector(nrm) * 0.012
    local = centre - EYE_NODE
    btn = prim_cyl(0.12, 0.035, 32)
    bev = btn.modifiers.new("bevel", "BEVEL")
    bev.width = 0.01
    bev.segments = 3
    set_mat(btn, M_BUTTON)
    aim(btn, nrm, tuple(local))
    bpy.ops.object.select_all(action="DESELECT")
    btn.select_set(True)
    bpy.context.view_layer.objects.active = btn
    bpy.ops.object.modifier_apply(modifier="bevel")
    apply_all(btn)
    eye_parts.append(btn)
    # rim: a raised ring like a real sewing button
    bpy.ops.mesh.primitive_torus_add(major_radius=0.1, minor_radius=0.013, major_segments=32, minor_segments=8)
    rim = bpy.context.active_object
    set_mat(rim, M_BUTTON)
    aim(rim, nrm, tuple(local + Vector(nrm) * 0.018))
    apply_all(rim)
    eye_parts.append(rim)
    for hx, hy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):  # four holes
        h = prim_cyl(0.014, 0.012, 12)
        set_mat(h, M_HOLE)
        aim(h, nrm, (0, 0, 0))
        off = h.matrix_world.to_3x3() @ Vector((hx * 0.032, hy * 0.032, 0.0))
        loc_b = g(*(local + Vector(nrm) * 0.016)) + off
        h.matrix_world = Matrix.Translation(loc_b) @ h.matrix_world.to_3x3().to_4x4()
        apply_all(h)
        eye_parts.append(h)
    for a in (math.pi * 0.25, -math.pi * 0.25):  # the X stitch across the holes
        th = prim_box(0.014, 0.105, 0.01)
        set_mat(th, M_THREAD)
        aim(th, nrm, tuple(local + Vector(nrm) * 0.021), a)
        apply_all(th)
        eye_parts.append(th)
eyes = join(eye_parts, "knit_eyes")

# ---------------------------------------------------------------- limbs (origin = joint)
thigh = lathe("knit_thigh", tube(0.115, 0.1, 0.27), seg=20, u_rep=1.0, v_rep=0.5)
set_mat(thigh, M_YARN)

# knee to foot is 0.28 in the game (the old boot sat at knee (0, -0.28, 0.06)); sole ~0.42 below the knee
shin_leg = lathe("knit_shin_leg", tube(0.1, 0.11, 0.2), seg=20, u_rep=1.0, v_rep=0.4)
foot = lathe("knit_foot", dome(0, 0.1, 0.14, 0.0, 0, -0.1, 8), seg=20, u_rep=1.0, v_rep=0.5)
foot.scale = (1.0, 1.35, 1.0)  # long toward the front (Blender -y = Godot +z)
foot.location = g(0.0, -0.31, 0.06)
apply_all(foot)
shin = join([shin_leg, foot], "knit_shin")
set_mat(shin, M_YARN)

arm_tube = lathe("knit_arm_tube", tube(0.08, 0.07, 0.14), seg=18, u_rep=1.0, v_rep=0.35)
mitt = lathe("knit_mitt", dome(0, 0.11, 0.115, 0.0, 0, -0.1, 8), seg=18, u_rep=1.0, v_rep=0.5)
mitt.location = g(0, -0.22, 0)
apply_all(mitt)
thumb = lathe("knit_thumb", tube(0.04, 0.035, 0.05), seg=12, u_rep=0.5, v_rep=0.2)
thumb.rotation_euler = (math.radians(-55), 0, 0)
thumb.location = g(0, -0.17, 0.09)
apply_all(thumb)
arm = join([arm_tube, mitt, thumb], "knit_arm")
set_mat(arm, M_YARN)

# ---------------------------------------------------------------- the curled-up ball of yarn
ball_parts = []
core = lathe("knit_ball_core", dome(0, 0.49, 0.49, 0.0, 0, -0.49, 14), seg=40, u_rep=2.0, v_rep=1.0)
set_mat(core, M_WOUND)
ball_parts.append(core)
for k in range(9):  # strands wound over the top at crossing angles
    bpy.ops.mesh.primitive_torus_add(major_radius=0.5, minor_radius=0.018, major_segments=64, minor_segments=8)
    w = bpy.context.active_object
    w.rotation_euler = (random.uniform(0, math.pi), random.uniform(0, math.pi), random.uniform(0, math.pi))
    apply_all(w)
    uvl = w.data.uv_layers.active
    for d in uvl.data:
        d.uv = (d.uv[0] * 4.0, d.uv[1] * 0.3)
    set_mat(w, M_WOUND)
    ball_parts.append(w)
ball = join(ball_parts, "knit_ball")
set_mat(ball, M_WOUND)

# ---------------------------------------------------------------- export
for o in scene.objects:
    o.location = (0, 0, 0)
bpy.ops.export_scene.gltf(
    filepath=ROOT + "/art/models/knit.glb",
    export_format="GLB",
    export_yup=True,
    export_apply=True,
    export_animations=False,
)
print("KNIT EXPORT OK")

# ---------------------------------------------------------------- optional preview render (assembled pose)
if PREVIEW:
    for m in (M_YARN, M_WOUND):  # tint the yarn mustard for the preview (the game tints it itself)
        nt = m.node_tree
        img = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[7].default_value = (0.86, 0.55, 0.08, 1.0)
        nt.links.new(img.outputs["Color"], mix.inputs[6])
        nt.links.new(mix.outputs[2], nt.nodes["Principled BSDF"].inputs["Base Color"])
    place = {
        "knit_body": (0, 0, 0), "knit_smile": (0, 0, 0), "knit_eyes": tuple(EYE_NODE),
        "knit_ball": (1.3, 0, 0),
    }
    for name, p in place.items():
        scene.objects[name].location = g(*p)
    for side in (-1, 1):
        for name, p in (("knit_thigh", (0.2 * side, -0.36, 0)), ("knit_shin", (0.2 * side, -0.64, 0.0)), ("knit_arm", (0.5 * side, -0.02, 0))):
            src = scene.objects[name]
            o = src if side == -1 else link(bpy.data.objects.new(name + "_r", src.data))
            o.location = g(*p)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    link(cam)
    cam.location = g(1.0, 0.4, 3.6)
    cam.rotation_euler = (g(0.55, -0.2, 0) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
    link(sun)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.62, 0.7, 1)
    scene.world = world
    scene.camera = cam
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            continue
    if scene.render.engine == "CYCLES":
        scene.cycles.samples = 32
    scene.render.resolution_x = 960
    scene.render.resolution_y = 600
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("PREVIEW OK", scene.render.engine)
