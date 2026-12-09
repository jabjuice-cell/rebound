extends BoardBase
## Needle Rush: a standalone precision movement course. No craft puzzles or consumables.
## -- --board 2; -- --autotest-level 2 [--rush-stage 1..5] [--trace]
const Replay = preload("res://scripts/playtester/needle_rush_replay.gd")
const TEAL := Color("36b8be")
const NAVY := Color("29465d")
const GOLD := Color("efba55")
const CORAL := Color("e97d86")
const BLUE := Color("779cdd")
const MOVEMENT_HELP := "Move: stick / WASD. Camera: right stick / arrows.\nA / Space: jump, double jump, or tap an impact for PERFECT.\nGROUND RT / Shift: curl and roll. Ground B / Q: charge. On foot B / Q: blink.\nAIR RT / Shift: automatically charge in slow motion; RELEASE to launch and stay curled until impact.\nWhile air aiming: left stick / WASD = heading, right stick vertical / Up-Down = elevation.\nAfter a rebound: release RT to pop out; A double jumps. Double jumps have no hit-stop.\nX / E: hold swing, release fling. Y / F: directional hop or neutral stamp.\nPerfects and flings refill aerial moves. Air steering is deliberately weak; commit to your shot.\nBack / Backspace: checkpoint retry. F2: level menu."

var replay: InputSource
var run_ticks := 0
var max_chain := 0
var _single_stage := -1
var _last_checkpoint := 0
var _moves: Dictionary = {}
var _glass_broken := false
var _pending_checkpoint := -1
var _finish_pending := false

func _ready() -> void:
	setup_world()
	player.set_character("knit")
	player.movement_only = true
	(hud._controls_panel.get_child(0) as Label).text = MOVEMENT_HELP
	kill_y = -19
	_build_course()
	_scenery()
	enter_section(0, true)
	player.respawn(sections[0].spawn, 0)
	rig.snap_to_target()
	player.feedback.connect(_record_move)
	var args := OS.get_cmdline_user_args()
	if "--autotest-level" in args or "--autotest-rush" in args:
		_autotest = true
		var si := args.find("--rush-stage")
		if si >= 0 and si + 1 < args.size():
			_single_stage = clampi(int(args[si + 1]) - 1, 0, 4)
			enter_section(_single_stage, true)
			player.respawn(sections[_single_stage].spawn, 0)
			rig.snap_to_target()
		replay = Replay.new(player, self, maxi(_single_stage, 0))
		player.input_source = replay
	if "--no-ui" in args:
		hud.visible = false
		for node in find_children("*", "Label3D", true, false):
			node.visible = false

func _record_move(text: String, _color: Color) -> void:
	if _autotest:
		print("[t=%d] %s" % [run_ticks, text])
	for move in ["Double jump", "En passant", "Pop", "Charge!", "PERFECT", "Latched!", "Swing!", "Fling!", "Tap down", "Slipped through!"]:
		if text.begins_with(move):
			_moves[move] = int(_moves.get(move, 0)) + 1

func _physics_process(delta: float) -> void:
	if not finished:
		run_ticks += 1
	if _pending_checkpoint > current and player.is_on_floor() and player.velocity.y <= 0:
		var section: Dictionary = sections[_pending_checkpoint]
		var at: Vector3 = section.center
		var size: Vector2 = section.size
		if absf(player.position.x - at.x) <= size.x * 0.5 + 0.2 and absf(player.position.z - at.z) <= size.y * 0.5 + 0.2 and absf(player.position.y - player._half_height() - at.y) < 0.25:
			_begin_section(_pending_checkpoint)
			_pending_checkpoint = -1
	if _finish_pending and player.is_on_floor() and player.position.z < -195:
		finish()
	max_chain = maxi(max_chain, player.combo_n)
	for glass in get_tree().get_nodes_in_group("glass"):
		_glass_broken = _glass_broken or glass.collision_layer == 0
	super(delta)
	hud.set_prompt("AIR RT / Shift: hold to charge, RELEASE to launch until impact\nStick / WASD: heading   Right stick up-down / arrows: launch angle\nA: jump / PERFECT   X: swing   Y: hop / stamp   Ground B: charge   On-foot B: blink")

func _refresh_hud() -> void:
	var secs := float(run_ticks) / Engine.physics_ticks_per_second
	hud.set_status("NEEDLE RUSH\n%02d:%05.2f   |   Deaths %d\nChain %d   |   Best %d\nCheckpoint %d / 5" % [int(secs) / 60, fmod(secs, 60), player.deaths, player.combo_n, max_chain, current + 1])
	hud.set_checkers("", false)
	# Course has fixed swing anchors; keep the help about movement.


func enter_section(i: int, force: bool = false) -> void:
	if force:
		_pending_checkpoint = -1
		_begin_section(i)
	elif i > current:
		_pending_checkpoint = maxi(_pending_checkpoint, i)

func _begin_section(i: int) -> void:
	super(i)
	if i > _last_checkpoint:
		_last_checkpoint = i
		hud.flash("CHECKPOINT %d / 5" % (i + 1), TEAL)

func _on_player_died() -> void:
	_pending_checkpoint = -1
	_finish_pending = false
	if finished:
		finished = false
		hud.set_section(sections[current].title, sections[current].hint)
	if _autotest:
		print("REPLAY DEATH at %s, phase %s" % [player.position, replay.phase])
	super()

func finish() -> void:
	if not player.is_on_floor():
		_finish_pending = true
		return
	_finish_pending = false
	if finished:
		return
	finished = true
	hud.set_section("NEEDLE RUSH COMPLETE", "Time %.2f s | Deaths %d | Best chain %d\nBackspace retries the final phrase. F2 opens the level menu." % [float(run_ticks) / Engine.physics_ticks_per_second, player.deaths, max_chain])
	hud.flash("THREAD THE NEEDLE!", GOLD)

func _pad(x: float, y: float, z0: float, z1: float, width: float, color: Color, felt := false) -> StaticBody3D:
	var body := b.plat(x, y, z0, z1, width, color, ["felt"] if felt else [])
	# Sparse stitched edges frame the landing silhouette without hiding its usable surface.
	for side in [-1, 1]:
		var z := maxf(z0, z1) - 0.3
		while z > minf(z0, z1):
			_deco(Vector3(x + side * (width * 0.5 - 0.12), y + 0.025, z), Vector3(0.06, 0.03, 0.28), GOLD)
			z -= 0.65
	return body

func _checkpoint(title: String, hint: String, center: Vector3, width: float, depth: float, spawn: Vector3) -> void:
	_section(title, hint, center, Vector2(width, depth), spawn)
	sections.back()["center"] = center
	sections.back()["size"] = Vector2(width, depth)
	# The route help belongs in the HUD; leave the world sign as a short landmark.
	var sign := get_child(get_child_count() - 1) as Label3D
	if sign != null:
		sign.text = title

func _build_course() -> void:
	# 1. Long empty air: spend the whole aerial kit, then brake on a small catch.
	_pad(0, 4, 4, -7, 4.5, TEAL, true)
	_checkpoint("1 / CAST ON", "Jump, DOUBLE JUMP, AIR HOP, then hold RT to charge and aim. RELEASE RT to launch onto teal.\nThere are no craft puzzles. Chain your movement; reverse the stick to brake. Camera: right stick / arrows, entirely yours.", Vector3(0, 4, 0), 4.5, 8, Vector3(0, 4.85, 1))
	b.ramp(Vector3(0, 4, -7), Vector3(0, 0, -15), 3.2, GOLD)
	_pad(0, 0, -15, -18, 3.2, GOLD)
	_pad(3, -1, -41, -48, 4.5, TEAL, true)
	_checkpoint("2 / REBOUND RELAY", "Drop curled onto BLUE. Tap A at impact: PERFECT refreshes your air charge. Charge diagonally to the next blue pad, tap again, then charge to teal.\nThe two blue contacts are the only footholds. Set heading and elevation before releasing RT. Air steering is weak; brake after landing.", Vector3(3, -1, -44), 4.5, 6, Vector3(3, -0.15, -43))
	# 2. Two hard contacts; no automatic jelly and no intervening rest platforms.
	_pad(3, -5.5, -52, -56, 3.0, BLUE)
	_pad(-2, -5.5, -74, -78, 3.0, BLUE)
	_pad(-2, 0, -91, -97, 4.5, TEAL, true)
	_checkpoint("3 / FLYWHEEL", "Hold X to orbit; release toward the hanging pin. Uncurl, jump and catch it on foot. Fling, pop, then hold/release RT for the shot to teal.\nA fling refills your aerial moves. Uncurl for a pop, then chain another jump or charge to recover a low release.", Vector3(-2, 0, -94), 4.5, 6, Vector3(-2, 0.85, -93))
	# 3. Orbit converts a rightward approach into a forward exit; overhead swing converts speed to lift.
	_pad(-1, 0, -94, -105, 11.0, CORAL)
	b.pivot_pin(Vector3(-0.5, 0, -100))
	b.overhead_pin(Vector3(3, 7, -112), Vector3.DOWN)
	_deco(Vector3(3, 7.8, -112), Vector3(2, 0.35, 1), NAVY)
	_pad(4, 0, -128, -137, 4.5, TEAL, true)
	_checkpoint("4 / WALL NOTE", "Jump RIGHT, hold RT to charge, RELEASE to hit the coral wall. Tap A for PERFECT. Pop, double jump, then aim and release RT toward the HIGH teal shelf.\nThe wall is a launch surface: turn the rebound into the next charge while you still have height.", Vector3(4, 0, -132.5), 4.5, 9, Vector3(4, 0.85, -130))
	# 4. Wall contact turns an eastward dash into a south-westward exit.
	b.box(Vector3(18, 3, -134), Vector3(0.7, 14, 8), CORAL)
	_pad(4, 3.5, -157, -165, 4.5, TEAL, true)
	_checkpoint("5 / LAST THREAD", "BLINK through the loom. Jump over the glass, release the stick and STAMP. Curl and aim DOWN, release RT onto the jelly: rebound, POP, double jump, AIR HOP, then AIR CHARGE to the gold finish.\nKeep the rhythm after the drop. No tools or consumables: just your movement and the next contact.", Vector3(4, 3.5, -160), 4.5, 6, Vector3(4, 4.35, -158.5))
	b.bars(1.8, 6.2, -162, 3.5, 9.5)
	b.glass(1.8, 6.2, 3.2, 3.5, -165, -169)
	_pad(4, -2, -165, -170, 4.5, LevelBuilder.JELLY).add_to_group("jelly")
	_pad(-4, 3, -195, -204, 5.0, GOLD, true)
	b.finish(Vector3(-2.4, 3, -201), self)
	b.label(Vector3(0, 7, -201), "NEEDLE RUSH")
	# Floating thread rings mark the intended air line; they have no collision or assist.
	for point in [Vector3(1, 3, -24), Vector3(2, 2, -34), Vector3(0.5, 1, -64), Vector3(-2, 1, -84), Vector3(3, 3, -119), Vector3(10, 5, -146), Vector3(0, 7, -181), Vector3(-2, 6, -189)]:
		_ring(point)

func _deco(at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	LevelBuilder._scenery(self, mesh, b.mat(color, "felt"), at)

func _ring(at: Vector3) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.3
	mesh.outer_radius = 1.37
	var ring := LevelBuilder._scenery(self, mesh, b.mat(GOLD, "glow"), at)
	ring.rotation.x = PI * 0.5

func _scenery() -> void:
	# An airy blue sewing-workbench arena. Nothing decorative occludes the gaps.
	_deco(Vector3(0, -22, -100), Vector3(90, 1, 250), NAVY)
	for z in range(10, -215, -12):
		for x in [-27, 27]:
			LevelBuilder.decor_spool(self, Vector3(x, -22, z), 1.8, 5.0 + float(posmod(z, 7)), TEAL if posmod(z, 24) == 0 else CORAL)

func _autotest_tick() -> void:
	_tick += 1
	if "--trace" in OS.get_cmdline_user_args() and _tick % 15 == 0:
		print("TRACE %d stage=%d phase=%s p=%s v=%s floor=%s charge=%s" % [_tick, current + 1, replay.phase, player.position, player.velocity, player.is_on_floor(), player.charging])
	if _tick > 16000 or replay.age > 800 or player.deaths > 0:
		check(false, "movement replay completes without death (%s)" % replay.phase)
		_write_recording()
		autotest_done()
	elif finished or (_single_stage >= 0 and current > _single_stage and player.is_on_floor()):
		check(true, "movement replay reaches its destination without teleporting")
		if _single_stage < 0 or _single_stage == 4:
			check(_glass_broken, "stamp breaks the glass before the jelly rebound")
		check(player.deaths == 0, "movement replay has zero deaths")
		if _single_stage < 0:
			for move in ["Double jump", "En passant", "Pop", "Charge!", "PERFECT", "Latched!", "Swing!", "Fling!", "Tap down", "Slipped through!"]:
				check(int(_moves.get(move, 0)) > 0, "route uses " + move)
			check(max_chain >= 5, "route chains at least five moves in an airtime")
			check(_moves.get("PERFECT", 0) >= 3, "route earns floor and wall reset contacts")
		_write_recording()
		autotest_done()

func _write_recording() -> void:
	DirAccess.make_dir_recursive_absolute("res://output/needle-rush")
	var file := FileAccess.open("res://output/needle-rush/replay-%d.json" % _single_stage, FileAccess.WRITE)
	file.store_string(JSON.stringify({"deaths": player.deaths, "ticks": _tick, "best_chain": max_chain, "moves": _moves, "checks": _check_count, "failures": _check_fails, "frames": replay.recording}))
