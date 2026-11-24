"""Builds Knit from the concept sheet (design/ref/knit_reference.png) in Blender: one skinned,
rigged mesh plus animation clips, exported to art/models/knit.glb for the game.

Run headless (textures first: python art/blender/gen_textures.py art/models):
  blender.exe --background --factory-startup --python art/blender/build_knit.py -- <project root> [preview_dir]

Knit: a big round knitted head with dark four-hole button eyes (yellow X stitch) and a stitched smile,
a small round knitted body, chunky arms with mitten hands, chunky legs with round feet.
Curling up: Knit tucks into a ball while thick plied yarn wraps round it into a wound ball of yarn.

Clips (24 fps): idle-loop, run-loop, jump, fall-loop, curl (0 = standing, end = wound ball).
The game plays them through an AnimationPlayer it advances by hand each physics tick (deterministic),
and scrubs "curl" by its own curl amount.
Coordinates are written in Godot space (x, y up, +z = the way Knit faces); g() converts to Blender.
Origin = the player's capsule centre: feet at y = -0.8. The wound ball is centred at y = +0.25.
"""
import math
import random
import sys

import bpy
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ROOT = argv[0] if argv else "."
PREVIEW = argv[1] if len(argv) > 1 else ""
TEX = ROOT + "/art/models/"
random.seed(5)
FPS = 24


def g(x, y, z):
    return Vector((x, -z, y))


def gv(v):
    return g(v[0], v[1], v[2])


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS


def link(o):
    scene.collection.objects.link(o)
    return o


def activate(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


# ------------------------------------------------------------------ materials
def yarn_mat(name, tex, normal_strength=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.95
    img = nt.nodes.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(TEX + tex + "_albedo.png")
    nt.links.new(img.outputs["Color"], bsdf.inputs["Base Color"])
    nimg = nt.nodes.new("ShaderNodeTexImage")
    nimg.image = bpy.data.images.load(TEX + tex + "_normal.png")
    nimg.image.colorspace_settings.name = "Non-Color"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = normal_strength
    nt.links.new(nimg.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def flat_mat(name, rgb, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    return m


M_YARN = yarn_mat("knit_yarn", "crochet")          # tinted by the game (yarn colour)
M_WOUND = yarn_mat("knit_wound", "wound", 0.6)     # tinted by the game
M_BUTTON = flat_mat("knit_button", (0.025, 0.03, 0.05), 0.22)
M_HOLE = flat_mat("knit_hole", (0.005, 0.005, 0.008), 0.7)
M_THREAD = flat_mat("knit_thread", (0.95, 0.66, 0.08), 0.8)
M_STITCH = flat_mat("knit_stitch", (0.12, 0.05, 0.02), 0.9)
MATS = [M_YARN, M_WOUND, M_BUTTON, M_HOLE, M_THREAD, M_STITCH]


# ------------------------------------------------------------------ mesh building (raw lists, Godot space)
class Part:
    """Collects verts/faces/uvs/material index/bone weights; turned into one mesh at the end."""

    def __init__(self):
        self.v, self.f, self.uv, self.mi, self.w = [], [], [], [], []

    def add(self, verts, faces, uvs, mat, weight_fn):
        base = len(self.v)
        for p in verts:
            self.v.append(p)
            self.w.append(weight_fn(p))
        self.uv.extend(uvs)
        for fc in faces:
            self.f.append(tuple(base + i for i in fc))
            self.mi.append(MATS.index(mat))


BODY = Part()
BALL = Part()


def lathe(profile, centre, seg, u_rep, v_rep, axis_rot=None, wobble=0.0, swap_uv=False):
    """Surface of revolution round the local y axis; profile = [(radius, y)] top to bottom.
    axis_rot: a 3x3 (Godot space) applied before moving to centre."""
    verts, uvs, faces = [], [], []
    rings = len(profile)
    for i, (r, y) in enumerate(profile):
        for j in range(seg + 1):
            a = j / seg * math.tau
            rr = r * (1.0 + wobble * math.sin(a * 3 + i * 1.3) * math.sin(i * 0.7 + a))
            p = Vector((rr * math.sin(a), y, rr * math.cos(a)))
            if axis_rot is not None:
                p = axis_rot @ p
            verts.append(p + Vector(centre))
            uu, vv = j / seg * u_rep, 1.0 - i / (rings - 1) * v_rep
            uvs.append((vv, uu) if swap_uv else (uu, vv))
    for i in range(rings - 1):
        for j in range(seg):
            a = i * (seg + 1) + j
            b = a + seg + 1
            faces.append((a, a + 1, b + 1, b))
    return verts, faces, uvs


def dome(top, r, bot, n=10, squash_top=1.0):
    prof = []
    for k in range(n + 1):
        t = k / n * math.pi * 0.5
        prof.append((r * math.sin(t) + 1e-4, top * math.cos(t) * squash_top))
    for k in range(1, n + 1):
        t = k / n * math.pi * 0.5
        prof.append((r * math.cos(t) + 1e-4, -bot * math.sin(t)))
    return prof


def capsule(r0, r1, length, n=10):
    prof = []
    for k in range(6):
        t = k / 5 * math.pi * 0.5
        prof.append((r0 * math.sin(t) + 1e-4, r0 * 0.8 * math.cos(t)))
    for k in range(1, n):
        prof.append((r0 + (r1 - r0) * k / n, -length * k / n))
    for k in range(6):
        t = k / 5 * math.pi * 0.5
        prof.append((r1 * math.cos(t) + 1e-4, -length - r1 * 0.8 * math.sin(t)))
    return prof


def rot_between(a, b):
    return Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix()


def rigid(bone):
    return lambda p: {bone: 1.0}


# --- proportions from the concept sheet
HEAD_C = Vector((0.0, 0.33, 0.0))
HEAD_R = 0.38
TORSO_TOP, TORSO_C, TORSO_BOT = 0.08, -0.2, -0.44
HIP_Y, KNEE_Y, ANKLE_Y = -0.38, -0.56, -0.7
HIP_X = 0.12
SHOULDER = Vector((0.19, -0.06, 0.0))

# head (slightly wider than tall, like the sheet)
# the head is turned on its side (axis through the ears) so the stitch rows run cleanly over the top and
# down the face; the pinch points sit at the sides, under the eyes' line, where real amigurumi hides them too
v, f, uv = lathe(dome(HEAD_R * 1.0, HEAD_R, HEAD_R * 1.0, 16), (0, 0, 0), 48, 1.0, 0.55,
                 Matrix.Rotation(-math.pi * 0.5, 3, "Z") @ Matrix.Diagonal((1.0, 1.04, 1.0)), 0.018, True)
v = [Vector((p.x, p.y * (0.96 if p.y > 0 else 0.92), p.z)) + HEAD_C for p in v]
BODY.add(v, f, uv, M_YARN, rigid("head"))
# torso: a small round body under the head
v, f, uv = lathe(dome(TORSO_TOP - TORSO_C, 0.2, TORSO_C - TORSO_BOT, 10), (0, TORSO_C, 0), 30, 0.8, 0.4, None, 0.02)
BODY.add(v, f, uv, M_YARN, rigid("torso"))


def leg_weight(side):
    def w(p):
        t = (p.y - (KNEE_Y - 0.05)) / 0.1  # blend across the knee
        t = min(max(t, 0.0), 1.0)
        return {"thigh_%d" % side: t, "shin_%d" % side: 1.0 - t}
    return w


for side, sx in ((0, -1), (1, 1)):
    # leg: one chunky tube hip -> ankle, then a round foot pointing forward
    v, f, uv = lathe(capsule(0.095, 0.09, HIP_Y - ANKLE_Y), (sx * HIP_X, HIP_Y, 0), 20, 0.4, 0.25, None, 0.03)
    BODY.add(v, f, uv, M_YARN, leg_weight(side))
    v, f, uv = lathe(dome(0.07, 0.105, 0.06, 8), (0, 0, 0), 20, 0.4, 0.2, Matrix.Diagonal((1.0, 1.0, 1.4)))
    v = [p + Vector((sx * HIP_X, -0.735, 0.05)) for p in v]
    BODY.add(v, f, uv, M_YARN, rigid("shin_%d" % side))
    # arm: shoulder -> mitten hand, hanging down and out
    arm_dir = Vector((sx * 0.55, -1.0, 0.08)).normalized()
    R = rot_between((0, -1, 0), arm_dir)
    sh = Vector((sx * SHOULDER.x, SHOULDER.y, SHOULDER.z))
    v, f, uv = lathe(capsule(0.075, 0.07, 0.17), sh, 18, 0.35, 0.18, R, 0.03)
    BODY.add(v, f, uv, M_YARN, rigid("arm_%d" % side))
    hand_c = sh + arm_dir * 0.24
    v, f, uv = lathe(dome(0.085, 0.09, 0.08, 8), hand_c, 18, 0.35, 0.15, R)
    BODY.add(v, f, uv, M_YARN, rigid("arm_%d" % side))
    thumb_dir = (arm_dir * 0.3 + Vector((0, 0, 1))).normalized()
    v, f, uv = lathe(capsule(0.035, 0.03, 0.04), hand_c + arm_dir * 0.01 + Vector((0, 0, 0.06)), 10, 0.5, 0.2, rot_between((0, -1, 0), thumb_dir))
    BODY.add(v, f, uv, M_YARN, rigid("arm_%d" % side))


# --- face: button eyes and a stitched smile, all on the head
def on_head(yaw_deg, pitch_deg, lift=0.0):
    yw, pt = math.radians(yaw_deg), math.radians(pitch_deg)
    n = Vector((math.sin(yw) * math.cos(pt), math.sin(pt), math.cos(yw) * math.cos(pt)))
    return HEAD_C + Vector((n.x * HEAD_R * 1.04, n.y * HEAD_R, n.z * HEAD_R)) + n * lift, n


def disc(r, depth, seg):
    """Closed cylinder along +y, centred on the origin."""
    verts, faces, uvs = [], [], []
    for yy in (depth * 0.5, -depth * 0.5):
        for j in range(seg):
            a = j / seg * math.tau
            verts.append(Vector((r * math.sin(a), yy, r * math.cos(a))))
            uvs.append((0.0, 0.0))
    for j in range(seg):
        k = (j + 1) % seg
        faces.append((j, k, seg + k, seg + j))
    faces.append(tuple(range(seg - 1, -1, -1)))
    faces.append(tuple(seg + j for j in range(seg)))
    return verts, faces, uvs


def torus(R_, r_, segs, rings, ply=0.0, twist=0.0):
    """Torus round the local y axis. ply > 0 adds a twisted three-ply rope look."""
    verts, faces, uvs = [], [], []
    for i in range(segs + 1):
        th = i / segs * math.tau
        c = Vector((math.sin(th), 0.0, math.cos(th)))
        for j in range(rings + 1):
            ph = j / rings * math.tau
            rr = r_ * (1.0 + ply * math.cos(3.0 * ph - twist * th))
            p = c * (R_ + rr * math.cos(ph)) + Vector((0, rr * math.sin(ph), 0))
            verts.append(p)
            uvs.append((i / segs * R_ * 9.0, j / rings))
    for i in range(segs):
        for j in range(rings):
            a = i * (rings + 1) + j
            b = a + rings + 1
            faces.append((a, b, b + 1, a + 1))
    return verts, faces, uvs


def place(verts, normal, centre, spin=0.0):
    R = rot_between((0, 1, 0), normal) @ Matrix.Rotation(spin, 3, "Y")
    return [R @ p + centre for p in verts]


head_w = rigid("head")
for sx in (-1, 1):
    c, n = on_head(sx * 29.0, 5.0, 0.005)
    v, f, uv = disc(0.095, 0.03, 32)
    BODY.add(place(v, n, c + n * 0.008), f, uv, M_BUTTON, head_w)
    v, f, uv = torus(0.083, 0.013, 32, 8)  # raised rim
    BODY.add(place(v, n, c + n * 0.024), f, uv, M_BUTTON, head_w)
    for hx, hz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        v, f, uv = disc(0.014, 0.012, 10)
        v = [p + Vector((hx * 0.027, 0.0, hz * 0.027)) for p in v]
        BODY.add(place(v, n, c + n * 0.022), f, uv, M_HOLE, head_w)
    for a in (math.pi * 0.25, -math.pi * 0.25):  # yellow X stitch through the holes
        v, f, uv = disc(0.011, 0.095, 8)
        v = [Matrix.Rotation(math.pi * 0.5, 3, "X") @ p for p in v]  # lie flat across the button face
        BODY.add(place(v, n, c + n * 0.03, a), f, uv, M_THREAD, head_w)
# smile: a row of short dark stitches on a curve between and below the eyes
for k in range(9):
    t = (k - 4) / 4.0
    c, n = on_head(t * 16.0, -14.0 - 6.0 * (1.0 - t * t), 0.012)
    v, f, uv = disc(0.011, 0.04, 8)
    tangent_yaw = math.atan2(-0.4 * t, 1.0)
    v = [Matrix.Rotation(math.pi * 0.5, 3, "Z") @ p for p in v]  # along x
    v = [Matrix.Rotation(tangent_yaw * 0.0, 3, "X") @ p for p in v]
    BODY.add(place(v, n, c, math.pi * 0.5 + 0.35 * t), f, uv, M_STITCH, head_w)

# ------------------------------------------------------------------ the wound ball of yarn (its own bone)
BALL_C = Vector((0.0, 0.25, 0.0))
ball_w = rigid("ball")
v, f, uv = lathe(dome(0.44, 0.44, 0.44, 14), BALL_C, 36, 2.0, 1.0)
BALL.add(v, f, uv, M_WOUND, ball_w)
for k in range(10):  # thick three-ply strands wound round it at crossing angles
    axis = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))).normalized()
    v, f, uv = torus(0.45 + 0.015 * (k % 3), 0.075, 72, 12, 0.12, 14.0)
    BALL.add(place(v, axis, BALL_C, random.uniform(0, math.tau)), f, uv, M_WOUND, ball_w)


def build_mesh(part, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata([gv(p) for p in part.v], [], part.f)
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        poly.material_index = part.mi[poly.index]
        poly.use_smooth = True
        for li in poly.loop_indices:
            uvl.data[li].uv = part.uv[me.loops[li].vertex_index]
    for m in MATS:
        me.materials.append(m)
    me.validate()
    me.update()
    ob = link(bpy.data.objects.new(name, me))
    groups = {}
    for vi, wd in enumerate(part.w):
        for bn, wt in wd.items():
            if wt <= 0.0:
                continue
            if bn not in groups:
                groups[bn] = ob.vertex_groups.new(name=bn)
            groups[bn].add([vi], wt, "REPLACE")
    return ob


body_ob = build_mesh(BODY, "knit_mesh")
ball_ob = build_mesh(BALL, "knit_ball")

# ------------------------------------------------------------------ armature
arm_data = bpy.data.armatures.new("knit_rig")
rig = link(bpy.data.objects.new("knit_rig", arm_data))
activate(rig)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones


def bone(name, head, tail, parent=None):
    b = eb.new(name)
    b.head = gv(head)
    b.tail = gv(tail)
    b.roll = 0.0
    if parent:
        b.parent = eb[parent]
    return b


bone("root", (0, HIP_Y + 0.02, 0), (0, HIP_Y + 0.22, 0))
bone("torso", (0, HIP_Y + 0.02, 0), (0, 0.05, 0), "root")
bone("head", (0, 0.05, 0), (0, 0.7, 0), "torso")
for side, sx in ((0, -1), (1, 1)):
    sh = (sx * SHOULDER.x, SHOULDER.y, 0.0)
    hand = Vector(sh) + Vector((sx * 0.55, -1.0, 0.08)).normalized() * 0.26
    bone("arm_%d" % side, sh, tuple(hand), "torso")
    bone("thigh_%d" % side, (sx * HIP_X, HIP_Y, 0), (sx * HIP_X, KNEE_Y, 0), "root")
    bone("shin_%d" % side, (sx * HIP_X, KNEE_Y, 0), (sx * HIP_X, ANKLE_Y - 0.05, 0), "thigh_%d" % side)
bone("ball", tuple(BALL_C), tuple(BALL_C + Vector((0, 0.3, 0))))
bpy.ops.object.mode_set(mode="OBJECT")

for ob in (body_ob, ball_ob):
    ob.parent = rig
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = rig

# ------------------------------------------------------------------ animation helpers
pbones = rig.pose.bones
for pb in pbones:
    pb.rotation_mode = "QUATERNION"


def rest_basis(name):
    return rig.data.bones[name].matrix_local.to_3x3().normalized()


def pose(name, rx=0.0, ry=0.0, rz=0.0, loc=(0.0, 0.0, 0.0), scale=1.0):
    """Rotation in Godot axes about the bone's head, relative to its rest pose: yaw(y) * pitch(x) * roll(z)."""
    R = (Matrix.Rotation(ry, 3, g(0, 1, 0)) @ Matrix.Rotation(rx, 3, g(1, 0, 0)) @ Matrix.Rotation(rz, 3, g(0, 0, 1)))
    M = rest_basis(name)
    pb = pbones[name]
    pb.rotation_quaternion = (M.inverted() @ R @ M).to_quaternion()
    pb.location = M.inverted() @ g(*loc)
    pb.scale = (scale, scale, scale)


def reset():
    for pb in pbones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)
    pbones["ball"].scale = (0.001, 0.001, 0.001)


def key(frame):
    for pb in pbones:
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        pb.keyframe_insert("location", frame=frame)
        pb.keyframe_insert("scale", frame=frame)


clips = []


def clip(name, frames, step, pose_fn):
    """Make an action by sampling pose_fn(t in 0..1) every `step` frames (inclusive of the end)."""
    rig.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    f = 0
    while True:
        reset()
        pose_fn(min(f / frames, 1.0))
        key(f)
        if f >= frames:
            break
        f = min(f + step, frames)
    clips.append((name, act, frames))
    rig.animation_data.action = None


# idle: breathe, a slow head tilt, mitts swaying
def idle(t):
    s = math.sin(t * math.tau)
    pose("root", loc=(0, 0.012 * s, 0))
    pose("torso", rx=0.02 * s)
    pose("head", rz=0.06 * math.sin(t * math.tau + 0.6), rx=-0.03 * s)
    for i, sx in ((0, -1), (1, 1)):
        pose("arm_%d" % i, rz=sx * (0.06 + 0.04 * s), rx=0.05 * math.sin(t * math.tau + i))


# run: big cartoon strides like the sheet: lean in, back leg kicked up, arms pumping
def run(t):
    ph = t * math.tau
    pose("root", rx=0.2, loc=(0, 0.045 * abs(math.cos(ph)) - 0.02, 0))
    pose("torso", ry=0.16 * math.sin(ph), rx=0.06)
    pose("head", ry=-0.12 * math.sin(ph), rx=-0.18, rz=0.04 * math.sin(ph))
    for i, sx in ((0, -1), (1, 1)):
        s = math.sin(ph + math.pi * i)
        pose("thigh_%d" % i, rx=-0.95 * s)
        pose("shin_%d" % i, rx=0.2 + 1.35 * max(0.0, -s) + 0.4 * max(0.0, math.cos(ph + math.pi * i)))
        pose("arm_%d" % i, rx=0.95 * s, rz=sx * 0.25)


# jump: knees tucked, arms flung up and out
def jump(t):
    k = 1.0 - (1.0 - t) ** 3
    pose("root", rx=-0.1 * k)
    pose("head", rx=-0.15 * k)
    for i, sx in ((0, -1), (1, 1)):
        pose("thigh_%d" % i, rx=-0.85 * k)
        pose("shin_%d" % i, rx=1.3 * k)
        pose("arm_%d" % i, rz=sx * 1.5 * k, rx=-0.3 * k)


# fall: legs reaching down, arms out, a little flutter
def fall(t):
    s = math.sin(t * math.tau * 2.0)
    pose("root", rx=0.05)
    pose("head", rx=0.1)
    for i, sx in ((0, -1), (1, 1)):
        pose("thigh_%d" % i, rx=-0.15 + (0.12 if i else -0.12) * s)
        pose("shin_%d" % i, rx=0.3)
        pose("arm_%d" % i, rz=sx * (1.1 + 0.15 * s), rx=-0.2)


# curl: tuck into a ball (0 - 0.5), thick yarn winds round it into the wound ball (0.35 - 1)
def curl(t):
    k = min(t / 0.5, 1.0)
    k = k * k * (3 - 2 * k)
    w = min(max((t - 0.35) / 0.65, 0.0), 1.0)
    w = w * w * (3 - 2 * w)
    pose("root", rx=0.5 * k, loc=(0, 0.3 * k + 0.08 * w, 0.04 * k), scale=1.0 - 0.15 * k - 0.32 * w)
    pose("torso", rx=0.35 * k)
    pose("head", rx=0.25 * k)
    for i, sx in ((0, -1), (1, 1)):
        pose("thigh_%d" % i, rx=-1.9 * k, rz=sx * 0.15 * k)
        pose("shin_%d" % i, rx=2.3 * k)
        pose("arm_%d" % i, rx=-1.25 * k, rz=-sx * 0.35 * k)
    pose("ball", rx=-2.4 * (1.0 - w), scale=max(0.001, 0.55 + 0.45 * w) if w > 0.0 else 0.001)


clip("idle-loop", 48, 2, idle)
clip("run-loop", 16, 1, run)
clip("jump", 6, 1, jump)
clip("fall-loop", 24, 2, fall)
clip("curl", 12, 1, curl)

# one NLA track per clip so the exporter writes each as its own animation
for name, act, frames in clips:
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 0, act)
    tr.mute = True
reset()

# ------------------------------------------------------------------ export
activate(rig)
bpy.ops.export_scene.gltf(
    filepath=ROOT + "/art/models/knit.glb",
    export_format="GLB",
    export_yup=True,
    export_apply=False,
    export_animations=True,
    export_animation_mode="NLA_TRACKS",
    export_skins=True,
)
print("KNIT EXPORT OK", [c[0] for c in clips])

# ------------------------------------------------------------------ preview renders: one frame per pose
if PREVIEW:
    for m in (M_YARN, M_WOUND):
        nt = m.node_tree
        img = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[7].default_value = (0.95, 0.62, 0.04, 1.0)
        nt.links.new(img.outputs["Color"], mix.inputs[6])
        nt.links.new(mix.outputs[2], nt.nodes["Principled BSDF"].inputs["Base Color"])
    cam = link(bpy.data.objects.new("cam", bpy.data.cameras.new("cam")))
    cam.location = g(1.3, 0.3, 3.0)
    cam.rotation_euler = (g(0, -0.05, 0) - cam.location).to_track_quat("-Z", "Y").to_euler()
    sun = link(bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(35))
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.62, 0.62, 0.64, 1)
    scene.world = world
    scene.camera = cam
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            continue
    scene.render.resolution_x = 480
    scene.render.resolution_y = 520
    shots = [("idle", idle, 0.0), ("run_a", run, 0.0), ("run_b", run, 0.25), ("jump", jump, 1.0),
             ("curl_40", curl, 0.4), ("curl_70", curl, 0.7), ("curl_100", curl, 1.0)]
    for nm, fn, t in shots:
        reset()
        fn(t)
        bpy.context.view_layer.update()
        scene.render.filepath = PREVIEW + "/" + nm + ".png"
        bpy.ops.render.render(write_still=True)
    print("PREVIEW OK")
