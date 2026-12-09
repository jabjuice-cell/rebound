"""Builds Knit from the concept sheet (design/ref/knit_reference.png) in Blender: one skinned, rigged
mesh made of modelled knitted yarn, plus animation clips, exported to art/models/knit.glb for the game.

Run headless (textures first: python art/blender/gen_textures.py art/models):
  blender.exe --background --factory-startup --python art/blender/build_knit.py -- <project root> [preview_dir]

Knit is knitted for real: every surface is covered in modelled stockinette stitches (two plied
lobes per V), over a crochet-textured base that fills the gaps. A big round head with large dark
four-hole button eyes (yellow X stitch) and a stitched smile, a chunky pear-shaped body, chunky
arms with mitten hands, chunky legs with round feet. In character form Knit fills about the same
volume as the ball. Curling up: Knit tucks in while thick plied yarn winds round it into a ball.

Clips (24 fps): idle-loop, walk-loop, run-loop, jump, fall-loop, curl (0 = standing, end = ball).
The game advances the AnimationPlayer by hand each physics tick (deterministic) and scrubs "curl"
by its own curl amount. Bones hand_0 / hand_1 carry tools; the head bone carries the yarn curls.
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
def yarn_mat(name, tex, normal_strength=1.0, rough=0.95):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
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


# names starting "knit_yarn" / "knit_wound" are tinted by the game with the chosen yarn colour
M_YARN = yarn_mat("knit_yarn_ply", "ply", 0.45)
M_BASE = yarn_mat("knit_yarn_base", "gap", 0.18)
M_WOUND = yarn_mat("knit_wound", "ply", 0.45)
M_BUTTON = flat_mat("knit_button", (0.02, 0.025, 0.045), 0.18)
M_HOLE = flat_mat("knit_hole", (0.004, 0.004, 0.006), 0.7)
M_THREAD = flat_mat("knit_thread", (0.97, 0.7, 0.1), 0.8)
M_STITCH = flat_mat("knit_stitch", (0.13, 0.052, 0.025), 0.9)
# "knit_muzzle" (muzzle, inner ears, tummy) is tinted by the game with a pale cream version of the yarn colour
M_MUZZLE = yarn_mat("knit_muzzle_ply", "ply", 0.45)
M_MUZZLE_BASE = yarn_mat("knit_muzzle_base", "gap", 0.18)
M_NOSE = flat_mat("knit_nose", (0.03, 0.018, 0.015), 0.15)
M_EYE_RED = flat_mat("knit_eye_red", (0.3, 0.035, 0.06), 0.18)
M_EYE_TEAL = flat_mat("knit_eye_teal", (0.07, 0.26, 0.3), 0.18)
M_GLINT = flat_mat("knit_button_glint", (1.0, 0.94, 0.79), 0.2)
MATS = [M_GLINT, M_YARN, M_BASE, M_WOUND, M_BUTTON, M_HOLE, M_THREAD, M_STITCH, M_MUZZLE, M_MUZZLE_BASE, M_NOSE, M_EYE_RED, M_EYE_TEAL]


# ------------------------------------------------------------------ mesh building (raw lists, Godot space)
class Part:
    def __init__(self):
        self.v, self.f, self.uv, self.mi, self.w = [], [], [], [], []

    def add(self, verts, faces, uvs, mat, weight_fn):
        base = len(self.v)
        for p in verts:
            self.v.append(Vector(p))
            self.w.append(weight_fn(Vector(p)))
        self.uv.extend(uvs)
        for fc in faces:
            self.f.append(tuple(base + i for i in fc))
            self.mi.append(MATS.index(mat))


BODY = Part()
BALL = Part()
EARS = Part()  # its own mesh ("knit_ears"), so a future character maker can swap or hide it


def lathe(profile, centre, seg, u_rep, v_rep, axis_rot=None, swap_uv=False):
    verts, uvs, faces = [], [], []
    rings = len(profile)
    for i, (r, y) in enumerate(profile):
        for j in range(seg + 1):
            a = j / seg * math.tau
            p = Vector((r * math.sin(a), y, r * math.cos(a)))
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


def dome(top, r, bot, n=12):
    prof = []
    for k in range(n + 1):
        t = k / n * math.pi * 0.5
        prof.append((r * math.sin(t) + 1e-4, top * math.cos(t)))
    for k in range(1, n + 1):
        t = k / n * math.pi * 0.5
        prof.append((r * math.cos(t) + 1e-4, -bot * math.sin(t)))
    return prof


def capsule(r0, r1, length, n=10):
    prof = []
    for k in range(7):
        t = k / 6 * math.pi * 0.5
        prof.append((r0 * math.sin(t) + 1e-4, r0 * 0.85 * math.cos(t)))
    for k in range(1, n):
        prof.append((r0 + (r1 - r0) * k / n, -length * k / n))
    for k in range(7):
        t = k / 6 * math.pi * 0.5
        prof.append((r1 * math.cos(t) + 1e-4, -length - r1 * 0.85 * math.sin(t)))
    return prof


def rot_between(a, b):
    return Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix()


def rigid(bone):
    return lambda p: {bone: 1.0}


# a unit lobe (ellipsoid) reused for every stitch leg: x = along the leg, y = across, z = out of the surface
LOBE_A, LOBE_R = 8, 5
LOBE_V, LOBE_F, LOBE_UV = [], [], []
for i in range(LOBE_R + 1):
    lat = i / LOBE_R * math.pi
    for j in range(LOBE_A + 1):
        lon = j / LOBE_A * math.tau
        LOBE_V.append(Vector((math.cos(lat), math.sin(lat) * math.cos(lon), math.sin(lat) * math.sin(lon))))
        LOBE_UV.append((i / LOBE_R * 0.5, j / LOBE_A * 0.5))
for i in range(LOBE_R):
    for j in range(LOBE_A):
        a = i * (LOBE_A + 1) + j
        b = a + LOBE_A + 1
        LOBE_F.append((a, b, b + 1, a + 1))


class Profile:
    """Arc-length sampler for a lathe profile [(r, y)] (top to bottom)."""

    def __init__(self, prof):
        self.p = prof
        self.cum = [0.0]
        for k in range(1, len(prof)):
            (r0, y0), (r1, y1) = prof[k - 1], prof[k]
            self.cum.append(self.cum[-1] + math.hypot(r1 - r0, y1 - y0))
        self.L = self.cum[-1]

    def at(self, s):
        s = min(max(s, 0.0), self.L - 1e-6)
        k = 1
        while self.cum[k] < s:
            k += 1
        (r0, y0), (r1, y1) = self.p[k - 1], self.p[k]
        seg = max(self.cum[k] - self.cum[k - 1], 1e-6)
        t = (s - self.cum[k - 1]) / seg
        return r0 + (r1 - r0) * t, y0 + (y1 - y0) * t, (r1 - r0) / seg, (y1 - y0) / seg


def knit(part, prof, centre, rot, row_h, col_w, around, weight_fn, base_u=1.0, base_v=0.5, seg=36, muzzle=False):
    """A knitted surface: a crochet-textured base plus modelled V stitches (two plied lobes each).
    around=False: stitch rows are rings, the Vs point along the profile (down a limb or body).
    around=True:  the Vs point round the rings (used for the head, whose axis runs through the ears)."""
    R = rot if rot is not None else Matrix.Identity(3)
    c0 = Vector(centre)
    v, f, uv = lathe(prof, centre, seg, base_u, base_v, R, around)
    part.add(v, f, uv, M_MUZZLE_BASE if muzzle else M_BASE, weight_fn)
    yarn_m = M_MUZZLE if muzzle else M_YARN
    P = Profile(prof)
    hl, hw, ht = 0.6 * row_h, 0.2 * col_w, 0.15 * col_w
    if not around:
        n_s = max(2, round(P.L / row_h))
        rings = [((i + 0.5) / n_s * P.L, None) for i in range(n_s)]
    else:
        n_s = max(2, round(P.L / col_w))
        rings = [((i + 0.5) / n_s * P.L, None) for i in range(n_s)]
    for ri, (s, _) in enumerate(rings):
        r, y, dr, dy = P.at(s)
        if r < 0.25 * col_w:
            continue
        circ = math.tau * r
        n_a = max(3, round(circ / (row_h if around else col_w)))
        for j in range(n_a):
            a = (j + 0.5 * (ri % 2 if around else 0)) / n_a * math.tau
            radial = Vector((math.sin(a), 0.0, math.cos(a)))
            t_around = Vector((math.cos(a), 0.0, -math.sin(a)))
            t_along = Vector((dr * math.sin(a), dy, dr * math.cos(a))).normalized()
            n = t_around.cross(t_along).normalized()
            if n.dot(radial) < 0.0:
                n = -n
            p = Vector((r * math.sin(a), y, r * math.cos(a)))
            d = t_around if around else t_along
            # to final space
            p = R @ p + c0
            n = (R @ n).normalized()
            d = (R @ d).normalized()
            if d.y > 0.05 or (abs(d.y) <= 0.05 and d.z < 0.0):
                d = -d  # Vs point down (or forward on a horizontal ring)
            e = n.cross(d).normalized()
            for k in (-1.0, 1.0):
                ax = (d - e * k * 0.55).normalized()
                side = n.cross(ax).normalized()
                cen = p + e * k * 0.24 * col_w + n * ht * 0.45
                jit = 1.0 + random.uniform(-0.06, 0.06)
                verts = [cen + ax * (q.x * hl * jit) + side * (q.y * hw) + n * (q.z * ht) for q in LOBE_V]
                wt = weight_fn(cen)
                part.add(verts, LOBE_F, LOBE_UV, yarn_m, lambda _p, wt=wt: wt)


# --- proportions: a teddy bear. Low to the ground, a fat round tummy, a wide squished head with round ears,
# short stubby legs and chunky arms (volume ~ the ball's)
HEAD_C = Vector((0.0, 0.2, 0.0))
HEAD_R = 0.462
HEAD_W, HEAD_V, HEAD_D = HEAD_R * 1.1, HEAD_R * 0.8, HEAD_R * 0.98  # half-width (ear to ear), half-height, half-depth
TORSO_C = -0.31
NECK_Y = -0.08
HIP_Y, KNEE_Y, ANKLE_Y = -0.5, -0.58, -0.65
HIP_X = 0.18
SHOULDER = Vector((0.33, -0.2, 0.0))
ARM_DIR = (0.78, -1.0, 0.12)

# head: axis through the ears so the stitch rows run cleanly over the top and down the face; squished top to bottom
head_rot = Matrix.Rotation(-math.pi * 0.5, 3, "Z") @ Matrix.Diagonal((HEAD_V / HEAD_R, 1.0, HEAD_D / HEAD_R))
knit(BODY, dome(HEAD_W, HEAD_R, HEAD_W, 16), HEAD_C, head_rot, 0.078, 0.088, True, rigid("head"), 1.0, 0.6, 48)
# body: a fat round pear, wider at the bottom
BODY_FAT = 1.28
body_prof = [(1e-4, 0.12), (0.12, 0.11), (0.2, 0.07), (0.25, 0.0), (0.285, -0.08), (0.3, -0.16), (0.295, -0.24), (0.27, -0.31), (0.2, -0.37), (0.1, -0.4), (1e-4, -0.41)]
body_prof = [(x * BODY_FAT if x > 1e-3 else x, y) for x, y in body_prof]
torso_face_start = len(BODY.f)
knit(BODY, body_prof, (0, TORSO_C + 0.18, 0), None, 0.075, 0.085, False, rigid("torso"), 1.0, 0.45, 40)
# The front pouch is knitted into the torso itself: same vertices, normals and skin weights.
# Recolour complete yarn lobes, not a separate raised oval glued to the belly.
def in_pouch(point):
    return point.z > 0 and (point.x / 0.205) ** 2 + ((point.y - TORSO_C) / 0.20) ** 2 <= 1.0

face = torso_face_start
while face < len(BODY.f):
    original = BODY.mi[face]
    count = len(LOBE_F) if original == MATS.index(M_YARN) else 1
    indices = {index for polygon in BODY.f[face:face + count] for index in polygon}
    centre = sum((BODY.v[index] for index in indices), Vector()) / len(indices)
    if in_pouch(centre):
        replacement = M_MUZZLE if original == MATS.index(M_YARN) else M_MUZZLE_BASE
        BODY.mi[face:face + count] = [MATS.index(replacement)] * count
    face += count

# big round teddy ears on the top corners of the head, facing forward, with a pale inner ear
ear_centres = {}
for ear_i, sx in enumerate((-1, 1)):
    ear_dir = Vector((sx * 0.74, 0.67, -0.1)).normalized()
    ear_c = HEAD_C + Vector((ear_dir.x * HEAD_W, ear_dir.y * HEAD_V, ear_dir.z * HEAD_D)) * 0.95
    ear_centres[ear_i] = ear_c.copy()
    ear_n = Vector((sx * 0.3, 0.15, 1.0)).normalized()
    ear_rot = rot_between((0, 1, 0), ear_n)
    knit(EARS, dome(0.085, 0.19, 0.085, 8), ear_c, ear_rot, 0.055, 0.065, False, rigid("ear_%d" % ear_i), 0.6, 0.3, 28)
    knit(EARS, dome(0.035, 0.115, 0.01, 6), ear_c + ear_n * 0.07 + Vector((0, -0.015, 0)), ear_rot, 0.045, 0.055, False, rigid("ear_%d" % ear_i), 0.5, 0.25, 20, True)


def leg_weight(side):
    def w(p):
        t = (p.y - (KNEE_Y - 0.05)) / 0.1
        t = min(max(t, 0.0), 1.0)
        return {"thigh_%d" % side: t, "shin_%d" % side: 1.0 - t}
    return w


for side, sx in ((0, -1), (1, 1)):
    knit(BODY, capsule(0.15, 0.145, HIP_Y - ANKLE_Y), (sx * HIP_X, HIP_Y, 0), None, 0.065, 0.075, False, leg_weight(side), 0.6, 0.3, 24)
    foot_rot = Matrix.Rotation(math.pi * 0.5, 3, "X") @ Matrix.Diagonal((1.0, 1.0, 0.64))
    knit(BODY, dome(0.15, 0.175, 0.14, 8), (sx * HIP_X, -0.69, 0.085), foot_rot, 0.06, 0.07, False, rigid("shin_%d" % side), 0.6, 0.3, 24)
    arm_dir = Vector((sx * ARM_DIR[0], ARM_DIR[1], ARM_DIR[2])).normalized()
    R = rot_between((0, -1, 0), arm_dir)
    sh = Vector((sx * SHOULDER.x, SHOULDER.y, SHOULDER.z))
    knit(BODY, capsule(0.115, 0.105, 0.14), sh, R, 0.06, 0.07, False, rigid("arm_%d" % side), 0.6, 0.3, 22)
    hand_c = sh + arm_dir * 0.25
    knit(BODY, dome(0.11, 0.12, 0.1, 8), hand_c, R, 0.06, 0.07, False, rigid("arm_%d" % side), 0.6, 0.3, 22)
    thumb_dir = (arm_dir * 0.2 + Vector((0, 0.15, 1))).normalized()
    knit(BODY, capsule(0.05, 0.045, 0.05), hand_c + Vector((0, 0.02, 0.07)), rot_between((0, -1, 0), thumb_dir), 0.05, 0.06, False, rigid("arm_%d" % side), 0.4, 0.2, 14)


# --- face: big button eyes and a stitched smile, standing proud of the stitches
def on_head(yaw_deg, pitch_deg, lift=0.0):
    yw, pt = math.radians(yaw_deg), math.radians(pitch_deg)
    d = Vector((math.sin(yw) * math.cos(pt), math.sin(pt), math.cos(yw) * math.cos(pt)))
    n = Vector((d.x / HEAD_W, d.y / HEAD_V, d.z / HEAD_D)).normalized()  # the squished head is an ellipsoid
    return HEAD_C + Vector((d.x * HEAD_W, d.y * HEAD_V, d.z * HEAD_D)) + n * lift, n


def disc(r, depth, seg):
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
    verts, faces, uvs = [], [], []
    for i in range(segs + 1):
        th = i / segs * math.tau
        c = Vector((math.sin(th), 0.0, math.cos(th)))
        for j in range(rings + 1):
            ph = j / rings * math.tau
            rr = r_ * (1.0 + ply * math.cos(3.0 * ph - twist * th))
            verts.append(c * (R_ + rr * math.cos(ph)) + Vector((0, rr * math.sin(ph), 0)))
            uvs.append((i / segs * R_ * 7.0, j / rings * 0.5))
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
# mismatched button eyes (from the reference sheet): a big burgundy four-hole button sewn on with a yellow X on
# Knit's right (the viewer's left), a smaller teal two-hole button with one yellow stitch on its left
for sx, mat, r, holes in ((-1, M_EYE_RED, 0.136, 4), (1, M_EYE_TEAL, 0.110, 2)):
    c, n = on_head(sx * 35.0, 3.5, 0.030)
    sc = r / 0.105
    v, f, uv = disc(r, 0.035, 40)
    BODY.add(place(v, n, c), f, uv, mat, head_w)
    v, f, uv = torus(0.092 * sc, 0.015 * sc, 40, 8)
    BODY.add(place(v, n, c + n * 0.018), f, uv, mat, head_w)
    spots = ((-1, -1), (1, -1), (-1, 1), (1, 1)) if holes == 4 else ((-1.25, 0), (1.25, 0))
    for hx, hz in spots:
        v, f, uv = disc(0.015 * sc, 0.012, 10)
        v = [p + Vector((hx * 0.029 * sc, 0.0, hz * 0.029 * sc)) for p in v]
        BODY.add(place(v, n, c + n * 0.015), f, uv, M_HOLE, head_w)
    for a in ((math.pi * 0.25, -math.pi * 0.25) if holes == 4 else (math.pi * 0.5,)):
        v, f, uv = disc(0.013, 0.1 * sc, 8)
        v = [Matrix.Rotation(math.pi * 0.5, 3, "X") @ p for p in v]
        BODY.add(place(v, n, c + n * 0.024, a), f, uv, M_THREAD, head_w)
    # A tiny cream glint gives each button a friendly, lively gaze.
    v, f, uv = disc(0.012 * sc, 0.008, 12)
    v = [q + Vector((-0.040 * sc, 0, 0.045 * sc)) for q in v]
    BODY.add(place(v, n, c + n * 0.035), f, uv, M_GLINT, head_w)
# the teddy muzzle: a pale knitted snout low on the face, a glossy nose, a stitched line and smile under it
MZ_R, MZ_SQ, MZ_H = 0.21, 0.80, 0.075  # muzzle half-width, height squash, how far it sticks out
mz_c, mz_n = on_head(0.0, -20.0, -0.015)
mz_rot = rot_between((0, 1, 0), mz_n) @ Matrix.Diagonal((1.0, 1.0, MZ_SQ))
knit(BODY, dome(MZ_H, MZ_R, 0.02, 8), mz_c, mz_rot, 0.05, 0.06, False, head_w, 0.6, 0.3, 36, True)
mz_up = (Vector((0, 1, 0)) - mz_n * mz_n.y).normalized()
mz_right = mz_up.cross(mz_n).normalized()
nose_c = mz_c + mz_n * (MZ_H - 0.012) + mz_up * 0.045
v, f, uv = lathe(dome(0.027, 0.046, 0.010, 8), (0, 0, 0), 24, 1.0, 1.0)
BODY.add(place([Matrix.Diagonal((1.0, 1.0, 0.7)) @ p for p in v], mz_n, nose_c), f, uv, M_NOSE, head_w)


def mz_point(dx, dy):
    """A point on the muzzle's front, dx/dy across it (metres), and its normal."""
    q = min((dx / MZ_R) ** 2 + (dy / (MZ_R * MZ_SQ)) ** 2, 1.0)
    h = MZ_H * math.sqrt(1.0 - q) + 0.026
    nn = (mz_n + mz_right * (dx / MZ_R) * 0.8 + mz_up * (dy / (MZ_R * MZ_SQ)) * 0.8).normalized()
    return mz_c + mz_n * h + mz_right * dx + mz_up * dy, nn


# A continuous closed stitched smile: no dark open gaps resembling teeth.
def face_thread(points, radius=0.0045):
    verts, faces, uvs = [], [], []
    for i, (point, normal) in enumerate(points):
        tangent = (points[min(i + 1, len(points) - 1)][0] - points[max(0, i - 1)][0]).normalized()
        sideways = tangent.cross(normal).normalized()
        for j in range(8):
            angle = j / 8 * math.tau
            verts.append(point + radius * (normal * math.cos(angle) + sideways * math.sin(angle)))
            uvs.append((i / len(points), j / 8))
        if i:
            for j in range(8):
                a = (i - 1) * 8 + j
                b = (i - 1) * 8 + (j + 1) % 8
                faces.append((a, b, b + 8, a + 8))
    BODY.add(verts, faces, uvs, M_NOSE, head_w)

face_thread([mz_point(0, 0.026 - k * 0.017) for k in range(5)], 0.007)
face_thread([mz_point((i / 24 * 2 - 1) * 0.085, -0.042 - 0.042 * (i / 24 * 2 - 1) ** 2) for i in range(25)], 0.0095)

# Preserve the seeded yarn-ball winding after removing the old raised pouch mesh.
old_pouch_profile = Profile(dome(0.06, 0.23, 0.01, 8))
old_rows = max(2, round(old_pouch_profile.L / 0.05))
for row in range(old_rows):
    radius, _, _, _ = old_pouch_profile.at((row + 0.5) / old_rows * old_pouch_profile.L)
    if radius >= 0.25 * 0.06:
        for _ in range(max(3, round(math.tau * radius / 0.06)) * 2):
            random.random()

# ------------------------------------------------------------------ the wound ball of yarn (its own bone)
BALL_C = Vector((0.0, 0.25, 0.0))
ball_w = rigid("ball")
v, f, uv = lathe(dome(0.43, 0.43, 0.43, 14), BALL_C, 36, 3.0, 1.5)
BALL.add(v, f, uv, M_WOUND, ball_w)
for k in range(16):
    axis = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))).normalized()
    v, f, uv = torus(0.445 + 0.014 * (k % 3), 0.07, 80, 12, 0.12, 14.0)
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
ears_ob = build_mesh(EARS, "knit_ears")
print("verts", len(BODY.v), len(BALL.v))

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
bone("torso", (0, HIP_Y + 0.02, 0), (0, NECK_Y, 0), "root")
bone("head", (0, NECK_Y, 0), (0, HEAD_C.y + HEAD_V + 0.05, 0), "torso")
for side, sx in ((0, -1), (1, 1)):
    sh = Vector((sx * SHOULDER.x, SHOULDER.y, 0.0))
    ad = Vector((sx * ARM_DIR[0], ARM_DIR[1], ARM_DIR[2])).normalized()
    hand = sh + ad * 0.25
    bone("arm_%d" % side, tuple(sh), tuple(hand), "torso")
    bone("hand_%d" % side, tuple(hand), tuple(hand + ad * 0.12), "arm_%d" % side)
    bone("thigh_%d" % side, (sx * HIP_X, HIP_Y, 0), (sx * HIP_X, KNEE_Y, 0), "root")
    bone("shin_%d" % side, (sx * HIP_X, KNEE_Y, 0), (sx * HIP_X, ANKLE_Y - 0.06, 0), "thigh_%d" % side)
for i in range(2):
    bone("ear_%d" % i, tuple(ear_centres[i]), tuple(ear_centres[i] + Vector((0, 0.14, 0))), "head")
bone("ball", tuple(BALL_C), tuple(BALL_C + Vector((0, 0.3, 0))))
bpy.ops.object.mode_set(mode="OBJECT")

for ob in (body_ob, ball_ob, ears_ob):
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
    """Rotation in Godot axes about the bone's head, relative to rest: yaw(y) * pitch(x) * roll(z)."""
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


def idle(t):
    s = math.sin(t * math.tau)
    pose("root", loc=(0, 0.012 * s, 0))
    pose("torso", rx=0.02 * s)
    pose("head", rz=0.095 * math.sin(t * math.tau + 0.6), rx=-0.03 * s)
    for i in range(2):
        pose("ear_%d" % i, rz=0.035 * math.sin(t * math.tau + i * 0.7), rx=0.025 * s)
    for i, sx in ((0, -1), (1, 1)):
        pose("arm_%d" % i, rz=sx * (0.05 + 0.04 * s), rx=0.05 * math.sin(t * math.tau + i))


def stride(t, amt):
    """Shared walk/run cycle; amt 0 = a gentle walk, 1 = the big cartoon run from the sheet."""
    ph = t * math.tau
    pose("root", rx=0.05 + 0.15 * amt, loc=(0, (0.02 + 0.03 * amt) * abs(math.cos(ph)) - 0.01 - 0.01 * amt, 0))
    pose("torso", ry=(0.08 + 0.08 * amt) * math.sin(ph), rx=0.02 + 0.04 * amt)
    pose("head", ry=-(0.06 + 0.06 * amt) * math.sin(ph), rx=-0.05 - 0.13 * amt, rz=(0.05 - 0.01 * amt) * math.sin(ph))
    for i, sx in ((0, -1), (1, 1)):
        s = math.sin(ph + math.pi * i)
        c = math.cos(ph + math.pi * i)
        pose("thigh_%d" % i, rx=-(0.45 + 0.5 * amt) * s)
        pose("shin_%d" % i, rx=0.1 + 0.1 * amt + (0.55 + 0.8 * amt) * max(0.0, -s) + (0.2 + 0.2 * amt) * max(0.0, c))
        pose("arm_%d" % i, rx=(0.45 + 0.5 * amt) * s, rz=sx * (0.12 + 0.13 * amt))


def walk(t):
    stride(t, 0.0)


def run(t):
    """The big cartoon run: a hard forward lean, high knees, arms pumping wide, a bouncy body and a bobbing head."""
    ph = t * math.tau
    for i in range(2):
        pose("ear_%d" % i, rz=0.045 * math.sin(ph + i * 0.6))
    up = abs(math.cos(ph))  # two steps per cycle: up at each push-off
    pose("root", rx=0.34, loc=(0, 0.11 * up - 0.05, 0))
    pose("torso", ry=0.3 * math.sin(ph), rx=0.1, rz=0.06 * math.sin(ph))
    pose("head", ry=-0.22 * math.sin(ph), rx=-0.32 + 0.1 * up, rz=0.1 * math.sin(ph))
    for i, sx in ((0, -1), (1, 1)):
        s = math.sin(ph + math.pi * i)
        c = math.cos(ph + math.pi * i)
        pose("thigh_%d" % i, rx=-1.35 * s, rz=sx * 0.08)
        pose("shin_%d" % i, rx=0.3 + 1.7 * max(0.0, -s) + 0.5 * max(0.0, c))
        # Aim both arm bones behind the torso, with a tiny running bob.
        arm = "arm_%d" % i
        rest_dir = Vector((sx * ARM_DIR[0], ARM_DIR[1], ARM_DIR[2])).normalized()
        tucked = Vector((-sx * 0.45, -0.35, -0.8 + 0.025 * s)).normalized()
        basis = rest_basis(arm)
        pbones[arm].rotation_quaternion = (basis.inverted() @ rot_between(rest_dir, tucked) @ basis).to_quaternion()


def jump(t):
    k = 1.0 - (1.0 - t) ** 3
    pose("root", rx=-0.1 * k)
    pose("head", rx=-0.15 * k)
    for i, sx in ((0, -1), (1, 1)):
        pose("thigh_%d" % i, rx=-0.85 * k)
        pose("shin_%d" % i, rx=1.3 * k)
        pose("arm_%d" % i, rz=sx * 1.4 * k, rx=-0.3 * k)


def fall(t):
    s = math.sin(t * math.tau * 2.0)
    pose("root", rx=0.05)
    pose("head", rx=0.1)
    for i, sx in ((0, -1), (1, 1)):
        pose("thigh_%d" % i, rx=-0.15 + (0.12 if i else -0.12) * s)
        pose("shin_%d" % i, rx=0.3)
        pose("arm_%d" % i, rz=sx * (1.0 + 0.15 * s), rx=-0.2)


def curl(t):
    k = min(t / 0.5, 1.0)
    k = k * k * (3 - 2 * k)
    w = min(max((t - 0.35) / 0.65, 0.0), 1.0)
    w = w * w * (3 - 2 * w)
    pose("root", rx=0.5 * k, loc=(0, 0.32 * k + 0.08 * w, 0.04 * k), scale=1.0 - 0.18 * k - 0.44 * w)
    pose("torso", rx=0.35 * k)
    pose("head", rx=0.25 * k)
    for i, sx in ((0, -1), (1, 1)):
        pose("thigh_%d" % i, rx=-1.9 * k, rz=sx * 0.15 * k)
        pose("shin_%d" % i, rx=2.2 * k)
        pose("arm_%d" % i, rx=-1.25 * k, rz=-sx * 0.4 * k)
    pose("ball", rx=-2.4 * (1.0 - w), scale=max(0.001, 0.55 + 0.45 * w) if w > 0.0 else 0.001)


clip("idle-loop", 48, 2, idle)
clip("walk-loop", 24, 1, walk)
clip("run-loop", 16, 1, run)
clip("jump", 6, 1, jump)
clip("fall-loop", 24, 2, fall)
clip("curl", 12, 1, curl)

for name, act, frames in clips:
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 0, act)
    tr.mute = True
reset()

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

if PREVIEW:
    for m in (M_YARN, M_BASE, M_WOUND):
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
    shots = [("idle", idle, 0.0, (1.3, 0.3, 3.0)), ("walk", walk, 0.25, (2.6, 0.2, 1.2)), ("run", run, 0.25, (2.6, 0.2, 1.2)),
             ("jump", jump, 1.0, (1.3, 0.3, 3.0)), ("curl_70", curl, 0.7, (1.3, 0.3, 3.0)), ("curl_100", curl, 1.0, (1.3, 0.3, 3.0)),
             ("face", idle, 0.0, (0.25, 0.4, 1.5))]
    for nm, fn, t, cp in shots:
        reset()
        fn(t)
        bpy.context.view_layer.update()
        cam.location = g(*cp)
        look = g(0, 0.3, 0) if nm == "face" else g(0, -0.05, 0)
        cam.rotation_euler = (look - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = PREVIEW + "/" + nm + ".png"
        bpy.ops.render.render(write_still=True)
    print("PREVIEW OK")
