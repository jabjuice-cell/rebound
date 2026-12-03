extends BoardBase
## Board 1: The Sewing Box (design/boards/01-sewing-box.md). Six sections that teach Knit's tools one at a time.
## Hand-built in code like the Move Lab. Every gap is derived from data/rules/physics.json (see the helpers below).
## Headless check: `-- --autotest-board` (loads the board, solves every section with scripted inputs).
## Dev aids for the autotest: `-- --autotest-board --only 3` runs one section, `--trace` prints the position.

const FELT_GREEN := Color(0.2, 0.55, 0.3)
const FELT_DARK := Color(0.13, 0.38, 0.22)
const TAPE_YELLOW := Color(0.95, 0.8, 0.25)
const TAPE_INK := Color(0.12, 0.09, 0.05)
const CORK := Color(0.74, 0.55, 0.36)
const PAPER := Color(0.97, 0.95, 0.88)
const CUSHION_RED := Color(0.78, 0.12, 0.18)
const WOOD := Color(0.5, 0.33, 0.18)
const STEEL := Color(0.78, 0.8, 0.85)

const THIMBLE_R := 1.6
const PLANK_SIZE := Vector3(2.4, 1.2, 3.0)

# The heights and gaps below come from the movement numbers (jump 2.2 m, double jump +1.8 m, run 8 m/s, ...).
var _jump_h: float = 2.2
var _dj_h: float = 1.8
var _run: float = 8.0
var _flat_jump: float = 5.16  # data/rules/physics.json _derived_reference.flat_jump_max_distance

var pips_banked: int = 0
var pips_pending: Array = []
var pips_total: int = 0
var board_ticks: int = 0
var token_nodes: Array = []
var _droppables: Array = []
var _card_layer: CanvasLayer

# autotest state
var _only: int = -1
var _sec_i: int = -1
var _sec_t0: int = 0
var _sec_deaths: int = 0
var _sec_limit: int = 0
var _phase: String = "sections"
var _results: Array = []
var _trace: bool = false


func _ready() -> void:
	var foot: Dictionary = Rules.physics["foot"]
	_jump_h = float(foot["jump_height"])
	_dj_h = float(foot["double_jump_height"])
	_run = float(foot["run_speed"])
	_flat_jump = float(Rules.physics.get("_derived_reference", {}).get("flat_jump_max_distance", 5.16))
	kill_y = -12.0
	setup_world()
	_build_backdrop()
	_build_s1()
	_build_s2()
	_build_s3()
	_build_s4()
	_build_s5()
	_build_s6()
	enter_section(0, true)
	player.respawn(sections[0]["spawn"], 0)
	rig.snap_to_target()
	start_ms = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	if "--no-ui" in args:
		hud.visible = false
		for n in find_children("*", "Label3D", true, false):
			(n as Label3D).visible = false
	if "--autotest-board" in args or "--autotest-level" in args:
		_start_autotest(args)
	elif "--autotest-menu" in args:  # the Move Lab's opening choice brought us here: that's the pass
		_autotest = true
		check(sections.size() == 6 and player != null, "Board 1 loaded from the opening menu")
		autotest_done.call_deferred()


func _physics_process(delta: float) -> void:
	if not finished:
		board_ticks += 1
	for d in _droppables:  # a plank that has fallen is a stepping stone, not a pin target any more
		if d.get("dropped") and not d.get("falling"):
			d.remove_from_group("soft")
	super(delta)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if finished and event.is_action_pressed("jump"):
		load_move_lab()


# ---------------------------------------------------------------- sections, pips, finish

func _begin_section(i: int) -> void:
	for p in pips_pending:
		p.banked = true
		pips_banked += 1
	if not pips_pending.is_empty():
		hud.flash("%d pips banked" % pips_pending.size(), LevelBuilder.GOLD)
	pips_pending.clear()
	super(i)


func _on_player_died() -> void:
	pips_pending.clear()
	if _autotest:
		_sec_deaths += 1
		print("[t=%d] died at %s" % [_tick, player.global_position])
	super()
	for d in _droppables:  # a fallen plank is no longer a pin target; a reset one is
		d.add_to_group("soft")


func pin_stuck(pos: Vector3, normal: Vector3, collider: Node) -> void:
	super(pos, normal, collider)
	if _autotest:
		print("[t=%d] pin stuck at %s normal %s in %s" % [_tick - _sec_t0, pos, normal, collider.name])


func pip_collected(p: Node) -> void:
	pips_pending.append(p)


func finish() -> void:
	if finished:
		return
	finished = true
	_begin_section(sections.size() - 1)  # bank what's held (tokens and pips): the flag counts as the last start
	var secs := float(board_ticks) / float(Engine.physics_ticks_per_second)
	hud.flash("BOARD CLEARED!", LevelBuilder.GOLD)
	_show_card(secs)
	if _autotest:
		print("[t=%d] CARD time=%.1f deaths=%d tokens=%d/3 pips=%d/%d" % [_tick, secs, player.deaths, tokens_banked, pips_banked, pips_total])


func _show_card(secs: float) -> void:
	_card_layer = CanvasLayer.new()
	_card_layer.layer = 10
	add_child(_card_layer)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.12, 0.92)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(30)
	sb.border_color = LevelBuilder.GOLD
	sb.set_border_width_all(4)
	panel.add_theme_stylebox_override("panel", sb)
	_card_layer.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var lines := [
		["BOARD 1 CLEARED: THE SEWING BOX", 34, LevelBuilder.GOLD],
		["Time:  %d:%04.1f" % [int(secs) / 60, fmod(secs, 60.0)], 26, Color.WHITE],
		["Deaths:  %d" % player.deaths, 26, Color.WHITE],
		["Tokens:  %d / 3" % tokens_banked, 26, Color.WHITE],
		["Pips:  %d / %d" % [pips_banked, pips_total], 26, Color.WHITE],
		["A: back to the Move Lab", 24, Color(0.7, 0.95, 1.0)],
	]
	for ln in lines:
		var l := Label.new()
		l.text = ln[0]
		l.add_theme_font_size_override("font_size", ln[1])
		l.add_theme_color_override("font_color", ln[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)


func _refresh_hud() -> void:
	var form := "Pawn" if player.form == Player.Form.FOOT else "Marble"
	if player.charging:
		form += " (charging)"
	if player.latched:
		form += " (swinging)"
	var blink := "ready" if player.king_cooldown <= 0.0 else "%.1f s" % player.king_cooldown
	hud.set_status("Knit, %s\nTool: %s    Blink: %s\nPips: %d (+%d held) / %d\nTokens: %d / 3 (+%d held)\nDeaths: %d\nSection %d / %d" % [
		form, Player.TOOL_NAMES[player.tool], blink, pips_banked, pips_pending.size(), pips_total,
		tokens_banked, tokens_pending.size(), player.deaths, current + 1, sections.size()])
	hud.set_checkers(str(player.checker_stack), player.tool == "buttons", "BUTTONS")
	var unlocked: Array = []
	for t in Player.TOOLS:
		unlocked.append(player.tool_unlocked(t))
	hud.set_wheel(player.wheel_open, player.wheel_pick, unlocked, Player.TOOLS.find(player.tool))


# ---------------------------------------------------------------- helpers

func _pips(points: Array) -> void:
	for p in points:
		b.pip(p, self)
		pips_total += 1


func _visual_box(center: Vector3, size: Vector3, color: Color, kind: String = "plastic") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	if kind == "felt":
		mi.material_override = CraftMat.felt(color)
	elif color == TAPE_YELLOW:
		mi.material_override = CraftMat.paper(color)
	else:
		mi.material_override = b.mat(color, kind)
	add_child(mi)
	mi.position = center
	return mi


func _multibox(xfs: Array, size: Vector3, color: Color) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = b.mat(color)
	mm.mesh = bm
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)


## A tape-measure strip with tick marks (long ticks every 5th). Visual only.
func _ruler(a: Vector3, to: Vector3, width: float = 0.5, step: float = 0.5) -> void:
	var length := a.distance_to(to)
	var dir := (to - a) / length
	var basis := Basis.looking_at(dir, Vector3.UP)
	_visual_box((a + to) * 0.5, Vector3(width, 0.03, length), TAPE_YELLOW).transform = Transform3D(basis, (a + to) * 0.5)
	var xfs: Array = []
	var d := 0.0
	while d <= length:
		xfs.append(Transform3D(basis, a + dir * d + Vector3.UP * 0.025))
		d += step
	_multibox(xfs, Vector3(width * 0.55, 0.03, 0.05), TAPE_INK)
	var longs: Array = []
	d = 0.0
	while d <= length:
		longs.append(Transform3D(basis, a + dir * d + Vector3.UP * 0.03))
		d += step * 5.0
	_multibox(longs, Vector3(width * 0.95, 0.03, 0.09), TAPE_INK)


## A felt platform with a tape-measure strip along both long edges.
func _plat(x: float, top: float, z0: float, z1: float, w: float, color: Color = FELT_GREEN, groups: Array = []) -> StaticBody3D:
	var body := b.plat(x, top, z0, z1, w, color, groups)
	if absf(z1 - z0) >= 5.0 and w >= 5.0:
		for side in [-1.0, 1.0]:
			_ruler(Vector3(x + side * (w * 0.5 - 0.25), top + 0.02, z0), Vector3(x + side * (w * 0.5 - 0.25), top + 0.02, z1), 0.3)
	return body


## A solid cylinder (thimble, spool): top height `top`, extending `depth` below.
func _cylinder(x: float, z: float, top: float, r: float, depth: float, color: Color, metal: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LevelBuilder.LAYER_WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = depth
	cs.shape = sh
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = depth
	mi.mesh = cm
	if metal:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = 0.9
		m.roughness = 0.28
		mi.material_override = m
	else:
		mi.material_override = CraftMat.wood() if color == WOOD else b.mat(color)
	body.add_child(mi)
	add_child(body)
	body.position = Vector3(x, top - depth * 0.5, z)
	return body


## A thimble: a metal cylinder with a darker rim ring and a ring of dimples.
func _thimble(x: float, z: float, top: float) -> void:
	for c in _cylinder(x, z, top, THIMBLE_R, top + 6.0, STEEL, true).get_children():
		if c is MeshInstance3D:  # silver felt, embroidered sides, plain top
			c.material_override = CraftMat.felt_embroidered(STEEL)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = THIMBLE_R - 0.08
	tm.outer_radius = THIMBLE_R + 0.08
	rim.mesh = tm
	rim.material_override = b.mat(Color(0.55, 0.57, 0.62))
	add_child(rim)
	rim.position = Vector3(x, top - 0.05, z)


## A cotton spool: wooden end discs, a thread-wound middle (with darker bands). The collision is the full cylinder.
func _spool(x: float, z: float, top: float, r: float, height: float, thread: Color) -> void:
	for c in _cylinder(x, z, top, r, height, thread).get_children():
		if c is MeshInstance3D:
			c.material_override = LevelBuilder._bright_felt(thread)
	for end_y in [top - 0.15, top - height + 0.15]:
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r + 0.1
		cm.bottom_radius = r + 0.1
		cm.height = 0.3
		disc.mesh = cm
		disc.material_override = CraftMat.wood(Color(0.9, 0.62, 0.36))
		add_child(disc)
		disc.position = Vector3(x, end_y, z)
	var y := top - 0.9
	while y > top - height + 0.7:
		var band := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.06
		tm.outer_radius = r + 0.04
		band.mesh = tm
		band.material_override = LevelBuilder._bright_felt(thread.darkened(0.2))
		add_child(band)
		band.position = Vector3(x, y, z)
		y -= 0.8


func _deco_pin(pos: Vector3, dir: Vector3) -> void:
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.03
	cm.height = 1.0
	shaft.mesh = cm
	shaft.material_override = b.mat(STEEL)
	add_child(shaft)
	var y := dir.normalized()
	var xa := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	shaft.global_transform = Transform3D(Basis(xa, y, xa.cross(y)), pos + y * 0.5)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	head.mesh = sm
	head.material_override = b.mat(Color(1.0, 0.85, 0.2), "glow")
	add_child(head)
	head.global_position = pos + y * 1.05


func _backdrop_slab(z0: float, z1: float) -> void:
	var y := -14.0
	_visual_box(Vector3(0, y - 0.5, (z0 + z1) * 0.5), Vector3(80, 1.0, absf(z1 - z0)), Color("8cc63f"), "felt").material_override = CraftMat.meadow()
	for x in [-38.0, 38.0]:
		_ruler(Vector3(x, y + 0.03, z0), Vector3(x, y + 0.03, z1), 3.0, 1.0)
	for z in [z0, z1]:
		_ruler(Vector3(-38.0, y + 0.03, z), Vector3(38.0, y + 0.03, z), 3.0, 1.0)


func _build_backdrop() -> void:
	_backdrop_slab(30.0, -250.0)
	var c := Vector3(0, -14.0, -110.0)  # slab centre; ellipse stretched to the 80 x 280 m slab
	var wall_top := LevelBuilder.embroidery_backdrop(self, c, 37.0, -14.0, 25, 136.0 / 37.0)
	LevelBuilder.sky_band(self, c, 37.0, 136.0 / 37.0, wall_top, 45.0)
	# big decorative sewing props between the course and the trees (no collision)
	LevelBuilder.pin_cushion(self, Vector3(-24, -14, -40), 4.5)
	LevelBuilder.sewing_button(self, Vector3(24, -14, -70), 4.5, Color("f58a2a"))
	LevelBuilder.decor_spool(self, Vector3(-24, -14, -115), 3.0, 8.0, Color("3cc8c8"))
	LevelBuilder.sewing_button(self, Vector3(24, -14, -150), 4.5, Color("1fa5a0"))
	LevelBuilder.pin_cushion(self, Vector3(-24, -14, -195), 4.5)
	LevelBuilder.decor_spool(self, Vector3(24, -14, -215), 3.0, 8.0, Color("e8408a"))
	LevelBuilder.scatter_felt_trees(self, c, 26.0, 35.0, -14.0, 30, 1234, 3.5)


# ---------------------------------------------------------------- S1: Thimble Steps

func _build_s1() -> void:
	_plat(0, 0.0, 4.0, -6.0, 6.0)
	_section("1 - THIMBLE STEPS",
		"Move: stick / WASD.  A = jump, A again in the air = double jump.\n"
		+ "RT / Shift (hold) = curl into the Marble: roll down the ramp.\n"
		+ "On the grey felt, hold B / Q to charge, let go to launch across the 7 m gap.",
		Vector3(0, 0, -1.0), Vector2(6, 10), Vector3(0, 0.85, 1.5))
	# thimbles of rising height: gaps of ~2.3 m and rises of 1.4 m are an easy single jump
	_thimble(0, -10.5, 1.4)
	_thimble(0, -16.0, 2.8)
	_thimble(0, -21.5, 4.2)
	# notch: a loose red thread off the last thimble's lip, a ledge tucked beside it
	_cylinder(1.7, -21.5, 4.1, 0.04, 1.8, Color(0.9, 0.1, 0.1))
	_visual_box(Vector3(1.7, 2.2, -21.5), Vector3(0.22, 0.22, 0.22), Color(0.9, 0.1, 0.1))
	b.plat(3.1, 1.9, -19.0, -23.0, 3.4, FELT_GREEN)
	token_nodes.append(b.token(Vector3(3.3, 3.0, -21.0), self))
	# a 4 m gap with the landing 2.6 m higher: one jump is not enough (2.2 + the 0.25 ledge assist), a double jump is
	_plat(0, 6.8, -27.1, -37.1, 6.0)
	b.ramp(Vector3(0, 6.8, -37.1), Vector3(0, 3.2, -53.5), 5.0, TAPE_YELLOW)
	_plat(0, 3.2, -53.5, -57.1, 6.0, LevelBuilder.FELT, ["felt"])  # grey felt: no bounce, charge on it
	# 7 m ground-charge gap onto the pin cushion shelf, 3.6 m lower (a flat launch at 22 m/s falls 2.7 m over 7 m, and it must clear the shelf corner)
	_plat(0, -0.4, -64.1, -72.1, 6.0, CUSHION_RED)
	b.net(Vector3(0, 4.3, -68.6), Vector2(6.0, 4.6), Vector3.BACK)  # catches a full charge; walk under it
	for p in [Vector3(-3.3, -0.8, -66.0), Vector3(-3.3, -0.8, -68.5), Vector3(3.3, -0.8, -67.0), Vector3(3.3, -0.8, -70.0)]:
		_deco_pin(p, Vector3(signf(p.x), 0, 0) * 0.8 + Vector3.UP * 0.6)
	_pips([Vector3(0, 0.9, -1), Vector3(0, 0.9, -4), Vector3(0, 3.0, -7.4), Vector3(0, 2.4, -10.5), Vector3(0, 4.0, -13.2),
		Vector3(0, 3.8, -16.0), Vector3(0, 5.4, -18.8), Vector3(0, 5.2, -21.5), Vector3(0, 8.0, -25.1), Vector3(0, 7.7, -30.0),
		Vector3(0, 7.7, -34.0), Vector3(0, 7.0, -40.0), Vector3(0, 5.9, -45.0), Vector3(0, 4.8, -50.0), Vector3(0, 4.1, -55.0),
		Vector3(0, 3.9, -60.6), Vector3(0, 2.9, -63.0), Vector3(0, 0.5, -67.5)])


# ---------------------------------------------------------------- S2: Pin Cushion

func _build_s2() -> void:
	_section("2 - PIN CUSHION",
		"X = aim your pin, RT / Shift = fire it at the cork beam.\n"
		+ "Jump off the edge, hold X to hang and swing, let go to fling across. X on the far side pulls the pin home.",
		Vector3(0, -0.4, -68.1), Vector2(6, 8), Vector3(0, 0.45, -66.5), "pins")
	# 9 m chasm. The cork beam hangs from a pole beside it; the pin lands under its near end.
	_cylinder(-4.6, -76.6, 9.0, 0.45, 21.0, WOOD)
	b.block(-4.6, 1.0, 8.0, 8.6, -75.6, -77.6, CORK, ["soft"])
	b.camera_zone(Vector3(0, 5.0, -76.6), Vector3(16, 16, 22), 0.0, -0.08, 12.0, false, rig)
	_pips([Vector3(0, 0.5, -66.0), Vector3(0, 0.5, -69.5), Vector3(0, 3.2, -73.0), Vector3(0, 4.2, -74.8), Vector3(0, 4.5, -76.6),
		Vector3(0, 4.2, -78.4), Vector3(0, 3.5, -80.0), Vector3(0, 2.4, -81.5), Vector3(0, 0.9, -83.0), Vector3(0, 0.9, -84.5)])


# ---------------------------------------------------------------- S3: Felt Crate

func _build_s3() -> void:
	# the floor is 12 m wide: the crate waits on the right, the ledge face closes the left
	_plat(3.0, 0.0, -81.1, -102.0, 12.0)
	_section("3 - FELT CRATE",
		"The ledge is 4.6 m up: too high for a double jump.\n"
		+ "Stand at its foot. X fires your pin into the felt crate, X again pulls it a little closer. Climb the crate, then double jump.",
		Vector3(0, 0.0, -84.0), Vector2(6, 6), Vector3(0, 0.85, -84.0), "pins")
	b.block(-3.0, 3.0, -1.0, 4.6, -102.0, -112.0, PAPER)  # the ledge (it is S4's start pad)
	b.felt_crate(Vector3(6.0, 0.8, -101.2), 1.6, Vector3.LEFT)
	_pips([Vector3(0, 0.9, -88.0), Vector3(0, 0.9, -93.0), Vector3(0, 0.9, -98.0), Vector3(1.6, 2.5, -101.2), Vector3(1.4, 4.2, -101.2),
		Vector3(0, 5.5, -104.0), Vector3(0, 5.5, -106.5), Vector3(0, 0.9, -90.5), Vector3(0, 0.9, -95.5)])


# ---------------------------------------------------------------- S4: Pattern Paper

func _build_s4() -> void:
	for c in _plat(0, 4.6, -112.0, -130.0, 6.0, PAPER).get_children():
		if c is MeshInstance3D:
			c.material_override = CraftMat.pattern()  # visual only: same collision and kind
	_section("4 - PATTERN PAPER",
		"D-pad down / 3 = scissors. Stand at the dotted line, face it, press X: Knit snips along it and the door topples away.",
		Vector3(0, 4.6, -107.0), Vector2(6, 10), Vector3(0, 5.45, -104.0), "scissors")
	b.paper_wall(-3.0, 3.0, 4.6, 9.6, -118.1, -117.9)  # the main wall: 5 m tall, cut the dotted door open
	# the side rails (tall, so the wall can't be skipped); the left one has a hole for the nook's paper
	b.block(3.0, 3.3, 4.6, 9.6, -102.0, -121.0, PAPER)
	b.block(-3.3, -3.0, 4.6, 9.6, -102.0, -112.5, PAPER)
	b.block(-3.3, -3.0, 4.6, 9.6, -115.5, -121.0, PAPER)
	b.block(-3.3, -3.0, 7.6, 9.6, -112.5, -115.5, PAPER)
	var nook := b.paper_wall(-1.5, 1.5, 4.6, 7.6, -0.1, 0.1)  # a smaller dotted outline on the left wall
	nook.position = Vector3(-3.15, 6.1, -114.0)
	nook.rotation.y = PI * 0.5
	b.block(-6.7, -3.0, 3.6, 4.6, -112.5, -115.5, FELT_DARK)  # the nook
	b.block(-7.0, -6.7, 3.6, 8.6, -112.5, -115.5, PAPER)
	b.block(-7.0, -3.0, 3.6, 8.6, -112.2, -112.5, PAPER)
	b.block(-7.0, -3.0, 3.6, 8.6, -115.5, -115.8, PAPER)
	token_nodes.append(b.token(Vector3(-5.0, 5.8, -114.0), self))
	# the pattern: dashed cut lines across the paper
	var dashes: Array = []
	for z in range(-104, -128, -3):
		for xi in range(-2, 3):
			dashes.append(Transform3D(Basis.IDENTITY, Vector3(float(xi) * 1.1, 4.62, float(z))))
	_multibox(dashes, Vector3(0.5, 0.02, 0.06), Color(0.3, 0.45, 0.85))
	_pips([Vector3(0, 5.5, -107.0), Vector3(0, 5.5, -111.0), Vector3(0, 5.5, -115.0), Vector3(0, 5.5, -119.5), Vector3(0, 5.5, -123.0),
		Vector3(0, 5.5, -127.0), Vector3(0, 5.5, -109.0), Vector3(0, 5.5, -113.0), Vector3(0, 5.5, -121.0), Vector3(0, 5.5, -125.0)])


# ---------------------------------------------------------------- S5: Tape Measure

func _build_s5() -> void:
	_section("5 - TAPE MEASURE",
		"D-pad left / 4 = sticky tape. At a ledge edge press X: the tape bridges to the next shelf (6, 8, then 10 m), then walk it.\n"
		+ "The turret on the last bridge: B = blink through its bullets when they flash.",
		Vector3(0, 4.6, -124.0), Vector2(6, 6), Vector3(0, 5.45, -125.0), "tape")
	_plat(0, 4.6, -136.0, -142.0, 6.0, TAPE_YELLOW)
	_plat(0, 4.6, -150.0, -156.0, 6.0, TAPE_YELLOW)
	_plat(0, 4.6, -166.0, -176.0, 6.0, FELT_GREEN)  # S6's start pad
	# the rook turret stands beside the last bridge and sweeps a bullet wall over it
	b.block(3.9, 5.3, -8.0, 4.6, -164.9, -164.3, WOOD)
	b.rook_turret(Vector3(4.6, 4.6, -164.6), {"pattern": "wall", "direction": Vector3.BACK, "width": 10.0,
		"rows": [0.4, 1.3, 2.2], "speed": 4.5, "period": 1.6, "phase": 0.5, "max_distance": 8.4})
	_pips([Vector3(0, 5.5, -123.0), Vector3(0, 5.5, -127.0), Vector3(0, 5.7, -131.0), Vector3(0, 5.7, -133.5), Vector3(0, 5.5, -138.5),
		Vector3(0, 5.7, -144.5), Vector3(0, 5.7, -147.0), Vector3(0, 5.5, -153.0), Vector3(0, 5.7, -158.0), Vector3(0, 5.7, -161.0),
		Vector3(0, 5.7, -163.5), Vector3(0, 5.5, -168.0)])


# ---------------------------------------------------------------- S6: Drop the Planks

func _build_s6() -> void:
	_section("6 - DROP THE PLANKS",
		"X fires your pin into a cork plank on the wall; X again pulls it and the plank falls into the trench as a stepping stone.\n"
		+ "Do it three times, then reach the finish spool. Hold RT to roll off the far platform onto the pink jelly: it flings you at the tall spool.",
		Vector3(0, 4.6, -169.0), Vector2(6, 6), Vector3(0, 5.45, -172.0), "pins")
	# the trench: solid floor below with a hazard strip on it, a wall on the right to hang the planks from
	b.plat(0, 3.0, -176.0, -194.0, 6.0, FELT_DARK)
	b.hazard(-3.0, 3.0, -176.0, -194.0, 3.0)
	b.block(3.0, 4.6, 3.0, 12.0, -176.0, -194.0, WOOD)
	for zc in [-179.5, -185.0, -190.5]:
		b.droppable_panel(Vector3(1.8, 9.6, zc), PLANK_SIZE, CORK)
	_droppables = get_tree().get_nodes_in_group("droppable")
	b.camera_zone(Vector3(0, 8.0, -185.0), Vector3(14, 14, 26), 0.0, -0.05, 12.0, false, rig)
	_plat(0, 4.6, -194.0, -200.5, 6.0, FELT_GREEN)
	_spool(0, -203.5, 4.6, 3.0, 8.0, Color("e8408a"))
	b.finish(Vector3(0, 4.6, -203.5), self)
	# skyline: a jelly pad off the platform's right side bounces the ball up to the tall spool's top
	b.plat(6.5, 2.6, -196.0, -199.5, 3.0, LevelBuilder.JELLY, ["jelly"])
	_spool(13.4, -197.8, 7.6, 3.2, 14.0, Color("3cc8c8"))
	token_nodes.append(b.token(Vector3(13.4, 8.8, -197.8), self))
	_pips([Vector3(0, 5.5, -169.0), Vector3(0, 5.5, -173.0), Vector3(1.5, 6.4, -177.0), Vector3(1.8, 5.1, -179.5), Vector3(1.5, 6.4, -182.2),
		Vector3(1.8, 5.1, -185.0), Vector3(1.5, 6.4, -187.7), Vector3(1.8, 5.1, -190.5), Vector3(1.5, 6.4, -193.0), Vector3(0, 5.5, -196.0),
		Vector3(0, 5.5, -199.0)])


# ---------------------------------------------------------------- autotest

func _tool_key(t: String) -> Dictionary:
	return {"from": 1, "to": 2, "input": "select", "value": t}


## The scripted solves, one per section (tick 0 = standing on the section's spawn).
func _solve_steps(i: int) -> Array:
	match i:
		0:
			return [
				{"from": 5, "to": 1500, "input": "move", "value": Vector2(0, -1)},
				{"from": 117, "to": 167, "input": "jump"},
				{"from": 204, "to": 254, "input": "jump"},
				{"from": 290, "to": 340, "input": "jump"},
				{"from": 377, "to": 427, "input": "jump"},
				{"from": 415, "to": 416, "input": "jump"},
				{"from": 485, "to": 1500, "input": "curl"},
				{"from": 712, "to": 800, "input": "b"},
			]
		1:
			return [
				{"from": 40, "to": 45, "input": "fire", "value": Vector3(0.0, 8.0, -76.38)},                        # fire the pin at the beam
				{"from": 80, "to": 1500, "input": "move", "value": Vector2(0, -1)},
				{"from": 150, "to": 190, "input": "jump"},
				{"from": 175, "to": 300, "input": "x"},                      # hang
			]
		2:
			return [
				{"from": 5, "to": 270, "input": "move", "value": Vector2(0, -1)},   # to the foot of the ledge
				{"from": 275, "to": 280, "input": "fire", "value": Vector3(5.2, 0.68, -101.78)}, {"from": 305, "to": 306, "input": "x"},   # pin the crate, pull
				{"from": 335, "to": 340, "input": "fire", "value": Vector3(3.2, 0.81, -101.91)}, {"from": 365, "to": 366, "input": "x"},
				{"from": 395, "to": 400, "input": "fire", "value": Vector3(1.34, 1.06, -100.66)}, {"from": 425, "to": 426, "input": "x"},
				{"from": 445, "to": 480, "input": "move", "value": Vector2(1, 0)},   # beside the crate, hop on
				{"from": 450, "to": 470, "input": "jump"},
				{"from": 515, "to": 575, "input": "jump"},
				{"from": 560, "to": 600, "input": "jump"},                           # double jump
				{"from": 530, "to": 700, "input": "move", "value": Vector2(0, -1)},
			]
		3:
			return [
				{"from": 5, "to": 250, "input": "move", "value": Vector2(0, -1)},    # to the wall
				{"from": 532, "to": 1000, "input": "move", "value": Vector2(0, -1)}, # through the door
				{"from": 250, "to": 251, "input": "x"},                              # cut along the dotted line (Knit stays put and watches)
			]
		4:
			return [
				{"from": 5, "to": 72, "input": "move", "value": Vector2(0, -1)},       # to the edge
				{"from": 100, "to": 101, "input": "x"},                               # bridge 1 (6 m)
				{"from": 371, "to": 553, "input": "move", "value": Vector2(0, -1)},
				{"from": 581, "to": 582, "input": "x"},                               # bridge 2 (8 m)
				{"from": 806, "to": 1011, "input": "move", "value": Vector2(0, -1)},
				{"from": 1036, "to": 1037, "input": "x"},                             # bridge 3 (10 m)
				{"from": 1314, "to": 1664, "input": "move", "value": Vector2(0, -1)},
				{"from": 1353, "to": 1354, "input": "b"},                              # blink through the wall of bullets
				{"from": 1408, "to": 1409, "input": "b"},                              # and the next one
			]
		5:
			return [
				{"from": 5, "to": 58, "input": "move", "value": Vector2(0, -1)},        # to the trench edge
				{"from": 80, "to": 85, "input": "fire", "value": Vector3(1.44, 9.23, -178.0)}, {"from": 125, "to": 126, "input": "x"},   # pin plank 1, pull: it falls
				{"from": 140, "to": 156, "input": "move", "value": Vector2(1, 0)},       # over to the plank's lane
				{"from": 235, "to": 285, "input": "jump"},
				{"from": 235, "to": 300, "input": "move", "value": Vector2(0, -1)},
				{"from": 340, "to": 345, "input": "fire", "value": Vector3(1.07, 9.22, -183.5)}, {"from": 385, "to": 386, "input": "x"},   # plank 2
				{"from": 500, "to": 545, "input": "jump"},
				{"from": 490, "to": 562, "input": "move", "value": Vector2(0, -1)},
				{"from": 580, "to": 585, "input": "fire", "value": Vector3(1.07, 10.02, -189.0)}, {"from": 625, "to": 626, "input": "x"},   # plank 3
				{"from": 745, "to": 790, "input": "jump"},
				{"from": 735, "to": 815, "input": "move", "value": Vector2(0, -1)},
				{"from": 850, "to": 895, "input": "jump"},
				{"from": 840, "to": 1300, "input": "move", "value": Vector2(0, -1)},
			]
		6:  # notch: drop off the last thimble's lip onto the ledge beside it
			return [{"from": 5, "to": 90, "input": "move", "value": Vector2(1, 0)}]
		7:  # nook: cut the small dotted outline on the side wall, walk in
			return [
				{"from": 10, "to": 11, "input": "x"},
				{"from": 285, "to": 345, "input": "move", "value": Vector2(-1, 0)},
			]
		8:  # skyline: roll off the finish platform's right edge onto the jelly pad
			return [
				{"from": 5, "to": 600, "input": "curl"},
				{"from": 5, "to": 112, "input": "move", "value": Vector2(1, 0)},
			]
	return []



const STAGE_NAMES := ["S1", "S2", "S3", "S4", "S5", "S6", "T1 notch", "T2 nook", "T3 skyline"]


func _start_autotest(args: PackedStringArray) -> void:
	_autotest = true
	_trace = "--trace" in args
	var oi := args.find("--only")
	if oi >= 0 and oi + 1 < args.size():
		_only = int(args[oi + 1]) - 1
	player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
	_sec_i = -1


## Teleports Knit to a stage's starting place and starts its scripted inputs. Stages 0-5 are the sections (from
## their spawn); 6-8 are the three token routes.
func _begin_stage(i: int) -> void:
	_sec_i = i
	_sec_t0 = _tick
	_sec_deaths = 0
	var sec: int = i if i < 6 else [0, 3, 5][i - 6]
	enter_section(sec, true)
	_player_pins.clear()  # a clean world: no pins, crates or planks left over from the stage before
	for n in get_tree().get_nodes_in_group("resettable"):
		n.call("reset")
	for d in _droppables:
		d.add_to_group("soft")
	player.respawn(sections[sec]["spawn"], 0)
	match i:
		6:
			player.global_position = Vector3(1.0, 5.05, -21.5)
		7:
			player.global_position = Vector3(-2.5, 5.45, -114.0)
			player.set("facing", Vector3.LEFT)
		8:
			player.global_position = Vector3(0.0, 5.45, -197.0)
	rig.yaw = 0.0
	rig.snap_to_target()
	player.deaths = 0
	get_tree().call_group("emitter", "reset")  # the turret's clock restarts with the stage
	var steps := _solve_steps(i)
	player.input_source = ScriptedInputSource.new(steps)
	_sec_limit = 300
	for st in steps:
		_sec_limit = maxi(_sec_limit, int(st["to"]) + 240)
	print("%s loaded: %s" % [STAGE_NAMES[i], sections[sec]["title"]])
	if i == 1:
		print("S2 beam soft ok: %s" % [get_tree().get_nodes_in_group("soft").size() > 0])
	if i == 3:
		print("S4 paper walls ok: %d" % get_tree().get_nodes_in_group("paper_wall").size())


func _autotest_tick() -> void:
	_tick += 1
	if _trace and _tick % (2 if "--fine" in OS.get_cmdline_user_args() else 10) == 0:
		var p := player.global_position
		print("[t=%d] pos=(%.2f, %.2f, %.2f) v=(%.1f, %.1f, %.1f) %s floor=%s" % [_tick - _sec_t0, p.x, p.y, p.z,
			player.velocity.x, player.velocity.y, player.velocity.z, "FOOT" if player.form == Player.Form.FOOT else "BALL", player.is_on_floor()])
	if _tick < 5:
		return
	if _sec_i == STAGE_NAMES.size():
		autotest_done()
		return
	if _sec_i < 0:
		_begin_stage(maxi(_only, 0))
		return
	var t := _tick - _sec_t0
	var name: String = STAGE_NAMES[_sec_i]
	if _sec_i < 6:
		var reached := finished if _sec_i == 5 else current == _sec_i + 1
		var high_enough: bool = _sec_i == 5 or player.global_position.y > sections[_sec_i + 1]["spawn"].origin.y - 1.0
		if reached and player.is_on_floor() and high_enough:  # the next section's start, and standing on it
			check(true, "S%d solved t=%d" % [_sec_i + 1, t])
			_next_stage()
			return
	else:
		var tok: Node = token_nodes[_sec_i - 6]
		if tok.get("held") or tok.get("banked"):
			check(true, "%s reachable t=%d" % [name, t])
			_next_stage()
			return
	if _sec_deaths > 0 or t > _sec_limit:
		check(false, "%s solved (t=%d at %s deaths=%d)" % [name, t, player.global_position, _sec_deaths])
		_next_stage()


func _next_stage() -> void:
	if _only >= 0:
		_sec_i = STAGE_NAMES.size()
		return
	if _sec_i == 5 and _only < 0:  # the board-clear card must be up
		check(_card_layer != null, "board-clear card shown")
	if _sec_i + 1 == STAGE_NAMES.size():
		_sec_i = STAGE_NAMES.size()
		return
	_begin_stage(_sec_i + 1)
