extends BoardBase
## TL-00 Move Lab: a hand-built, deliberately tricky test level that teaches every decided move.
## Each section has a sign in the world and the same explanation in the HUD.
## Walk BACKWARDS off the start pad to reach the practice arena (every move unlocked, infinite checkers).
## Headless checks: `-- --autotest`, `-- --autotest-pieces`, `-- --autotest-bullets`.

const C_CARD := Color(0.92, 0.78, 0.55)
const C_PAD := Color(0.55, 0.85, 1.0)
const C_BLUE := Color(0.35, 0.62, 0.98)
const C_YEL := Color(1.0, 0.8, 0.25)
const C_GRN := Color(0.42, 0.82, 0.45)
const C_ORG := Color(1.0, 0.56, 0.26)
const C_PUR := Color(0.64, 0.48, 0.95)
const C_IVORY := Color(0.96, 0.94, 0.88)
const C_WALL := Color(0.78, 0.7, 0.92)
const C_ARENA := Color(0.86, 0.9, 0.96)
const C_LANE := Color(0.55, 0.12, 0.16)

const ARENA_TITLE := "PRACTICE ARENA"
const ARENA_HINT := "Every move is unlocked and buttons are infinite. The SEWING BOX door is by the entrance.\n" \
	+ "Stations: glass to break with a PERFECT landing (left), a wall-rebound CHIMNEY (back left), BLINK fences and a check zone (centre),\n" \
	+ "JELLY trampolines to high ledges (centre back), a slope + kicker for ROLL / POP / CHARGE LAUNCH (right),\n" \
	+ "a high ledge for CHECKER stacks (right), two ROOK TURRETS for bullet-hell blink practice (back),\n" \
	+ "PIVOT PINS for Knit's swing (right middle) and two pedestals by the entrance to switch between KNIT and TAW.\n" \
	+ "Walk back onto the start pad to return to the course. Die and you respawn in the arena."

var in_arena: bool = false
var _menu_open: bool = false
var arena_spawn := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.85, 10.5))
var _pieces_before_arena: Array[String] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var board := BoardBase.board_arg(args)
	if board > 0 and not _menu_done:  # `-- --board 1` / `-- --autotest-board`: straight into the board
		set_physics_process(false)
		load_board(board)
		return
	setup_world()
	_build()
	_build_arena()
	_build_craft_yard()
	_build_scenery()
	enter_section(0, true)
	player.respawn(sections[0]["spawn"], 0)
	rig.snap_to_target()
	start_ms = Time.get_ticks_msec()
	if "--no-ui" in args:  # clean captures: no HUD, no signs
		hud.visible = false
		for n in find_children("*", "Label3D", true, false):
			(n as Label3D).visible = false
	if "--autotest" in args:
		_start_autotest()
	elif "--autotest-pieces" in args:
		_start_autotest_pieces()
	elif "--autotest-bullets" in args:
		_start_autotest_bullets()
	elif "--autotest-runner" in args:
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(-18.5, 8.9, 22.8)
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 1000, "input": "ball"},
			{"from": 5, "to": 120, "input": "move", "value": Vector2(0, 1)},  # nudge into the trough
		])
	elif "--autotest-yarn" in args:
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(8.0, 0.85, 18.0)  # 3 m in front of a pin
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 700, "input": "ball"},
			{"from": 10, "to": 50, "input": "move", "value": Vector2(1, 0)},  # roll sideways past the pin
			{"from": 50, "to": 230, "input": "x"},                             # latch, spin up, release = fling
			{"from": 400, "to": 460, "input": "b"},                            # charge (the yarn points the way)
		])
	elif "--autotest-facing" in args:  # run toward, away, right, left of the camera; log where Knit faces
		_autotest = true
		player.input_source = ScriptedInputSource.new([
			{"from": 30, "to": 150, "input": "move", "value": Vector2(0, 1)},   # toward the camera
			{"from": 180, "to": 300, "input": "move", "value": Vector2(1, 0)},  # right
			{"from": 330, "to": 450, "input": "move", "value": Vector2(0, -1)}, # away
			{"from": 480, "to": 600, "input": "move", "value": Vector2(-1, 0)}, # left
		])
	elif "--autotest-fall" in args:  # walk off the side of the start pad, die, respawn, then walk forward: Knit must face away
		_autotest = true
		player.input_source = ScriptedInputSource.new([
			{"from": 20, "to": 120, "input": "move", "value": Vector2(1, 0)},
			{"from": 20, "to": 200, "input": "ball"},
			{"from": 600, "to": 700, "input": "move", "value": Vector2(0, -1)},
		])
	elif "--autotest-pawn" in args:  # Y in the air: side-hop right (En Passant), then a Tap Down stamp
		_autotest = true
		player.stamp_landed.connect(func(hits: int) -> void:
			print("pawn stamp landed t=%d hits=%d y=%.2f" % [_tick, hits, player.global_position.y]))
		player.input_source = ScriptedInputSource.new([
			{"from": 20, "to": 50, "input": "jump"},
			{"from": 44, "to": 48, "input": "move", "value": Vector2(1, 0)},
			{"from": 45, "to": 46, "input": "y"},
			{"from": 200, "to": 240, "input": "jump"},
			{"from": 240, "to": 241, "input": "y"},
		])
	elif "--autotest-aim" in args:  # a ball dash into a wall (RB toggles the ball; Knit's pin aim became the needle, see --autotest-knit)
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(-12.0, 0.85, 59.0)
		rig.yaw = PI * 0.5
		player.input_source = ScriptedInputSource.new([
			{"from": 309, "to": 310, "input": "curl_toggle"},
			{"from": 320, "to": 420, "input": "b"},
			{"from": 320, "to": 425, "input": "move", "value": Vector2(1, 0)},
		])
	elif "--autotest-gaps" in args:  # a FULL charge over each charge gap must end up on its landing pad
		_autotest = true
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 890, "input": "ball"},
			{"from": 10, "to": 110, "input": "b"}, {"from": 10, "to": 112, "input": "move", "value": Vector2(0, -1)},
			{"from": 410, "to": 510, "input": "b"}, {"from": 410, "to": 512, "input": "move", "value": Vector2(0, -1)},
		])
	elif "--autotest-pose" in args:  # stands facing the camera, jumps, curls: for checking the look
		_autotest = true
		player.grant_piece("king")
		player.set("facing", Vector3.BACK)
		(player.get("_visual") as Node3D).rotation.y = 0.0  # face the camera
		player.input_source = ScriptedInputSource.new([
			{"from": 90, "to": 130, "input": "jump"},
			{"from": 158, "to": 162, "input": "move", "value": Vector2(1, 0)},
			{"from": 160, "to": 161, "input": "blink"},                         # Dama only: the ghosting blink
			{"from": 200, "to": 330, "input": "ball"},
			{"from": 230, "to": 300, "input": "move", "value": Vector2(1, 0)},  # aim right...
			{"from": 230, "to": 300, "input": "b"},                             # ...and charge (Knit's yarn follows the arc)
			{"from": 360, "to": 420, "input": "move", "value": Vector2(1, 0)},
		])
	elif "--autotest-taw" in args:  # Taw: always the ball, RT air charge + launch, combo bounce, blink, slam (on a private slab)
		_autotest = true
		_enter_arena()
		b.block(280.0, 320.0, -1.0, 0.0, 280.0, 320.0, Color(0.6, 0.6, 0.7))
		player.set_character("taw")
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		var taw_steps: Array = [
			{"from": 10, "to": 30, "input": "curl"},                      # RT on the ground, then released: still the ball
			{"from": 50, "to": 110, "input": "curl"}, {"from": 70, "to": 72, "input": "jump"},  # RT held, A on the ground: a normal jump
			{"from": 190, "to": 192, "input": "jump"},                     # jump, then a NEW RT press in the air charges
			{"from": 195, "to": 270, "input": "move", "value": Vector2(1, 0)},
			{"from": 205, "to": 260, "input": "curl"},                     # hold = charge, release at 260 = launch
			{"from": 470, "to": 471, "input": "b"},                        # B blinks the ball
			{"from": 545, "to": 565, "input": "b"},                        # B in the air does not charge
			{"from": 600, "to": 601, "input": "x"},                        # X in the air: slam
		]
		for t in range(262, 420, 6):  # tap A all the way down: one lands in the perfect window
			taw_steps.append({"from": t, "to": t + 2, "input": "jump"})
		player.input_source = ScriptedInputSource.new(taw_steps)
	elif "--autotest-character" in args:  # babble voices, barks + subtitles, idle animations for all three characters
		_autotest = true
		player.input_source = ScriptedInputSource.new([])
	elif "--autotest-yeoyo" in args:  # Yeo-Yo (Knit's moves, a yo-yo body and cord): run, jump, curl, roll
		_autotest = true
		b.block(280.0, 320.0, -1.0, 0.0, 280.0, 320.0, Color(0.6, 0.6, 0.7))
		player.set_character("yeoyo")
		player.set("facing", Vector3.BACK)
		(player.get("_visual") as Node3D).rotation.y = 0.0
		player.input_source = ScriptedInputSource.new([
			{"from": 20, "to": 90, "input": "move", "value": Vector2(0, 1)},
			{"from": 110, "to": 150, "input": "jump"},
			{"from": 200, "to": 400, "input": "curl"},
			{"from": 230, "to": 330, "input": "move", "value": Vector2(1, 0)},
			# rolled jump, release RT, stay rolled, A unrolls (foot jump)
			{"from": 440, "to": 460, "input": "curl"}, {"from": 450, "to": 452, "input": "jump"},
			{"from": 610, "to": 612, "input": "jump"},
			# B tap while rolled blinks; B on foot doesn't
			{"from": 710, "to": 760, "input": "curl"}, {"from": 730, "to": 733, "input": "b"},
			{"from": 790, "to": 792, "input": "b"},
			# rolled jump, then RT again in the air hooks the overhead pin
			{"from": 830, "to": 850, "input": "curl"}, {"from": 840, "to": 842, "input": "jump"},
			{"from": 872, "to": 920, "input": "curl"},
			# double jump, then hold A at the top: sleep (hover)
			{"from": 980, "to": 985, "input": "jump"}, {"from": 1000, "to": 1160, "input": "jump"},
			# B while rolled never charges (it blinks)
			{"from": 1210, "to": 1300, "input": "curl"}, {"from": 1230, "to": 1260, "input": "b"},
			# hook the overhead pin, fling, RT again with no pin left: reel boost
			{"from": 1310, "to": 1330, "input": "curl"}, {"from": 1320, "to": 1322, "input": "jump"},
			{"from": 1352, "to": 1400, "input": "curl"}, {"from": 1405, "to": 1440, "input": "curl"},
			# rolled jump, RT in the air near a floor pin: orbit
			{"from": 1510, "to": 1530, "input": "curl"}, {"from": 1520, "to": 1522, "input": "jump"},
			{"from": 1545, "to": 1600, "input": "curl"},
			# 120 ticks of rolling for the wobble replay
			{"from": 1680, "to": 1800, "input": "curl"}, {"from": 1682, "to": 1800, "input": "move", "value": Vector2(1, 0)},
		])
	elif "--autotest-balloons" in args:  # a balloon pack on a private slab: Knit's pin bursts one, Yeo-Yo's Punch scatters + stuns, touch kills, reset restores
		_autotest = true
		_enter_arena()
		b.block(280.0, 320.0, -1.0, 0.0, 280.0, 320.0, Color(0.6, 0.6, 0.7))
		_balloons = b.balloon_pack(Vector3(300.0, 2.6, 300.0), 4, self, 1.2)
		player.global_position = Vector3(300.0, 0.85, 310.0)  # 10 m off: outside the balloons' notice range
		player.velocity = Vector3.ZERO
		player.set("facing", Vector3.FORWARD)
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 15, "input": "fire", "value": (_balloons[0] as Node3D).global_position},
			{"from": 71, "to": 72, "input": "x"},  # Yeo-Yo's Punch
		])
	elif "--autotest-knit" in args:  # Knit's needle: X thrust, RT spear in the air, RT on the ground = unravel (eye wall, guide holes, felt, out of yarn)
		_autotest = true
		_enter_arena()
		b.block(280.0, 320.0, -1.0, 0.0, 280.0, 320.0, Color(0.6, 0.6, 0.7))
		_kn_balloon = b.balloon(Vector3(300.0, 0.85, 307.0), self)  # 3 m ahead of the start
		b.block(296.0, 304.0, 0.0, 8.0, 300.0, 302.0, Color(0.9, 0.5, 0.6), ["felt"])  # spear target / needle sticks in it
		KnitGates.needle_eye(b.root, Vector3(300.0, 1.2, 306.0), Vector3.FORWARD)
		var holes: Array[Vector3] = [Vector3(286.0, 0.5, 309.0), Vector3(286.0, 0.5, 306.0), Vector3(290.0, 0.5, 303.0), Vector3(290.0, 0.5, 299.0)]
		KnitGates.guide_holes(b.root, holes)
		rig.yaw = 0.0
		_kn_tp(Vector3(300.0, 0.85, 310.0))
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 11, "input": "x"},                                 # A: needle thrust at the balloon 3 m ahead
			{"from": 65, "to": 67, "input": "jump"}, {"from": 76, "to": 79, "input": "curl"},  # B: RT in the air = spear
			{"from": 130, "to": 250, "input": "curl"}, {"from": 140, "to": 190, "input": "move", "value": Vector2(1, 0)},  # C: unravel, steer right, release
			{"from": 275, "to": 375, "input": "move", "value": Vector2(0, -1)},   # D: walk into the eye wall (blocked)...
			{"from": 385, "to": 495, "input": "curl"},                            # ...unravel through it
			{"from": 530, "to": 830, "input": "curl"},                            # E: guide holes thread the needle
			{"from": 860, "to": 1235, "input": "curl"},                           # F: out of yarn
			{"from": 1250, "to": 1500, "input": "curl"},                          # G: the needle sticks in felt
		])
	elif "--autotest-swing" in args:  # run off the east edge, hang from the overhead pin, fling across
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(17.0, 0.85, 23.0)
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 70, "input": "move", "value": Vector2(1, 0)},
			{"from": 40, "to": 60, "input": "jump"},
			{"from": 62, "to": 118, "input": "x"},                              # swing on the first pin...
			{"from": 126, "to": 196, "input": "x"},                             # ...catch the second, fling across
			{"from": 70, "to": 320, "input": "move", "value": Vector2(1, 0)},
		])
	elif "--autotest-crafts" in args:  # Knit throws her one spear into cork from the air, pulls it back, then pulls a pin out of the droppable panel
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(-12.0, 0.85, 59.0)
		player.set("facing", Vector3.LEFT)
		rig.yaw = PI * 0.5  # face the cork wall (-X)
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 7, "input": "jump"}, {"from": 15, "to": 18, "input": "curl"},      # spear into the cork wall
			{"from": 55, "to": 56, "input": "x"},     # pull it back
			{"from": 150, "to": 153, "input": "curl"},  # (teleported above the droppable panel's floor) spear into the cork plank
			{"from": 195, "to": 196, "input": "x"},   # pull: the plank falls
			{"from": 240, "to": 241, "input": "color"},
		])
	elif "--autotest-tape" in args:  # steer tape from the dispenser round the wall
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(12.5, 3.85, 73.0)
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 11, "input": "y"},
			{"from": 80, "to": 160, "input": "move", "value": Vector2(1, 0)},   # past the wall end: turn left, towards -X
			{"from": 250, "to": 330, "input": "move", "value": Vector2(1, 0)}, # turn left again, down onto the far ledge
		])
	elif "--autotest-bridge" in args:  # tape tool bridges the 6 m gap to the same-height platform, then walk across
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(8.4, 1.9, 10.0)
		player.set("facing", Vector3.RIGHT)
		rig.yaw = -PI * 0.5
		player.feedback.connect(func(text: String, _c: Color) -> void:
			print("[t=%d] feedback: %s" % [_tick, text])
			if text.begins_with("Stuck"):
				print("tape bridged"))
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 6, "input": "select", "value": "tape"},
			{"from": 20, "to": 21, "input": "x"},
			{"from": 300, "to": 420, "input": "move", "value": Vector2(0, -1)},
		])
	elif "--autotest-tools" in args:  # tool wheel picks a tool; scissors snip the paper wall
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(-8.0, 0.85, 68.6)
		player.set("facing", Vector3.BACK)
		rig.yaw = PI
		player.feedback.connect(func(text: String, _c: Color) -> void:
			print("[t=%d] feedback: %s" % [_tick, text])
			if text == "Snip!":
				_snipped = true
				print("cut finished t=%d" % _tick))
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 40, "input": "wheel"},
			{"from": 15, "to": 40, "input": "move", "value": Vector2(1, 0)},  # point right on the wheel: spare buttons
			{"from": 60, "to": 61, "input": "select", "value": "scissors"},
			{"from": 70, "to": 71, "input": "x"},                             # cut along the dotted line
			{"from": 335, "to": 460, "input": "move", "value": Vector2(0, 1)},  # walk through the opening (+Z: toward the camera at yaw PI)
		])
	elif "--autotest-paint" in args:  # bounce on the felt pad (dead), paint it, bounce on the jelly (high)
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(-15.5, 1.05, 72.5)
		player.set("facing", Vector3.BACK)
		rig.yaw = PI
		player.feedback.connect(func(text: String, _c: Color) -> void:
			print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 6, "input": "select", "value": "paint"},
			{"from": 10, "to": 30, "input": "jump"},               # felt: curl in the air, the ball just lands
			{"from": 20, "to": 130, "input": "ball"},
			{"from": 160, "to": 161, "input": "x"},                # paint the pad
			{"from": 180, "to": 200, "input": "jump"},             # jelly: the ball bounces high
			{"from": 190, "to": 400, "input": "ball"},
		])
	elif "--autotest-menu" in args:  # the opening choice: picking "Play" goes straight to Board 1
		_autotest = true
		_open_menu()
	elif "--autotest-arena" in args:
		_autotest = true
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 150, "input": "move", "value": Vector2(0, 1)},  # walk backwards into the arena
			{"from": 150, "to": 151, "input": "select", "value": "buttons"},
			{"from": 190, "to": 220, "input": "jump"},
			{"from": 205, "to": 206, "input": "x"},
			{"from": 280, "to": 310, "input": "jump"},
			{"from": 295, "to": 296, "input": "x"},
		])
	elif not _menu_done and not "--no-ui" in args:
		_open_menu()


# ---------------------------------------------------------------- opening choice

const MENU_TEXT := "REBOUND\n\nA / Space  -  Play Board 1: THE SEWING BOX\nB / Q  -  Practice the moves (Move Lab)\n\n" \
	+ "(The Sewing Box door is also in the practice arena.)"


func _open_menu() -> void:
	_menu_open = true
	player.set_physics_process(false)
	hud.show_menu(MENU_TEXT)


func _close_menu() -> void:
	_menu_open = false
	_menu_done = true
	hud.show_menu("")
	player.set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _menu_open:
		var play := Input.is_action_just_pressed("jump")
		var practice := Input.is_action_just_pressed("b_action")
		if _autotest:  # --autotest-menu: "press" Play after a second
			_tick += 1
			play = _tick == 120
			if play:
				check(true, "menu: Play chosen, loading Board 1")
		if play:
			_close_menu()
			set_physics_process(false)
			load_board(1)
		elif practice:
			_close_menu()
		return
	super(delta)


# ---------------------------------------------------------------- sections, arena & death

func enter_section(i: int, force: bool = false) -> void:
	if i < 0:
		_enter_arena()
		return
	if in_arena:
		_exit_arena()
	elif i <= current and not force:
		return
	_begin_section(i)


func _enter_arena() -> void:
	if in_arena:
		return
	in_arena = true
	_pieces_before_arena = player.pieces_owned.duplicate()
	player.grant_piece("king")
	player.select_tool("pins")
	player.grant_piece("checker")
	player.infinite_checkers = true
	hud.set_section(ARENA_TITLE, ARENA_HINT)
	hud.flash("PRACTICE ARENA", C_PAD)


func _exit_arena() -> void:
	in_arena = false
	player.infinite_checkers = false
	player.pieces_owned = _pieces_before_arena.duplicate()
	player.call("_apply_piece_color")


func _respawn() -> void:
	if in_arena:
		player.respawn(arena_spawn, 0)
		rig.yaw = PI
	else:
		super()


func finish() -> void:
	if finished:
		return
	finished = true
	var secs := (Time.get_ticks_msec() - start_ms) / 1000.0
	hud.set_section("BOARD CLEARED!", "Deaths: %d\nTime: %.1f s\nTokens: %d / 3\n\nEvery move works. Walk back to the start for the practice arena, press Back / Backspace to replay this section, or Esc to quit." % [player.deaths, secs, tokens_banked + tokens_pending.size()])
	hud.flash("BOARD CLEARED!", LevelBuilder.GOLD)


func _refresh_hud() -> void:
	var pieces := "none yet"
	if not player.pieces_owned.is_empty():
		pieces = ""
		for id in player.pieces_owned:
			pieces += "%s (%s)  " % [id.capitalize(), "B / Q" if id == "king" else "X / E"]
	var form := "Pawn" if player.form == Player.Form.FOOT else "Marble"
	if player.tapped:
		form += " (tapped)"
	if player.charging:
		form += " (charging)"
	var blink := "ready" if player.king_cooldown <= 0.0 else "%.1f s" % player.king_cooldown
	form = ({"knit": "Knit, ", "yeoyo": "Yeo-Yo, "}.get(player.character, "Taw, ")) + form
	if player.latched:
		form += " (swinging)"
	var where := "Practice arena" if in_arena else "Section %d / %d" % [current + 1, sections.size()]
	form = "Tool: %s\n%s" % [Player.TOOL_NAMES[player.tool], form]
	hud.set_status("Form: %s\nPieces: %s\nAir charge: %s    Blink: %s\nPerfect chain: %d\nDeaths: %d    Tokens: %d (+%d held)\n%s" % [
		form, pieces, "ready" if player.charge_ready else "used", blink,
		player.perfect_chain, player.deaths, tokens_banked, tokens_pending.size(), where])
	match player.tool:
		"buttons":
			hud.set_checkers("INF" if player.infinite_checkers else str(player.checker_stack), true, "BUTTONS")
		_:
			hud.set_checkers("", false, "")
	var unlocked: Array = []
	for t in Player.TOOLS:
		unlocked.append(player.tool_unlocked(t))
	hud.set_wheel(player.wheel_open, player.wheel_pick, unlocked, Player.TOOLS.find(player.tool))


# ---------------------------------------------------------------- the course

func _build() -> void:
	# ---- 1: Run & Jump --------------------------------------------------
	b.plat(0, 0.0, 3.0, -3.0, 6.0, C_PAD)
	_section("1 - RUN & JUMP",
		"Jump: A / Space. Try it here on the pad first, then hop to the next platform.\n"
		+ "Move: Left stick / WASD.  Camera: Right stick / Arrow keys.\n"
		+ "Hold A for a full jump, tap it for a short hop.\n"
		+ "The later gaps are wider: press A again in the air to DOUBLE JUMP (try it on this pad).\n"
		+ "You can still jump a split second after leaving a ledge, and an early press is remembered.\n"
		+ "Die and you're back here instantly. Restart a section any time: Back / Backspace.\n"
		+ "PRACTICE ARENA: walk backwards off this pad to try every move freely.\n"
		+ "SECRET: something odd sticks out under the first platform...",
		Vector3(0, 0, 0), Vector2(6, 6), Vector3(0, 0.85, 1.5))
	b.plat(0, 0.0, -6.5, -9.5, 3.0, C_CARD)
	b.block(0.9, 1.5, -0.6, 0.0, -9.5, -9.9, LevelBuilder.RED_WOOD)  # the tell
	b.plat(0, -2.5, -10.5, -12.3, 2.0, LevelBuilder.JELLY, ["jelly"])  # notch ledge (jelly)
	b.token(Vector3(0, -1.6, -11.4), self)
	b.plat(0, 0.0, -13.3, -16.0, 3.0, C_CARD)
	b.plat(0, 0.5, -20.0, -22.4, 2.4, C_CARD)
	b.label(Vector3(-4.5, 3.0, -16.0), "Wider gap:\nA again in the air = DOUBLE JUMP")

	# ---- 2: The Marble: curl, roll & pop --------------------------------
	b.plat(0, 2.0, -24.4, -28.4, 6.0, C_PAD)
	_section("2 - THE MARBLE: CURL, ROLL & POP",
		"Hold RT / Shift to curl into the Marble and roll down the slope. Let go to stand up.\n"
		+ "LT / Ctrl curls too, and RB / Tab toggles the ball. As the Marble, A jumps.\n"
		+ "Steer with the stick: the Marble turns toward it quickly. Flick the stick the other way to BRAKE.\n"
		+ "Roll down the slope to build speed: the Marble keeps its momentum.\n"
		+ "POP: let go of RT / Shift while in the AIR for a small hop that keeps all your speed.\n"
		+ "The gap at the bottom is too long to just roll off. Roll off the edge, THEN pop.",
		Vector3(0, 2.0, -26.4), Vector2(6, 4), Vector3(0, 2.85, -25.4))
	b.ramp(Vector3(0, 2.0, -28.4), Vector3(0, -2.0, -44.4), 4.0, C_YEL)
	b.plat(0, -2.0, -44.4, -48.4, 4.0, C_YEL)

	# ---- 3: Charge launch ------------------------------------------------
	b.plat(0, -2.5, -53.6, -59.6, 6.0, C_PAD)
	_section("3 - CHARGE LAUNCH",
		"As the Marble ON THE GROUND: hold B / Q to charge, release when you're ready to launch.\n"
		+ "The big arrow shows exactly where you'll go: aim it with the stick (charges only go flat).\n"
		+ "Too little charge falls short of the gap, so charge most of the way. The net catches you.\n"
		+ "The grey felt pad kills all bounce, so you stop dead on it.",
		Vector3(0, -2.5, -56.6), Vector2(6, 6), Vector3(0, -1.65, -54.6))
	b.ramp(Vector3(0, -2.5, -59.6), Vector3(0, -1.3, -62.1), 4.0, C_ORG, 0.5)
	b.plat(0, -4.0, -68.6, -74.6, 6.0, LevelBuilder.FELT, ["felt"])
	b.net(Vector3(0, 5.2, -74.2), Vector2(6.0, 14.0), Vector3.BACK)  # catches a full charge; walk under it

	# ---- 4: Tap, slam & rebound -------------------------------------------
	b.plat(0, -4.0, -74.6, -78.6, 6.0, C_PAD)
	_section("4 - TAP & REBOUND",
		"As the Marble, TAP A / Space as you hit something: tapping just before OR just after counts.\n"
		+ "A ring shows where you'll land and turns GREEN when it's time to tap.\n"
		+ "PERFECT = you bounce higher than you fell. No tap = walls bounce you a little, floors just land.\n"
		+ "Pink jelly always bounces the Marble high, even without a tap.\n"
		+ "Drop into the pit, tap as you land, and rebound onto the HIGHER ledge ahead.\n"
		+ "SECRET: a PERFECT landing breaks glass.",
		Vector3(0, -4.0, -76.6), Vector2(6, 4), Vector3(0, -3.15, -75.8))
	b.block(-3.0, -1.0, -9.0, -8.0, -78.6, -84.6, C_BLUE)
	b.block(1.0, 3.0, -9.0, -8.0, -78.6, -84.6, C_BLUE)
	b.block(-1.0, 1.0, -9.0, -8.0, -78.6, -80.6, C_BLUE)
	b.block(-1.0, 1.0, -9.0, -8.0, -82.6, -84.6, C_BLUE)
	b.glass(-1.0, 1.0, -8.3, -8.0, -80.6, -82.6)
	b.plat(0, -13.0, -78.6, -84.6, 6.0, LevelBuilder.JELLY, ["jelly"])  # secret room floor
	b.token(Vector3(0, -11.0, -81.6), self)

	# ---- 5: Wall rebound chimney ------------------------------------------
	b.block(-3.0, 3.0, -9.0, -3.0, -84.6, -88.6, C_PAD)
	_section("5 - WALL REBOUND CHIMNEY",
		"Walls always bounce the Marble back. Tap A / Space as you hit one for a PERFECT CRACK that lifts you higher.\n"
		+ "Start: curl, jump (A), push toward a wall, and tap A as you hit it.\n"
		+ "Keep tapping on each wall: crack, crack, crack. Every perfect in a row plays the next note.\n"
		+ "Pink jelly bands always give a perfect.  At the top, steer forward onto the ledge.\n"
		+ "SECRET: keep chaining perfects past the top.",
		Vector3(0, -3.0, -86.6), Vector2(6, 4), Vector3(0, -2.15, -86.0))
	b.block(-1.5, 1.5, -4.0, -3.0, -88.6, -91.6, C_WALL)
	b.block(-2.5, -1.5, -4.0, 7.0, -88.6, -91.6, C_WALL)
	b.block(1.5, 2.5, -4.0, 7.0, -88.6, -91.6, C_WALL)
	b.block(-2.5, 2.5, -4.0, 7.0, -91.6, -92.6, C_WALL)
	for band in [[-0.5, 1.0], [3.0, 4.5]]:
		b.block(-1.6, -1.5, band[0], band[1], -88.6, -91.6, LevelBuilder.JELLY, ["jelly"])
		b.block(1.5, 1.6, band[0], band[1], -88.6, -91.6, LevelBuilder.JELLY, ["jelly"])
	b.camera_zone(Vector3(0, 2.5, -90.1), Vector3(5.0, 14.0, 4.0), 0.0, -0.12, 11.0, true, rig)
	b.token(Vector3(0, 10.0, -90.1), self)
	# yarn safety nets: the top only opens forward, onto the ledge
	b.net(Vector3(0, 6.75, -88.5), Vector2(5.0, 9.5), Vector3.BACK)
	b.net(Vector3(-2.5, 9.25, -90.55), Vector2(4.1, 4.5), Vector3.LEFT)
	b.net(Vector3(2.5, 9.25, -90.55), Vector2(4.1, 4.5), Vector3.RIGHT)
	b.net(Vector3(0, 11.5, -90.55), Vector2(5.0, 4.1), Vector3.UP)

	# ---- 6: Air charge -----------------------------------------------------
	b.plat(0, 7.0, -92.6, -98.6, 6.0, C_PAD)
	_section("6 - CHARGE & JELLY",
		"As the Marble ON THE GROUND, hold B / Q to charge, aim with the stick, and let go to launch.\n"
		+ "The arrow and dots show your line. Charges only work from the ground, and only go flat (horizontal).\n"
		+ "Stronger the longer you hold (full at 0.5 s). It never fires by itself.\n"
		+ "One per jump. It refills when you land OR on any PERFECT rebound.\n"
		+ "Part 1: charge on the ledge and launch across the gap.\n"
		+ "Part 2: roll off fast onto the pink jelly: it bounces you high and your rolling speed carries you across.",
		Vector3(0, 7.0, -95.6), Vector2(6, 6), Vector3(0, 7.85, -94.0))
	b.plat(0, 4.5, -105.6, -111.6, 4.0, C_GRN)  # 7 m gap: a full ground charge clears it
	b.net(Vector3(0, 8.9, -109.6), Vector2(4.4, 4.4), Vector3.BACK)  # catches a full charge; roll under it
	b.plat(0, 0.0, -113.6, -117.6, 4.0, LevelBuilder.JELLY, ["jelly"])

	# ---- 7: King -----------------------------------------------------------
	b.plat(0, 1.5, -124.6, -129.6, 6.0, C_PAD)
	_section("7 - BUTTON: THE SNAP",
		"On foot, B / Q (+ stick) = SNAP one square through the yellow bars. Never into a hazard.\n"
		+ "The snap is a blink, like a press-stud: 2 m in any of 8 directions. You keep your speed. No tool needed (the gold pedestal just adds the crown).\n"
		+ "Knit's TOOLS: D-pad up / 1 = pins, right / 2 = spare buttons, down / 3 = scissors, left / 4 = tape, or hold LB / R for the wheel. X / E uses the tool.\n"
		+ "Blinks pass through THIN YELLOW BARS (not solid walls). You're briefly invulnerable.\n"
		+ "CAN'T MOVE INTO CHECK: a blink into a hazard is refused. Find the safe square.\n"
		+ "After a blink, a gold disc on you fills up clockwise: when it's full you can blink again. Blink MID-JUMP to cross the long gap at the end.",
		Vector3(0, 1.5, -127.1), Vector2(6, 5), Vector3(0, 2.35, -125.4), "pins")
	b.pedestal(Vector3(0, 1.5, -128.2), "king", LevelBuilder.GOLD)
	b.plat(0, 1.5, -129.6, -145.5, 4.0, C_IVORY)
	b.bars(-1.9, 1.9, -132.0, 1.5, 6.0)
	b.bars(-1.9, 1.9, -134.6, 1.5, 6.0)
	b.hazard(-2.0, 2.0, -134.8, -135.2, 1.5)
	b.bars(-1.9, 1.9, -135.4, 1.5, 6.0)
	b.bars(-1.9, 1.9, -137.8, 1.5, 6.0)
	b.hazard(-2.0, 0.6, -138.0, -140.0, 1.5)  # blink straight ahead here = CHECK!
	b.hazard(0.6, 2.0, -138.0, -138.6, 1.5)  # the safe lane is on the right
	b.bars(-1.9, 1.9, -140.6, 1.5, 6.0)

	# ---- 8: Checker --------------------------------------------------------
	b.plat(0, 1.5, -152.1, -156.1, 6.0, C_PAD)
	_section("8 - SPARE BUTTONS",
		"Step on the red pedestal to unlock SPARE BUTTONS. D-pad right / 2 selects them.\n"
		+ "Walk over or land on loose buttons to collect them (max 8). The big counter bottom-right shows how many you have.\n"
		+ "With spare buttons selected, X / E: in the AIR = drop one just ahead of your feet. On the GROUND = TOSS one about 3 m ahead.\n"
		+ "Then BLINK (B / Q) toward the button: you land perfectly on top.\n"
		+ "Jump on top of a button and drop another to stack it: 2 high = KINGED, a springy jump (gold rim).\n"
		+ "Cross the big gap on footholds, then build your way up the wall. Run out and you're stuck, so don't waste them!",
		Vector3(0, 1.5, -154.1), Vector2(6, 4), Vector3(0, 2.35, -152.6), "buttons")
	b.pedestal(Vector3(-1.8, 1.5, -154.6), "checker", Color(0.92, 0.16, 0.2))
	for x in [-0.6, 0.6, 1.8, 2.4]:
		b.checker_pickup(Vector3(x, 2.1, -155.4))
	b.plat(0, 1.5, -168.1, -172.1, 6.0, C_PUR)
	b.checker_pickup(Vector3(-1.0, 2.1, -170.0))
	b.checker_pickup(Vector3(1.0, 2.1, -170.0))

	# ---- 9: Mix it up ------------------------------------------------------
	b.block(-3.0, 3.0, 0.5, 5.0, -172.1, -178.1, C_PAD)
	_section("9 - MIX IT UP",
		"Everything at once. Jump off the edge, BLINK (B / Q, any time) through the hanging bars mid-air,\n"
		+ "drop a spare button (X / E, spare buttons selected) under your feet, and jump again to the far platform.\n"
		+ "Then get up onto the next platform any way you like: Air Charge, blink or checkers.",
		Vector3(0, 5.0, -175.1), Vector2(6, 6), Vector3(0, 5.85, -173.4), "buttons")
	b.checker_pickup(Vector3(-1.0, 5.6, -176.5))
	b.checker_pickup(Vector3(1.0, 5.6, -176.5))
	b.bars(-2.9, 2.9, -182.6, 3.0, 10.0)
	b.plat(0, 5.0, -187.1, -191.1, 5.0, C_GRN)

	# ---- 10: Bullet hell ---------------------------------------------------
	b.plat(0, 6.5, -196.1, -200.1, 5.0, C_PAD)
	_section("10 - BULLET HELL",
		"ROOK TURRETS fire walls of bullets down the corridor. They're too tall to jump over and too wide to dodge.\n"
		+ "Bullets FLASH WHITE when they're close enough: that's your cue to BLINK (B / Q) through the wall.\n"
		+ "If you'd land inside the wall, the blink carries you right through to the far side.\n"
		+ "The blink has a short cooldown (watch the clock): find the rhythm. Every volley is the same every attempt.\n"
		+ "Then cross the spinning turret's platform: slip between the arms, blink across one when you're trapped.",
		Vector3(0, 6.5, -198.1), Vector2(5, 4), Vector3(0, 7.35, -197.0), "pins")
	b.plat(0, 6.5, -200.1, -224.1, 6.0, C_IVORY)
	b.plat(0, 6.5, -224.1, -239.6, 9.0, C_WALL)
	b.rook_turret(Vector3(0, 6.5, -225.0), {"pattern": "wall", "direction": Vector3.BACK, "width": 6.0,
		"rows": [0.4, 1.3, 2.2], "speed": 4.5, "period": 1.6, "phase": 0.5, "max_distance": 24.8})
	b.rook_turret(Vector3(0, 6.5, -234.4), {"pattern": "spiral", "rows": [0.6, 1.5], "speed": 5.0,
		"period": 0.08, "arms": 3, "spin": 1.3, "max_distance": 5.2})
	b.plat(0, 6.5, -239.6, -243.6, 6.0, LevelBuilder.GOLD)
	b.finish(Vector3(0, 6.5, -242.1), self)


# ---------------------------------------------------------------- the practice arena (behind the start)

## Visual-only scenery well below and outside the lab: turquoise felt slab, embroidered backdrop ring, felt trees.
func _build_scenery() -> void:
	var c := Vector3(0, -15.0, -80.0)  # lab spans x +-21, z 80 .. -240; slab is 80 x 360 m, no collision
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(150, 1, 400)
	slab.mesh = bm
	slab.material_override = LookKit.ground_material()
	add_child(slab)
	slab.position = c - Vector3(0, 0.5, 0)
	var wall_top := LevelBuilder.embroidery_backdrop(self, c, 68.0, c.y, 30, 190.0 / 68.0)
	LevelBuilder.sky_band(self, c, 68.0, 190.0 / 68.0, wall_top - 13.5, wall_top + 16.5, "workbench", 0.08)  # 30 m tall, true aspect; the plain bottom fade hides behind the wall, tabletop line just above it  # the lab is the workbench
	for we in find_children("*", "WorldEnvironment", true, false):  # no oval above the band: sky matches its top edge
		var sm := ((we as WorldEnvironment).environment.sky.sky_material) as ProceduralSkyMaterial
		sm.sky_top_color = Color("e5d08f")
		sm.sky_horizon_color = Color("e5d08f")
	LevelBuilder.scatter_felt_trees(self, c, 40.0, 64.0, c.y, 30, 4321, 190.0 / 68.0)


## The craft yard (north of the arena): soft materials for Knit's pins, a paper flap, a felt crate, sticky tape.
func _build_craft_yard() -> void:
	var cork := Color(0.74, 0.55, 0.36)
	b.block(-20.0, 20.0, -1.0, 0.0, 48.6, 80.0, Color(0.93, 0.9, 0.84))
	b.block(-20.6, -20.0, 0.0, 0.6, 48.6, 80.6, C_WALL)
	b.block(20.0, 20.6, 0.0, 0.6, 48.6, 80.6, C_WALL)
	b.block(-20.6, 20.6, 0.0, 0.6, 80.0, 80.6, C_WALL)
	b.label(Vector3(0.0, 4.0, 50.0), "CRAFT YARD\nPins stick in cork, felt and paper")
	# pin gallery: a cork wall and a cork ceiling to swing from
	b.block(-18.0, -16.0, 0.0, 9.0, 52.0, 66.0, cork, ["soft"])
	b.block(-16.0, -6.0, 8.0, 8.6, 52.0, 66.0, cork, ["soft"])
	b.block(-6.0, -5.0, 0.0, 8.0, 52.0, 53.0, cork)
	b.label(Vector3(-11.0, 6.0, 58.0), "PIN GALLERY\nPin the ceiling, jump, hold X to swing")
	# a glass wall: pins bounce off (tink)
	b.block(-4.0, -3.6, 0.0, 4.0, 60.0, 66.0, Color(0.75, 0.95, 1.0), ["glass"])
	# paper flap bridge: pin it flat to cross
	b.block(-2.0, 0.0, 0.0, 3.0, 56.0, 58.0, C_CARD)
	b.block(4.0, 6.0, 0.0, 3.0, 56.0, 58.0, C_CARD)
	b.paper_flap(Vector3(0.0, 2.96, 57.0), 4.0, 2.0)
	b.label(Vector3(3.0, 6.0, 57.0), "PAPER FLAP\nPin it while it's flat, then walk across")
	# felt crate: pull its pin to drag it under the ledge, then climb
	b.block(5.0, 8.0, 0.0, 3.2, 64.0, 68.0, C_PUR)
	b.felt_crate(Vector3(13.0, 0.8, 66.0), 1.6, Vector3.LEFT)
	b.label(Vector3(10.0, 5.5, 66.0), "FELT CRATE\nPin it, X again to pull it over")
	# sticky tape: steer it round the wall to the far ledge
	b.block(12.0, 16.0, 0.0, 3.0, 72.0, 76.0, C_CARD)
	b.block(2.0, 6.0, 0.0, 3.0, 72.0, 76.0, C_GRN)
	b.block(7.0, 11.0, 0.0, 6.0, 68.0, 76.5, C_WALL)
	b.tape_dispenser(Vector3(12.5, 3.0, 74.0), Vector3.BACK)  # runs along the wall; steer it left, round the end
	b.paper_wall(-10.0, -6.0, 0.0, 4.0, 70.0, 70.2)
	b.block(-10.6, -10.0, 0.0, 4.0, 70.0, 76.0, C_WALL)
	b.block(-6.0, -5.4, 0.0, 4.0, 70.0, 76.0, C_WALL)
	b.block(-10.6, -5.4, 4.0, 4.4, 70.0, 76.0, C_WALL)
	b.token(Vector3(-8.0, 1.2, 74.0), self)
	b.label(Vector3(-8.0, 5.5, 69.0), "SCISSORS (D-pad down / 3)\nFace the dotted line, press X")
	b.label(Vector3(9.0, 8.0, 77.0), "STICKY TAPE\nY / F at the dispenser, steer it round the wall")
	# a cork plank hung high on a wall: pull your pin out of it and it falls into a step up to the ledge with the token
	b.block(8.0, 10.0, 0.0, 8.0, 49.0, 56.0, C_WALL)
	b.block(10.0, 13.0, 0.0, 4.6, 52.6, 56.0, C_GRN)
	b.droppable_panel(Vector3(10.8, 5.0, 50.9), Vector3(1.6, 1.4, 3.0), cork)
	b.token(Vector3(11.5, 5.4, 54.3), self)
	# paint brush: paint the felt pad pink, then bounce off it as the Marble up to the ledge (felt alone just deadens the ball)
	b.paint_pad(Vector3(-15.5, 0.075, 72.5), Vector3(4.0, 0.15, 3.0))
	b.block(-19.5, -11.5, 0.0, 5.0, 76.0, 79.5, C_GRN)
	b.token(Vector3(-15.5, 5.6, 77.8), self)
	b.label(Vector3(-15.5, 7.5, 71.0), "PAINT BRUSH (5 or LB wheel)\nX on the felt pad turns it to jelly")
	b.label(Vector3(14.0, 7.5, 51.0), "DROPPING PLANK\nPin the plank, X again: it falls")


func _build_arena() -> void:
	b.plat(0, 0.0, 8.0, 3.0, 3.0, C_ARENA)  # bridge from the start pad
	b.block(-20.0, 20.0, -1.0, 0.0, 8.0, 48.0, C_ARENA)
	b.block(-20.6, -20.0, 0.0, 0.6, 8.0, 48.0, C_WALL)  # low rim
	b.block(20.0, 20.6, 0.0, 0.6, 8.0, 20.0, C_WALL)
	b.block(20.0, 20.6, 0.0, 0.6, 26.0, 48.0, C_WALL)
	b.block(-20.6, -3.0, 0.0, 0.6, 48.0, 48.6, C_WALL)
	b.block(3.0, 20.6, 0.0, 0.6, 48.0, 48.6, C_WALL)
	b.block(-20.6, -1.5, 0.0, 0.6, 7.4, 8.0, C_WALL)
	b.block(1.5, 20.6, 0.0, 0.6, 7.4, 8.0, C_WALL)
	b.board_door(Vector3(-10.0, 0.0, 10.0), 1, "BOARD 1: THE SEWING BOX", self)
	b.board_door(Vector3(10.0, 0.0, 10.0), 60, "COTTON REEL RUN", self)
	b.board_door(Vector3(-12.0, 0.0, 43.0), 10, "PAPER SKIES: THE OPEN BOOK", self)
	b.section_trigger(-1, Vector3(0, 6.0, 44.0), Vector3(40.0, 12.0, 72.0), self)
	b.signpost(Vector3(-14.0, 5.0, 11.0), ARENA_TITLE + "\n" + ARENA_HINT.get_slice("\n", 0))

	# sticky tape practice: two platforms, a 6 m gap
	b.block(5.0, 9.0, 0.0, 1.0, 8.5, 11.5, C_CARD)
	b.block(15.0, 19.0, 0.0, 1.0, 8.5, 11.5, C_CARD)
	b.label(Vector3(12.0, 5.0, 10.0), "TAPE BRIDGE (D-pad left / 4)\nX at the edge")

	# glass platform with a slam hole (left)
	b.block(-19.0, -17.0, 0.0, 3.0, 14.0, 20.0, C_BLUE)
	b.block(-15.0, -13.0, 0.0, 3.0, 14.0, 20.0, C_BLUE)
	b.block(-17.0, -15.0, 0.0, 3.0, 14.0, 16.0, C_BLUE)
	b.block(-17.0, -15.0, 0.0, 3.0, 18.0, 20.0, C_BLUE)
	b.glass(-17.0, -15.0, 2.7, 3.0, 16.0, 18.0)
	b.block(-12.5, -11.0, 0.0, 1.0, 14.0, 16.0, C_CARD)
	b.block(-12.5, -11.0, 0.0, 2.0, 16.0, 18.0, C_CARD)
	b.label(Vector3(-16.0, 5.5, 17.0), "BREAK THE GLASS\nLand on it as the Marble and tap A")

	# wall-rebound chimney (back left)
	b.block(-18.0, -17.0, 0.0, 10.0, 38.0, 41.0, C_WALL)
	b.block(-14.0, -13.0, 0.0, 10.0, 38.0, 41.0, C_WALL)
	b.block(-18.0, -13.0, 0.0, 10.0, 41.0, 42.0, C_WALL)
	for band in [[2.0, 3.5], [6.0, 7.5]]:
		b.block(-17.0, -16.9, band[0], band[1], 38.0, 41.0, LevelBuilder.JELLY, ["jelly"])
		b.block(-14.1, -14.0, band[0], band[1], 38.0, 41.0, LevelBuilder.JELLY, ["jelly"])
	b.net(Vector3(-15.5, 7.0, 38.0), Vector2(5.0, 6.0), Vector3.FORWARD)
	b.net(Vector3(-15.5, 10.1, 40.0), Vector2(5.0, 4.0), Vector3.UP)
	b.label(Vector3(-15.5, 11.5, 39.5), "WALL REBOUND CHIMNEY\nTap A / Space on each wall")

	# blink lane: fences, a pin strip and a check zone (centre)
	b.bars(-2.9, 2.9, 17.0, 0.0, 4.5)
	b.bars(-2.9, 2.9, 19.8, 0.0, 4.5)
	b.hazard(-3.0, 3.0, 20.0, 20.4, 0.0)
	b.bars(-2.9, 2.9, 20.6, 0.0, 4.5)
	b.bars(-2.9, 2.9, 22.8, 0.0, 4.5)
	b.hazard(-3.0, 0.6, 23.0, 25.0, 0.0)
	b.hazard(0.6, 3.0, 23.0, 23.6, 0.0)
	b.bars(-2.9, 2.9, 25.6, 0.0, 4.5)
	b.label(Vector3(0.0, 5.5, 20.0), "SNAP: B / Q as Button\nThrough bars, never into a hazard")

	# jelly trampolines up to high ledges (centre back)
	for x in [-4.0, 0.0, 4.0]:
		b.plat(x, 0.15, 31.0, 33.0, 2.0, LevelBuilder.JELLY, ["jelly"], 0.15)
	b.block(-6.0, -2.0, 0.0, 5.0, 35.0, 37.0, C_GRN)
	b.block(2.0, 6.0, 0.0, 7.0, 35.0, 37.0, C_ORG)
	b.label(Vector3(0.0, 9.0, 34.0), "JELLY: bounces the Marble high\nCurl, drop on it, reach the ledges")

	# slope, kicker and felt (right)
	b.block(16.0, 20.0, 0.0, 4.0, 42.0, 46.0, C_YEL)
	b.block(13.5, 16.0, 0.0, 2.0, 43.0, 45.0, C_CARD)
	b.ramp(Vector3(18.0, 4.0, 42.0), Vector3(18.0, 0.0, 30.0), 4.0, C_YEL)
	b.ramp(Vector3(18.0, 0.0, 27.0), Vector3(18.0, 1.2, 24.5), 4.0, C_ORG, 0.5)
	b.block(15.0, 20.0, 0.0, 0.08, 12.0, 18.0, LevelBuilder.FELT, ["felt"])
	b.label(Vector3(18.0, 6.5, 44.0), "ROLL, POP & CHARGE\nCurl, hold B / Q on the ground to charge")

	# checker ledge (right)
	b.block(9.0, 13.0, 0.0, 4.0, 30.0, 34.0, C_PUR)
	b.label(Vector3(11.0, 6.5, 32.0), "SPARE BUTTONS (D-pad right / 2)\nX drops or tosses one")

	# marble runner: climb the tower (from the glass platform), curl up and roll (left middle)
	b.block(-19.5, -17.5, 0.0, 5.5, 20.0, 21.5, C_CARD)
	b.block(-19.5, -17.5, 0.0, 8.0, 21.5, 23.5, C_YEL)
	var run: Array = [Vector3(-18.5, 8.0, 23.5), Vector3(-18.5, 7.0, 27.0), Vector3(-18.5, 6.6, 28.8)]
	run.append_array(LevelBuilder.arc(Vector2(-16.5, 28.8), 2.0, 180.0, 90.0, 6.6, 5.9, 5))
	run.append(Vector3(-14.5, 5.6, 30.8))
	run.append_array(LevelBuilder.arc(Vector2(-14.5, 32.3), 1.5, -90.0, 0.0, 5.6, 5.0, 4))
	run.append(Vector3(-13.0, 4.5, 35.0))
	run.append_array(LevelBuilder.arc(Vector2(-14.75, 35.0), 1.75, 0.0, 180.0, 4.5, 3.4, 7))
	run.append(Vector3(-16.5, 1.2, 24.5))
	run.append_array(LevelBuilder.arc(Vector2(-15.0, 24.5), 1.5, 180.0, 270.0, 1.2, 0.7, 4))
	run.append(Vector3(-12.0, 0.05, 23.0))
	b.trough(run, 1.6, 0.7, C_ORG)
	b.block(-6.6, -6.0, 0.0, 1.4, 21.4, 24.6, LevelBuilder.FELT, ["felt"])  # felt bumper: the smooth run is fast, this soaks up the speed
	b.label(Vector3(-18.5, 10.5, 22.0), "MARBLE RUNNER\nClimb the tower, curl and roll")

	# characters: step on a pedestal to switch (Knit has every move plus yarn; Taw has the old set)
	b.character_pedestal(Vector3(-6.0, 0.0, 13.0), "taw", Color(0.25, 0.45, 1.0))
	b.label(Vector3(-6.0, 3.0, 13.0), "TAW\nthe old all-rounder")
	b.character_pedestal(Vector3(0.0, 0.0, 13.5), "button", Color(0.15, 0.68, 0.7))
	b.label(Vector3(0.0, 3.0, 13.5), "BUTTON\nslow and precise: snap + spare buttons")
	b.character_pedestal(Vector3(6.0, 0.0, 13.0), "knit", Color(1.0, 0.55, 0.82))
	b.label(Vector3(6.0, 3.0, 13.0), "KNIT\nfast: charge + pin swing")
	b.character_pedestal(Vector3(-12.0, 0.0, 13.0), "yeoyo", Color("e8408a"))
	b.label(Vector3(-12.0, 3.0, 13.0), "YEO-YO\nKnit's moves, a yo-yo")

	# pivot pins for Knit's swing (right middle)
	for pp in [Vector3(8.0, 0.0, 15.0), Vector3(12.5, 0.0, 21.0), Vector3(7.5, 0.0, 25.0), Vector3(12.0, 0.0, 27.5)]:
		b.pivot_pin(pp)
	b.label(Vector3(10.0, 4.8, 20.0), "PIVOT PINS (Knit)\nAs the ball, hold X / E near one")

	# the swing gap: overhead pins stuck in a cork beam across a 12 m drop (off the east edge)
	b.block(30.6, 37.0, -1.0, 0.0, 19.0, 27.0, C_GRN)
	b.block(19.0, 32.0, 7.4, 8.0, 22.6, 23.4, Color(0.72, 0.52, 0.34))  # cork beam
	b.block(31.2, 32.0, 0.0, 7.4, 22.6, 23.4, Color(0.72, 0.52, 0.34))  # post on the far side
	b.overhead_pin(Vector3(23.0, 7.0, 23.0), Vector3.DOWN)
	b.overhead_pin(Vector3(27.5, 7.0, 23.0), Vector3.DOWN)
	b.label(Vector3(25.0, 10.0, 23.0), "SWING GAP (Knit)\nJump, hold X under a pin")

	# rook turrets for bullet-hell practice (back)
	b.block(-10.0, -6.0, 0.0, 0.02, 26.5, 46.0, C_LANE)
	b.rook_turret(Vector3(-8.0, 0.0, 46.5), {"pattern": "wall", "direction": Vector3.FORWARD, "width": 4.0,
		"rows": [0.4, 1.3, 2.2], "speed": 4.0, "period": 1.8, "max_distance": 20.0})
	b.label(Vector3(-8.0, 4.8, 28.0), "BULLET WALLS\nBlink (B / Q) when they flash white")
	b.rook_turret(Vector3(5.0, 0.0, 44.0), {"pattern": "spiral", "rows": [0.6, 1.5], "speed": 5.0,
		"period": 0.08, "arms": 3, "spin": 1.3, "max_distance": 5.0})
	b.label(Vector3(5.0, 5.5, 39.5), "SPINNING TURRET\nSlip between the arms")


# ---------------------------------------------------------------- autotests

func _start_autotest() -> void:
	_autotest = true
	player.grant_piece("king")
	player.grant_piece("checker")
	player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
	player.input_source = ScriptedInputSource.new([
		{"from": 30, "to": 60, "input": "jump"},             # full jump
		{"from": 75, "to": 90, "input": "jump"},             # double jump
		{"from": 140, "to": 141, "input": "blink"},          # snap forward
		{"from": 195, "to": 196, "input": "select", "value": "buttons"},
		{"from": 200, "to": 201, "input": "x"},              # none yet: "out of buttons"
		{"from": 260, "to": 700, "input": "ball"},           # Marble
		{"from": 346, "to": 372, "input": "b"},              # a short ground charge, launch forward
		{"from": 399, "to": 400, "input": "jump"},           # tap at impact
		{"from": 430, "to": 490, "input": "b"},              # charge in the air (hold B), flat dash
		{"from": 600, "to": 601, "input": "jump"},           # the Marble jumps
	])


func _start_autotest_pieces() -> void:
	# Starts in front of the second fence in section 7.
	_autotest = true
	player.grant_piece("king")
	player.grant_piece("checker")
	player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
	player.global_position = Vector3(0.0, 2.3, -137.2)
	player.checker_stack = 3
	player.input_source = ScriptedInputSource.new([
		{"from": 30, "to": 31, "input": "blink"},                          # blink forward into the pins: CHECK!
		{"from": 40, "to": 61, "input": "move", "value": Vector2(1, 0)},   # walk right into the safe lane
		{"from": 118, "to": 122, "input": "move", "value": Vector2(0, -1)},
		{"from": 120, "to": 121, "input": "blink"},                        # blink forward: allowed
		{"from": 183, "to": 187, "input": "move", "value": Vector2(0, -1)},
		{"from": 185, "to": 186, "input": "blink"},                        # through the exit fence (after the cooldown)
		{"from": 195, "to": 196, "input": "select", "value": "buttons"},
		{"from": 200, "to": 201, "input": "x"},                      # on the ground: toss one ~3 m ahead
		{"from": 210, "to": 250, "input": "jump"},
		{"from": 240, "to": 241, "input": "x"},                      # foothold just ahead of the feet, mid-air
		{"from": 360, "to": 390, "input": "jump"},
		{"from": 380, "to": 381, "input": "x"},                      # in the air above it: stacks (kinged)
		{"from": 470, "to": 474, "input": "move", "value": Vector2(0, -1)},
		{"from": 472, "to": 473, "input": "blink"},                        # blink toward the tossed checker: snaps on top
	])


func _start_autotest_bullets() -> void:
	# Stands in the bullet corridor; blinks through the first wall, then gets hit by the second.
	_autotest = true
	player.grant_piece("king")
	player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
	player.global_position = Vector3(0.0, 7.3, -210.0)
	player.input_source = ScriptedInputSource.new([
		{"from": 420, "to": 421, "input": "blink"},  # when the wall flashes white (it carries us through)
	])


var _snipped := false  # --autotest-tools: the scissors finished the cut
var _paint_max := [0.0, 0.0]  # --autotest-paint: highest point on felt, then on jelly


var _yo_cord_a := Vector3.ZERO
var _yo_y_max := 0.0
var _yo_x0 := 0.0
var _yo_p := Vector3.ZERO
var _balloons: Array = []
var _kn_balloon: Node3D
var _kn_launch_y := 0.0
var _kn_pin_top := -INF
var _kn_head0 := Vector3.ZERO
var _kn_scale0 := 1.0
var _kn_last_head := Vector3.ZERO
var _kn_start := Vector3.ZERO
var _kn_min_scale := 1.0
var _kn_deaths := 0
var _bl_deaths := 0
var _bl_ram_from := Vector3.ZERO
var _yo_sleep_vy := 0.0
var _yo_wob_in := 0
var _yo_wob_a := Vector3.ZERO
var _taw_h0 := 0.0
var _taw_h1 := 0.0
var _taw_vy_max := -99.0
var _taw_speed := 0.0
var _taw_land := -1
var _taw_p := Vector3.ZERO


## --autotest-character: babble is non-empty and deterministic, a death barks (subtitle), and after 6 s idle each character
## starts its idle animation which any input cancels. Three phases of 900 ticks (7.5 s at 120 Hz), one per character.
func _character_checks() -> void:
	var chars := ["knit", "yeoyo", "taw"]
	if _tick == 2:
		for c in chars:
			var a := Babble.pcm(c, "Is this scarf even straight?")
			check(a.size() > 1000 and a == Babble.pcm(c, "Is this scarf even straight?") and a != Babble.pcm(c, "Boing boing boing."), "%s babble non-empty, same text identical, other text differs (%d bytes)" % [c, a.size()])
		check(Babble.line("taw", "win", 0) != "" and Babble.line("taw", "win", 0) != Babble.line("taw", "win", 1), "bark lines cycle deterministically")
	elif _tick == 3:
		player.die()
		check(hud.last_bark == Babble.line("knit", "death", 0) and hud.last_bark != "", "death bark subtitle shown (%s)" % hud.last_bark)
	var phase := _tick / 900
	var t := _tick % 900
	if phase >= chars.size():
		if _tick == 2700:
			autotest_done()
		return
	var c: String = chars[phase]
	if t == 10:
		player.set_character(c)
		player.input_source = ScriptedInputSource.new([])
	elif t == 600:
		check(player.character == c and player.idle_anim == "", "%s: no idle animation before 6 s" % c)
	elif t == 860:
		check(player.idle_anim != "", "%s: idle animation after 6 s (%s)" % [c, player.idle_anim])
		player.input_source = ScriptedInputSource.new([{"from": 0, "to": 3, "input": "move", "value": Vector2(1, 0)}])
	elif t == 870:
		check(player.idle_anim == "", "%s: input cancels the idle animation" % c)

## --autotest-yeoyo: the visual is built, the cord follows the body, and the pose sequence (run, jump, curl, roll) works.
func _yeoyo_checks() -> void:
	var yarn := player.get("_yarn") as Node3D
	var tail: PackedVector3Array = yarn.get("_tail")
	_yo_y_max = maxf(_yo_y_max, player.global_position.y)
	if _tick == 5:
		check(player.character == "yeoyo" and player.can("swing") and player.can("pins") and not player.can("charge") and player.can("punch"), "Yeo-Yo has Knit's moves but no ball dash")
		check(player.get("_yo_wheel") != null and (player.get("_shoulders") as Array).size() == 2 and player.get("_tool_holder") != null, "Yeo-Yo body, mitts and tool holder built")
		check(yarn.visible and (player.get("_hand") as Node).is_inside_tree(), "cord shown, hand attach point in the tree")
	elif _tick == 30:
		_yo_cord_a = tail[tail.size() - 1] - player.global_position
	elif _tick == 80:
		var d := (tail[tail.size() - 1] - player.global_position).distance_to(_yo_cord_a)
		check(tail.size() > 5 and float(yarn.get("tail_seg")) > 0.06 and d > 0.4, "cord trails the running body (end moved %.2f m relative to it)" % d)
	elif _tick == 130:
		check(_yo_y_max > 1.5, "jumped (max y=%.2f)" % _yo_y_max)
	elif _tick == 250:
		_yo_x0 = player.global_position.x
		check(player.form == Player.Form.MARBLE and float(player.get("_limb_out")) < 0.05, "curled into the wheel (limb_out=%.2f)" % float(player.get("_limb_out")))
	elif _tick == 340:
		check(player.global_position.x - _yo_x0 > 2.0, "rolled right (dx=%.2f)" % (player.global_position.x - _yo_x0))
	elif _tick == 425:
		_yo_teleport(Vector3(0.0, 0.85, 10.5))
	elif _tick == 485:  # RT let go at 460 mid-air: still rolled
		check(player.form == Player.Form.MARBLE and not player.is_on_floor(), "rolled jump, RT released: still the ball in the air")
	elif _tick == 600:
		check(player.form == Player.Form.MARBLE and player.is_on_floor(), "landing does not end the roll latch")
	elif _tick == 615:
		check(player.form == Player.Form.FOOT, "A after a rolled jump unrolls")
	elif _tick == 625:
		check(player.form == Player.Form.FOOT and not player.is_on_floor(), "...and on the ground it is a normal foot jump")
	elif _tick == 700:
		_yo_teleport(Vector3(0.0, 0.85, 10.5))
	elif _tick == 729:
		_yo_p = player.global_position
	elif _tick == 745:
		check(player.form == Player.Form.MARBLE and player.global_position.distance_to(_yo_p) > 1.5 and player.king_cooldown > 0.0, "B tap while rolled blinks (moved %.2f m)" % player.global_position.distance_to(_yo_p))
	elif _tick == 770:
		_yo_teleport(Vector3(0.0, 0.85, 10.5))
	elif _tick == 789:
		_yo_p = player.global_position
	elif _tick == 800:
		check(player.form == Player.Form.FOOT and player.king_cooldown <= 0.0 and player.global_position.distance_to(_yo_p) < 1.0, "B on foot does not blink for Yeo-Yo")
	elif _tick == 815:
		_yo_teleport(Vector3(0.0, 0.85, 10.5))
		b.overhead_pin(Vector3(0.0, 4.2, 9.0), Vector3(0.0, 0.0, 1.0))
	elif _tick == 880:
		check(player.latched and player.latch_mode == "pendulum", "RT in the air after a rolled jump hooks the overhead pin (latched=%s)" % player.latched)
	elif _tick == 935:
		check(not player.latched and player.form == Player.Form.MARBLE, "letting go of the hook keeps him rolled")
	elif _tick == 970:
		_yo_respawn(Vector3(300.0, 0.85, 300.0))
	elif _tick == 1002:
		check(player.form == Player.Form.FOOT and player.air_jumps_left == 0 and player.velocity.y > 6.0, "double jump (air jumps left %d, vy=%.1f)" % [player.air_jumps_left, player.velocity.y])
	elif _tick >= 1048 and _tick <= 1110:
		_yo_sleep_vy = maxf(_yo_sleep_vy, absf(player.velocity.y))
		if _tick == 1110:
			check(_yo_sleep_vy <= 0.6 and player.get("_sleeping"), "holding A after the double jump hovers (max |vy|=%.2f over 0.5 s)" % _yo_sleep_vy)
	elif _tick == 1170:
		check(not player.get("_sleeping") and player.velocity.y < -1.0, "the hover ends when A is let go (vy=%.1f)" % player.velocity.y)
	elif _tick == 1206:
		_yo_respawn(Vector3(300.0, 0.85, 300.0))
	elif _tick == 1240 or _tick == 1255:
		check(not player.charging and not player.dashing(), "B as the rolled Yeo-Yo never charges")
	elif _tick == 1305:
		_yo_respawn(Vector3(300.0, 0.85, 300.0))
		b.overhead_pin(Vector3(300.0, 4.2, 298.5), Vector3(0.0, 0.0, 1.0))
	elif _tick == 1380:
		check(player.latched and player.latch_mode == "pendulum", "hooked the overhead pin (latched=%s mode=%s)" % [player.latched, player.latch_mode])
	elif _tick == 1403:
		check(not player.latched and player.get("_reel_ok"), "fling armed the reel boost")
		for n in get_tree().get_nodes_in_group("pivot_pin"):
			n.remove_from_group("pivot_pin")  # nothing left to hook
	elif _tick == 1410:
		check(seen("Reel!") and player.velocity.y > 6.0, "RT after a fling with no hook reels for a boost (vy=%.1f)" % player.velocity.y)
	elif _tick == 1500:
		_yo_respawn(Vector3(300.0, 0.85, 300.0))
		b.pivot_pin(Vector3(302.5, 0.0, 300.0))
	elif _tick == 1580:
		check(player.latched and player.latch_mode == "orbit", "RT in the air near a floor pin swings round it horizontally (mode=%s)" % player.latch_mode)
	elif _tick == 1650:
		for n in get_tree().get_nodes_in_group("pivot_pin"):
			n.remove_from_group("pivot_pin")
		_yo_respawn(Vector3(300.0, 0.85, 300.0))
		player.set("_tick", 0)
		_yo_wob_in = (player.input_source as ScriptedInputSource).tick
	elif _tick == 1790:
		_yo_wob_a = player.global_position
		check(absf(_yo_wob_a.z - 300.0) > 0.01 and _yo_wob_a.x > 303.0, "the ball wobbles off a straight line (dz=%.3f, x=%.1f)" % [_yo_wob_a.z - 300.0, _yo_wob_a.x])
	elif _tick == 1810:
		_yo_respawn(Vector3(300.0, 0.85, 300.0))
		player.set("_tick", 0)
		(player.input_source as ScriptedInputSource).tick = _yo_wob_in
	elif _tick == 1950:
		check(player.global_position.distance_to(_yo_wob_a) < 0.001, "the wobble replays identically (%s vs %s)" % [player.global_position, _yo_wob_a])


## --autotest-taw: always the ball; jump + RT in the air charges (never rises, sinks slowly) and launches; RT + A on the ground is a plain jump;
## a timed A on the landing after a launch is a big bounce with a ground ring; B blinks; X in the air slams.
func _taw_checks() -> void:
	var slab := Vector3(285.0, 0.55, 300.0)
	var y := player.global_position.y
	match _tick:
		3:
			player.respawn(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.85, 10.5)), 0)
		5:
			check(player.character == "taw" and player.form == Player.Form.MARBLE, "Taw is the ball after spawn / respawn")
		40:
			check(player.form == Player.Form.MARBLE and not player.charging, "RT released on the ground: still the ball, no charge")
			_yo_teleport(slab)
		74:
			check(not player.charging and player.velocity.y > 5.0, "RT held + A on the ground: a plain jump (vy=%.1f, charging=%s)" % [player.velocity.y, player.charging])
		185:
			_yo_teleport(slab)
		210:
			check(player.charging and not player.is_on_floor(), "jump, then RT in the air: charging")
	if _tick > 70 and _tick < 160:
		_taw_h0 = maxf(_taw_h0, y - 0.5)
	if _tick == 165:
		check(_taw_h0 > 1.8, "plain jump height %.2f m" % _taw_h0)
	if _tick >= 210 and _tick < 260:
		_taw_vy_max = maxf(_taw_vy_max, player.velocity.y)
		if _tick == 216:
			_taw_p = player.global_position
		if _tick == 258:
			check(_taw_vy_max <= 0.001 and _taw_p.y - y < 0.9 and player.charging, "charge: never rises (max vy %.2f), falls %.2f m in 0.4 s" % [_taw_vy_max, _taw_p.y - y])
	if _tick > 261 and _tick < 280:
		_taw_speed = maxf(_taw_speed, Vector3(player.velocity.x, 0.0, player.velocity.z).length())
	if _tick == 280:
		check(not player.charging and _taw_speed > player.ac_min * 0.9, "RT release launches (%.1f m/s, min dash %.1f)" % [_taw_speed, player.ac_min])
	if _tick > 262 and _taw_land < 0 and player.is_on_floor():
		_taw_land = _tick
	if _taw_land > 0:
		if _tick <= _taw_land + 100:
			_taw_h1 = maxf(_taw_h1, y - 0.5)
		if _tick == _taw_land + 8:
			check(seen("BOUNCE") and get_tree().get_nodes_in_group("bounce_ring").size() > 0, "timed A on the landing: BOUNCE + gold ground ring")
		if _tick == _taw_land + 101:
			check(_taw_h1 > _taw_h0 * 1.8, "bounce jump %.2f m vs plain jump %.2f m" % [_taw_h1, _taw_h0])
	match _tick:
		440:
			_yo_teleport(slab)
		469:
			_taw_p = player.global_position
		480:
			check(player.form == Player.Form.MARBLE and player.global_position.distance_to(_taw_p) > 1.5 and player.king_cooldown > 0.0, "B blinks the ball (moved %.2f m)" % player.global_position.distance_to(_taw_p))
		540:
			_yo_teleport(slab + Vector3(0.0, 6.0, 0.0))
		555:
			check(not player.charging, "B in the air does not charge")
		590:
			_yo_teleport(slab + Vector3(0.0, 6.0, 0.0))
		604:
			check(player.stamping and player.velocity.y < -20.0, "X in the air: Slam (vy=%.1f)" % player.velocity.y)
		700:
			autotest_done()


## --autotest-balloons: Knit's pin bursts one, reset restores it, Yeo-Yo's Punch scatters and stuns the pack, touch kills (stunned balloons don't).
func _balloon_checks() -> void:
	match _tick:
		8:  # level with the first balloon, 3 m away, facing it
			_yo_teleport((_balloons[0] as Node3D).global_position + Vector3(0.0, 0.0, 3.0))
		60:
			var bl := _balloons[0] as Node3D
			check(bl.get("burst") and not bl.visible, "Knit's needle burst the balloon (hidden)")
			check(not _balloons[1].get("burst") and not _balloons[2].get("burst"), "only the balloon it hit burst")
		65:
			for n in _balloons:
				n.call("reset")
			check(_balloons.all(func(n: Node3D) -> bool: return n.visible and not n.get("burst")), "reset() restores burst balloons")
		70:
			player.set_character("yeoyo")
			_yo_teleport(Vector3(300.0, 0.85, 301.2))
			player.set("facing", Vector3.FORWARD)
			_bl_ram_from = player.global_position
		130:
			for n in _balloons:
				var bl := n as Node3D
				var home: Vector3 = bl.get("home")
				check(bl.global_position.distance_to(home) >= 2.5 and bl.global_position.distance_to(_bl_ram_from) >= 2.5, "Punch scattered a balloon (moved %.1f m, %.1f m from Yeo-Yo)" % [bl.global_position.distance_to(home), bl.global_position.distance_to(_bl_ram_from)])
				check(bl.call("is_stunned") and not bl.get("burst"), "...stunned, not burst")
		150:
			for n in _balloons:
				n.call("reset")
			_balloons[1].call("knock", Vector3.UP, 0.0)  # stunned, sitting still
			_yo_teleport((_balloons[1] as Node3D).global_position - Vector3(0.0, 0.4, 0.0))
			_bl_deaths = player.deaths
		170:
			check(player.deaths == _bl_deaths, "a stunned balloon is harmless")
			_yo_teleport((_balloons[1] as Node3D).global_position - Vector3(0.0, 0.4, 0.0))
			_balloons[1].call("reset")
		185:
			check(player.deaths == _bl_deaths + 1, "touching an unstunned balloon kills (deaths %d -> %d)" % [_bl_deaths, player.deaths])
		200:
			autotest_done()


func _kn_tp(p: Vector3) -> void:
	_yo_teleport(p)
	player.set("facing", Vector3.FORWARD)


## --autotest-knit: needle thrust, spear, unravel (steering, shrinking), needle eye, guide holes, ravel, out of yarn, sticking in felt.
func _knit_checks() -> void:
	if player.unravelling:
		_kn_last_head = player.ur_head
		_kn_min_scale = minf(_kn_min_scale, player.ur_scale)
	for n in get_tree().get_nodes_in_group("thrown_pin"):
		_kn_pin_top = maxf(_kn_pin_top, (n as Node3D).global_position.y)
	match _tick:
		20:
			check(player.needle_ext > 1.0, "X thrusts the needle out (%.1f m)" % player.needle_ext)
		50:
			check(_kn_balloon.get("burst"), "the needle burst the balloon 3 m ahead")
			check(player.needle_ext == 0.0 and player.get("_needle_t") < 0.0, "the needle is drawn back")
		60:
			_kn_tp(Vector3(300.0, 0.85, 294.0))  # south of the felt, spear thrown +Z (the eye wall is on the other side)
			player.set("facing", Vector3.BACK)
			_kn_deaths = player.deaths
		76:
			_kn_launch_y = player.global_position.y
			check(not player.is_on_floor(), "in the air for the spear")
		82:
			check(player.form == Player.Form.FOOT and player.pin_out, "RT in the air throws the spear instead of curling")
		115:
			var pin := player.call("_live_node", "player_pin") as Node3D
			check(pin != null and absf(pin.global_position.z - 299.4) < 1.0, "the spear stuck in the felt (pivot pin at %s)" % [pin.global_position if pin != null else Vector3.ZERO])
			check(_kn_pin_top > _kn_launch_y + 0.5, "the spear flew in an arc (top %.1f, launch %.1f)" % [_kn_pin_top, _kn_launch_y])
		120:
			_kn_tp(Vector3(300.0, 0.85, 312.0))
		135:
			check(player.unravelling and player.form == Player.Form.MARBLE, "RT held on the ground: Knit unravels into a yarn ball")
			_kn_head0 = player.ur_heading
			_kn_scale0 = player.ur_scale
		200:
			check(player.ur_heading.angle_to(_kn_head0) > 0.5, "the stick steers the needle (turned %.2f rad)" % player.ur_heading.angle_to(_kn_head0))
			check(player.ur_scale < _kn_scale0 and player.ur_scale >= 0.45, "the ball shrinks as yarn is used (%.2f -> %.2f)" % [_kn_scale0, player.ur_scale])
		260:
			var d := Vector2(player.global_position.x - _kn_last_head.x, player.global_position.z - _kn_last_head.z).length()
			check(not player.unravelling and player.form == Player.Form.FOOT and d < 0.5, "RT released on solid ground: bear form at the needle head (%.2f m off)" % d)
		270:
			_kn_tp(Vector3(300.0, 0.85, 312.0))
		380:
			check(player.global_position.z > 306.2 and not player.unravelling, "walking into the needle-eye wall is blocked (z=%.2f)" % player.global_position.z)
		505:
			check(player.global_position.z < 305.0 and not player.unravelling and player.deaths == _kn_deaths, "the unravelling needle passes through the eye (z=%.2f)" % player.global_position.z)
		520:
			_kn_tp(Vector3(286.0, 0.85, 312.0))
		820:
			check(player.unravelling and absf(player.ur_head.x - 290.0) < 0.5 and player.ur_head.z < 299.5, "guide holes threaded the needle round the corner (head %s)" % [player.ur_head])
		840:
			check(not player.unravelling and player.form == Player.Form.FOOT, "ravelled after the guide holes")
		850:
			_kn_tp(Vector3(310.0, 0.85, 316.0))
			_kn_min_scale = 1.0
		859:
			_kn_start = player.global_position
		1100:
			check(player.unravelling and _kn_min_scale < 0.7, "still unravelling mid-run (scale %.2f)" % _kn_min_scale)
		1225:
			check(not player.unravelling and player.form == Player.Form.FOOT and player.global_position.distance_to(_kn_start) < 0.3, "out of yarn: back at the start (%.2f m off)" % player.global_position.distance_to(_kn_start))
			check(_kn_min_scale < 0.5, "the ball shrank almost to its minimum (%.2f)" % _kn_min_scale)
		1240:
			_kn_tp(Vector3(300.0, 0.85, 310.0))
		1430:
			check(not player.unravelling and player.form == Player.Form.FOOT and absf(player.global_position.z - 302.55) < 0.5, "the needle stuck in felt: ravelled there (z=%.2f)" % player.global_position.z)
		1500:
			autotest_done()


func _yo_respawn(p: Vector3) -> void:
	player.respawn(Transform3D(Basis.IDENTITY, p), 0)


func _yo_teleport(p: Vector3) -> void:
	player.global_position = p
	player.velocity = Vector3.ZERO


var _dash_top := 0.0
var _dash_back := 0.0


func _aim_test_tick() -> void:
	match _tick:
		300:
			player.global_position = Vector3(-1.0, 0.85, 51.0)
			player.velocity = Vector3.ZERO
			rig.yaw = 0.0
	if _tick > 420 and _tick < 520:
		_dash_top = maxf(_dash_top, player.velocity.x)
		_dash_back = minf(_dash_back, player.velocity.x)
	if _tick == 520:
		check(_dash_top > 30.0, "ball dash speed %.1f m/s" % _dash_top)
		check(_dash_back < -20.0, "springs back off the wall at %.1f m/s" % -_dash_back)


func _autotest_tick() -> void:
	if _tick == 3:
		check(BulletEmitter.least_gap(get_tree()) >= float(Rules.design["bullets"]["min_pattern_gap"]) - 0.01, "bullet patterns never touch (closest %.1f m)" % BulletEmitter.least_gap(get_tree()))
	if "--autotest-gaps" in OS.get_cmdline_user_args():
		var pz := player.global_position
		if _tick == 2:
			player.global_position = Vector3(0, -1.65, -57.5)
		elif _tick == 390:
			check(player.deaths == 0 and pz.z < -68.6 and pz.z > -78.6 and pz.y > -4.0, "section 3: a full charge lands on the pad (%s)" % pz)
			player.global_position = Vector3(0, 7.85, -96.0)
			player.velocity = Vector3.ZERO
		elif _tick == 800:
			check(player.deaths == 0 and pz.z < -105.6 and pz.z > -111.6 and pz.y > 4.0, "section 6: a full charge lands on the pad (%s)" % pz)
	if "--autotest-aim" in OS.get_cmdline_user_args():
		_aim_test_tick()
	_tick += 1
	if _tick % 30 == 0:
		var p := player.global_position
		print("[t=%d] pos=(%.2f, %.2f, %.2f) vel=(%.1f, %.1f, %.1f) form=%s floor=%s deaths=%d" % [
			_tick, p.x, p.y, p.z, player.velocity.x, player.velocity.y, player.velocity.z,
			"FOOT" if player.form == Player.Form.FOOT else "MARBLE", player.is_on_floor(), player.deaths])
	if _tick % 60 == 0 and "--autotest-facing" in OS.get_cmdline_user_args():
		var v := player.get("_visual") as Node3D
		var face := v.global_transform.basis.z
		var cam := get_viewport().get_camera_3d().global_position - player.global_position
		print("[t=%d] FACING facing=(%.2f,%.2f) face_axis=(%.2f,%.2f) vel=(%.1f,%.1f) face_dot_cam=%.2f" % [
			_tick, player.facing.x, player.facing.z, face.x, face.z, player.velocity.x, player.velocity.z,
			Vector2(face.x, face.z).normalized().dot(Vector2(cam.x, cam.z).normalized())])
	if "--autotest-tools" in OS.get_cmdline_user_args():
		if _tick == 50:  # wheel held 10-40 pointing right, released at 40: spare buttons
			check(player.tool == "buttons", "tool wheel picked spare buttons (tool=%s)" % player.tool)
		elif _tick == 65:
			check(player.tool == "scissors", "scissors selected (tool=%s)" % player.tool)
		elif _tick == 480:
			check(_snipped, "scissors finished the cut")
			check(player.global_position.z > 70.8, "walked through the cut paper wall (z=%.2f, wall at 70.1)" % player.global_position.z)
	if "--autotest-pawn" in OS.get_cmdline_user_args():
		if _tick == 45:
			set_meta("pawn_x0", player.global_position.x)
		elif _tick == 120:
			var dx: float = player.global_position.x - float(get_meta("pawn_x0"))
			check(dx > 1.2, "pawn en passant side-hop dx=%.2f" % dx)
		elif _tick == 245:
			check(player.stamping and player.velocity.y < -20.0, "pawn tap-down stamp vy=%.1f stamping=%s" % [player.velocity.y, player.stamping])
	if "--autotest-character" in OS.get_cmdline_user_args():
		_character_checks()
		return
	if "--autotest-yeoyo" in OS.get_cmdline_user_args():
		_yeoyo_checks()
	if "--autotest-taw" in OS.get_cmdline_user_args():
		_taw_checks()
	if _tick == 590 and "--autotest-fall" in OS.get_cmdline_user_args():  # respawned and standing: must face away from the camera
		var km := player.get("_knit_model") as Node3D
		var fwd: Vector3 = km.global_basis.z if km != null else Vector3.ZERO
		check(player.facing.z < -0.9 and fwd.z < -0.9, "fall respawn faces away from the camera (facing=%s model=%s)" % [player.facing, fwd])
	if _tick == 800 and "--autotest-tape" in OS.get_cmdline_user_args():
		check(get_tree().get_nodes_in_group("tape").size() > 0, "dispenser tape stuck to the far ledge")
	if _tick == 480 and "--autotest-bridge" in OS.get_cmdline_user_args():
		check(player.global_position.x > 15.0 and player.global_position.y > 0.5, "walked across the tape bridge (pos=%s)" % [player.global_position])
	if _tick == 148 and "--autotest-crafts" in OS.get_cmdline_user_args():  # on to the droppable panel (in the air, level with the plank)
		player.global_position = Vector3(15.5, 3.8, 50.9)
		player.set("facing", Vector3.LEFT)
		rig.yaw = PI * 0.5
	if _tick == 300 and "--autotest-crafts" in OS.get_cmdline_user_args():
		for pnl in get_tree().get_nodes_in_group("droppable"):
			var pp: Vector3 = (pnl as Node3D).global_position
			check(pp.y < 2.0, "droppable panel fell (y=%.2f pin_out=%s)" % [pp.y, player.pin_out])
	if "--autotest-paint" in OS.get_cmdline_user_args():
		var y := player.global_position.y
		if _tick < 150:
			_paint_max[0] = maxf(_paint_max[0], y)
		elif _tick > 175 and _tick < 420:
			_paint_max[1] = maxf(_paint_max[1], y)
		if _tick == 170:
			var pads := get_tree().get_nodes_in_group("paintable")
			check(pads[0].get("painted") and pads[0].is_in_group("jelly"), "felt pad painted into jelly")
		if _tick == 420:
			check(_paint_max[1] > 5.5 and _paint_max[0] < 4.0, "felt deadens, jelly bounces (felt max_y=%.2f jelly max_y=%.2f)" % [_paint_max[0], _paint_max[1]])
	if _tick == 600:
		var placed := get_tree().get_nodes_in_group("placed_checker").size()
		var kinged := get_tree().get_nodes_in_group("kinged").size()
		print("placed checkers=%d kinged=%d stack=%d" % [placed, kinged, player.checker_stack])
	if _tick == 480 and "--autotest-arena" in OS.get_cmdline_user_args():
		check(in_arena and player.infinite_checkers and "king" in player.pieces_owned, "walked back into the practice arena (pieces=%s)" % [player.pieces_owned])
	if _tick % 20 == 0 and player.taping:
		print("[t=%d] HEAD %s heading %s" % [_tick, player.tape_head, player.tape_heading])
	if _tick == 450:
		var p := player.global_position
		if "--autotest-bullets" in OS.get_cmdline_user_args():
			check(p.z < -211.0, "blinked through the first bullet wall (z=%.2f)" % p.z)
		elif "--autotest-swing" in OS.get_cmdline_user_args():
			check(p.x > 30.6 and p.y > 0.0, "swung across the gap onto the far ledge (pos=%s)" % [p])
		elif "--autotest-yarn" in OS.get_cmdline_user_args():
			check(seen("Fling!"), "yarn latch flung the ball")
	if "--autotest-balloons" in OS.get_cmdline_user_args():
		_balloon_checks()
	if "--autotest-knit" in OS.get_cmdline_user_args():
		_knit_checks()
	if _tick >= (1960 if "--autotest-yeoyo" in OS.get_cmdline_user_args() else 900) and not "--autotest-balloons" in OS.get_cmdline_user_args() and not "--autotest-taw" in OS.get_cmdline_user_args() and not "--autotest-knit" in OS.get_cmdline_user_args() and not "--autotest-character" in OS.get_cmdline_user_args():
		var args := OS.get_cmdline_user_args()
		if "--autotest" in args:
			check(player.deaths == 0 and seen("PERFECT"), "move check: no deaths and a PERFECT tap (deaths=%d)" % player.deaths)
		elif "--autotest-pieces" in args:
			var placed := get_tree().get_nodes_in_group("placed_checker").size()
			var kinged := get_tree().get_nodes_in_group("kinged").size()
			check(seen("CHECK!"), "blink into a hazard is refused")
			check(placed >= 3 and kinged >= 1 and player.deaths == 0, "buttons tossed, dropped and kinged (placed=%d kinged=%d)" % [placed, kinged])
		elif "--autotest-runner" in args:
			check(player.global_position.x > -10.0 and player.deaths == 0, "rolled down the marble run (pos=%s)" % [player.global_position])
		autotest_done()
