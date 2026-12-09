class_name BoardBase
extends Node3D
## Shared machinery for hand-built levels (the Move Lab and the boards): world setup, sections and the section
## spawn/respawn, tokens, Knit's pin / tape / button callbacks, and the board scene list.
## Subclasses build their geometry, override _refresh_hud / _autotest_tick, and may override _respawn.

const BOARDS := {3: "res://scenes/levels/board_03_trio_relay.tscn", 2: "res://scenes/levels/board_02_needle_rush.tscn", 1: "res://scenes/levels/board_01_sewing_box.tscn", 60: "res://scenes/levels/level_60_cotton_reel_run.tscn", 10: "res://scenes/levels/level_10_the_open_book.tscn", 11: "res://scenes/levels/level_11_crane_peaks.tscn", 12: "res://scenes/levels/level_12_paper_plane_harbour.tscn", 13: "res://scenes/levels/level_13_confetti_canyon.tscn", 14: "res://scenes/levels/level_14_letter_post_cliffs.tscn", 15: "res://scenes/levels/level_15_the_great_pop_up_castle.tscn", 20: "res://scenes/levels/level_20_ribbon_lagoon.tscn", 21: "res://scenes/levels/level_21_coral_towers.tscn", 22: "res://scenes/levels/level_22_sequin_shallows.tscn", 23: "res://scenes/levels/level_23_the_sunken_jewellery_box.tscn", 24: "res://scenes/levels/level_24_kelp_thread_forest.tscn", 25: "res://scenes/levels/level_25_the_pearl_throne.tscn", 30: "res://scenes/levels/level_30_patchwork_square.tscn", 31: "res://scenes/levels/level_31_rooftop_row.tscn", 32: "res://scenes/levels/level_32_the_night_market.tscn", 33: "res://scenes/levels/level_33_washing_line_lane.tscn", 34: "res://scenes/levels/level_34_moon_canal.tscn", 35: "res://scenes/levels/level_35_festival_of_lanterns.tscn", 40: "res://scenes/levels/level_40_mitten_village.tscn", 41: "res://scenes/levels/level_41_pom_pom_slopes.tscn", 42: "res://scenes/levels/level_42_icicle_loom.tscn", 43: "res://scenes/levels/level_43_scarf_railway.tscn", 44: "res://scenes/levels/level_44_aurora_cardigan.tscn", 45: "res://scenes/levels/level_45_the_knitted_yeti.tscn", 50: "res://scenes/levels/level_50_the_palette.tscn", 51: "res://scenes/levels/level_51_tube_falls.tscn", 52: "res://scenes/levels/level_52_brush_forest.tscn", 53: "res://scenes/levels/level_53_washout_islands.tscn", 54: "res://scenes/levels/level_54_chalk_quarry.tscn", 55: "res://scenes/levels/level_55_the_unfinished_masterpiece.tscn", 26: "res://scenes/levels/level_26_the_chime_current.tscn", 27: "res://scenes/levels/level_27_compass_crossing.tscn"}
const MOVE_LAB := "res://scenes/levels/tl00_move_lab.tscn"
const LEVEL_NAMES := {3: "Trio Relay - character combo test", 2: "Needle Rush - Knit movement challenge", 0: "Move Lab", 1: "Board 1: The Sewing Box", 60: "Cotton Reel Run", 10: "The Open Book", 11: "Crane Peaks", 12: "Paper Plane Harbour", 13: "Confetti Canyon", 14: "Letter Post Cliffs", 15: "The Great Pop-Up Castle", 20: "Ribbon Lagoon", 21: "Coral Towers", 22: "Sequin Shallows", 23: "The Sunken Jewellery Box", 24: "Kelp Thread Forest", 25: "The Pearl Throne", 30: "Patchwork Square", 31: "Rooftop Row", 32: "The Night Market", 33: "Washing Line Lane", 34: "Moon Canal", 35: "Festival of Lanterns", 40: "Mitten Village", 41: "Pom-Pom Slopes", 42: "Icicle Loom", 43: "Scarf Railway", 44: "Aurora Cardigan", 45: "The Knitted Yeti", 50: "The Palette", 51: "Tube Falls", 52: "Brush Forest", 53: "Washout Islands", 54: "Chalk Quarry", 55: "The Unfinished Masterpiece", 26: "The Chime Current", 27: "Compass Crossing"}

static var carried_character: String = ""  # set by the debug menu, so a level change keeps the character
static var _menu_done: bool = false  # the opening choice shows once per run (not again after changing level)

var kill_y: float = -22.0
var b: LevelBuilder
var player: Player
var rig: CameraRig
var hud: Hud
var sections: Array = []  # [{title, hint, spawn, char}]
var current: int = 0
var section_stack: int = 0
var tokens_banked: int = 0
var tokens_pending: Array = []
var start_ms: int = 0
var finished: bool = false

var _autotest: bool = false
var _tick: int = 0
var _check_fails: Array[String] = []
var _check_count: int = 0
var _seen: Array[String] = []  # autotests: every feedback pop so far
var _player_pins: Array = []  # [{node, time}]


## Which board `--board N`, `--autotest-level N` (or `--autotest-board`, Board 1) asks for; 0 = none.
static func board_arg(args: PackedStringArray) -> int:
	if "--autotest-board" in args:
		return 1
	var i := args.find("--autotest-level")
	if i < 0:
		i = args.find("--board")
	if i >= 0 and i + 1 < args.size() and BOARDS.has(int(args[i + 1])):
		return int(args[i + 1])
	return 0


## 0 = the Move Lab, otherwise the board number.
func level_id() -> int:
	for n: int in BOARDS:
		if scene_file_path == BOARDS[n]:
			return n
	return 0


func load_board(n: int) -> void:
	_menu_done = true
	get_tree().change_scene_to_file.call_deferred(BOARDS[n])


func load_move_lab() -> void:
	_menu_done = true
	get_tree().change_scene_to_file.call_deferred(MOVE_LAB)


func setup_world() -> void:
	add_to_group("level")
	b = LevelBuilder.new(self)
	b.environment()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	var cargs := OS.get_cmdline_user_args()
	var ci := cargs.find("--character")  # `-- --character yeoyo`
	if carried_character != "":
		player.set_character(carried_character)
	elif ci >= 0 and ci + 1 < cargs.size():
		player.set_character(cargs[ci + 1])
	rig = CameraRig.new()
	add_child(rig)
	rig.target = player
	hud = Hud.new()
	add_child(hud)
	if OS.is_debug_build():
		var debug_menu := DebugMenu.new(self)
		add_child(debug_menu)
		if "--autotest-debug" in cargs:
			debug_menu.autotest.call_deferred()
	player.died.connect(_on_player_died)
	player.feedback.connect(hud.flash)
	player.feedback.connect(func(text: String, _c: Color) -> void:
		if _autotest:
			_seen.append(text))


func _physics_process(_delta: float) -> void:
	if player.global_position.y < kill_y:
		player.die()
	_refresh_hud()
	hud.set_prompt(Hud.prompt_for(player))
	if _autotest:
		_autotest_tick()


func _refresh_hud() -> void:
	pass


func _autotest_tick() -> void:
	pass


## Autotest assertion: prints CHECK OK / CHECK FAIL and remembers failures for the exit code.
func check(ok: bool, what: String) -> bool:
	_check_count += 1
	print("CHECK %s: %s" % ["OK" if ok else "FAIL", what])
	if not ok:
		_check_fails.append(what)
	return ok


## True if any feedback pop so far started with `prefix`.
func seen(prefix: String) -> bool:
	for t in _seen:
		if t.begins_with(prefix):
			return true
	return false


## Ends an autotest: prints the summary and quits with exit code 1 if any check failed.
func autotest_done() -> void:
	print("AUTOTEST DONE deaths=%d checks=%d failed=%d" % [player.deaths, _check_count, _check_fails.size()])
	for f in _check_fails:
		print("  FAILED: " + f)
	get_tree().quit(1 if not _check_fails.is_empty() else 0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()


# ---------------------------------------------------------------- sections & death

func _section(title: String, hint: String, pad_center_top: Vector3, pad_size: Vector2, spawn: Vector3, char_id: String = "pins") -> void:
	var i := sections.size()
	sections.append({"title": title, "hint": hint, "spawn": Transform3D(Basis.IDENTITY, spawn), "char": char_id})
	b.section_trigger(i, pad_center_top + Vector3(0, 2.0, 0), Vector3(pad_size.x, 4.0, pad_size.y), self)
	# the world sign stays short (title + the one thing to do) and off to the side of the route;
	# the full explanation lives in the HUD behind Help
	b.signpost(pad_center_top + Vector3(-pad_size.x * 0.5 - 3.0, 2.6, 0), title + "\n" + hint.get_slice("\n", 0))


func enter_section(i: int, force: bool = false) -> void:
	if i <= current and not force:
		return
	_begin_section(i)


func _begin_section(i: int) -> void:
	current = i
	player.select_tool(sections[i]["char"])  # each section hands you the right tool (if it's unlocked)
	section_stack = player.checker_stack
	for t in tokens_pending:
		t.banked = true
		tokens_banked += 1
	if not tokens_pending.is_empty():
		hud.flash("Token banked!", LevelBuilder.GOLD)
	tokens_pending.clear()
	hud.set_section(sections[i]["title"], sections[i]["hint"])


func _on_player_died() -> void:
	tokens_pending.clear()
	_player_pins.clear()
	for n in get_tree().get_nodes_in_group("resettable"):
		n.call("reset")
	_respawn()
	rig.snap_to_target()


func _respawn() -> void:
	player.respawn(sections[current]["spawn"], section_stack)


func token_collected(t: Node) -> void:
	tokens_pending.append(t)
	hud.flash("Token! (banked at the next section)", LevelBuilder.GOLD)


func place_checker(center: Vector3) -> void:
	if _autotest:
		print("[t=%d] place checker at %s" % [_tick, center])
	var best: Node3D = null
	for c in get_tree().get_nodes_in_group("placed_checker"):
		var cn := c as Node3D
		if cn.is_queued_for_deletion():
			continue
		var d := Vector2(cn.global_position.x - center.x, cn.global_position.z - center.z).length()
		var above := center.y - cn.global_position.y
		if d < 1.1 and above > -0.5 and above < 3.0:  # dropping above a checker stacks onto it
			if best == null or cn.global_position.y > best.global_position.y:
				best = cn
	if best != null:
		b.placed_checker(best.global_position + Vector3(0, 0.3, 0), true)
	else:
		b.placed_checker(center, false)


func toss_checker(pos: Vector3, vel: Vector3) -> void:
	if _autotest:
		print("[t=%d] toss from %s vel %s" % [_tick, pos, vel])
	b.tossed_checker(pos, vel, self)


# ---------------------------------------------------------------- Knit's pins and tape

func fire_pin(origin: Vector3, vel: Vector3) -> void:
	b.thrown_pin(origin, vel, self)


func pin_stuck(pos: Vector3, normal: Vector3, collider: Node) -> void:
	var pin := b.player_pin(pos, normal)
	pin.set_meta("stuck_in", collider)
	if collider.has_method("pin_down"):
		collider.call("pin_down")
		hud.flash("Pinned down!", player.yarn_col)
	var now := Time.get_ticks_msec() / 1000.0
	var pins_cfg: Dictionary = Rules.physics.get("pins", {})
	# stitch: two pins fired close together are joined by a taut strand of yarn
	if not _player_pins.is_empty():
		var prev: Dictionary = _player_pins.back()
		var pn: Node3D = prev["node"]
		if is_instance_valid(pn) and not pn.is_queued_for_deletion() and now - float(prev["time"]) < float(pins_cfg.get("stitch_window", 10.0)) \
				and pn.global_position.distance_to(pin.global_position) < float(pins_cfg.get("stitch_range", 16.0)):
			var rope := b.tightrope(pn.global_position, pin.global_position, player.yarn_col)
			pin.set_meta("rope", rope)
			hud.flash("Stitched! A tightrope", player.yarn_col)
	_player_pins.append({"node": pin, "time": now})
	if _player_pins.size() > 6:
		var old: Dictionary = _player_pins.pop_front()
		_remove_pin(old["node"])
	if _autotest:
		print("[t=%d] pin stuck in %s" % [_tick, collider.name])


func pin_bounced(_pos: Vector3) -> void:
	hud.flash("Tink! Pins only stick in cork, felt and paper", Color(0.85, 0.85, 0.85))


func pull_pin(node: Node3D, from: Vector3) -> void:
	var held: Object = node.get_meta("stuck_in", null)
	if is_instance_valid(held):
		if held.has_method("pull_toward"):
			held.call("pull_toward", from)
			hud.flash("Heave!", player.yarn_col)
		if held.has_method("drop"):
			held.call("drop")
			hud.flash("It falls!", player.yarn_col)
			if _autotest:
				print("[t=%d] pulled the pin out of the droppable panel" % _tick)
	for i in _player_pins.size():
		if _player_pins[i]["node"] == node:
			_player_pins.remove_at(i)
			break
	_remove_pin(node)
	player.give_pin()
	hud.flash("Pin pulled back", player.yarn_col)


## The pin was left out of reach too long: it goes back to Knit's hand.
func lose_pin(node: Node3D) -> void:
	for i in _player_pins.size():
		if _player_pins[i]["node"] == node:
			_player_pins.remove_at(i)
			break
	_remove_pin(node)
	hud.flash("Pin back in hand", player.yarn_col)


func _remove_pin(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node.has_meta("rope") and is_instance_valid(node.get_meta("rope")):
		(node.get_meta("rope") as Node).queue_free()
	for p in _player_pins:  # the next pin's rope may hang from this one
		var other: Node = p["node"]
		if is_instance_valid(other) and other.has_meta("rope"):
			var r: Node3D = other.get_meta("rope")
			if is_instance_valid(r) and r.global_position.distance_to((node as Node3D).global_position) < 20.0 and _player_pins.find(p) == 0:
				r.queue_free()
	node.queue_free()


func build_tape(points: Array) -> void:
	b.tape_strip(points)
