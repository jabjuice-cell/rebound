class_name CraftMat
extends RefCounted
## Arts-and-crafts surface materials (CC0 textures in art/textures/), world-triplanar so any box needs no UVs.
## Cached by (kind, colour): every surface of a kind+colour shares one material.

static var _cache := {}
static var _emb_cache := {}

## Candy palette for scenery (trees, props): saturated embroidery-floss colours.
const CANDY := [Color("1fa5a0"), Color("3cc8c8"), Color("2f5fd0"), Color("8a55d0"), Color("e8408a"),
	Color("f2685a"), Color("f58a2a"), Color("f6c531"), Color("8cc63f"), Color("2e8b57")]


static func _make(key: String, folder: String, scale: float, tint: Color, ao: bool = false) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var p := "res://art/textures/%s/%s_1K-JPG_" % [folder, folder]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(p + "Color.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "NormalGL.jpg")
	m.roughness_texture = load(p + "Roughness.jpg")
	if ao:
		m.ao_enabled = true
		m.ao_texture = load(p + "AmbientOcclusion.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC  # no shimmering grain at a distance
	m.normal_scale = 0.6  # soft surface detail, not grit
	m.uv1_scale = Vector3.ONE * scale
	m.set_meta("craft", key.get_slice("_", 0))
	_cache[key] = m
	return m


static func felt(color: Color) -> StandardMaterial3D:
	var fresh := not _cache.has("felt_" + color.to_html())
	var m := _make("felt_" + color.to_html(), "Fabric034", 0.6, color)
	if fresh:  # a soft fuzzy sheen at grazing angles, like the fibres on real felt
		m.rim_enabled = true
		m.rim = 0.55
		m.rim_tint = 0.75
		m.normal_scale = 0.5
		m.roughness = 1.0
	return m


## Felt with the embroidery motif on its side faces (tops stay plain). Same felt look as felt().
static func felt_embroidered(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if _emb_cache.has(key):
		return _emb_cache[key]
	var p := "res://art/textures/Fabric034/Fabric034_1K-JPG_"
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/felt_embroidery.gdshader")
	m.set_shader_parameter("albedo_tex", load(p + "Color.jpg"))
	m.set_shader_parameter("normal_tex", load(p + "NormalGL.jpg"))
	m.set_shader_parameter("rough_tex", load(p + "Roughness.jpg"))
	m.set_shader_parameter("border_tex", load("res://art/textures/Embroidery/border.jpg"))
	m.set_shader_parameter("tint", color)
	m.set_meta("craft", "felt")
	_emb_cache[key] = m
	return m


## Embroidered flower meadow ground (seamless), about 6 m per repeat, world-triplanar.
static func meadow() -> StandardMaterial3D:
	if _cache.has("meadow"):
		return _cache["meadow"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/textures/Embroidery/meadow.jpg")
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 6.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache["meadow"] = m
	return m


## Pattern-paper floor (cream paper with dotted cut lines), world-triplanar, one repeat per 10 m.
static func pattern() -> StandardMaterial3D:
	if _cache.has("pattern"):
		return _cache["pattern"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/textures/Embroidery/pattern.jpg")
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 10.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache["pattern"] = m
	return m


static func paper(color: Color) -> StandardMaterial3D:
	return _make("paper_" + color.to_html(), "Paper001", 0.5, color)


static func creased_paper(color: Color) -> StandardMaterial3D:
	return _make("creased_" + color.to_html(), "Paper003", 0.5, color)


static func kraft() -> StandardMaterial3D:
	return _make("kraft", "Paper006", 0.5, Color.WHITE)


static func cork() -> StandardMaterial3D:
	return _make("cork", "Cork001", 0.7, Color.WHITE, true)


static func cardboard() -> StandardMaterial3D:
	return _make("cardboard", "Cardboard002", 0.5, Color.WHITE)


static func wood(tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "wood_" + tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := _tex_mat(key, "wood_ruler.jpg", 0.5, tint)  # varnished ruler wood
	m.roughness = 0.65
	m.set_meta("craft", "wood")
	return m


## World-triplanar material from art/textures/Embroidery/<file>, cached by key.
static func _tex_mat(key: String, file: String, scale: float, tint: Color = Color.WHITE) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/textures/Embroidery/" + file)
	m.albedo_color = tint
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m


## Drawing-pin hazard: red/black pin heads (1 m tile, heads about 6 cm), with a little emission so it still reads as danger.
static func hazard_pins() -> StandardMaterial3D:
	var fresh := not _cache.has("hazard_pins")
	var m := _tex_mat("hazard_pins", "hazard_pins.png", 1.0)
	if fresh:
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.5
	return m


## Felt chequerboard (Chequered Keep floors). Unused for now.
static func chequer_felt() -> StandardMaterial3D:
	return _tex_mat("chequer", "chequer.jpg", 0.25)


## Cardboard castle wall (Chequered Keep). Unused for now.
static func castle_card() -> StandardMaterial3D:
	return _tex_mat("castle_card", "castle_wall.jpg", 0.25)


static func wool(color: Color) -> StandardMaterial3D:
	return _make("wool_" + color.to_html(), "Fabric085", 0.5, color, true)


# ---------------------------------------------------------------- soft craft shapes

static var _box_cache := {}
static var _stitch_mm_mesh: Mesh
static var _thread_mat: StandardMaterial3D


## A box with rounded edges and corners (radius r), so blocks read as soft craft pieces, not hard plastic.
## Only the edges are subdivided: a huge floor is still a handful of quads. UVs are planar, for tangents.
static func rounded_box(size: Vector3, r: float) -> ArrayMesh:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.9)
	var key := "%s_%.3f" % [size, r]
	if _box_cache.has(key):
		return _box_cache[key]
	var steps := 4
	var inner := h - Vector3.ONE * r
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		for sg in [-1.0, 1.0]:
			var u := (k + 1) % 3
			var v := (k + 2) % 3
			var su := _samples(h[u], r, steps)
			var sv := _samples(h[v], r, steps)
			var grid: Array = []
			for i in su.size():
				var row: Array = []
				for j in sv.size():
					var p := Vector3.ZERO
					p[k] = sg * h[k]
					p[u] = su[i]
					p[v] = sv[j]
					var c := p.clamp(-inner, inner)
					var n := (p - c).normalized()
					row.append([c + n * r, n, Vector2(p[u], p[v])])
				grid.append(row)
			for i in su.size() - 1:
				for j in sv.size() - 1:
					var q := [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
					var out := Vector3.ZERO
					out[k] = sg
					var cr: Vector3 = (q[1][0] - q[0][0]).cross(q[2][0] - q[0][0])
					var order := [0, 1, 2, 0, 2, 3] if cr.dot(out) < 0.0 else [0, 2, 1, 0, 3, 2]
					for o in order:
						st.set_normal(q[o][1])
						st.set_uv(q[o][2])
						st.add_vertex(q[o][0])
	st.generate_tangents()
	var mesh := st.commit()
	_box_cache[key] = mesh
	return mesh


static func _samples(hx: float, r: float, steps: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in steps + 1:
		out.append(-(hx - r) - r * cos(PI * 0.5 * float(i) / float(steps)))
	for i in steps + 1:
		out.append((hx - r) + r * sin(PI * 0.5 * float(i) / float(steps)))
	return out


## A sewn running stitch round the top of a felt block: fine cream thread stitches inset from the edge.
## Kept thin and tight so it never reads as the thick pencil "cut here" line on paper walls.
static func stitches(size: Vector3, inset: float = 0.16) -> MultiMeshInstance3D:
	if _stitch_mm_mesh == null:
		var cap := CapsuleMesh.new()
		cap.radius = 0.009
		cap.height = 0.09
		cap.radial_segments = 6
		cap.rings = 2
		_stitch_mm_mesh = cap
		_thread_mat = StandardMaterial3D.new()
		_thread_mat.albedo_color = Color(1.0, 0.95, 0.82)
		_thread_mat.roughness = 0.85
		_thread_mat.rim_enabled = true
		_thread_mat.rim = 0.3
	var h := size * 0.5
	var ax := h.x - inset
	var az := h.z - inset
	var xfs: Array[Transform3D] = []
	var pitch := 0.15
	var y := h.y + 0.004
	for edge in 4:
		var along_x := edge < 2
		var length := ax * 2.0 if along_x else az * 2.0
		var n := int(floor(length / pitch))
		for i in n:
			var t := -length * 0.5 + (float(i) + 0.5) * pitch
			var pos := Vector3(t, y, az if edge == 0 else -az) if along_x else Vector3(ax if edge == 2 else -ax, y, t)
			var dir := Vector3.RIGHT if along_x else Vector3.BACK
			var b := Basis(dir.cross(Vector3.UP), dir, Vector3.UP)  # capsule's long axis (local Y) along the edge
			b = b.scaled_local(Vector3(1.0, 1.0, 0.7))  # slightly flattened: thread lying on the felt
			xfs.append(Transform3D(b, pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _stitch_mm_mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _thread_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi
