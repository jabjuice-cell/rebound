class_name LevelBuilder
extends RefCounted
## Builds greybox geometry, triggers and pickups in code, so test levels (and later the generator)
## can describe a level as data instead of hand-edited scenes.
## Collision layers: value 1 = world (solid), 2 = player, 4 = thin (King blinks through), 8 = hazards.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_THIN := 4
const LAYER_HAZARD := 8

const RED_WOOD := Color(0.85, 0.2, 0.15)
const JELLY := Color(1.0, 0.42, 0.75)
const FELT := Color(0.52, 0.52, 0.56)
const HAZARD := Color(0.95, 0.08, 0.12)
const THIN := Color(1.0, 0.86, 0.1)
const GOLD := Color(1.0, 0.8, 0.2)
const CHECKER_RADIUS := 0.85  # placed checkers (1.7 m across)

var root: Node3D
var _mats: Dictionary = {}
var _balloon_n := 0
const BALLOON_COLORS := [Color(1.0, 0.25, 0.3), Color(0.25, 0.6, 1.0), Color(1.0, 0.85, 0.2), Color(0.4, 0.85, 0.45), Color(0.85, 0.4, 0.9)]


func _init(p_root: Node3D) -> void:
	root = p_root


# ---------------------------------------------------------------- environment

func environment(biome_slug: String = "") -> void:
	LookKit.apply_environment(root, biome_slug)


# ---------------------------------------------------------------- materials

func mat(color: Color, kind: String = "plastic") -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), kind]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	match kind:
		"felt":
			m.roughness = 1.0
		"jelly":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(color, 0.78)
			m.albedo_texture = load("res://art/textures/Embroidery/jelly.jpg")  # luminance detail only; colour/alpha unchanged
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.5
			m.roughness = 0.05
			m.emission_enabled = true
			m.emission = color * 0.35
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.75, 0.95, 1.0, 0.32)
			m.albedo_texture = load("res://art/textures/Embroidery/glass.jpg")  # faint scratches
			m.roughness_texture = m.albedo_texture
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.5
			m.roughness = 0.02
			m.metallic_specular = 1.0
		"glow":
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 1.6
		_:
			m.roughness = 0.28
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.15
	_mats[key] = m
	return m


func _kind_for(groups: Array) -> String:
	if "jelly" in groups:
		return "jelly"
	if "felt" in groups:
		return "felt"
	if "soft" in groups:
		return "cork"
	if "glass" in groups:
		return "glass"
	return "plastic"


## Craft material for a solid: kind picks cork/felt; "plastic" is picked by colour (tan card, brown wood/cork, near-white paper, else felt).
func _surface(color: Color, kind: String) -> Material:
	match kind:
		"cork":
			return CraftMat.cork()
		"felt":
			return LookKit.material("felt", color)
		"plastic":
			var h := color.h
			if color.s < 0.15 and color.v > 0.85:
				return LookKit.material("paper", color * 0.86)  # near-white would clip: tone to cream
			if h > 0.06 and h < 0.12 and color.s > 0.25:
				if color.v > 0.85:
					return CraftMat.cardboard()
				return CraftMat.cork() if color.v > 0.6 else LookKit.material("wood", Color(0.5, 0.33, 0.2))
			return LookKit.material("plastic", color)
	return mat(color, kind)


# ---------------------------------------------------------------- scenery (visual only)

static func _scenery(parent: Node3D, mesh: Mesh, mat_: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat_
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	mi.position = pos
	return mi


static var _bright := {}
static var _stitch_mat: StandardMaterial3D


## Solid candy felt for crowns: matte, opaque, no glow; the felt texture only lightly modulates brightness.
static func _bright_felt(color: Color) -> StandardMaterial3D:
	var k := color.to_html()
	if not _bright.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = load("res://art/textures/Embroidery/wool_light.jpg")
		m.roughness = 1.0
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 4.0  # fuzzy wool fibres, visible at 3-8 m
		m.roughness_texture = m.albedo_texture
		_bright[k] = m
	return _bright[k]


## A felt tree: wooden trunk and a wool crown. shape 0 = ball, 1 = cone, 2 = teardrop.
static func felt_tree(parent: Node3D, pos: Vector3, height: float, color: Color, shape: int) -> void:
	var trunk_h := height * 0.4
	var tm := CylinderMesh.new()
	tm.top_radius = height * 0.06
	tm.bottom_radius = height * 0.07
	tm.height = trunk_h
	_scenery(parent, tm, CraftMat.wood(Color(0.9, 0.58, 0.32)), pos + Vector3(0, trunk_h * 0.5, 0))
	var crown_h := height * 0.7
	var cm: Mesh
	if shape == 1:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = height * 0.35
		c.height = crown_h
		cm = c
	else:
		var s := SphereMesh.new()
		s.radius = height * 0.35
		s.height = s.radius * 2.0
		cm = s
	var mi := _scenery(parent, cm, _bright_felt(color), pos + Vector3(0, height - crown_h * 0.5, 0))
	if shape == 2:
		mi.scale = Vector3(1.0, 1.4, 1.0)
	# cream blanket-stitch ring round the crown's widest point (cone: its base rim)
	var ring_y := pos.y + height - crown_h * (1.0 if shape == 1 else 0.5)
	var tor := TorusMesh.new()
	tor.inner_radius = height * 0.35 - height * 0.012
	tor.outer_radius = height * 0.35 + height * 0.012
	tor.rings = 24
	tor.ring_segments = 6
	if _stitch_mat == null:
		_stitch_mat = StandardMaterial3D.new()
		_stitch_mat.albedo_color = Color(1.0, 0.95, 0.82)
		_stitch_mat.roughness = 0.9
	var ring := _scenery(parent, tor, _stitch_mat, Vector3(pos.x, ring_y, pos.z))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A vertical band following an ellipse (stretch_z > 1 stretches it along Z; radius is the X half-extent), in `count`
## panels that cycle backdrop -> garden -> celestial (each panel shows its image once, 1.78:1). Returns the wall top y.
static func embroidery_backdrop(parent: Node3D, center: Vector3, radius: float, bottom_y: float, count: int, stretch_z: float = 1.0) -> float:
	var texs := ["backdrop", "garden", "celestial"]
	var pts: Array[Vector2] = []
	var cum: Array[float] = [0.0]
	var n := 720
	for i in n + 1:
		var a := TAU * i / n
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * stretch_z))
		if i > 0:
			cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	var total: float = cum[n]
	var pw := total / count
	var h := pw / 1.78
	var sts: Array[SurfaceTool] = []
	for t in 3:
		sts.append(SurfaceTool.new())
		sts[t].begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var k := mini(int(cum[i] / pw), count - 1)
		var st := sts[k % 3]
		var q := []
		for c in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var pp: Vector2 = pts[c[0]]
			var u := clampf((cum[c[0]] - k * pw) / pw, 0.0, 1.0)
			q.append([Vector3(center.x + pp.x, bottom_y + h * c[1], center.z + pp.y), Vector2(u, 1.0 - c[1]), Vector3(-pp.x, 0.0, -pp.y).normalized()])
		for o in [0, 1, 2, 0, 2, 3]:
			st.set_normal(q[o][2])
			st.set_uv(q[o][1])
			st.add_vertex(q[o][0])
	var mesh := ArrayMesh.new()
	for t in 3:
		sts[t].commit(mesh)
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://art/textures/Embroidery/%s.jpg" % texs[t])
		LookKit.calm_wallpaper(m)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		m.texture_repeat = false
		mesh.surface_set_material(t, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return bottom_y + h


## A tall unshaded sky band just behind the wall (radius + 2 m, same ellipse shape), from the wall top to top_y.
static func sky_band(parent: Node3D, center: Vector3, radius: float, stretch_z: float, bottom_y: float, top_y: float, tex: String = "sky", fade: float = 0.2) -> void:
	var r := radius + 2.0
	var bz := radius * stretch_z + 2.0
	var h := top_y - bottom_y
	var n := 360
	var pts: Array[Vector2] = []
	var cum: Array[float] = [0.0]
	for i in n + 1:
		var a := TAU * i / n
		pts.append(Vector2(cos(a) * r, sin(a) * bz))
		if i > 0:
			cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	var reps := maxf(1.0, roundf(cum[n] / (h * 3.0)))  # sky.jpg is 3:1; whole repeats so it closes seamlessly
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for row in [[0.0, 1.0 - fade], [1.0 - fade, 1.0]]:  # two rows so only the top `fade` fraction fades
			var q := []
			for c in [[i, row[0]], [i + 1, row[0]], [i + 1, row[1]], [i, row[1]]]:
				var pp: Vector2 = pts[c[0]]
				q.append([Vector3(center.x + pp.x, bottom_y + h * c[1], center.z + pp.y), Vector2(cum[c[0]] / cum[n] * reps, 1.0 - c[1]), clampf((1.0 - c[1]) / fade, 0.0, 1.0)])
			for o in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(1, 1, 1, q[o][2]))
				st.set_uv(q[o][1])
				st.add_vertex(q[o][0])
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://art/textures/Embroidery/%s.jpg" % tex)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ---- big decorative sewing props (visual only, no collision); r is the main radius

static func _flat_mat(c: Color, rough: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _stitch_ring(parent: Node3D, pos: Vector3, radius: float, thick: float) -> void:
	var tor := TorusMesh.new()
	tor.inner_radius = radius - thick
	tor.outer_radius = radius + thick
	tor.rings = 32
	tor.ring_segments = 6
	if _stitch_mat == null:
		_stitch_mat = StandardMaterial3D.new()
		_stitch_mat.albedo_color = Color(1.0, 0.95, 0.82)
		_stitch_mat.roughness = 0.9
	_scenery(parent, tor, _stitch_mat, pos).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tomato pin cushion: squashed red felt ball, green felt star cap, a few ball-head pins.
static func pin_cushion(parent: Node3D, pos: Vector3, r: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	var body := _scenery(parent, sm, _bright_felt(Color("e0262f")), pos + Vector3(0, r * 0.8, 0))
	body.scale = Vector3(1.0, 0.8, 1.0)
	var top := pos + Vector3(0, r * 1.6, 0)
	var star := CylinderMesh.new()
	star.top_radius = r * 0.42
	star.bottom_radius = r * 0.42
	star.height = r * 0.08
	star.radial_segments = 5
	var green := _bright_felt(Color("5fae2a"))
	_scenery(parent, star, green, top - Vector3(0, r * 0.05, 0))
	_scenery(parent, star, green, top - Vector3(0, r * 0.05, 0)).rotation.y = PI / 5.0
	var heads := [Color("f6c531"), Color("2f5fd0"), Color("8a55d0"), Color("e8408a"), Color("3cc8c8")]
	var pin_mesh := CylinderMesh.new()
	pin_mesh.top_radius = r * 0.015
	pin_mesh.bottom_radius = r * 0.015
	pin_mesh.height = r * 1.1
	var ball := SphereMesh.new()
	ball.radius = r * 0.1
	ball.height = r * 0.2
	var silver := _flat_mat(Color(0.8, 0.82, 0.88), 0.3)
	for k in heads.size():
		var ang := TAU * k / heads.size()
		var dir := Vector3(cos(ang) * 0.45, 1.0, sin(ang) * 0.45).normalized()
		var pin := _scenery(parent, pin_mesh, silver, top + dir * r * 0.55)
		pin.basis = Basis(Quaternion(Vector3.UP, dir))
		_scenery(parent, ball, _flat_mat(heads[k], 0.4), top + dir * r * 1.12)


## Giant sewing button lying flat: felt disc, four holes, cream stitch ring.
static func sewing_button(parent: Node3D, pos: Vector3, r: float, color: Color) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = r * 0.16
	_scenery(parent, cm, _bright_felt(color), pos + Vector3(0, r * 0.08, 0))
	var top_y := pos.y + r * 0.16
	var hole := CylinderMesh.new()
	hole.top_radius = r * 0.11
	hole.bottom_radius = r * 0.11
	hole.height = r * 0.02
	var dark := _flat_mat(Color(0.22, 0.14, 0.1))
	for k in 4:
		var ang := PI * 0.25 + PI * 0.5 * k
		_scenery(parent, hole, dark, Vector3(pos.x + cos(ang) * r * 0.2, top_y + r * 0.005, pos.z + sin(ang) * r * 0.2))
	_stitch_ring(parent, Vector3(pos.x, top_y + r * 0.01, pos.z), r * 0.88, r * 0.012)


## Big decorative spool: warm wood end discs and candy thread.
static func decor_spool(parent: Node3D, pos: Vector3, r: float, height: float, thread: Color) -> void:
	var wood := CraftMat.wood(Color(0.9, 0.62, 0.36))
	var core := CylinderMesh.new()
	core.top_radius = r * 0.8
	core.bottom_radius = r * 0.8
	core.height = height
	_scenery(parent, core, _bright_felt(thread), pos + Vector3(0, height * 0.5, 0))
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = height * 0.1
	for y in [height * 0.05, height * 0.95]:
		_scenery(parent, disc, wood, pos + Vector3(0, y, 0))


## Deterministic felt trees on an annulus (elliptical when stretch_z > 1) at height y.
static func scatter_felt_trees(parent: Node3D, center: Vector3, r_min: float, r_max: float, y: float, count: int, seed_: int, stretch_z: float = 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(r_min * r_min, r_max * r_max))
		var pos := Vector3(center.x + cos(a) * r, y, center.z + sin(a) * r * stretch_z)
		felt_tree(parent, pos, rng.randf_range(5.0, 11.0), CraftMat.CANDY[rng.randi() % CraftMat.CANDY.size()], rng.randi() % 3)


# ---------------------------------------------------------------- solids

func _fill_box(body: CollisionObject3D, size: Vector3, color: Color, kind: String) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var surf := _surface(color, kind)
	if size.y >= 0.4 and surf is StandardMaterial3D and surf.get_meta("craft", "") == "felt":
		surf = CraftMat.felt_embroidered(color)
	mi.mesh = LookKit.rounded_box_mesh(size)  # visual only: soft bevelled edges, collision stays the exact box
	mi.material_override = surf
	body.add_child(mi)
	if surf.get_meta("craft", "") == "felt" and size.x >= 1.0 and size.z >= 1.0 and size.y >= 0.25:
		body.add_child(CraftMat.stitches(size))


## A solid box from its centre and size.
func box(center: Vector3, size: Vector3, color: Color, groups: Array = [], layer: int = LAYER_WORLD, body: StaticBody3D = null) -> StaticBody3D:
	if body == null:
		body = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	_fill_box(body, size, color, _kind_for(groups))
	for g in groups:
		body.add_to_group(g)
	root.add_child(body)
	body.position = center
	return body


## A solid box from its min/max extents.
func block(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: Color, groups: Array = [], layer: int = LAYER_WORLD) -> StaticBody3D:
	var lo := Vector3(minf(x0, x1), minf(y0, y1), minf(z0, z1))
	var hi := Vector3(maxf(x0, x1), maxf(y0, y1), maxf(z0, z1))
	return box((lo + hi) * 0.5, hi - lo, color, groups, layer)


## A platform: top height, running from z_start to z_end (the course runs toward -Z).
func plat(x: float, top: float, z_start: float, z_end: float, width: float, color: Color, groups: Array = [], thick: float = 1.0) -> StaticBody3D:
	return block(x - width * 0.5, x + width * 0.5, top - thick, top, z_start, z_end, color, groups)


## A slope whose top surface runs along the centre line from a to b.
func ramp(a: Vector3, b: Vector3, width: float, color: Color, thick: float = 0.6) -> StaticBody3D:
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	_fill_box(body, Vector3(width, thick, a.distance_to(b)), color, "plastic")
	root.add_child(body)
	body.global_transform = Transform3D(Basis(right, up, -fwd), (a + b) * 0.5 - up * thick * 0.5)
	return body


## A row of thin bars (layer "thin"): solid to walk into, but the King can blink through them.
const LOOM_THREADS := [Color(0.95, 0.3, 0.35), Color(1.0, 0.65, 0.2), Color(1.0, 0.88, 0.3), Color(0.45, 0.8, 0.4),
	Color(0.3, 0.7, 0.95), Color(0.6, 0.45, 0.9), Color(1.0, 0.55, 0.8)]


## Loom threads (what the blink slips through): taut warp threads strung on a wooden weaving frame. Same collision
## as the old bars (layer "thin", 0.12 m thick per thread, a thin top beam); the threads twang when you blink through.
func bars(x0: float, x1: float, z: float, y0: float, y1: float, spacing: float = 0.34) -> void:
	var h := y1 - y0
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.03
	cyl.bottom_radius = 0.03
	cyl.height = h
	cyl.radial_segments = 8
	cyl.rings = 1
	var x := x0
	var i := 0
	while x <= x1 + 0.001:
		var body := ThinBar.new()
		body.collision_layer = LAYER_THIN
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.12, h, 0.12)
		cs.shape = sh
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = _thread_mat(LOOM_THREADS[i % LOOM_THREADS.size()])
		body.add_child(mi)
		body.add_to_group("thin")
		root.add_child(body)
		body.position = Vector3(x, (y0 + y1) * 0.5, z)
		x += spacing
		i += 1
	# the wooden frame: the top beam keeps the old bar-top collision; the bottom beam and the posts are just looks
	var top := block(x0 - 0.08, x1 + 0.08, y1, y1 + 0.16, z - 0.1, z + 0.1, THIN, [], LAYER_THIN)
	(top.get_child(1) as MeshInstance3D).material_override = CraftMat.wood()
	for part in [[Vector3((x0 + x1) * 0.5, y0 + 0.04, z), Vector3(x1 - x0 + 0.3, 0.08, 0.16)],
			[Vector3(x0 - 0.2, (y0 + y1) * 0.5 + 0.08, z), Vector3(0.14, h + 0.3, 0.18)],
			[Vector3(x1 + 0.2, (y0 + y1) * 0.5 + 0.08, z), Vector3(0.14, h + 0.3, 0.18)]]:
		var deco := MeshInstance3D.new()
		deco.mesh = CraftMat.rounded_box(part[1], 0.03)
		deco.material_override = CraftMat.wood()
		root.add_child(deco)
		deco.position = part[0]


static var _thread_mats := {}


static func _thread_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _thread_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.6
		m.rim_enabled = true
		m.rim = 0.6
		m.emission_enabled = true  # a soft glow so blink-through threads always read
		m.emission = c * 0.3
		_thread_mats[key] = m
	return _thread_mats[key]


func glass(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> StaticBody3D:
	var lo := Vector3(minf(x0, x1), minf(y0, y1), minf(z0, z1))
	var hi := Vector3(maxf(x0, x1), maxf(y0, y1), maxf(z0, z1))
	return box((lo + hi) * 0.5, hi - lo, Color.WHITE, ["glass", "resettable"], LAYER_WORLD, GlassPane.new())


func placed_checker(center: Vector3, kinged: bool) -> StaticBody3D:
	var body := PlacedChecker.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = CHECKER_RADIUS
	sh.height = 0.3
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()  # a real sewing button (art/blender/build_button.py), in one of six styles
	var bst := take_style()
	mi.mesh = bst["mesh"]
	mi.material_override = button_material(bst["color"])
	body.add_child(mi)
	if kinged:
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = CHECKER_RADIUS - 0.18
		tm.outer_radius = CHECKER_RADIUS - 0.04
		rim.mesh = tm
		rim.material_override = mat(GOLD, "glow")
		rim.position.y = 0.16
		body.add_child(rim)
		body.add_to_group("kinged")
	body.add_to_group("placed_checker")
	body.add_to_group("resettable")
	root.add_child(body)
	body.global_position = center
	return body


# ---------------------------------------------------------------- spare buttons: the model and its colours

## Sixteen shiny button colours, bright and dark; each new button takes the next colour and style in a mixed-up order.
const BUTTON_COLORS := [
	Color(0.9, 0.16, 0.2), Color(0.12, 0.62, 0.68), Color(1.0, 0.72, 0.12), Color(0.08, 0.12, 0.32), Color(0.36, 0.22, 0.7),
	Color(0.2, 0.68, 0.3), Color(0.38, 0.05, 0.1), Color(1.0, 0.45, 0.68), Color(0.05, 0.05, 0.06), Color(0.12, 0.36, 0.85),
	Color(0.98, 0.48, 0.12), Color(0.06, 0.25, 0.14), Color(0.55, 0.85, 0.85), Color(0.22, 0.12, 0.06), Color(0.42, 0.24, 0.14),
	Color(0.28, 0.1, 0.3),
]
static var _button_meshes: Array = []
static var _button_mats := {}
static var _button_n := 0
static var _pickup_n := 0


## The button styles from art/models/button.glb (classic, thin, domed, rimmed, square, flower), or a plain disc.
static func button_meshes() -> Array:
	if _button_meshes.is_empty():
		var ps: PackedScene = load("res://art/models/button.glb") if ResourceLoader.exists("res://art/models/button.glb") else null
		if ps != null:
			var scene := ps.instantiate()
			var found := scene.find_children("*", "MeshInstance3D", true, false)
			found.sort_custom(func(x: Node, y: Node) -> bool: return String(x.name) < String(y.name))
			for f in found:
				_button_meshes.append((f as MeshInstance3D).mesh)
			scene.free()
		if _button_meshes.is_empty():  # model not imported yet: a plain disc, so a button is never invisible
			push_warning("button.glb not imported; using a plain disc")
			var cm := CylinderMesh.new()
			cm.top_radius = CHECKER_RADIUS
			cm.bottom_radius = CHECKER_RADIUS
			cm.height = 0.3
			_button_meshes.append(cm)
	return _button_meshes


## The look of the button about to be put down (set just before the level places it); empty = the next new one.
static var next_style := {}


static func take_style() -> Dictionary:
	var st := next_style if not next_style.is_empty() else button_style(true)
	next_style = {}
	return st


## The style and colour for a new button: {"mesh", "color"}. advance = false peeks at the next one (a tossed button
## shows what it lands as).
static func button_style(advance: bool) -> Dictionary:
	var meshes := button_meshes()
	var st := {"mesh": meshes[(_button_n * 5) % meshes.size()], "color": BUTTON_COLORS[(_button_n * 7) % BUTTON_COLORS.size()]}
	if advance:
		_button_n += 1
	return st


## Glossy plastic, like a real sewing button: a bright clear coat with tight highlights.
static func button_material(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _button_mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.08 if c.get_luminance() < 0.2 else 0.14  # dark buttons are extra glossy
		m.metallic_specular = 0.85
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.03
		m.rim_enabled = true
		m.rim = 0.25
		m.rim_tint = 0.6
		_button_mats[key] = m
	return _button_mats[key]


# ---------------------------------------------------------------- areas

func _area(area: Area3D, center: Vector3, size: Vector3, layer: int = 0) -> Area3D:
	area.collision_layer = layer
	area.collision_mask = LAYER_PLAYER
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	area.add_child(cs)
	root.add_child(area)
	area.position = center
	return area


## Red striped pins: instant death (warp to section start).
func hazard(x0: float, x1: float, z0: float, z1: float, floor_y: float) -> void:
	var lo := Vector3(minf(x0, x1), floor_y, minf(z0, z1))
	var hi := Vector3(maxf(x0, x1), floor_y + 0.5, maxf(z0, z1))
	_area(Hazard.new(), (lo + hi) * 0.5, hi - lo, LAYER_HAZARD)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(hi.x - lo.x, 0.08, hi.z - lo.z)
	base.mesh = bm
	base.material_override = CraftMat.hazard_pins()
	root.add_child(base)
	base.position = Vector3((lo.x + hi.x) * 0.5, floor_y + 0.04, (lo.z + hi.z) * 0.5)
	var pin := CylinderMesh.new()
	pin.top_radius = 0.0
	pin.bottom_radius = 0.1
	pin.height = 0.45
	var pin_mat := CraftMat.hazard_pins().duplicate() as StandardMaterial3D  # its own copy, so only hazard pins get the outline
	pin_mat.next_pass = LookKit.outline_material()
	var x := lo.x + 0.2
	while x < hi.x:
		var z := lo.z + 0.2
		while z < hi.z:
			var mi := MeshInstance3D.new()
			mi.mesh = pin
			mi.material_override = pin_mat
			root.add_child(mi)
			mi.position = Vector3(x, floor_y + 0.3, z)
			z += 0.4
		x += 0.4


func checker_pickup(pos: Vector3) -> void:
	var a := _area(CheckerPickup.new(), pos, Vector3(1.2, 1.2, 1.2)) as CheckerPickup
	a.add_to_group("resettable")
	var mi := MeshInstance3D.new()
	a.style = {"mesh": button_meshes()[_pickup_n % button_meshes().size()], "color": BUTTON_COLORS[_pickup_n % BUTTON_COLORS.size()]}
	mi.mesh = a.style["mesh"]
	mi.scale = Vector3.ONE * 0.5
	var pm := button_material(a.style["color"]).duplicate() as StandardMaterial3D
	_pickup_n += 3
	pm.emission_enabled = true  # loose buttons glow a little so they read as pickups
	pm.emission = pm.albedo_color * 0.15
	mi.material_override = pm
	mi.rotation_degrees.x = 70.0
	a.add_child(mi)
	a.visual = mi


static var _patch_mats := {}


## Thin embroidered patch: an alpha-cut double-sided quad that keeps a glow so pickups still read.
func _patch_mat(file: String, glow: float) -> StandardMaterial3D:
	if _patch_mats.has(file):
		return _patch_mats[file]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/textures/Embroidery/" + file)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = glow
	_patch_mats[file] = m
	return m


func _patch_mesh(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	return q


func token(pos: Vector3, level: Node) -> Token:
	var t := _area(Token.new(), pos, Vector3(1.4, 1.4, 1.4)) as Token
	t.level = level
	t.add_to_group("resettable")
	var mi := MeshInstance3D.new()
	mi.mesh = _patch_mesh(0.9)
	mi.material_override = _patch_mat("token_keyhole.png", 0.8)
	t.add_child(mi)
	t.visual = mi
	return t


## A small gold dice pip along the intended line. Banked by the level at the next section start; resets on death.
func pip(pos: Vector3, level: Node) -> void:
	var p := _area(Pip.new(), pos, Vector3(1.1, 1.1, 1.1)) as Pip
	p.level = level
	p.add_to_group("resettable")
	p.add_to_group("pip")
	var mi := MeshInstance3D.new()
	mi.mesh = _patch_mesh(0.7)
	mi.material_override = _patch_mat("pip_star.png", 1.0)
	p.add_child(mi)
	mi.ready.connect(func() -> void: mi.create_tween().set_loops().tween_property(mi, "rotation:y", TAU, 4.0).as_relative())


## A doorway to another board: a pinned card names it, walk in to load it.
func board_door(pos: Vector3, board: int, title: String, level: Node) -> void:
	var wood := Color(0.55, 0.36, 0.2)
	block(pos.x - 1.4, pos.x - 1.0, pos.y, pos.y + 3.4, pos.z - 0.3, pos.z + 0.3, wood)
	block(pos.x + 1.0, pos.x + 1.4, pos.y, pos.y + 3.4, pos.z - 0.3, pos.z + 0.3, wood)
	block(pos.x - 1.4, pos.x + 1.4, pos.y + 3.0, pos.y + 3.4, pos.z - 0.3, pos.z + 0.3, wood)
	var glow := MeshInstance3D.new()
	var qm := BoxMesh.new()
	qm.size = Vector3(2.0, 3.0, 0.05)
	glow.mesh = qm
	glow.material_override = mat(Color(0.25, 0.75, 0.45), "glow")
	root.add_child(glow)
	glow.position = pos + Vector3(0, 1.5, 0)
	var card := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.8, 0.9, 0.04)
	card.mesh = cm
	card.material_override = mat(Color(0.98, 0.96, 0.88))
	root.add_child(card)
	card.position = pos + Vector3(0, 4.1, 0.34)
	var pin := MeshInstance3D.new()  # the pin that holds the card up
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	pin.mesh = sm
	pin.material_override = mat(Color(1.0, 0.3, 0.5), "glow")
	root.add_child(pin)
	pin.position = pos + Vector3(0, 4.5, 0.4)
	var l := Label3D.new()
	l.text = title
	l.font_size = 40
	l.pixel_size = 0.0065
	l.outline_size = 0
	l.modulate = Color(0.14, 0.11, 0.22)
	root.add_child(l)
	l.position = pos + Vector3(0, 4.05, 0.38)
	var d := _area(BoardDoor.new(), pos + Vector3(0, 1.5, 0), Vector3(2.0, 3.0, 1.2)) as BoardDoor
	d.level = level
	d.board = board


func pedestal(pos: Vector3, piece_id: String, color: Color) -> void:
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.8
	cm.bottom_radius = 0.95
	cm.height = 0.25
	base.mesh = cm
	base.material_override = mat(color, "glow")
	root.add_child(base)
	base.position = pos + Vector3(0, 0.12, 0)
	var p := _area(Pedestal.new(), pos + Vector3(0, 1.0, 0), Vector3(1.8, 2.0, 1.8)) as Pedestal
	p.piece_id = piece_id


func section_trigger(index: int, center: Vector3, size: Vector3, level: Node) -> void:
	var t := _area(SectionTrigger.new(), center, size) as SectionTrigger
	t.index = index
	t.level = level


func camera_zone(center: Vector3, size: Vector3, yaw: float, pitch: float, distance: float, screen_aim: bool, rig: Node) -> void:
	var z := _area(CameraZone.new(), center, size) as CameraZone
	z.yaw = yaw
	z.pitch = pitch
	z.distance = distance
	z.screen_aim = screen_aim
	z.rig = rig


func finish(pos: Vector3, level: Node) -> void:
	var pole := block(pos.x - 0.08, pos.x + 0.08, pos.y, pos.y + 3.5, pos.z - 0.08, pos.z + 0.08, Color(0.9, 0.9, 0.9), [], LAYER_THIN)
	pole.collision_layer = 0  # visual only: a ball landing on its tip would bounce there forever
	var flag := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 0.9, 0.05)
	flag.mesh = bm
	flag.material_override = mat(GOLD, "glow")
	root.add_child(flag)
	flag.position = pos + Vector3(0.75, 3.0, 0)
	var f := _area(FinishFlag.new(), pos + Vector3(0, 1.5, 0), Vector3(4.0, 3.0, 3.0)) as FinishFlag
	f.level = level


## A billboard sign that explains a move and its buttons.
func signpost(pos: Vector3, text: String) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 30
	l.outline_size = 12
	l.pixel_size = 0.0065
	l.width = 900.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.modulate = Color(0.14, 0.11, 0.22)
	l.outline_modulate = Color(1.0, 1.0, 1.0, 0.95)
	root.add_child(l)
	l.position = pos
	return l


## A knotted yarn safety net: `size` is its width and height, facing along `normal`. It catches the ball softly
## (felt) and sits on the thin layer, so the camera sees through it and a blink slips through it.
func net(center: Vector3, size: Vector2, normal: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_THIN
	body.collision_mask = 0
	body.add_to_group("felt")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(size.x, size.y, 0.12)
	cs.shape = sh
	body.add_child(cs)
	var qm := QuadMesh.new()
	qm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = _net_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(size.x / 0.9, size.y / 0.9, 1.0)
	m.roughness = 0.95
	mi.material_override = m
	body.add_child(mi)
	for e in 4:  # rope round the edge
		var across := e < 2
		var rope := CylinderMesh.new()
		rope.top_radius = 0.06
		rope.bottom_radius = 0.06
		rope.height = size.x if across else size.y
		var ro := MeshInstance3D.new()
		ro.mesh = rope
		ro.material_override = mat(Color(0.98, 0.5, 0.42), "felt")
		ro.position = Vector3(0, size.y * (0.5 if e == 0 else -0.5), 0) if across else Vector3(size.x * (0.5 if e == 2 else -0.5), 0, 0)
		ro.rotation.z = PI * 0.5 if across else 0.0
		body.add_child(ro)
	root.add_child(body)
	body.global_transform = Transform3D(Basis.looking_at(normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD), center)


static var _net_tex: ImageTexture


static func _net_texture() -> ImageTexture:
	if _net_tex == null:
		var w := 128
		var img := Image.create(w, w, false, Image.FORMAT_RGBA8)
		for y in w:
			for x in w:
				var u := float(x) / w
				var v := float(y) / w
				var d := minf(absf(fposmod(u + v, 1.0) - 0.5), absf(fposmod(u - v, 1.0) - 0.5))
				var knot := Vector2(absf(fposmod(u, 1.0) - 0.5), fposmod(v, 1.0)).length() < 0.09 or Vector2(fposmod(u, 1.0), absf(fposmod(v, 1.0) - 0.5)).length() < 0.09
				var on := d < 0.055 or knot
				var shade := 0.82 + 0.18 * sin((u + v) * 90.0)
				img.set_pixel(x, y, Color(shade, shade * 0.95, shade * 0.82, 1.0 if on else 0.0))
		img.generate_mipmaps()
		_net_tex = ImageTexture.create_from_image(img)
	return _net_tex


## A rook turret (bullet emitter) with a castle-tower body. `opts` sets BulletEmitter fields.
func rook_turret(pos: Vector3, opts: Dictionary) -> BulletEmitter:
	block(pos.x - 0.7, pos.x + 0.7, pos.y, pos.y + 2.6, pos.z - 0.7, pos.z + 0.7, Color(0.35, 0.1, 0.14))
	for i in 4:
		var ang := TAU * float(i) / 4.0 + PI / 4.0
		var c := pos + Vector3(cos(ang) * 0.55, 2.6, sin(ang) * 0.55)
		block(c.x - 0.18, c.x + 0.18, c.y, c.y + 0.4, c.z - 0.18, c.z + 0.18, Color(0.35, 0.1, 0.14))
	var e := BulletEmitter.new()
	for k in opts:
		e.set(k, opts[k])
	root.add_child(e)
	e.global_position = pos
	var gap := float(Rules.design.get("bullets", {}).get("min_pattern_gap", 2.0))
	for o in root.get_tree().get_nodes_in_group("emitter") if root.is_inside_tree() else []:
		if o == e:
			continue
		var short := gap - BulletEmitter.pattern_gap(e, o)
		if short > 0.0:  # design rule: two turrets' bullets never touch
			push_warning("Bullet patterns at %s and %s are too close: pulling one in by %.1f m" % [e.global_position, o.global_position, short])
			var spiral: BulletEmitter = e if e.pattern == "spiral" else o
			spiral.max_distance = maxf(spiral.max_distance - short, 1.0)
	return e


## A checker tossed from the ground: flies in an arc and becomes a placed checker where it lands.
func tossed_checker(pos: Vector3, vel: Vector3, level: Node) -> void:
	var t := TossedChecker.new()
	t.vel = vel
	t.level = level
	t.g_up = Rules.gravity_up
	t.g_down = Rules.gravity_down
	t.add_to_group("resettable")
	var mi := MeshInstance3D.new()
	var bst := take_style()  # it lands looking the same
	t.style = bst
	mi.mesh = bst["mesh"]
	mi.material_override = button_material(bst["color"])
	t.add_child(mi)
	t.visual = mi
	root.add_child(t)
	t.global_position = pos


## A dressmaker's pin pushed into the board: a steel shaft and a big shiny pink glass head. Knit latches on with X.
## (Hazards are short drawing pins; pivot pins are tall with a round head, so they never look alike.)
func pivot_pin(pos: Vector3) -> void:
	_pin_mesh(pos + Vector3(0, 0.9, 0), Vector3.UP, 1.8)
	var marker := Node3D.new()
	marker.add_to_group("pivot_pin")
	marker.set_meta("overhead", false)
	root.add_child(marker)
	marker.position = pos


## A pin sticking out sideways from a beam overhead: hang from it and swing across a gap.
func overhead_pin(head: Vector3, out_dir: Vector3) -> void:
	_pin_mesh(head - out_dir * 0.6, out_dir, 1.2)
	var marker := Node3D.new()
	marker.add_to_group("pivot_pin")
	marker.set_meta("overhead", true)
	root.add_child(marker)
	marker.position = head


## A toy balloon enemy leashed to `pos`. Touch kills; a Knit pin bursts it; Yeo-Yo's Ram knocks and stuns it.
func balloon(pos: Vector3, _level: Node = null) -> Node3D:
	var bl := Balloon.new()
	bl.home = pos
	bl.color = BALLOON_COLORS[_balloon_n % BALLOON_COLORS.size()]
	bl.phase = float(_balloon_n) * 1.7
	_balloon_n += 1
	bl.add_to_group("balloon")
	bl.add_to_group("resettable")
	root.add_child(bl)
	bl.position = pos
	var body := Node3D.new()
	bl.add_child(body)
	bl.body = body
	var m := StandardMaterial3D.new()  # glossy toy rubber
	m.albedo_color = bl.color
	m.roughness = 0.12
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 0.4
	m.next_pass = LookKit.outline_material()
	var sm := SphereMesh.new()
	sm.radius = Balloon.RADIUS
	sm.height = Balloon.RADIUS * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.scale = Vector3(1.0, 1.2, 1.0)
	mi.material_override = m
	body.add_child(mi)
	var knot := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.0
	km.bottom_radius = 0.09
	km.height = 0.16
	knot.mesh = km
	knot.material_override = m
	knot.position = Vector3(0, -Balloon.RADIUS * 1.2 - 0.05, 0)
	knot.rotation.x = PI
	body.add_child(knot)
	var str_mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.01
	cm.height = 0.55
	str_mi.mesh = cm
	str_mi.material_override = mat(Color(0.96, 0.94, 0.88), "felt")
	str_mi.position = Vector3(0, -Balloon.RADIUS * 1.2 - 0.38, 0)
	body.add_child(str_mi)
	var snd := AudioStreamPlayer3D.new()
	if ResourceLoader.exists("res://audio/sfx/crack.wav"):
		snd.stream = load("res://audio/sfx/crack.wav")
	snd.pitch_scale = 2.4
	snd.volume_db = -4.0
	bl.add_child(snd)
	bl.snd = snd
	return bl


## `count` balloons ringed round `center` (deterministic layout, alternating heights).
func balloon_pack(center: Vector3, count: int, level: Node = null, radius := 1.6) -> Array:
	var out: Array = []
	for i in count:
		var a := TAU * float(i) / float(maxi(count, 1))
		var off := Vector3(cos(a), 0.0, sin(a)) * (radius if count > 1 else 0.0)
		off.y = 0.3 if i % 2 == 0 else -0.3
		out.append(balloon(center + off, level))
	return out


## A pin Knit fired into a soft surface. It's a swing point (overhead if it's in a wall or ceiling) and can be pulled out.
func player_pin(hit: Vector3, normal: Vector3) -> Node3D:
	var holder := PlayerPin.new()
	holder.add_to_group("resettable")
	holder.add_to_group("pivot_pin")
	holder.add_to_group("pullable_pin")
	holder.add_to_group("player_pin")
	holder.set_meta("overhead", normal.y < 0.5)
	holder.set_meta("hit", hit)
	holder.set_meta("normal", normal)
	root.add_child(holder)
	holder.global_position = hit + normal * 0.6
	_pin_mesh(hit + normal * 0.3, normal, 0.6, holder)
	return holder


func thrown_pin(origin: Vector3, vel: Vector3, level: Node) -> void:
	var t := ThrownPin.new()
	t.vel = vel
	t.level = level
	t.gravity = float(Rules.physics.get("pins", {}).get("gravity", 6.0))
	t.add_to_group("resettable")
	t.add_to_group("thrown_pin")
	root.add_child(t)
	t.global_position = origin
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.02
	cm.height = 0.5
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat(Color(1.0, 0.4, 0.65), "glow")
	mi.rotation.x = PI * 0.5
	t.add_child(mi)


## Visual yank: whatever the pin was stuck in strains towards you, then springs back as the pin pops out.
func yank(body: Node, toward: Vector3) -> void:
	var n3 := body as Node3D
	if n3 == null or toward.length() < 0.01:
		return
	var pull := n3.global_basis.inverse() * toward.normalized()
	for c in n3.get_children():
		var v := c as VisualInstance3D
		if v == null:
			continue
		var base: Vector3 = v.get_meta("yank_base", v.position)
		v.set_meta("yank_base", base)
		if v.has_meta("yank_tween"):
			(v.get_meta("yank_tween") as Tween).kill()
		var tw := v.create_tween()
		v.set_meta("yank_tween", tw)
		tw.tween_property(v, "position", base + pull * 0.07, 0.05)
		tw.tween_property(v, "position", base + pull * 0.03, 0.04)
		tw.tween_property(v, "position", base + pull * 0.28, 0.09).set_ease(Tween.EASE_IN)
		tw.tween_property(v, "position", base, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The pin comes home: the yarn goes taut, the pin wiggles loose and pops, then whips back to the hand. Visual only.
func return_pin(pos: Vector3, normal: Vector3, player: Player) -> void:
	var r := ReturnPin.new()
	r.player = player
	r.from = pos
	r.normal = normal
	r.add_to_group("resettable")
	root.add_child(r)
	r.global_position = pos
	_pin_mesh(pos, Vector3.UP if normal == Vector3.ZERO else normal, 0.6, r)
	if normal == Vector3.ZERO:
		r.t = ReturnPin.STRAIN  # it was still flying: nothing to pull it out of
		r.popped = true
	var cord := CylinderMesh.new()
	cord.top_radius = 0.03
	cord.bottom_radius = 0.03
	cord.height = 1.0
	cord.radial_segments = 6
	r.cord = MeshInstance3D.new()
	r.cord.mesh = cord
	r.cord.material_override = mat(player.yarn_col, "felt")
	r.add_child(r.cord)
	r.cord.top_level = true
	player.pin_back_t = ReturnPin.STRAIN + ReturnPin.FLY - r.t


## A taut strand of yarn between two pins: a tightrope you can walk.
func tightrope(a: Vector3, b: Vector3, color: Color) -> StaticBody3D:
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	if right.length() < 0.01:
		right = Vector3.RIGHT
	var up := right.cross(fwd)
	var body := TempBody.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	_fill_box(body, Vector3(0.3, 0.08, a.distance_to(b)), color, "glow")
	body.add_to_group("resettable")
	body.add_to_group("soft")
	root.add_child(body)
	body.global_transform = Transform3D(Basis(right, up, -fwd), (a + b) * 0.5)
	return body


## Sticky tape laid along a path: a walkable strip.
func tape_strip(points: Array) -> void:
	var first: Node3D = null
	for i in range(1, points.size()):
		var a: Vector3 = points[i - 1]
		var b: Vector3 = points[i]
		if a.distance_to(b) < 0.01:
			continue
		var fwd := (b - a).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var up := right.cross(fwd)
		var body := TempBody.new()
		body.collision_layer = LAYER_WORLD
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.95, 0.06, a.distance_to(b) + 0.03)
		cs.shape = sh
		body.add_child(cs)
		body.add_to_group("resettable")
		body.add_to_group("tape")
		root.add_child(body)
		body.global_transform = Transform3D(Basis(right, up, -fwd), (a + b) * 0.5 - up * 0.03)  # the top is the tape itself
		if first == null:
			first = body
	if first == null:
		return
	var mi := MeshInstance3D.new()  # one continuous strip
	mi.mesh = tape_ribbon(points)
	mi.material_override = tape_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	first.add_child(mi)
	mi.top_level = true
	mi.global_transform = Transform3D.IDENTITY


## A flat strip of sticky tape along the points, with the zigzag ends the dispenser's teeth leave.
static func tape_ribbon(points: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var hw := 0.47
	var dist := 0.0
	var pts: Array = []
	for p in points:
		if pts.is_empty() or (pts.back() as Vector3).distance_to(p) > 0.01:
			pts.append(p)
	if pts.size() < 2:
		return null
	var n := pts.size()
	var rights: Array = []
	for i in n:
		var f: Vector3 = (pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)
		f.y = 0.0
		rights.append(f.normalized().cross(Vector3.UP) if f.length() > 0.001 else Vector3.RIGHT)
	var lift := Vector3.UP * 0.006
	for i in n - 1:
		var p0: Vector3 = pts[i] + lift
		var p1: Vector3 = pts[i + 1] + lift
		var v0 := dist
		dist += p0.distance_to(p1)
		var q := [[p0 - rights[i] * hw, Vector2(0, v0)], [p1 - rights[i + 1] * hw, Vector2(0, dist)],
			[p1 + rights[i + 1] * hw, Vector2(1, dist)], [p0 + rights[i] * hw, Vector2(1, v0)]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(q[k][1])
			st.add_vertex(q[k][0])
	for e in 2:  # the torn zigzag ends
		var at: Vector3 = (pts[0] if e == 0 else pts[n - 1]) + lift
		var r: Vector3 = rights[0] if e == 0 else rights[n - 1]
		var out := r.cross(Vector3.UP) * (1.0 if e == 0 else -1.0)
		for k in 11:
			var u0 := float(k) / 11.0
			var u1 := float(k + 1) / 11.0
			var vv := 0.0 if e == 0 else dist
			for c in [[at + r * hw * (2.0 * u0 - 1.0), Vector2(u0, vv)], [at + r * hw * (u0 + u1 - 1.0) + out * 0.07, Vector2((u0 + u1) * 0.5, vv)],
					[at + r * hw * (2.0 * u1 - 1.0), Vector2(u1, vv)]]:
				st.set_uv(c[1])
				st.add_vertex(c[0])
	return st.commit()


static var _tape_mat: StandardMaterial3D


## Sticky-tape look, drawn once: lengthwise stretch marks, a few trapped air bubbles, denser cut edges.
static func _tape_texture() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var w := 128
	var img := Image.create(w, w, false, Image.FORMAT_RGBA8)
	var streak := PackedFloat32Array()
	for x in w:
		streak.append(rng.randf_range(-0.05, 0.05) + (0.09 if rng.randf() < 0.08 else 0.0))
	var bubbles: Array = []
	for i in 12:
		bubbles.append(Vector3(rng.randf_range(12, w - 12), rng.randf_range(8, w - 8), rng.randf_range(2.0, 5.5)))
	for y in w:
		for x in w:
			var a := 0.56 + streak[x]
			var c := Color(1.0, 0.84, 0.46)
			var edge := minf(x, w - 1 - x)
			if edge < 5.0:
				a += 0.26
				c = Color(0.93, 0.68, 0.28)
			for b in bubbles:
				var d := Vector2(x - b.x, y - b.y).length()
				if d < b.z:
					a -= 0.14
					if d > b.z - 1.4:
						c = Color(1.0, 0.97, 0.85)
						a += 0.3
			img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Clear sticky tape: see-through with a glossy sheen and a faint warm tint, so it still reads.
static func tape_material() -> StandardMaterial3D:
	if _tape_mat == null:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _tape_texture()  # amber, see-through, with stretch marks, air bubbles and thicker edges
		m.roughness = 0.06
		m.metallic_specular = 1.0
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.03
		m.rim_enabled = true
		m.rim = 1.0
		m.rim_tint = 0.4
		m.emission_enabled = true  # a faint glow so it reads against pale paper
		m.emission = Color(1.0, 0.8, 0.4)
		m.emission_energy_multiplier = 0.12
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_tape_mat = m
	return _tape_mat


## A paper flap hinged on one edge, flapping up and down. Pin it to hold it still.
func paper_flap(hinge: Vector3, length: float, width: float) -> void:
	var body := PaperFlap.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.hinge = hinge
	body.length = length
	_fill_box(body, Vector3(length, 0.08, width), Color(0.98, 0.96, 0.9), "plastic")
	body.add_to_group("soft")
	body.add_to_group("resettable")
	root.add_child(body)
	body.place()


## A felt crate. Fire your pin into it and pull the pin back (X) to drag it towards you.
func felt_crate(center: Vector3, size: float, handle_dir: Vector3) -> void:
	var body := FeltCrate.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	_fill_box(body, Vector3.ONE * size, Color(0.55, 0.35, 0.62), "felt")
	body.add_to_group("soft")
	body.add_to_group("resettable")
	root.add_child(body)
	body.global_position = center
	body.home = center
	_pin_mesh(center + handle_dir * (size * 0.5 + 0.25), handle_dir, 0.5, body)  # just a handle to look at: fire your pin into the crate


## A cork panel hung high on a wall. Pull a pin stuck in it and it falls to the floor (a step or a bridge).
## size = the panel's full size; centre = where it hangs.
func droppable_panel(center: Vector3, size: Vector3, color: Color) -> void:
	var body := DroppablePanel.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	_fill_box(body, size, color, "plastic")
	body.add_to_group("droppable")
	body.add_to_group("soft")
	body.add_to_group("resettable")
	body.half = size * 0.5
	root.add_child(body)
	body.global_position = center
	body.home = center


## A paper wall with a dotted door outline: the scissors tool cuts it open.
func paper_wall(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> PaperWall:
	var lo := Vector3(minf(x0, x1), minf(y0, y1), minf(z0, z1))
	var hi := Vector3(maxf(x0, x1), maxf(y0, y1), maxf(z0, z1))
	var body := PaperWall.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.add_to_group("soft")
	body.add_to_group("resettable")
	body.add_to_group("paper_wall")
	root.add_child(body)
	body.position = (lo + hi) * 0.5
	var dash := BoxMesh.new()  # the "cut here" outline, on both faces: thick, widely spaced pencil strokes
	dash.size = Vector3(0.36, 0.12, 0.02)  # (felt stitches are fine thread, so the two never look alike)
	var dark := StandardMaterial3D.new()  # graphite: dark grey with a soft pencil sheen
	dark.albedo_color = Color(0.17, 0.17, 0.19)
	dark.metallic = 0.35
	dark.roughness = 0.4
	var w := hi.x - lo.x
	var h := hi.y - lo.y
	var d := (hi.z - lo.z) * 0.5 + 0.012
	var ax := w * 0.35
	var ay0 := -h * 0.5
	var ay1 := h * 0.35
	var path: Array[Vector3] = [Vector3(-ax, ay0, 0), Vector3(-ax, ay1, 0), Vector3(ax, ay1, 0), Vector3(ax, ay0, 0)]
	var pm: Material = CraftMat.creased_paper(Color(0.98, 0.96, 0.9))
	var th := hi.z - lo.z
	for r in [[-w * 0.5, -ax, -h * 0.5, h * 0.5], [ax, w * 0.5, -h * 0.5, h * 0.5], [-ax, ax, ay1, h * 0.5]]:  # left, right, above the door
		var sz := Vector3(r[1] - r[0], r[3] - r[2], th)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		cs.position = Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, 0.0)
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = pm
		mi.position = cs.position
		body.add_child(mi)
	body.setup(path, th, mat(Color(0.04, 0.04, 0.06)), pm)
	for face in [-1.0, 1.0]:
		var x := -w * 0.35
		while x <= w * 0.35:
			for yy in [h * 0.35]:
				var m := MeshInstance3D.new()
				m.mesh = dash
				m.material_override = dark
				body.add_child(m)
				m.position = Vector3(x, yy, d * face)
				body.add_dash(m, (ay1 - ay0) + x + ax)
			x += 0.55
		var y := -h * 0.5 + 0.2
		while y <= h * 0.35:
			for xx in [-w * 0.35, w * 0.35]:
				var m2 := MeshInstance3D.new()
				m2.mesh = dash
				m2.material_override = dark
				body.add_child(m2)
				m2.position = Vector3(xx, y, d * face)
				m2.rotation.z = PI * 0.5
				body.add_dash(m2, (y - ay0) if xx < 0.0 else (ay1 - ay0) + 2.0 * ax + (ay1 - y))
			y += 0.55
	return body


## A sticky-tape dispenser. Stand at it and press Y to start steering the tape.
func tape_dispenser(pos: Vector3, facing: Vector3) -> void:
	block(pos.x - 0.5, pos.x + 0.5, pos.y, pos.y + 0.6, pos.z - 0.4, pos.z + 0.4, Color(0.85, 0.2, 0.25))
	var roll := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.12
	tm.outer_radius = 0.3
	roll.mesh = tm
	roll.material_override = mat(Color(1.0, 0.82, 0.4), "jelly")
	root.add_child(roll)
	roll.position = pos + Vector3(0, 0.85, 0)
	roll.rotation.z = PI * 0.5
	var a := _area(TapeDispenser.new(), pos + Vector3(0, 1.0, 0) - facing * 1.0, Vector3(2.2, 2.0, 2.2)) as TapeDispenser
	a.set_meta("facing", facing)
	a.mouth = pos + facing * 0.6


func _pin_mesh(shaft_center: Vector3, axis: Vector3, length: float, parent: Node3D = null) -> void:
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.02
	cm.height = length
	shaft.mesh = cm
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.82, 0.84, 0.88)
	steel.metallic = 1.0
	steel.roughness = 0.15
	shaft.material_override = steel
	(parent if parent != null else root).add_child(shaft)
	var y := axis.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	shaft.global_transform = Transform3D(Basis(x, y, x.cross(y)), shaft_center)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	head.mesh = sm
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.35, 0.6)
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.0
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.3, 0.55) * 0.3
	head.material_override = glass
	(parent if parent != null else root).add_child(head)
	head.global_position = shaft_center + y * length * 0.5


## Step on it to play as this character.
func character_pedestal(pos: Vector3, id: String, color: Color) -> void:
	var base := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.05
	cm.height = 0.2
	base.mesh = cm
	base.material_override = mat(color, "glow")
	root.add_child(base)
	base.position = pos + Vector3(0, 0.1, 0)
	var p := _area(CharacterPedestal.new(), pos + Vector3(0, 1.0, 0), Vector3(1.8, 2.0, 1.8)) as CharacterPedestal
	p.char_id = id


## A box with any orientation.
func oriented_box(xf: Transform3D, size: Vector3, color: Color, groups: Array = [], layer: int = LAYER_WORLD) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	_fill_box(body, size, color, _kind_for(groups))
	for g in groups:
		body.add_to_group(g)
	root.add_child(body)
	body.global_transform = xf
	return body


## A marble-run trough through a list of centre-line points (top of the floor). Its walls guide, not bounce.
## A marble-run channel: one smooth, glossy plastic piece swept along the points (a centripetal Catmull-Rom curve),
## with a flat floor, rounded fillets, walls of height wall_h and rolled lips. The walls are "track" (they steer
## the ball round bends); the floor is plain. Collision matches the mesh exactly, so there are no seams or steps.
func trough(points: Array, width: float, wall_h: float, color: Color) -> void:
	var path := _smooth_path(points, 0.2)
	var hw := width * 0.5
	var r := 0.3  # floor-to-wall fillet
	var lip := 0.06
	var floor_prof: Array = [Vector2(-(hw - r), 0.0), Vector2(hw - r, 0.0)]
	var side: Array = []  # right side, from the floor's edge up and over the lip and down the outside
	for k in 7:
		var a := deg_to_rad(-90.0 + 90.0 * float(k) / 6.0)
		side.append(Vector2(hw - r + cos(a) * r, r + sin(a) * r))
	side.append(Vector2(hw, wall_h))
	for k in range(1, 7):
		var a2 := deg_to_rad(180.0 - 180.0 * float(k) / 6.0)
		side.append(Vector2(hw + lip + cos(a2) * lip, wall_h + sin(a2) * lip))
	side.append(Vector2(hw + 2.0 * lip, -0.1))
	side.append(Vector2(0.0, -0.1))
	var left: Array = []
	for q in side:
		left.append(Vector2(-(q as Vector2).x, (q as Vector2).y))
	var mat := StandardMaterial3D.new()  # moulded plastic: glossy, a clear coat, smooth
	mat.albedo_color = color
	mat.roughness = 0.14
	mat.metallic_specular = 0.7
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.clearcoat_roughness = 0.05
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sweep_body(path, floor_prof, mat, [])
	_sweep_body(path, side, mat, ["track"])
	_sweep_body(path, left, mat, ["track"])


## A static body whose mesh and trimesh collision are a 2D profile (x across, y up) swept along a path.
func _sweep_body(path: Array, prof: Array, mat: Material, groups: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := path.size()
	for i in n:
		var t: Vector3 = ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var right := t.cross(Vector3.UP)
		right = right.normalized() if right.length() > 0.01 else Vector3.RIGHT
		var up := right.cross(t)
		for q in prof:
			var v := q as Vector2
			st.set_uv(Vector2(v.x, float(i) * 0.2))
			st.add_vertex((path[i] as Vector3) + right * v.x + up * v.y)
	var m := prof.size()
	for i in n - 1:
		for k in m - 1:
			var a := i * m + k
			var b := a + m
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)
	st.generate_normals()
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	for g in groups:
		body.add_to_group(g)
	root.add_child(body)


## Resample a polyline as a smooth centripetal Catmull-Rom curve (no loops or overshoot), about `step` metres apart.
static func _smooth_path(points: Array, step: float) -> Array:
	var out: Array = []
	var n := points.size()
	for i in n - 1:
		var p0: Vector3 = points[maxi(i - 1, 0)]
		var p1: Vector3 = points[i]
		var p2: Vector3 = points[i + 1]
		var p3: Vector3 = points[mini(i + 2, n - 1)]
		if i == 0:
			p0 = p1 - (p2 - p1)
		if i + 2 >= n:
			p3 = p2 + (p2 - p1)
		var segs := maxi(1, int(ceil(p1.distance_to(p2) / step)))
		for sgi in segs:
			out.append(_centripetal(p0, p1, p2, p3, float(sgi) / float(segs)))
	out.append(points[n - 1])
	return out


static func _centripetal(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var t0 := 0.0
	var t1 := t0 + maxf(sqrt(p0.distance_to(p1)), 0.001)
	var t2 := t1 + maxf(sqrt(p1.distance_to(p2)), 0.001)
	var t3 := t2 + maxf(sqrt(p2.distance_to(p3)), 0.001)
	var t := lerpf(t1, t2, u)
	var a1 := p0 * ((t1 - t) / (t1 - t0)) + p1 * ((t - t0) / (t1 - t0))
	var a2 := p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
	var a3 := p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
	var b1 := a1 * ((t2 - t) / (t2 - t0)) + a2 * ((t - t0) / (t2 - t0))
	var b2 := a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
	return b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1))


## Points along an arc (for trough bends). Angles in degrees, in the X/Z plane.
static func arc(center_xz: Vector2, radius: float, a0: float, a1: float, y0: float, y1: float, steps: int) -> Array:
	var pts := []
	for i in range(1, steps + 1):
		var k := float(i) / float(steps)
		var ang := deg_to_rad(lerpf(a0, a1, k))
		pts.append(Vector3(center_xz.x + radius * cos(ang), lerpf(y0, y1, k), center_xz.y + radius * sin(ang)))
	return pts


## A small floating label (station names in the arena).
func label(pos: Vector3, text: String) -> Label3D:
	var l := signpost(pos, text)
	l.font_size = 40
	l.width = 600.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# ---------------------------------------------------------------- inner node types

class Balloon extends Node3D:
	const RADIUS := 0.5
	var home := Vector3.ZERO
	var vel := Vector3.ZERO
	var stun := 0.0
	var burst := false
	var color := Color.RED
	var phase := 0.0
	var body: Node3D
	var snd: AudioStreamPlayer3D
	var _ticks := 0
	var _player: Node3D

	func _physics_process(delta: float) -> void:
		if burst:
			return
		_ticks += 1
		var c: Dictionary = Rules.physics.get("balloons", {})
		body.position.y = sin(float(_ticks) * 0.035 + phase) * 0.14  # gentle bob, driven by the tick count
		body.rotation.z = sin(float(_ticks) * 0.6) * 0.4 if stun > 0.0 else sin(float(_ticks) * 0.02 + phase) * 0.05
		stun = maxf(stun - delta, 0.0)
		if vel.length() > 0.05:
			var spd := vel.length()
			var step := vel * delta
			var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step + vel.normalized() * RADIUS, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():
				global_position += step
			else:
				vel = vel.bounce(hit["normal"]) * 0.6
			vel *= exp(-float(c.get("knock_drag", 3.0)) * delta)
			if spd > float(c.get("burst_speed", 8.0)) and _crashed(spd, float(c.get("burst_speed", 8.0))):
				pop()
				return
		else:
			vel = Vector3.ZERO
		if stun > 0.0:
			return
		if not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node3D
		var target := home
		if _player != null and global_position.distance_to(_player.global_position) < float(c.get("notice_range", 7.0)):
			target = home + (_player.global_position - home).limit_length(float(c.get("leash", 2.5)))
		global_position = global_position.move_toward(target, float(c.get("drift_speed", 1.4)) * delta)
		if _player != null and _player.has_method("hit_hazard") and global_position.distance_to(_player.global_position) < float(c.get("hit_radius", 0.9)):
			_player.call("hit_hazard")

	## Knocked into a hazard or hard into another balloon: bursts.
	func _crashed(spd: float, burst_speed: float) -> bool:
		var sq := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = RADIUS * 0.8
		sq.shape = sh
		sq.transform = global_transform
		sq.collision_mask = LAYER_HAZARD
		sq.collide_with_areas = true
		sq.collide_with_bodies = false
		if not get_world_3d().direct_space_state.intersect_shape(sq, 1).is_empty():
			return true
		for n in get_tree().get_nodes_in_group("balloon"):
			var o := n as Balloon
			if o == self or o.burst or o.global_position.distance_to(global_position) > RADIUS * 2.0:
				continue
			var to := (o.global_position - global_position).normalized()
			if (vel - o.vel).dot(to) > burst_speed:
				o.pop()
				return true
		return false

	func knock(dir: Vector3, speed: float) -> void:
		if burst:
			return
		vel = dir.normalized() * speed
		stun = float(Rules.physics.get("balloons", {}).get("stun_time", 1.5))

	func is_stunned() -> bool:
		return stun > 0.0

	func pop() -> void:
		if burst:
			return
		burst = true
		visible = false
		vel = Vector3.ZERO
		snd.play()
		var p := CPUParticles3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.09, 0.09)
		var pm := StandardMaterial3D.new()
		pm.albedo_color = color
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		qm.material = pm
		p.mesh = qm
		p.amount = 28
		p.one_shot = true
		p.explosiveness = 1.0
		p.lifetime = 0.9
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.gravity = Vector3(0, -6.0, 0)
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		get_parent().add_child(p)
		p.global_position = global_position
		p.emitting = true
		get_tree().create_timer(1.5).timeout.connect(p.queue_free)

	## Pins fly through here: any live balloon within reach of the segment bursts. True if one did.
	static func pop_along(tree: SceneTree, a: Vector3, b: Vector3) -> bool:
		var any := false
		for n in tree.get_nodes_in_group("balloon"):
			var bl := n as Balloon
			if bl.burst:
				continue
			if Geometry3D.get_closest_point_to_segment(bl.global_position, a, b).distance_to(bl.global_position) < RADIUS + 0.15:
				bl.pop()
				any = true
		return any

	func reset() -> void:
		burst = false
		visible = true
		vel = Vector3.ZERO
		stun = 0.0
		global_position = home


class Hazard extends Area3D:
	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if body is Player:
			body.call_deferred("hit_hazard")


class CheckerPickup extends Area3D:
	var style := {}  # {mesh, color}: goes into Knit's hand and comes back out the same
	var visual: Node3D
	var taken := false

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _process(delta: float) -> void:
		if visual != null:
			visual.rotate_y(delta * 2.0)

	func _on_body(body: Node3D) -> void:
		if taken or not (body is Player):
			return
		if body.add_checker(style):
			taken = true
			visible = false
			set_deferred("monitoring", false)

	func reset() -> void:
		taken = false
		visible = true
		set_deferred("monitoring", true)


class Token extends Area3D:
	var visual: Node3D
	var level: Node
	var held := false
	var banked := false

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _process(delta: float) -> void:
		if visual != null:
			visual.rotate_y(delta * 1.5)

	func _on_body(body: Node3D) -> void:
		if held or banked or not (body is Player):
			return
		held = true
		visible = false
		set_deferred("monitoring", false)
		level.call("token_collected", self)

	func reset() -> void:
		if banked:
			return
		held = false
		visible = true
		set_deferred("monitoring", true)


class Pip extends Area3D:
	var level: Node
	var held := false
	var banked := false

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if held or banked or not (body is Player):
			return
		held = true
		visible = false
		set_deferred("monitoring", false)
		level.call("pip_collected", self)

	func reset() -> void:
		if banked:
			return
		held = false
		visible = true
		set_deferred("monitoring", true)


class BoardDoor extends Area3D:
	var level: Node
	var board := 1

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if body is Player:
			level.call_deferred("load_board", board)


class GlassPane extends StaticBody3D:
	func shatter() -> void:
		collision_layer = 0
		visible = false
		get_tree().create_timer(4.0).timeout.connect(reset)  # glass grows back, so it can be practised

	func reset() -> void:
		collision_layer = 1
		visible = true


class PlacedChecker extends StaticBody3D:
	func reset() -> void:
		queue_free()

	## Landing on it squashes it down hard, then it boings back with a springy wobble (visual only; collision stays put).
	func bump() -> void:
		var k := 0
		for c in get_children():
			if c is MeshInstance3D:
				var base: float = c.get_meta("base_y", c.position.y)
				c.set_meta("base_y", base)
				var tw := c.create_tween().set_parallel(true)
				tw.tween_property(c, "position:y", base - 0.16, 0.06)
				tw.tween_property(c, "scale", Vector3(1.14, 0.62, 1.14), 0.06)
				tw.tween_property(c, "rotation", Vector3(0.09 if k % 2 == 0 else -0.07, 0.0, 0.06), 0.06)
				tw.chain().tween_property(c, "position:y", base, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				tw.tween_property(c, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				tw.tween_property(c, "rotation", Vector3.ZERO, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				k += 1


class CharacterPedestal extends Area3D:
	var char_id := "knit"

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if body is Player:
			body.call_deferred("set_character", char_id)


class ReturnPin extends Node3D:
	const STRAIN := 0.18
	const FLY := 0.36
	var player: Player
	var from := Vector3.ZERO
	var normal := Vector3.ZERO
	var cord: MeshInstance3D
	var popped := false
	var t := 0.0

	func _physics_process(delta: float) -> void:
		t += delta
		if not is_instance_valid(player) or t >= STRAIN + FLY:
			queue_free()
			return
		var hand := player.pin_hand()
		if t < STRAIN:  # straining: wiggles and creeps out
			var k := t / STRAIN
			global_position = from + normal * 0.16 * k * k
			rotation = Vector3(sin(t * 110.0), 0.0, cos(t * 90.0)) * 0.14 * k
		else:
			if not popped:
				popped = true
				player.pin_popped(from, normal)
			var k := (t - STRAIN) / FLY
			k = k * k * (3.0 - 2.0 * k)
			var mid := from.lerp(hand, 0.35) + normal * 1.2 + Vector3.UP * 1.1  # kicks out, then whips in
			global_position = from.lerp(mid, k).lerp(mid.lerp(hand, k), k)
			rotation = Vector3(TAU * 2.0 * k, 0.0, TAU * k)
			scale = Vector3.ONE * lerpf(1.0, 0.7, k)
		var d := global_position - hand
		if cord != null and d.length() > 0.05:
			var y := d.normalized()
			var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			cord.global_transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), hand + d * 0.5)

	func reset() -> void:
		queue_free()


class PlayerPin extends Node3D:
	func reset() -> void:
		queue_free()


class TempBody extends StaticBody3D:
	func reset() -> void:
		queue_free()


class ThrownPin extends Node3D:
	var vel := Vector3.ZERO
	var gravity := 6.0
	var level: Node
	var life := 1.6

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		var p := global_position
		vel.y -= gravity * delta
		var np := p + vel * delta
		if Balloon.pop_along(get_tree(), p, np):
			queue_free()  # the pin pops its balloon and falls back to the hand
			return
		var q := PhysicsRayQueryParameters3D.create(p, np + vel.normalized() * 0.25, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var c := hit["collider"] as Node
			if c != null and (c.is_in_group("soft") or c.is_in_group("felt")):
				level.call("pin_stuck", hit["position"], hit["normal"], c)
				queue_free()
				return
			vel = vel.bounce(hit["normal"]) * 0.25  # tink: hard surfaces bounce it off
			level.call("pin_bounced", hit["position"])
			np = p
		global_position = np
		if vel.length() > 0.1:
			look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT)

	func reset() -> void:
		queue_free()


class DroppablePanel extends AnimatableBody3D:
	var home := Vector3.ZERO
	var half := Vector3(0.5, 0.5, 0.5)
	var falling := false
	var dropped := false
	var vy := 0.0

	func drop() -> void:
		if not dropped:
			falling = true
			dropped = true
			vy = 0.0

	func _physics_process(delta: float) -> void:
		if not falling:
			return
		vy -= 20.0 * delta
		var step := vy * delta
		var ex: Array[RID] = [get_rid()]
		var space := get_world_3d().direct_space_state
		var best := INF  # the nearest floor under the bottom face: centre and the four corners
		for off in [Vector2(0, 0), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var from := global_position + Vector3(off.x * half.x * 0.9, -half.y, off.y * half.z * 0.9)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (-step + 0.02), 1, ex))
			if not hit.is_empty():
				best = minf(best, from.y - (hit["position"] as Vector3).y)
		if best < INF:
			global_position.y -= maxf(best, 0.0)
			falling = false
		else:
			global_position.y += step

	func reset() -> void:
		global_position = home
		falling = false
		dropped = false
		vy = 0.0


class PaperFlap extends StaticBody3D:
	var hinge := Vector3.ZERO
	var length := 4.0
	var t := 0.0
	var pinned := false

	func place() -> void:
		var ang := sin(t * 1.6) * 0.9
		global_transform = Transform3D(Basis(Vector3.BACK, ang), hinge) * Transform3D(Basis.IDENTITY, Vector3(length * 0.5, 0, 0))

	func _physics_process(delta: float) -> void:
		if pinned:
			return
		t += delta
		place()

	func pin_down() -> void:
		pinned = true

	func reset() -> void:
		pinned = false
		t = 0.0
		place()


class FeltCrate extends StaticBody3D:
	var home := Vector3.ZERO

	func pull_toward(from: Vector3) -> void:
		var d := from - global_position
		d.y = 0.0
		if d.length() < 1.6:
			return
		var dir := d.normalized()
		var step := minf(2.0, d.length() - 1.6)
		var ex: Array[RID] = [get_rid()]
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + dir * (step + 0.8), 1, ex)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var hp: Vector3 = hit["position"]
			step = maxf(0.0, global_position.distance_to(hp) - 0.8)
		var tw := create_tween()
		tw.tween_property(self, "global_position", global_position + dir * step, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func reset() -> void:
		global_position = home


class PaperWall extends StaticBody3D:
	const FALL_TICKS := 48  # 0.4 s at 120 Hz
	const FADE_TICKS := 36
	var pts: Array[Vector3] = []  # dotted path, wall-local (z = 0): up the left side, across the top, down the right
	var seg_start: Array[float] = []
	var total := 0.0
	var thick := 0.2
	var dashes: Array = []  # [MeshInstance3D, distance along the path]
	var slit: Array = []  # one dark box per path segment
	var paper_mat: Material
	var state := 0  # 0 intact, 1 cutting, 2 cut
	var side := 1.0
	var anim := -1
	var pivot: Node3D  # hinge on the door's bottom edge
	var door: StaticBody3D  # the cut-out panel, its own piece with its own collision
	var door_mesh: MeshInstance3D

	func setup(path: Array[Vector3], thickness: float, slit_mat: Material, paper: Material) -> void:
		pts = path
		thick = thickness
		paper_mat = paper
		total = 0.0
		for i in pts.size() - 1:
			seg_start.append(total)
			total += pts[i].distance_to(pts[i + 1])
			var m := MeshInstance3D.new()
			m.mesh = BoxMesh.new()
			m.material_override = slit_mat
			m.visible = false
			add_child(m)
			slit.append(m)
		var w := pts[2].x - pts[1].x
		var h := pts[1].y - pts[0].y
		pivot = Node3D.new()
		pivot.position = Vector3((pts[1].x + pts[2].x) * 0.5, pts[0].y, 0.0)
		add_child(pivot)
		door = StaticBody3D.new()
		door.collision_layer = collision_layer
		door.collision_mask = 0
		door.position = Vector3(0.0, h * 0.5, 0.0)
		door.add_to_group("soft")
		pivot.add_child(door)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(w, h, thick)
		cs.shape = sh
		door.add_child(cs)
		door_mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, thick)
		door_mesh.mesh = bm
		door_mesh.material_override = paper
		door.add_child(door_mesh)

	func add_dash(m: MeshInstance3D, s: float) -> void:
		dashes.append([m, s])

	## The dotted cut path as world points, in cutting order.
	func cut_path() -> Array[Vector3]:
		var out: Array[Vector3] = []
		for p in pts:
			out.append(to_global(p))
		return out

	func path_length() -> float:
		return total

	func point_at(t: float) -> Vector3:
		var d := clampf(t, 0.0, 1.0) * total
		for i in pts.size() - 1:
			var l := pts[i].distance_to(pts[i + 1])
			if d <= seg_start[i] + l or i == pts.size() - 2:
				return to_global(pts[i].lerp(pts[i + 1], clampf((d - seg_start[i]) / l, 0.0, 1.0)))
		return to_global(pts[0])

	func cuttable() -> bool:
		return state == 0

	func begin_cut(from_side: float = 1.0) -> void:
		state = 1
		side = from_side

	func cut_progress(t: float) -> void:
		var d := clampf(t, 0.0, 1.0) * total
		for i in slit.size():
			var a := pts[i]
			var dv := pts[i + 1] - a
			var frac := clampf((d - seg_start[i]) / dv.length(), 0.0, 1.0)
			var m := slit[i] as MeshInstance3D
			m.visible = frac > 0.0
			m.position = a + dv * frac * 0.5
			m.scale = Vector3(absf(dv.x) * frac + 0.06, absf(dv.y) * frac + 0.06, thick + 0.03)
		for dd in dashes:
			(dd[0] as Node3D).visible = (dd[1] as float) > d

	func finish_cut() -> void:
		cut_progress(1.0)
		state = 2
		door.collision_layer = 0  # the opening is clear at once; the rest of the wall stands
		anim = 0

	func _physics_process(_delta: float) -> void:
		if anim < 0:
			return
		anim += 1
		var k := minf(float(anim) / FALL_TICKS, 1.0)
		pivot.rotation.x = -side * PI * 0.5 * k * k  # topples away from the cutter
		if anim > FALL_TICKS:
			var f := minf(float(anim - FALL_TICKS) / FADE_TICKS, 1.0)
			door_mesh.transparency = f
			if f >= 1.0:
				pivot.visible = false
				anim = -1

	func reset() -> void:
		state = 0
		anim = -1
		door.collision_layer = collision_layer
		pivot.rotation.x = 0.0
		pivot.visible = true
		door_mesh.transparency = 0.0
		for m in slit:
			(m as Node3D).visible = false
		for dd in dashes:
			(dd[0] as Node3D).visible = true


class TapeDispenser extends Area3D:
	var mouth := Vector3.ZERO

	func _ready() -> void:
		body_entered.connect(_on_enter)
		body_exited.connect(_on_exit)

	func _on_enter(body: Node3D) -> void:
		if body is Player:
			body.set("dispenser", self)

	func _on_exit(body: Node3D) -> void:
		if body is Player and body.get("dispenser") == self:
			body.set("dispenser", null)


class TossedChecker extends Node3D:
	var style := {}
	var vel := Vector3.ZERO
	var level: Node
	var visual: Node3D
	var g_up := 34.0
	var g_down := 54.0
	var life := 2.5

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		var p := global_position
		var np := p + vel * delta
		vel.y -= (g_up if vel.y > 0.0 else g_down) * delta
		var seg := np - p
		if seg.length() > 0.0001:
			var q := PhysicsRayQueryParameters3D.create(p, np + seg.normalized() * 0.15, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				var n: Vector3 = hit["normal"]
				if n.y > 0.6:
					var hp: Vector3 = hit["position"]
					LevelBuilder.next_style = style
					level.call("place_checker", hp + Vector3.UP * 0.15)
					queue_free()
					return
				vel = vel.bounce(n) * 0.4  # glance off walls
				np = p
		global_position = np
		if visual != null:
			visual.rotate_x(delta * 14.0)

	func reset() -> void:
		queue_free()


class ThinBar extends StaticBody3D:
	## A loom thread: when you blink through it, it twangs like a plucked string (a quick, dying vibration).
	func twang(dir: Vector3) -> void:
		for c in get_children():
			if c is MeshInstance3D:
				var d := dir.z if absf(dir.z) > absf(dir.x) else dir.x
				var s := -signf(d) if d != 0.0 else 1.0
				var axis := "position:z" if absf(dir.z) > absf(dir.x) else "position:x"
				var tw := c.create_tween()
				var amp := 0.09
				for k in 6:
					tw.tween_property(c, axis, amp * s * (1.0 if k % 2 == 0 else -1.0), 0.035)
					amp *= 0.6
				tw.tween_property(c, axis, 0.0, 0.035)


class Pedestal extends Area3D:
	var piece_id := ""

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if body is Player:
			body.call_deferred("grant_piece", piece_id)


class SectionTrigger extends Area3D:
	var index := 0
	var level: Node

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if body is Player:
			level.call_deferred("enter_section", index)


class CameraZone extends Area3D:
	var yaw := 0.0
	var pitch := 0.0
	var distance := 8.0
	var screen_aim := false
	var rig: Node

	func _ready() -> void:
		body_entered.connect(_on_enter)
		body_exited.connect(_on_exit)

	func _on_enter(body: Node3D) -> void:
		if body is Player:
			rig.call("enter_zone", self)

	func _on_exit(body: Node3D) -> void:
		if body is Player:
			rig.call("exit_zone", self)


class FinishFlag extends Area3D:
	var level: Node

	func _ready() -> void:
		body_entered.connect(_on_body)

	func _on_body(body: Node3D) -> void:
		if body is Player:
			(body as Player).bark("win")
			level.call_deferred("finish")


## A primed felt pad: Knit's paint brush turns it into pink jelly (and back). Felt deadens the Marble; jelly bounces it high.
## Paintable surfaces look the same everywhere: pale felt with a dashed pink "paint here" border.
func paint_pad(center: Vector3, size: Vector3) -> PaintPad:
	var body := PaintPad.new()
	box(center, size, Color(0.93, 0.9, 0.82), ["felt", "paintable", "resettable"], LAYER_WORLD, body)
	body.setup(size, mat(JELLY, "jelly"), mat(JELLY, "glow"))
	return body


class PaintPad extends StaticBody3D:
	var size := Vector3.ONE
	var painted := false
	var felt_parts: Array = []  # the felt mesh and its stitches
	var frame: Node3D  # dashed pink border: "paint here"
	var jelly_mesh: MeshInstance3D

	func setup(p_size: Vector3, jelly_mat: Material, frame_mat: Material) -> void:
		size = p_size
		for c in get_children():
			if not c is CollisionShape3D:
				felt_parts.append(c)
		jelly_mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size + Vector3(0.02, 0.02, 0.02)
		jelly_mesh.mesh = bm
		jelly_mesh.material_override = jelly_mat
		jelly_mesh.visible = false
		add_child(jelly_mesh)
		frame = Node3D.new()
		add_child(frame)
		var dash := BoxMesh.new()
		dash.size = Vector3(0.3, 0.03, 0.08)
		var top := size.y * 0.5 + 0.02
		for side in [-1.0, 1.0]:
			var n := int(size.x / 0.5)
			for i in n:
				var x := -size.x * 0.5 + (i + 0.5) * size.x / n
				for pos in [Vector3(x, top, side * (size.z * 0.5 - 0.12))]:
					var m := MeshInstance3D.new()
					m.mesh = dash
					m.material_override = frame_mat
					m.position = pos
					frame.add_child(m)
			var nz := int(size.z / 0.5)
			for i in nz:
				var z := -size.z * 0.5 + (i + 0.5) * size.z / nz
				var m2 := MeshInstance3D.new()
				m2.mesh = dash
				m2.material_override = frame_mat
				m2.position = Vector3(side * (size.x * 0.5 - 0.12), top, z)
				m2.rotation.y = PI * 0.5
				frame.add_child(m2)

	## Distance (on the ground plane) from p to the pad's top, or INF if p is too far above or below it.
	func reach_to(p: Vector3) -> float:
		var top := global_position.y + size.y * 0.5
		if p.y < top - 0.6 or p.y > top + 2.2:
			return INF
		var d := Vector2(maxf(absf(p.x - global_position.x) - size.x * 0.5, 0.0), maxf(absf(p.z - global_position.z) - size.z * 0.5, 0.0))
		return d.length()

	func paint() -> void:
		painted = true
		remove_from_group("felt")
		add_to_group("jelly")
		_show()

	func wash() -> void:
		painted = false
		remove_from_group("jelly")
		add_to_group("felt")
		_show()

	func _show() -> void:
		for c in felt_parts:
			(c as Node3D).visible = not painted
		frame.visible = not painted
		jelly_mesh.visible = painted

	func reset() -> void:
		if painted:
			wash()
