class_name LookKit
extends RefCounted
## The one shared look: a glossy, lit toy diorama. Every number is in data/rules/look.json (see design/18-look.md).

const CFG_PATH := "res://data/rules/look.json"
static var _cfg: Dictionary = {}
static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}
static var _calm: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string(CFG_PATH))
	return _cfg


## Colour setting `key` for a biome slug: the biome's tint override if it has one, else the default.
static func _pick(section: Dictionary, tint: Dictionary, key: String) -> Variant:
	return tint.get(key, section[key])


## Builds the WorldEnvironment (AgX, SSAO, glow, depth haze, colour grade) and the warm sun under `parent`.
## `biome_slug` picks the per-biome overrides in look.json "tints" (may be ""). Returns the WorldEnvironment.
static func apply_environment(parent: Node, biome_slug: String = "") -> WorldEnvironment:
	var c := cfg()
	var e: Dictionary = c.environment
	var s: Dictionary = c.sun
	var tint: Dictionary = c.tints.get(biome_slug, {})
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(_pick(e, tint, "sky_top"))
	sm.sky_horizon_color = Color(_pick(e, tint, "sky_horizon"))
	sm.ground_horizon_color = Color(_pick(e, tint, "ground_horizon"))
	sm.ground_bottom_color = Color(_pick(e, tint, "ground_bottom"))
	var sky := Sky.new()
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR  # a cool sky fill
	env.ambient_light_color = Color(_pick(e, tint, "ambient_color"))
	env.ambient_light_energy = float(_pick(e, tint, "ambient_energy"))
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = float(e.exposure)
	env.tonemap_white = float(e.white)
	env.ssao_enabled = bool(e.ssao)
	env.ssao_radius = float(e.ssao_radius)
	env.ssao_intensity = float(e.ssao_intensity)
	env.ssao_power = float(e.ssao_power)
	env.glow_enabled = bool(e.glow)
	env.glow_intensity = float(e.glow_intensity)
	env.glow_bloom = float(e.glow_bloom)
	env.glow_hdr_threshold = float(e.glow_hdr_threshold)
	env.adjustment_enabled = true
	env.adjustment_saturation = float(e.saturation)
	env.adjustment_contrast = float(e.contrast)
	if bool(e.fog):
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = float(e.fog_begin)
		env.fog_depth_end = float(e.fog_end)
		env.fog_depth_curve = float(e.fog_curve)
		env.fog_sky_affect = float(e.fog_sky_affect)
		env.fog_density = float(e.fog_density)
		env.fog_light_color = sm.sky_horizon_color
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(float(s.pitch), float(s.yaw), 0.0)
	sun.light_energy = float(s.energy)
	sun.light_color = Color(_pick(s, tint, "color"))
	sun.light_angular_distance = float(s.angular_distance)  # PCSS: shadows soften with distance from the caster
	sun.shadow_enabled = true
	sun.shadow_blur = float(s.shadow_blur)
	sun.shadow_normal_bias = float(s.shadow_normal_bias)
	sun.directional_shadow_max_distance = float(s.shadow_max_distance)
	parent.add_child(sun)
	return we


## Re-colours the haze to the sky's horizon. Call after changing sky colours (the level code does so on load).
static func sync_fog(parent: Node) -> void:
	for we in parent.find_children("*", "WorldEnvironment", true, false):
		var env := (we as WorldEnvironment).environment
		var sm := env.sky.sky_material as ProceduralSkyMaterial if env.sky != null else null
		if sm != null:
			env.fog_light_color = sm.sky_horizon_color


## A cached box mesh with bevelled edges (visual only: keep the collision box exactly `size`).
static func rounded_box_mesh(size: Vector3, radius: float = -1.0) -> Mesh:
	if radius < 0.0:
		radius = float(cfg().box.radius)
	var key := "%s_%.3f" % [size, radius]
	if not _meshes.has(key):
		_meshes[key] = CraftMat.rounded_box(size, radius)
	return _meshes[key]


## Shared surface material: kind is felt / wood / paper / plastic / glass. Cached by kind + colour.
static func material(kind: String, color: Color) -> ShaderMaterial:
	var key := "%s_%s" % [kind, color.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := _surface(cfg().kinds[kind], color)
	if kind == "glass":
		m.render_priority = 1
	if kind == "felt":
		m.set_meta("craft", "felt")  # keeps the stitched top edge on felt blocks
	_mats[key] = m
	return m


static func _surface(k: Dictionary, color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/look_surface.gdshader")
	m.set_shader_parameter("albedo", color)
	for p: String in ["roughness", "specular", "noise_scale", "noise_amount", "rim", "rim_power", "alpha", "grain", "top_lift"]:
		if k.has(p):
			m.set_shader_parameter(p, float(k[p]))
	return m


## The soft, low-contrast table-cloth ground. `tint` (a biome colour) is made deep and muted (value ~0.38, saturation ~0.4);
## no tint = the default warm dark wood-table colour from look.json. See also ground_for_biome.
static func ground_material(tint: Color = Color(0, 0, 0, 0)) -> ShaderMaterial:
	var g: Dictionary = cfg().ground
	var c := Color(g.color) if tint.a == 0.0 else tint
	c = Color.from_hsv(c.h, clampf(c.s * 0.5, 0.18, 0.3), 0.3)
	var key := "ground_" + c.to_html()
	if not _mats.has(key):
		_mats[key] = _surface(g, c)
	return _mats[key]


## Ground for a biome slug: the "ground" colour in look.json tints, else the default.
static func ground_for_biome(slug: String) -> ShaderMaterial:
	var t: Dictionary = cfg().tints.get(slug, {})
	return ground_material(Color(t.ground) if t.has("ground") else Color(0, 0, 0, 0))


## Quiets a busy backdrop texture material (embroidered walls): slightly darker, a touch greyer. Edits `mat` in place.
static func calm_wallpaper(mat: Material) -> Material:
	if mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = Color(cfg().background.wallpaper)
	return mat


## Cheap inverted-hull outline: set as `material.next_pass` of a mesh's material (balloons, hazards, characters).
static func outline_material(color: Color = Color(0, 0, 0, 0), width: float = -1.0) -> ShaderMaterial:
	var o: Dictionary = cfg().outline
	if color.a == 0.0:
		color = Color(o.color)
	if width < 0.0:
		width = float(o.width)
	var key := "outline_%s_%.3f" % [color.to_html(), width]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/look_outline.gdshader")
		m.set_shader_parameter("color", color)
		m.set_shader_parameter("width", width)
		_mats[key] = m
	return _mats[key]


## Scenery away from the route should not shout: darkens and desaturates every standard material under `node`
## (copies, the originals are untouched). Distance fog does the rest.
static func calm_background(node: Node) -> void:
	var b: Dictionary = cfg().background
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override != null:
			mi.material_override = _calmed(mi.material_override, b)
		for i in mi.get_surface_override_material_count():
			var sm := mi.get_surface_override_material(i)
			if sm != null:
				mi.set_surface_override_material(i, _calmed(sm, b))


static func _calmed(m: Material, b: Dictionary) -> Material:
	if not m is StandardMaterial3D:
		return m
	if not _calm.has(m):
		var d := m.duplicate() as StandardMaterial3D
		var c := d.albedo_color
		c = c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance(), c.a), float(b.desaturate))
		d.albedo_color = c.darkened(float(b.darken))
		_calm[m] = d
	return _calm[m]
