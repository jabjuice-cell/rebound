class_name BiomeScenery
extends RefCounted
## Per-place art, warm readable paths, and real craft landmarks. No gameplay surface overrides.

var level: Node3D
var cfg: Dictionary
var palette: Array[Color] = []
var folder: String
var top_mat: Material
var side_mat: Material
var route_motif := ""
var _lantern_materials: Dictionary = {}
var _winter_materials: Dictionary = {}
var _reveal_tops: Dictionary = {}
var _reveal_materials: Array[ShaderMaterial] = []
var _reveal_backgrounds: Array[ShaderMaterial] = []
var _reveal_low := 0.0
var _reveal_high := 1.0
var paper_fade := 0.0
var _wash_tops: Dictionary = {}
var _wash_sides: Dictionary = {}

func _init(owner_level: Node3D, config: Dictionary) -> void:
	level = owner_level
	cfg = config
	folder = "res://art/biomes/%s/%s/" % [cfg.biome, cfg.slug]
	for c in cfg.colors:
		palette.append(Color(c))
	var plain := ShaderMaterial.new()
	plain.shader = load("res://shaders/biome_top.gdshader")
	var landing_color := palette[0].lightened(0.25)
	if cfg.biome == "lantern-quilt": landing_color = palette[1].lerp(Color("fff1c9"), 0.65)
	plain.set_shader_parameter("paper_tint", landing_color)
	var top_path := folder + "04-top.jpg"
	if ResourceLoader.exists(top_path): plain.set_shader_parameter("source_texture", load(top_path))
	top_mat = plain
	side_mat = texture_material("05-side", palette[1])
	if int(cfg.id) == 55:
		var painted_side := ShaderMaterial.new()
		painted_side.shader = load("res://shaders/biome_reveal.gdshader")
		if ResourceLoader.exists(folder + "05-side.jpg"): painted_side.set_shader_parameter("source_texture", load(folder + "05-side.jpg"))
		side_mat = painted_side
		_reveal_materials.append(painted_side)
	for child in level.get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = Color(cfg.sky)
			sky_mat.sky_horizon_color = Color(cfg.sky).lightened(0.2)
			if cfg.biome == "lantern-quilt" or cfg.slug == "aurora-cardigan":
				sky_mat.sky_horizon_color = Color(cfg.sky).lightened(0.06)
				sky_mat.ground_horizon_color = Color(cfg.sky)
				sky_mat.ground_bottom_color = Color(cfg.sky).darkened(0.25)
			LookKit.sync_fog(level)  # ambient and sun stay with look.json (tints per biome)

func texture_material(stem: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var path := folder + stem + ".jpg"
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
		m.albedo_color = Color.WHITE
	else:
		m = craft(tint).duplicate()
	m.roughness = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.2
	return m

func craft(color: Color) -> StandardMaterial3D:
	match cfg.biome:
		"paper-skies", "paintbox-falls": return CraftMat.creased_paper(color)
		"woolly-winter":
			var key := color.to_html()
			if not _winter_materials.has(key):
				var knitted: StandardMaterial3D = CraftMat.wool(color).duplicate()
				# Keep the established knit normal/roughness maps, with neutral diffuse colour:
				# the global orange photograph would turn cream, lilac and blue into brown.
				knitted.albedo_texture = null
				_winter_materials[key] = knitted
			return _winter_materials[key]
		"bead-reef": return level.b.mat(color)
	return CraftMat.felt(color)

func accepts_pins() -> bool:
	return cfg.biome != "bead-reef" or cfg.landmark in ["jewellery", "kelp"]

func lantern_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if _lantern_materials.has(key): return _lantern_materials[key]
	var material: StandardMaterial3D = CraftMat.paper(color.lightened(0.1)).duplicate() as StandardMaterial3D
	material.emission_enabled = true
	material.emission = Color("ffc166")
	material.emission_energy_multiplier = 0.65
	_lantern_materials[key] = material
	return material

func mesh(at: Vector3, shape: Mesh, material: Material, scale_: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.material_override = material
	level.add_child(mi)
	mi.position = at
	mi.scale = scale_
	return mi

func cube(at: Vector3, size: Vector3, color: Color, solid: bool = false) -> Node3D:
	if solid:
		var body: StaticBody3D = level.b.box(at, size, color)
		if accepts_pins(): body.add_to_group("soft")
		for child in body.get_children():
			if child is MeshInstance3D: child.material_override = craft(color)
		return body
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(at, shape, craft(color))

func orb(at: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	var visual := mesh(at, shape, craft(color), size)
	if solid or (int(cfg.id) % 10 == 0 and maxf(size.x, maxf(size.y, size.z)) > 3.0):
		# Explorers can stand on the large hub sculptures; previews disable these hulls below.
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for latitude in 9:
			var phi := PI * float(latitude) / 8.0
			for longitude in 16:
				var theta := TAU * float(longitude) / 16.0
				points.append(Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)) * size * 0.5)
		hull.points = points
		collision.shape = hull
		body.add_child(collision)
		level.add_child(body)
		body.position = at
		if accepts_pins(): body.add_to_group("soft")
	return visual

func rod(a: Vector3, to: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = a.distance_to(to)
	var mi := mesh((a + to) / 2.0, shape, craft(color))
	var y := (to - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi

func fold(at: Vector3, size: Vector3, color: Color) -> void:
	var shape := PrismMesh.new()
	shape.size = size
	mesh(at, shape, craft(color))

func route_top_material() -> Material:
	if int(cfg.id) == 53:
		var fade_key := int(round(paper_fade * 100))
		if not _wash_tops.has(fade_key):
			var faded: ShaderMaterial = top_mat.duplicate()
			faded.set_shader_parameter("paper_tint", palette[0].lightened(0.25).lerp(Color("fff7e9"), paper_fade))
			_wash_tops[fade_key] = faded
		return _wash_tops[fade_key]
	if int(cfg.id) != 55: return top_mat
	var colours := {"tube": "397dc5", "brushes": "62a96c", "washout": "ad8bc6", "chalk": "e6c34d", "easel": "409da9"}
	var key: String = colours.get(route_motif, "409da9")
	if not _reveal_tops.has(key):
		var painted: ShaderMaterial = top_mat.duplicate()
		painted.set_shader_parameter("paper_tint", Color(key))
		painted.set_shader_parameter("reveal_from_white", true)
		_reveal_tops[key] = painted
		_reveal_materials.append(painted)
	return _reveal_tops[key]

func route_side_material() -> Material:
	if int(cfg.id) != 53: return side_mat
	var fade_key := int(round(paper_fade * 100))
	if not _wash_sides.has(fade_key):
		var faded := ShaderMaterial.new()
		faded.shader = load("res://shaders/biome_reveal.gdshader")
		if ResourceLoader.exists(folder + "05-side.jpg"): faded.set_shader_parameter("source_texture", load(folder + "05-side.jpg"))
		faded.set_shader_parameter("constant_colour", 1.0 - paper_fade * 0.9)
		_wash_sides[fade_key] = faded
	return _wash_sides[fade_key]

func set_colour_reveal_range(low: float, high: float) -> void:
	_reveal_low = low
	_reveal_high = maxf(low + 1, high)
	for material in _reveal_materials:
		material.set_shader_parameter("reveal_start", low)
		material.set_shader_parameter("reveal_end", _reveal_high)

func update_colour_reveal(height: float) -> void:
	if _reveal_backgrounds.is_empty(): return
	var progress := clampf((height - _reveal_low) / (_reveal_high - _reveal_low), 0, 1)
	progress = progress * progress * (3.0 - 2.0 * progress)
	for material in _reveal_backgrounds: material.set_shader_parameter("colour_amount", progress)

func revealing_backdrop(stem: String, repeats: Vector2, opacity: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/biome_backdrop_reveal.gdshader")
	if ResourceLoader.exists(folder + stem + ".jpg"): material.set_shader_parameter("artwork", load(folder + stem + ".jpg"))
	material.set_shader_parameter("repeat_uv", repeats)
	material.set_shader_parameter("opacity", opacity)
	_reveal_backgrounds.append(material)
	return material

func platform(at: Vector3, width: float, depth: float, round_: bool = false, yaw: float = 0.0) -> StaticBody3D:
	var first_child := level.get_child_count()
	var body: StaticBody3D
	var sides := route_side_material()
	if round_:
		body = StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = width / 2.0
		sh.height = 0.8
		cs.shape = sh
		body.add_child(cs)
		level.add_child(body)
		body.position = at - Vector3(0, 0.4, 0)
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = width / 2.0
		cylinder.bottom_radius = width / 2.0
		cylinder.height = 0.8
		mesh(body.position, cylinder, sides)
	else:
		body = level.b.box(at - Vector3(0, 0.4, 0), Vector3(width, 0.8, depth), palette[0])
		for child in body.get_children():
			if child is MeshInstance3D:
				child.material_override = sides
				child.mesh = LookKit.rounded_box_mesh(Vector3(width, 0.8, depth))
	var top: PrimitiveMesh = CylinderMesh.new() if round_ else BoxMesh.new()
	if round_:
		top.top_radius = width / 2.0
		top.bottom_radius = width / 2.0
		top.height = 0.012
	else:
		top.size = Vector3(width, 0.012, depth)
	mesh(at + Vector3(0, 0.008, 0), top, route_top_material())
	if accepts_pins(): body.add_to_group("soft")
	# Structural craft silhouettes under the quiet, collision-matched landing surface.
	# These make the route itself belong to its location, rather than floating generic boxes.
	match route_motif if route_motif != "" else String(cfg.landmark):
		"crane": fold(at - Vector3(0, 5.5, 0), Vector3(width * 1.9, 10, depth * 1.4), palette[0])
		"plane":
			fold(at - Vector3(0, 1.8, 0), Vector3(width * 2.0, 3, depth), palette[1])
			cube(at - Vector3(0, 0.6, 0), Vector3(0.3, 0.4, depth * 1.3), palette[2])
		"letters":
			cube(at - Vector3(0, 1.0, 0), Vector3(width, 1.2, depth), palette[0])
			fold(at + Vector3(0, -0.65, depth / 2 + 0.02), Vector3(width, 0.8, 0.04), palette[2])
		"coral":
			for j in 4: orb(at - Vector3(0, width * 0.325 + 0.85 + j * width * 0.6, 0), Vector3.ONE * (width * 0.65), palette[j % 3])
		"chime":
			orb(at - Vector3(0, width * 0.4 + 0.85, 0), Vector3.ONE * width * 0.8, palette[1])
			rod(at - Vector3(0, 7, 0), at - Vector3(0, 0.6, 0), 0.05, palette[2])
		"compass":
			var rim := TorusMesh.new()
			rim.inner_radius = width * 0.55
			rim.outer_radius = width * 0.7
			mesh(at - Vector3(0, 1, 0), rim, craft(palette[1]))
		"jewellery":
			for x in [-1, 1]: rod(at + Vector3(x * width / 2, -0.6, depth / 2), at + Vector3(x * width / 2, -0.6, -depth / 2), 0.12, palette[2])
		"chimney":
			cube(at - Vector3(0, 3, 0), Vector3(width * 0.8, 5, depth * 0.8), palette[1])
			fold(at - Vector3(0, 0.9, 0), Vector3(width + 1.5, 1.2, depth + 1.5), palette[2])
		"fish":
			for x in [-1, 1]: rod(at + Vector3(x * width / 2, -4, 0), at + Vector3(x * width / 2, -0.5, 0), 0.08, palette[2])
		"quilt":
			# A folded hanging duvet below the clear landing; pegs stay outside the feet.
			for patch in 3:
				cube(at + Vector3((patch - 1) * width / 3.0, -1.2, depth * 0.5), Vector3(width / 3.0, 1.5, 0.12), palette[patch])
			for side in [-1, 1]:
				cube(at + Vector3(side * (width * 0.5 + 0.15), -0.1, 0), Vector3(0.18, 0.7, 0.3), palette[2])
				rod(at + Vector3(side * (width * 0.5 + 0.3), -0.1, 0), at + Vector3(side * (width * 0.5 + 0.3), 3.6, 0), 0.035, palette[2])
			rod(at + Vector3(-width * 0.5 - 1, 3.6, 0), at + Vector3(width * 0.5 + 1, 3.6, 0), 0.04, palette[1])
		"moon":
			var hull := PrismMesh.new()
			hull.size = Vector3(width * 1.3, 1.4, depth * 1.2)
			mesh(at - Vector3(0, 0.9, 0), hull, craft(palette[0])).rotation.z = PI
		"hat":
			orb(at - Vector3(0, width * 0.45 + 0.8, 0), Vector3.ONE * width * 0.9, palette[1])
			for side in [-1, 1]: orb(at + Vector3(side * width * 0.38, -1.5, 0), Vector3.ONE * 1.0, palette[2])
		"loom":
			for side in [-1, 1]: rod(at + Vector3(side * width * 0.42, -8, 0), at + Vector3(side * width * 0.42, -0.5, 0), 0.18, palette[1])
		"cardigan":
			LevelBuilder.sewing_button(level, at - Vector3(0, width * 0.16 + 0.7, 0), width * 0.64, palette[1])
		"train":
			cube(at - Vector3(0, 2, 0), Vector3(width * 0.9, 3, depth * 0.8), palette[0])
			for x in [-1, 1]: orb(at + Vector3(x * width / 2, -2.5, 0), Vector3(0.3, 1.8, 1.8), palette[2])
		"brushes":
			rod(at - Vector3(0, 12, 0), at - Vector3(0, 1.5, 0), width * 0.22, palette[2])
			cube(at - Vector3(0, 1, 0), Vector3(width, 1.5, depth), Color("bcc9d2"))
		"tube":
			cube(at - Vector3(0, 4.5, 0), Vector3(width * 0.65, 8, 0.25), palette[1])
		"chalk": cube(at - Vector3(0, 5, 0), Vector3(width, 9, depth), palette[1])
		"washout":
			for sheet in 3: cube(at + Vector3(sheet * 0.15, -0.9 - sheet * 0.15, 0), Vector3(width + 0.5, 0.1, depth + 0.5), Color("fff7e9"))
		"castle":
			cube(at - Vector3(0, 1.4, 0), Vector3(width + 0.6, 2.4, depth + 0.6), palette[1])
			for side in [-1, 1]: cube(at + Vector3(side * (width / 2.0 + 0.5), -0.1, 0), Vector3(0.6, 1.3, 0.8), palette[2])
		"oyster":
			orb(at - Vector3(0, 1.6, 0), Vector3(width * 1.3, 2.7, depth * 1.3), Color("ebe6d6"))
		"dragon":
			orb(at - Vector3(0, 1.8, 0), Vector3(width * 1.5, 3, depth * 1.5), palette[1]).material_override = lantern_material(palette[1])
			for side in [-1, 1]: fold(at + Vector3(side * (width / 2.0 + 0.8), -1.2, 0), Vector3(1.5, 1.4, 1.5), palette[2])
		"yeti":
			orb(at - Vector3(0, 2.5, 0), Vector3(width * 1.5, 4.5, depth * 1.5), Color("e6e2d5"))
		"easel":
			rod(at + Vector3(-width / 2.0, -1, depth / 2.0), at + Vector3(width / 2.0, -1, -depth / 2.0), 0.3, palette[2])
			cube(at - Vector3(0, 0.7, 0), Vector3(width + 1, 0.5, depth + 1), palette[1])
	if yaw != 0.0 and not round_:
		# Everything this pad made (collision, top, sides, motif) turns together about its centre.
		var pivot := Node3D.new()
		level.add_child(pivot)
		pivot.position = at
		for child in level.get_children().slice(first_child, level.get_child_count() - 1):
			child.reparent(pivot, true)
		pivot.rotation.y = yaw
	return body

func backdrop(center: Vector3, extent: float, required_top: float = 40.0) -> void:
	var first_child := level.get_child_count()
	_backdrop(center, extent, required_top)
	var scenery_root := Node3D.new()
	level.add_child(scenery_root)
	for child in level.get_children().slice(first_child, level.get_child_count() - 1):
		if child is MeshInstance3D: child.reparent(scenery_root, true)
	LookKit.calm_background(scenery_root)
	var ground := PlaneMesh.new()
	ground.size = Vector2(extent * 2.4, extent * 2.4)
	mesh(center + Vector3(0, -0.5, 0), ground, LookKit.ground_for_biome(String(cfg.biome)))

func _backdrop(center: Vector3, extent: float, required_top: float = 40.0) -> void:
	if cfg.landmark == "moon":
		# The canal is a sewn blue ribbon below the decks, with no new gameplay surface.
		cube(center + Vector3(0, 8, 0), Vector3(extent * 2, 0.12, extent * 2), Color("263d69"))
		for i in range(-6, 7):
			rod(center + Vector3(-extent * 0.8, 8.08, i * extent / 7.0), center + Vector3(extent * 0.8, 8.08, i * extent / 7.0), 0.035, Color("7a92ac"))
	# Four enclosing straight art walls: horizontal texture repeats without diagonal seams.
	for i in 4:
		var angle := float(i) * PI / 2.0
		var m := texture_material("02-wall", palette[1])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.uv1_triplanar = false
		m.uv1_scale = Vector3(6, 1, 1)
		var q := QuadMesh.new()
		q.size = Vector2(extent * 2.0, 24)
		var mi := mesh(center + Vector3(sin(angle) * extent, 0, cos(angle) * extent), q, m)
		if int(cfg.id) == 55: mi.material_override = revealing_backdrop("02-wall", Vector2(6, 1), 1.0)
		mi.rotation.y = angle + PI
		var sky := texture_material("03-sky", Color(cfg.sky))
		sky.cull_mode = BaseMaterial3D.CULL_DISABLED
		sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sky.uv1_triplanar = false
		sky.uv1_scale = Vector3.ONE
		sky.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sky.albedo_color = Color(1, 1, 1, 0.6)
		var sq := QuadMesh.new()
		var sky_height := maxf(extent * 0.67, required_top - center.y - 12.0)
		sq.size = Vector2(extent * 2.0, sky_height)
		var sm := mesh(center + Vector3(sin(angle) * extent, 12 + sky_height * 0.5, cos(angle) * extent), sq, sky)
		if int(cfg.id) == 55: sm.material_override = revealing_backdrop("03-sky", Vector2.ONE, 0.6)
		sm.rotation.y = angle + PI
	# The white-backed prop and landmark art becomes distant paper scenery. Main landmarks stay 3D.
	for spec in [["06-props", -extent * 0.7], ["07-landmark", extent * 0.7]]:
		var path := folder + String(spec[0]) + ".jpg"
		if not ResourceLoader.exists(path): continue
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/biome_cutout.gdshader")
		mat.set_shader_parameter("artwork", load(path))
		var q := QuadMesh.new()
		q.size = Vector2(20, 20)
		var cutout := mesh(center + Vector3(float(spec[1]), 15, -extent + 1), q, mat)
		cutout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const STICKY_JOKES := ["too hard?", "make it harder", "who keeps losing my dice", "TODO: fun", "ship it (jump later)", "is this a bug? keep it", "ask the King about the bridge", "coffee. now.", "players will never find this", "add more yarn", "pawns can't read, move on"]
static var _doodle_cache: Dictionary = {}

## Workshop clutter beside a prop: a doodle scrap, a sticky note, a coffee ring. Seeded from the level id + prop spot, no collision,
## and always hung 1 m or less from the prop (props stand clear of the route pads), so it never sits on a pad.
func workshop_detail(at: Vector3, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d:%d:%s:workshop" % [int(cfg.id), index, str(at.snappedf(0.5))]).hash()
	var yaw := rng.randf_range(-0.6, 0.6)
	var kind := rng.randi() % 4
	_scrap(at + Vector3(0.4, 1.1, 0.0), _doodle_texture(kind, rng.seed), Vector2(1.2, 1.2), yaw)
	if index % 2 == 0:
		var note_at := at + Vector3(-0.5, 1.9, 0.1)
		var note := _scrap(note_at, _flat_texture(Color(1.0, 0.92, 0.35)), Vector2(0.9, 0.9), yaw * 0.5 + 0.1)
		var lab := Label3D.new()
		lab.text = STICKY_JOKES[rng.randi() % STICKY_JOKES.size()]
		lab.pixel_size = 0.006
		lab.font_size = 36
		lab.width = 120.0
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.modulate = Color(0.2, 0.15, 0.1)
		lab.outline_size = 0
		lab.double_sided = true
		lab.position = Vector3(0, 0, 0.01)
		note.add_child(lab)
	if index % 3 == 0:
		var ring := _scrap(at + Vector3(0.0, 0.04, 0.0), _doodle_texture(9, 0), Vector2(0.7, 0.7), 0.0)
		ring.rotation = Vector3(-PI * 0.5, rng.randf_range(0.0, TAU), 0.0)

func _scrap(pos: Vector3, tex: Texture2D, size: Vector2, yaw_: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var mi := mesh(pos, quad, m)
	mi.rotation.y = yaw_
	return mi

static func _flat_texture(c: Color) -> Texture2D:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)

static func _ink(img: Image, x: int, y: int, r: int, c: Color) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var px := x + dx
			var py := y + dy
			if px >= 0 and py >= 0 and px < img.get_width() and py < img.get_height() and dx * dx + dy * dy <= r * r:
				img.set_pixel(px, py, c)

static func _stroke(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var steps := int(a.distance_to(b)) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		_ink(img, int(p.x), int(p.y), 2, c)

## Simple pencil doodles: 0 face, 1 arrow ("this way (probably)"), 2 crossed-out box, 3 star; 9 = coffee ring (transparent middle).
static func _doodle_texture(kind: int, _seed: int) -> Texture2D:
	if _doodle_cache.has(kind):
		return _doodle_cache[kind]
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ink := Color(0.12, 0.12, 0.2)
	if kind == 9:
		img.fill(Color(0, 0, 0, 0))
		for y in n:
			for x in n:
				var d := Vector2(x - n / 2, y - n / 2).length()
				if d > 34.0 and d < 42.0:
					img.set_pixel(x, y, Color(0.42, 0.26, 0.12, 0.55))
	else:
		img.fill(Color(0.97, 0.95, 0.86))
		match kind:
			0:
				for i in 48:
					var a0 := TAU * i / 48.0
					var a1 := TAU * (i + 1) / 48.0
					_stroke(img, Vector2(48, 48) + Vector2(cos(a0), sin(a0)) * 34.0, Vector2(48, 48) + Vector2(cos(a1), sin(a1)) * 34.0, ink)
				_ink(img, 36, 38, 4, ink)
				_ink(img, 60, 38, 4, ink)
				for i in 12:  # smirk
					var t0 := float(i) / 12.0
					var t1 := float(i + 1) / 12.0
					_stroke(img, Vector2(30 + 38 * t0, 60 + 12 * sin(t0 * PI) + 6 * t0), Vector2(30 + 38 * t1, 60 + 12 * sin(t1 * PI) + 6 * t1), ink)
			1:
				_stroke(img, Vector2(10, 48), Vector2(84, 48), ink)
				_stroke(img, Vector2(84, 48), Vector2(64, 28), ink)
				_stroke(img, Vector2(84, 48), Vector2(64, 68), ink)
			2:
				for e in [[Vector2(18, 18), Vector2(78, 18)], [Vector2(78, 18), Vector2(78, 78)], [Vector2(78, 78), Vector2(18, 78)], [Vector2(18, 78), Vector2(18, 18)], [Vector2(10, 10), Vector2(86, 86)], [Vector2(86, 10), Vector2(10, 86)]]:
					_stroke(img, e[0], e[1], ink)
			_:
				for i in 5:
					var a0 := TAU * (i * 2) / 5.0 - PI * 0.5
					var a1 := TAU * (i * 2 + 2) / 5.0 - PI * 0.5
					_stroke(img, Vector2(48, 48) + Vector2(cos(a0), sin(a0)) * 38.0, Vector2(48, 48) + Vector2(cos(a1), sin(a1)) * 38.0, ink)
	var tex := ImageTexture.create_from_image(img)
	_doodle_cache[kind] = tex
	return tex

func prop(at: Vector3, index: int) -> void:
	var color := palette[index % palette.size()]
	workshop_detail(at, index)
	match String(cfg.landmark):
		"chime":
			rod(at, at + Vector3(0, 3.2, 0), 0.04, palette[1])
			var bell := CylinderMesh.new()
			bell.top_radius = 0.25
			bell.bottom_radius = 0.75
			bell.height = 1.4
			mesh(at + Vector3(0, 2.1, 0), bell, craft(palette[0]))
			orb(at + Vector3(0, 1.3, 0), Vector3.ONE * 0.3, palette[2])
			return
		"compass":
			rod(at, at + Vector3(0, 1.5, 0), 0.06, palette[1])
			orb(at + Vector3(0, 1.6, 0), Vector3(2.2, 2.2, 0.2), palette[2])
			var needle := PrismMesh.new()
			needle.size = Vector3(0.45, 1.6, 0.15)
			mesh(at + Vector3(0, 1.6, 0.2), needle, craft(palette[0])).rotation.z = -0.45
			return
		"crane":
			fold(at + Vector3(0, 1, 0), Vector3(1.4, 1.6, 2.2), color)
			for side in [-1, 1]: fold(at + Vector3(side * 1.2, 1.5, 0), Vector3(2.3, 0.4, 1.7), palette[1])
			rod(at + Vector3(0, 1.4, -0.7), at + Vector3(0, 2.6, -1.1), 0.1, color)
			return
		"plane":
			rod(at, at + Vector3(0, 3, 0), 0.08, palette[2])
			for i in 4: orb(at + Vector3(i * 0.4, 2.8 - i * 0.08, 0), Vector3(0.5, 0.65 - i * 0.08, 0.65 - i * 0.08), palette[i % 3])
			return
		"punch":
			rod(at, at + Vector3(0, 2, 0), 0.08, palette[2])
			for i in 4:
				var blade := cube(at + Vector3(sin(i * PI / 2.0) * 0.6, 2 + cos(i * PI / 2.0) * 0.6, 0), Vector3(0.7, 1, 0.08), palette[i % 3])
				blade.rotation.z = i * PI / 2.0 + 0.4
			return
		"letters":
			cube(at + Vector3(0, 1, 0), Vector3(2.3, 1.6, 0.3), color)
			fold(at + Vector3(0, 1.2, 0.2), Vector3(2.1, 0.8, 0.04), palette[2])
			orb(at + Vector3(0, 0.95, 0.26), Vector3(0.4, 0.4, 0.06), palette[1])
			return
		"whale":
			orb(at + Vector3(0, 1.3, 0), Vector3(2.2, 1, 0.5), color)
			fold(at + Vector3(1.3, 1.3, 0), Vector3(0.9, 1.3, 0.15), palette[1])
			for i in 3: orb(at + Vector3(-0.5 + i * 0.5, 1.35, 0.25), Vector3(0.38, 0.38, 0.05), palette[2])
			return
		"jewellery":
			for i in 4:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.25
				ring.outer_radius = 0.4
				mesh(at + Vector3(sin(i) * 0.3, 0.4 + i * 0.6, 0), ring, craft(palette[2])).rotation.x = PI / 2.0
			return
		"kelp":
			rod(at, at + Vector3(0, 4, 0), 0.05, palette[2])
			for i in 5: orb(at + Vector3(sin(i * 2) * 0.6, 0.7 + i * 0.6, 0), Vector3(1.4, 0.5, 0.12), palette[i % 2])
			return
		"fish":
			for side in [-1, 1]: rod(at + Vector3(side * 1.4, 0, 0), at + Vector3(side * 1.4, 2.5, 0), 0.08, palette[2])
			fold(at + Vector3(0, 2.8, 0), Vector3(3.4, 0.8, 2.5), color)
			orb(at + Vector3(0, 1.8, 0), Vector3(0.8, 1, 0.8), palette[1]).material_override = lantern_material(palette[1])
			return
		"quilt":
			rod(at + Vector3(-1.5, 3, 0), at + Vector3(1.5, 3, 0), 0.04, palette[2])
			for i in 3: cube(at + Vector3(i - 1, 2, 0), Vector3(0.8, 1.4, 0.08), palette[i])
			return
		"moon":
			fold(at + Vector3(0, 0.5, 0), Vector3(3, 1, 1.6), color)
			rod(at + Vector3(0, 0.5, 0), at + Vector3(0, 3, 0), 0.06, palette[2])
			fold(at + Vector3(0.6, 2, 0), Vector3(1.2, 1.7, 0.05), palette[1])
			return
		"loom":
			rod(at + Vector3(-1, 3, 0), at + Vector3(1, 3, 0), 0.1, palette[2])
			for i in 5: rod(at + Vector3(-0.8 + i * 0.4, 3, 0), at + Vector3(-0.8 + i * 0.4, 0.7 + (i % 3) * 0.4, 0), 0.06, palette[1])
			return
		"cardigan":
			# Upright button flowers cannot be mistaken for a second jump route.
			rod(at, at + Vector3(0, 1.5, 0), 0.045, palette[1])
			orb(at + Vector3(0, 1.5, 0), Vector3(2.4, 2.4, 0.25), color)
			for x in [-0.3, 0.3]:
				for y in [-0.3, 0.3]: orb(at + Vector3(x, 1.5 + y, 0.15), Vector3(0.2, 0.2, 0.04), Color("3b4962"))
			return
		"chalk":
			for i in 3: cube(at + Vector3((i - 1) * 0.55, 1 + i * 0.2, 0), Vector3(0.45, 2 + i * 0.4, 0.45), palette[i])
			return
		"washout":
			for i in 3: cube(at + Vector3(i * 0.35, 0.1 + i * 0.08, 0), Vector3(2, 0.06, 2), palette[i].lightened(i * 0.25))
			return
	match cfg.biome:
		"paper-skies":
			fold(at + Vector3(0, 1, 0), Vector3(3, 2, 2), color)
			cube(at + Vector3(0, 0.15, 0), Vector3(3.5, 0.2, 2.4), palette[2])
		"bead-reef":
			for j in 5:
				orb(at + Vector3(sin(j * 1.2) * 0.8, j * 0.7, 0), Vector3.ONE * 0.8, color)
		"lantern-quilt":
			rod(at, at + Vector3(0, 4, 0), 0.08, palette[2])
			var lamp := orb(at + Vector3(0, 3.4, 0), Vector3(1.4, 1.8, 1.4), color)
			lamp.material_override = lantern_material(color)
		"woolly-winter":
			rod(at, at + Vector3(0, 2.5, 0), 0.15, palette[2])
			orb(at + Vector3(0, 2.5, 0), Vector3.ONE * 2, color)
		"paintbox-falls":
			rod(at, at + Vector3(0, 4, 0), 0.18, palette[2])
			cube(at + Vector3(0, 4, 0), Vector3(0.6, 0.8, 0.4), Color("c7d3dc"))
			fold(at + Vector3(0, 5, 0), Vector3(0.7, 1.2, 0.5), color)

func hub_details() -> void:
	match cfg.biome:
		"paper-skies":
			# The page stack and binding are visible from all four sides of the open book.
			for layer in 7:
				cube(Vector3(0, -1.0 - layer * 0.17, 0), Vector3(101 + layer * 0.12, 0.12, 101), palette[2] if layer == 6 else Color("f1e6ce"))
			cube(Vector3(0, 0.025, 0), Vector3(0.22, 0.025, 100), palette[2])
			for side in [-1, 1]: fold(Vector3(side * 43, -0.4, -38), Vector3(11, 7, 14), palette[0])
		"bead-reef":
			for ring in 3:
				for i in 20:
					var angle := float(i) * TAU / 20.0 + ring * 0.2
					var p := Vector3(sin(angle) * (43 + ring * 2), -0.8, cos(angle) * (43 + ring * 2))
					orb(p, Vector3(2.4, 1.6, 2.4), palette[(i + ring) % 3])
			for i in 5:
				var angle := float(i) * TAU / 5.0
				var ribbon := cube(Vector3(sin(angle) * 24, 0.025, cos(angle) * 24), Vector3(5, 0.025, 28), palette[1])
				ribbon.rotation.y = angle
		"lantern-quilt":
			var jump_height := float(Rules.physics.foot.jump_height)
			var house_height := jump_height * 2.5
			var roof_height := jump_height * 1.25
			for x in [-30, -15, 15, 30]:
				for z in [-12, 7]:
					var p := Vector3(x, house_height * 0.5, z)
					cube(p, Vector3(8, house_height, 8), palette[posmod(x + z, 3)], true)
					var roof := PrismMesh.new()
					roof.size = Vector3(10, roof_height, 10)
					var roof_at := Vector3(x, house_height - 0.15 + roof_height * 0.5, z)
					mesh(roof_at, roof, craft(palette[1]))
					var roof_body := StaticBody3D.new()
					var roof_collision := CollisionShape3D.new()
					roof_collision.shape = roof.create_convex_shape()
					roof_body.add_child(roof_collision)
					level.add_child(roof_body)
					roof_body.position = roof_at
					roof_body.add_to_group("soft")
					for side in [-1, 1]: cube(p + Vector3(side * 2, 0, 4.05), Vector3(1.5, 2, 0.08), palette[2])
			for x in [-40, 0, 40]:
				for z in [-35, 20, 43]: prop(Vector3(8 if x == 0 else x, 0, z), posmod(x + z, 3))
		"woolly-winter":
			for side in [-1, 1]:
				var slope: StaticBody3D = level.b.ramp(Vector3(side * 43, 0, 30), Vector3(side * 43, 4, 5), 8, palette[0])
				for child in slope.get_children():
					if child is MeshInstance3D: child.material_override = craft(palette[0])
				orb(Vector3(side * 43, -1.5, 3), Vector3(13, 9, 13), palette[1])
			for i in 9: orb(Vector3(-38 + i * 9, -0.5, -43), Vector3(7, 3, 7), palette[i % 3])
		"paintbox-falls":
			var paints: Array[Color] = [Color("5b91cd"), Color("7fac73"), Color("62bfc8"), Color("dfbd5f"), Color("9c8bc7"), Color("dca16d"), Color("f3e5bf"), Color("9bafbf")]
			for i in 8:
				var angle := float(i) * TAU / 8.0
				var p := Vector3(sin(angle) * 25, 0.03, cos(angle) * 25)
				orb(p, Vector3(10, 0.035, 7), paints[i])
				rod(p + Vector3(4, 0.1, 0), p + Vector3(8, 0.1, 3), 0.25, paints[i])
			for side in [-1, 1]: prop(Vector3(side * 42, 0, 20), 1)

func landmark(at: Vector3, kind: String, scale_: float = 1.0, yaw_: float = 0.0) -> void:
	# Miniatures are built into their own transformed subtree, including their collision.
	if scale_ != 1.0 or yaw_ != 0.0:
		var saved := level
		var miniature := Node3D.new()
		saved.add_child(miniature)
		miniature.position = at
		level = miniature
		# Scenery helpers use the owning builder only for solid pieces.
		# Use a lightweight landmark owner rather than changing the live world's builder.
		level = saved
		var before := saved.get_child_count()
		landmark(Vector3.ZERO, kind)
		var children := saved.get_children().slice(before)
		for child in children:
			saved.remove_child(child)
			miniature.add_child(child)
			if scale_ < 1.0:
				if child is CollisionObject3D:
					child.collision_layer = 0
					if child.is_in_group("soft"): child.remove_from_group("soft")
				for body in child.find_children("*", "CollisionObject3D", true, false):
					body.collision_layer = 0
					if body.is_in_group("soft"): body.remove_from_group("soft")
		miniature.scale = Vector3.ONE * scale_
		miniature.rotation.y = yaw_
		return
	var a := palette[0]
	var c := palette[1]
	var g := palette[2]
	# Each silhouette is built separately; these are true 3D forms, never landmark billboards.
	match kind:
		"chime":
			var bell := CylinderMesh.new()
			bell.top_radius = 1.5
			bell.bottom_radius = 6.0
			bell.height = 9.0
			mesh(at + Vector3(0, 14.5, 0), bell, craft(a))
			var crown := TorusMesh.new()
			crown.inner_radius = 7.2
			crown.outer_radius = 8.0
			mesh(at + Vector3(0, 23, 0), crown, craft(c))
			orb(at + Vector3(0, 9, 0), Vector3.ONE * 2, g)
			for i in 7:
				var angle := float(i) * TAU / 7.0
				var p := at + Vector3(cos(angle) * 7, 0, sin(angle) * 7)
				rod(p + Vector3(0, 23, 0), p + Vector3(0, 6 + i * 0.6, 0), 0.055, g)
				for bead in 5: orb(p + Vector3(0, 7 + bead * 2.8, 0), Vector3.ONE * (0.65 + (bead % 2) * 0.2), palette[(i + bead) % 3])
		"compass":
			orb(at + Vector3(0, 12, 0), Vector3(18, 18, 1.5), g)
			var rim := TorusMesh.new()
			rim.inner_radius = 8.4
			rim.outer_radius = 9.2
			mesh(at + Vector3(0, 12, 0), rim, craft(c)).rotation.x = PI / 2
			for i in 8:
				var angle := float(i) * TAU / 8.0
				var needle := PrismMesh.new()
				needle.size = Vector3(1.4, 7, 0.4)
				mesh(at + Vector3(sin(angle) * 3.5, 12 + cos(angle) * 3.5, 1), needle, craft(a if i % 2 == 0 else c)).rotation.z = -angle
			orb(at + Vector3(0, 12, 1.3), Vector3(2, 2, 0.4), c)
		"book", "castle":
			for side in [-1, 1]:
				var page := cube(at + Vector3(side * 7, 0, 0), Vector3(14, 1.2, 18), a, true)
				page.rotation.z = side * -0.06
			for i in (5 if kind == "castle" else 3):
				var p := at + Vector3((i - 2) * 5, 3 + (i % 2) * 3, -4)
				cube(p, Vector3(3.5, 8 + (i % 2) * 6, 4), c, true)
				fold(p + Vector3(0, 5 + (i % 2) * 3, 0), Vector3(5, 5, 5), g)
		"crane", "plane":
			fold(at + Vector3(0, 5, 0), Vector3(7, 8, 14), a)
			for side in [-1, 1]:
				var wing := cube(at + Vector3(side * 9, 6, 1), Vector3(15, 0.25, 10), c, true)
				wing.rotation.z = side * 0.24
			if kind == "crane":
				rod(at + Vector3(0, 6, -5), at + Vector3(0, 15, -9), 0.7, a)
				fold(at + Vector3(0, 15, -11), Vector3(2, 2, 5), g)
			else: fold(at + Vector3(0, 5, -10), Vector3(3, 2, 12), g)
		"punch":
			for x in [-9, 9]: cube(at + Vector3(x, 5, 0), Vector3(4, 12, 6), c, true)
			cube(at + Vector3(0, 12, 0), Vector3(22, 3, 7), g, true)
			for x in [-5, 0, 5]: orb(at + Vector3(x, 12, 4), Vector3(3, 3, 0.6), a)
		"letters":
			for i in 6:
				var p := at + Vector3(sin(i * 2) * 2, i * 3, 0)
				cube(p, Vector3(14 - i, 2.8, 8), a if i % 2 == 0 else c, true)
				fold(p + Vector3(0, 0, 4.1), Vector3(10 - i, 2.5, 0.3), g)
		"shell", "oyster":
			var bead_count := 48 if kind == "shell" else 18
			for i in bead_count:
				var t := float(i) / float(bead_count - 1)
				var angle := t * TAU * (1.8 if kind == "shell" else 0.5)
				var bead_pos := Vector3(cos(angle) * (3 + t * 9), 3 + sin(t * PI) * 6, sin(angle) * (3 + t * 9))
				if kind == "shell": bead_pos = Vector3(cos(angle) * (3 + t * 9), 11 + sin(angle) * (3 + t * 9), cos(t * PI) * 2)
				orb(at + bead_pos, Vector3.ONE * (1.6 + t * (1.0 if kind == "shell" else 2.0)), c if i % 2 else a, true)
			orb(at + Vector3(0, 11 if kind == "shell" else 7, 0), Vector3.ONE * 5, a if kind == "oyster" else g, true)
		"coral":
			for branch in 7:
				for j in 8:
					orb(at + Vector3(sin(branch * 2.4) * j * 1.1, j * 1.8, cos(branch * 2.4) * j), Vector3.ONE * 2.4, palette[branch % 3])
		"whale":
			orb(at + Vector3(0, 8, 0), Vector3(24, 12, 12), a)
			for side in [-1, 1]: fold(at + Vector3(side * 5, 6, 2), Vector3(8, 1, 10), c)
			for i in 24: orb(at + Vector3(sin(i * 2.4) * 9, 10 + cos(i) * 2, cos(i * 2.4) * 4), Vector3(1.4, 0.3, 1.4), g)
		"jewellery":
			cube(at + Vector3(0, 3, 0), Vector3(22, 6, 16), c, true)
			var lid := cube(at + Vector3(0, 12, -7), Vector3(22, 15, 1), g)
			lid.rotation.x = -0.25
			rod(at + Vector3(0, 6, 0), at + Vector3(0, 15, 0), 0.7, a)
			orb(at + Vector3(0, 16, 0), Vector3(3, 3, 3), a)
			# A wind-up flower dancer: motion is deterministic and restarts with a checkpoint attempt.
			var dancer := Clockwork.new()
			level.add_child(dancer)
			dancer.position = at + Vector3(0, 11, 0)
			for i in 6:
				var angle := float(i) * TAU / 6.0
				var petal := orb(Vector3(cos(angle) * 1.8, 0, sin(angle) * 1.8), Vector3(3.0, 0.5, 1.1), palette[i % 3])
				petal.rotation.y = -angle
				petal.reparent(dancer, false)
		"kelp":
			for strand in 5:
				for i in 12:
					orb(at + Vector3(sin(i * 0.6 + strand) * 4 + strand * 3 - 6, i * 2, cos(i * 0.6 + strand) * 3), Vector3(2, 3, 0.6), a if strand % 2 else c)
		"clock", "chimney":
			for i in 5: cube(at + Vector3(sin(i) * 1.5, i * 4, 0), Vector3(7, 4, 7), palette[i % 3], true)
			if kind == "clock":
				orb(at + Vector3(0, 17, 3.7), Vector3(5, 5, 0.4), g)
				rod(at + Vector3(0, 17, 4), at + Vector3(0, 19, 4), 0.1, a)
		"fish":
			orb(at + Vector3(0, 12, 0), Vector3(18, 9, 8), c).material_override = lantern_material(c)
			fold(at + Vector3(11, 12, 0), Vector3(9, 10, 1), g)
			orb(at + Vector3(-4.5, 13, 4), Vector3(1.8, 1.8, 0.3), Color("fff0cb"))
			orb(at + Vector3(-4.5, 13, 4.2), Vector3(0.8, 0.8, 0.2), Color("383252"))
			for i in 7: rod(at + Vector3(i * 2 - 6, 9, 0), at + Vector3(i * 2 - 6, 4, 0), 0.12, a)
		"quilt":
			for x in range(-3, 4):
				for y in range(6): cube(at + Vector3(x * 3, y * 3 + 3, sin(x) * 1.5), Vector3(3, 3, 0.3), palette[posmod(x + y, 3)])
			rod(at + Vector3(-13, 22, 0), at + Vector3(13, 22, 0), 0.12, g)
		"moon":
			orb(at + Vector3(0, 12, 0), Vector3(18, 18, 3), g)
			for x in [-3, 3]:
				for y in [9, 15]: orb(at + Vector3(x, y, 1.6), Vector3.ONE * 1.5, a)
		"dragon":
			for i in 24:
				orb(at + Vector3(sin(i * 0.4) * 12, 3 + i * 0.7, cos(i * 0.4) * 9), Vector3(6, 4, 5), palette[i % 3]).material_override = lantern_material(palette[i % 3])
			fold(at + Vector3(0, 23, -8), Vector3(10, 5, 4), g)
			for side in [-1, 1]:
				orb(at + Vector3(side * 2.3, 24, -5.8), Vector3(1.2, 1.2, 0.4), Color("fff1cf"))
				orb(at + Vector3(side * 2.3, 24, -5.55), Vector3(0.5, 0.5, 0.2), Color("383252"))
		"mitten", "hat":
			orb(at + Vector3(0, 7, 0), Vector3(18, 18, 12), a)
			if kind == "mitten":
				orb(at + Vector3(10, 6, 0), Vector3(8, 10, 10), c)
				for side in [-1, 1]:
					orb(at + Vector3(side * 3, 8, 5.85), Vector3(2.6, 2.6, 0.18), palette[1])
					orb(at + Vector3(side * 3, 8, 5.98), Vector3(2.0, 2.0, 0.12), Color("ffdb8c"))
					rod(at + Vector3(side * 3, 7, 6.08), at + Vector3(side * 3, 9, 6.08), 0.06, palette[1])
			else: orb(at + Vector3(0, 18, 0), Vector3.ONE * 7, g)
			cube(at, Vector3(20, 3, 14), c, true)
		"loom":
			for x in [-10, 10]: cube(at + Vector3(x, 10, 0), Vector3(2, 24, 2), g)
			cube(at + Vector3(0, 22, 0), Vector3(24, 2, 2), g)
			for x in range(-8, 9, 2): rod(at + Vector3(x, 0, 0), at + Vector3(x, 22, 0), 0.12, c)
		"train":
			for i in 4:
				cube(at + Vector3(0, 4, i * 9), Vector3(9, 7, 8), palette[i % 3], true)
				for x in [-5, 5]: orb(at + Vector3(x, 1, i * 9), Vector3(1, 4, 4), g)
			orb(at + Vector3(0, 5, -5), Vector3(7, 6, 11), a)
			cube(at + Vector3(0, 8, 0), Vector3(10, 1, 9), c)
			for side in [-1, 1]:
				cube(at + Vector3(side * 4.55, 5.5, 0), Vector3(0.1, 2, 3), Color("ffe3a1"))
				orb(at + Vector3(side * 4, 1, -6), Vector3(1, 4, 4), g)
			rod(at + Vector3(0, 7, -6), at + Vector3(0, 14, -6), 1.0, c)
			for puff in 3: orb(at + Vector3(puff * 0.5, 15 + puff * 2.2, -6), Vector3.ONE * (2.5 + puff * 0.5), Color("fff1d6"))
		"cardigan":
			cube(at + Vector3(0, 12, 0), Vector3(20, 28, 5), a)
			cube(at + Vector3(0, 12, 2.6), Vector3(3.5, 28, 0.15), c)
			for i in 7:
				orb(at + Vector3(0, 2 + i * 4, 3), Vector3(3, 3, 0.5), g)
				for x in [-0.4, 0.4]:
					for y in [-0.4, 0.4]: orb(at + Vector3(x, 2 + i * 4 + y, 3.28), Vector3(0.25, 0.25, 0.05), Color("3b4962"))
			for side in [-1, 1]: cube(at + Vector3(side * 6, 5, 2.65), Vector3(4, 4, 0.2), c)
			for side in [-1, 1]: rod(at + Vector3(side * 8, 22, 0), at + Vector3(side * 18, 10, 0), 3.4, c)
		"yeti":
			orb(at + Vector3(0, 8, 0), Vector3(24, 16, 20), a)
			orb(at + Vector3(0, 15, -8), Vector3(14, 14, 14), a)
			for side in [-1, 1]:
				orb(at + Vector3(side * 9, 2, 8), Vector3(9, 6, 15), a)
				rod(at + Vector3(side * 3 - 0.9, 16, -1.0), at + Vector3(side * 3 + 0.9, 16, -1.0), 0.13, Color("40546b"))
			fold(at + Vector3(0, 24, -8), Vector3(14, 10, 4), c)
			orb(at + Vector3(0, 27.5, -8), Vector3.ONE * 3.0, g)
		"palette":
			orb(at, Vector3(32, 2, 24), a)
			var paints: Array[Color] = [Color("5b91cd"), Color("7fac73"), Color("62bfc8"), Color("dfbd5f"), Color("9c8bc7"), Color("dca16d"), Color("f3e5bf"), Color("9bafbf")]
			for i in 8:
				var angle := i * TAU / 8.0
				orb(at + Vector3(cos(angle) * 10, 1, sin(angle) * 7), Vector3(4, 0.4, 3), paints[i])
		"tube":
			var tube := cube(at + Vector3(0, 15, 0), Vector3(10, 22, 7), Color("fff0d0"))
			tube.rotation.z = -0.3
			rod(at + Vector3(-3.25, 4.5, 0), at + Vector3(-3.25, 2, 0), 1.5, Color("bdc9d1"))
			rod(at + Vector3(-3.25, 2, 0), at + Vector3(-3.25, -8, 0), 1.25, c)
			cube(at + Vector3(0, 15, 3.6), Vector3(10, 5, 0.2), a).rotation.z = -0.3
			cube(at + Vector3(3.25, 25.5, 0), Vector3(10.5, 1, 7.3), c).rotation.z = -0.3
		"brushes":
			for i in 9:
				var p := at + Vector3(sin(i * 2.4) * 10, 0, cos(i * 2.4) * 10)
				rod(p, p + Vector3(0, 14 + i, 0), 0.7, g)
				cube(p + Vector3(0, 14 + i, 0), Vector3(2, 3, 2), Color("bbc8d6"))
				fold(p + Vector3(0, 17 + i, 0), Vector3(2, 4, 2), a)
		"washout":
			for i in 8:
				cube(at + Vector3(i * 3 - 12, i * 2, 0), Vector3(8, 1.5, 14), a.lerp(Color("fff7e9"), float(i) / 8), true)
		"chalk":
			for i in 9: cube(at + Vector3((i % 3) * 6 - 6, i * 1.5, (i / 3) * 6), Vector3(5, 14, 5), palette[i % 3], true)
		"easel":
			for side in [-1, 1]: rod(at + Vector3(side * 12, 0, 0), at + Vector3(side * 6, 32, 0), 0.8, g)
			cube(at + Vector3(0, 20, 0), Vector3(24, 24, 1), Color("fff5dc"))
			var paints: Array[Color] = [Color("397dc5"), Color("62a96c"), Color("ad8bc6"), Color("e6c34d"), Color("409da9")]
			for i in 7:
				var pigment := Color("fff5dc").lerp(paints[i % paints.size()], float(i) / 6.0)
				cube(at + Vector3(sin(i) * 6, 12 + i * 2.5, 0.6), Vector3(9, 2, 0.2), pigment)

class Clockwork extends Node3D:
	var ticks := 0
	func _ready() -> void:
		add_to_group("resettable")
	func _physics_process(_delta: float) -> void:
		ticks += 1
		rotation.y = float(ticks) * TAU / (float(Engine.physics_ticks_per_second) * 10.0)
	func reset() -> void:
		ticks = 0
		rotation = Vector3.ZERO
