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
const ARENA_HINT := "Every move is unlocked here and checkers are infinite. Die and you respawn in the arena.\n" \
	+ "Stations: glass to break with a PERFECT landing (left), a wall-rebound CHIMNEY (back left), BLINK fences and a check zone (centre),\n" \
	+ "JELLY trampolines to high ledges (centre back), a slope + kicker for ROLL / POP / CHARGE LAUNCH (right),\n" \
	+ "a high ledge for CHECKER stacks (right), two ROOK TURRETS for bullet-hell blink practice (back),\n" \
	+ "PIVOT PINS for Knit's swing (right middle) and two pedestals by the entrance to switch between KNIT and TAW.\n" \
	+ "Walk back onto the start pad to return to the course."

var in_arena: bool = false
var arena_spawn := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.85, 10.5))
var _pieces_before_arena: Array[String] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var board := BoardBase.board_arg(args)
	if board > 0:  # `-- --board 1` / `-- --autotest-board`: straight into the board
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
			{"from": 5, "to": 1000, "input": "curl"},
			{"from": 5, "to": 120, "input": "move", "value": Vector2(0, 1)},  # nudge into the trough
		])
	elif "--autotest-yarn" in args:
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(8.0, 0.85, 18.0)  # 3 m in front of a pin
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 5, "to": 700, "input": "curl"},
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
			{"from": 20, "to": 200, "input": "curl"},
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
	elif "--autotest-pose" in args:  # stands facing the camera, jumps, curls: for checking the look
		_autotest = true
		player.grant_piece("king")
		player.set("facing", Vector3.BACK)
		(player.get("_visual") as Node3D).rotation.y = 0.0  # face the camera
		player.input_source = ScriptedInputSource.new([
			{"from": 90, "to": 130, "input": "jump"},
			{"from": 158, "to": 162, "input": "move", "value": Vector2(1, 0)},
			{"from": 160, "to": 161, "input": "blink"},                         # Dama only: the ghosting blink
			{"from": 200, "to": 330, "input": "curl"},
			{"from": 230, "to": 300, "input": "move", "value": Vector2(1, 0)},  # aim right...
			{"from": 230, "to": 300, "input": "b"},                             # ...and charge (Knit's yarn follows the arc)
			{"from": 360, "to": 420, "input": "move", "value": Vector2(1, 0)},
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
	elif "--autotest-crafts" in args:  # Knit auto-aims her one pin into cork, pulls it back, then pulls a pin out of the droppable panel
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(-12.0, 0.85, 59.0)
		rig.yaw = PI * 0.5  # face the cork wall (-X)
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 15, "input": "fire"},     # auto-aim and fire the pin into the cork wall
			{"from": 50, "to": 51, "input": "x"},     # pull it back
			{"from": 70, "to": 75, "input": "fire"},     # fire again
			{"from": 90, "to": 91, "input": "x"},     # pull again
			{"from": 150, "to": 155, "input": "fire"},   # (teleported to the droppable panel) fire into the cork plank
			{"from": 190, "to": 191, "input": "x"},   # pull: the plank falls
			{"from": 240, "to": 241, "input": "color"},
		])
	elif "--autotest-tape" in args:  # steer tape from the dispenser round the wall
		_autotest = true
		_enter_arena()
		player.global_position = Vector3(13.4, 3.85, 74.0)
		player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 11, "input": "y"},
			{"from": 20, "to": 52, "input": "move", "value": Vector2(-1, 0)},   # turn towards +Z (round the wall end)
			{"from": 160, "to": 230, "input": "move", "value": Vector2(-1, 0)}, # turn back down to the far ledge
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
				print("cut finished t=%d" % _tick))
		player.input_source = ScriptedInputSource.new([
			{"from": 10, "to": 40, "input": "wheel"},
			{"from": 15, "to": 40, "input": "move", "value": Vector2(1, 0)},  # point right on the wheel: spare buttons
			{"from": 60, "to": 61, "input": "select", "value": "scissors"},
			{"from": 70, "to": 71, "input": "x"},                             # cut along the dotted line
			{"from": 335, "to": 365, "input": "move", "value": Vector2(1, 0)},  # step to the middle of the opening
			{"from": 370, "to": 460, "input": "move", "value": Vector2(0, -1)}, # walk through the opening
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
			{"from": 20, "to": 130, "input": "curl"},
			{"from": 160, "to": 161, "input": "x"},                # paint the pad
			{"from": 180, "to": 200, "input": "jump"},             # jelly: the ball bounces high
			{"from": 190, "to": 400, "input": "curl"},
		])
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
		get_tree().create_timer(4.0).timeout.connect(func() -> void: print("in_arena=%s pieces=%s infinite=%s" % [in_arena, player.pieces_owned, player.infinite_checkers]))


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
	form = ("Knit, " if player.character == "knit" else "Taw, ") + form
	if player.latched:
		form += " (swinging)"
	var where := "Practice arena" if in_arena else "Section %d / %d" % [current + 1, sections.size()]
	form = "Tool: %s\n%s" % [Player.TOOL_NAMES[player.tool], form]
	hud.set_status("Form: %s\nPieces: %s\nAir charge: %s    Blink: %s\nPerfect chain: %d\nDeaths: %d    Tokens: %d (+%d held)\n%s" % [
		form, pieces, "ready" if player.charge_ready else "used", blink,
		player.perfect_chain, player.deaths, tokens_banked, tokens_pending.size(), where])
	match player.tool:
		"pins":
			hud.set_checkers("out" if player.pin_out else "in hand", true, "PIN")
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
		"Move: Left stick / WASD.  Camera: Right stick / Arrow keys.\n"
		+ "Jump: A / Space. Hold for a full jump, tap for a short hop. Press again in the air to DOUBLE JUMP.\n"
		+ "You can still jump a split second after leaving a ledge, and an early press is remembered.\n"
		+ "Gaps get wider and landings smaller. Die and you're back here instantly.\n"
		+ "Restart a section any time: Back / Backspace.\n"
		+ "PRACTICE ARENA: walk backwards off this pad to try every move freely.\n"
		+ "SECRET: something odd sticks out under the first platform...",
		Vector3(0, 0, 0), Vector2(6, 6), Vector3(0, 0.85, 1.5))
	b.plat(0, 0.0, -6.5, -9.5, 3.0, C_CARD)
	b.block(0.9, 1.5, -0.6, 0.0, -9.5, -9.9, LevelBuilder.RED_WOOD)  # the tell
	b.plat(0, -2.5, -10.5, -12.3, 2.0, LevelBuilder.JELLY, ["jelly"])  # notch ledge (jelly)
	b.token(Vector3(0, -1.6, -11.4), self)
	b.plat(0, 0.0, -13.3, -16.0, 3.0, C_CARD)
	b.plat(0, 0.5, -20.0, -22.4, 2.4, C_CARD)

	# ---- 2: The Marble: curl, roll & pop --------------------------------
	b.plat(0, 2.0, -24.4, -28.4, 6.0, C_PAD)
	_section("2 - THE MARBLE: CURL, ROLL & POP",
		"Hold RT or LT (Shift / Ctrl) to curl into the Marble. Let go to stand back up. As the Marble, A jumps.\n"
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
		"As the Marble ON THE GROUND: hold B or X (Q / E) to charge, release when you're ready to launch.\n"
		+ "The big arrow shows exactly where you'll go: aim it with the stick (charges only go flat).\n"
		+ "Too little charge falls short of the gap, so charge most of the way.\n"
		+ "The grey felt pad kills all bounce, so you stop dead on it.",
		Vector3(0, -2.5, -56.6), Vector2(6, 6), Vector3(0, -1.65, -54.6))
	b.ramp(Vector3(0, -2.5, -59.6), Vector3(0, -1.3, -62.1), 4.0, C_ORG, 0.5)
	b.plat(0, -4.0, -68.6, -74.6, 6.0, LevelBuilder.FELT, ["felt"])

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

	# ---- 6: Air charge -----------------------------------------------------
	b.plat(0, 7.0, -92.6, -98.6, 6.0, C_PAD)
	_section("6 - CHARGE & JELLY",
		"As the Marble ON THE GROUND, hold B / Q to charge, aim with the stick, and let go to launch.\n"
		+ "The yarn shows your line. Charges only work from the ground, and only go flat (horizontal).\n"
		+ "Stronger the longer you hold (full at 0.5 s). It never fires by itself.\n"
		+ "One per jump. It refills when you land OR on any PERFECT rebound.\n"
		+ "Part 1: charge on the ledge and launch across the gap.\n"
		+ "Part 2: roll off fast onto the pink jelly: it bounces you high and your rolling speed carries you across.",
		Vector3(0, 7.0, -95.6), Vector2(6, 6), Vector3(0, 7.85, -94.0))
	b.plat(0, 4.5, -105.6, -111.6, 4.0, C_GRN)  # 7 m gap: a full ground charge clears it
	b.plat(0, 0.0, -113.6, -117.6, 4.0, LevelBuilder.JELLY, ["jelly"])

	# ---- 7: King -----------------------------------------------------------
	b.plat(0, 1.5, -124.6, -129.6, 6.0, C_PAD)
	_section("7 - BUTTON: THE SNAP",
		"Knit's TOOLS are on the D-pad (keys 1-4): up = pins, right = spare buttons, down = scissors, left = tape. X / E uses the tool.\n"
		+ "B / Q = BLINK, any time, no tool needed (the gold pedestal just adds the crown).\n"
		+ "SNAP (on foot): B / Q (+ stick) = snap like a press-stud one square (2 m) in any of 8 directions. You keep your speed.\n"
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
		"Step on the red pedestal to unlock SPARE BUTTONS. D-pad right (key 2) selects them.\n"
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
	b.plat(0, 6.5, -224.1, -236.1, 9.0, C_WALL)
	b.rook_turret(Vector3(0, 6.5, -225.0), {"pattern": "wall", "direction": Vector3.BACK, "width": 6.0,
		"rows": [0.4, 1.3, 2.2], "speed": 4.5, "period": 1.6, "phase": 0.5, "max_distance": 24.8})
	b.rook_turret(Vector3(0, 6.5, -231.1), {"pattern": "spiral", "rows": [0.6, 1.5], "speed": 5.0,
		"period": 0.08, "arms": 3, "spin": 1.3, "max_distance": 5.2})
	b.plat(0, 6.5, -236.1, -240.1, 6.0, LevelBuilder.GOLD)
	b.finish(Vector3(0, 6.5, -238.6), self)


# ---------------------------------------------------------------- the practice arena (behind the start)

## Visual-only scenery well below and outside the lab: turquoise felt slab, embroidered backdrop ring, felt trees.
func _build_scenery() -> void:
	var c := Vector3(0, -15.0, -80.0)  # lab spans x +-21, z 80 .. -240; slab is 80 x 360 m, no collision
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(150, 1, 400)
	slab.mesh = bm
	slab.material_override = CraftMat.meadow()
	add_child(slab)
	slab.position = c - Vector3(0, 0.5, 0)
	LevelBuilder.embroidery_backdrop(self, c, 68.0, c.y, 30, 190.0 / 68.0)
	LevelBuilder.scatter_felt_trees(self, c, 40.0, 64.0, c.y, 30, 4321, 190.0 / 68.0)


## The craft yard (north of the arena): soft materials for Knit's pins, a paper flap, a felt crate, sticky tape.
func _build_craft_yard() -> void:
	var cork := Color(0.74, 0.55, 0.36)
	b.block(-20.0, 20.0, -1.0, 0.0, 48.6, 80.0, Color(0.93, 0.9, 0.84))
	b.block(-20.6, -20.0, 0.0, 0.6, 48.6, 80.6, C_WALL)
	b.block(20.0, 20.6, 0.0, 0.6, 48.6, 80.6, C_WALL)
	b.block(-20.6, 20.6, 0.0, 0.6, 80.0, 80.6, C_WALL)
	b.label(Vector3(0.0, 4.0, 50.0), "CRAFT YARD\nKnit: D-pad up = pins. X fires your ONE pin at the green target (CORK, FELT and PAPER only).\nPress X again to pull it back. B always blinks")
	# pin gallery: a cork wall and a cork ceiling to swing from
	b.block(-18.0, -16.0, 0.0, 9.0, 52.0, 66.0, cork, ["soft"])
	b.block(-16.0, -6.0, 8.0, 8.6, 52.0, 66.0, cork, ["soft"])
	b.block(-6.0, -5.0, 0.0, 8.0, 52.0, 53.0, cork)
	b.label(Vector3(-11.0, 6.0, 58.0), "PIN GALLERY\nFire your pin (X) into the cork ceiling,\nthen jump and hold X to swing from it")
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
	b.label(Vector3(10.0, 5.5, 66.0), "FELT CRATE\nStand by the ledge, fire your pin (X) into the crate,\npress X again to pull it over, then climb")
	# sticky tape: steer it round the wall to the far ledge
	b.block(12.0, 16.0, 0.0, 3.0, 72.0, 76.0, C_CARD)
	b.block(2.0, 6.0, 0.0, 3.0, 72.0, 76.0, C_GRN)
	b.block(7.0, 11.0, 0.0, 6.0, 68.0, 76.5, C_WALL)
	b.tape_dispenser(Vector3(12.5, 3.0, 74.0), Vector3.LEFT)
	b.paper_wall(-10.0, -6.0, 0.0, 4.0, 70.0, 70.2)
	b.block(-10.6, -10.0, 0.0, 4.0, 70.0, 76.0, C_WALL)
	b.block(-6.0, -5.4, 0.0, 4.0, 70.0, 76.0, C_WALL)
	b.block(-10.6, -5.4, 4.0, 4.4, 70.0, 76.0, C_WALL)
	b.token(Vector3(-8.0, 1.2, 74.0), self)
	b.label(Vector3(-8.0, 5.5, 69.0), "SCISSORS\nD-pad down for scissors, stand at the dotted line, press X: cut along the dotted line")
	b.label(Vector3(9.0, 8.0, 77.0), "STICKY TAPE (anyone)\nStand at the dispenser, press Y / F, steer the tape\nround the wall until it sticks to the far ledge\n(Or D-pad left for the tape tool: X lays tape from your feet)")
	# a cork plank hung high on a wall: pull your pin out of it and it falls into a step up to the ledge with the token
	b.block(8.0, 10.0, 0.0, 8.0, 49.0, 56.0, C_WALL)
	b.block(10.0, 13.0, 0.0, 4.6, 52.6, 56.0, C_GRN)
	b.droppable_panel(Vector3(10.8, 5.0, 50.9), Vector3(1.6, 1.4, 3.0), cork)
	b.token(Vector3(11.5, 5.4, 54.3), self)
	# paint brush: paint the felt pad pink, then bounce off it as the Marble up to the ledge (felt alone just deadens the ball)
	b.paint_pad(Vector3(-15.5, 0.075, 72.5), Vector3(4.0, 0.15, 3.0))
	b.block(-19.5, -11.5, 0.0, 5.0, 76.0, 79.5, C_GRN)
	b.token(Vector3(-15.5, 5.6, 77.8), self)
	b.label(Vector3(-15.5, 7.5, 71.0), "PAINT BRUSH
Hold LB, pick the brush. Stand on the felt pad (pink border), press X: it becomes JELLY.
Jump, curl, land on it: jelly bounces the Marble up to the ledge. X again washes it back")
	b.label(Vector3(14.0, 7.5, 51.0), "DROPPING PLANK\nFire your pin (X) into the cork plank, then press X again to pull it: it falls.\nClimb the new step to reach the ledge")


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
	b.section_trigger(-1, Vector3(0, 6.0, 44.0), Vector3(40.0, 12.0, 72.0), self)
	b.signpost(Vector3(-6.0, 5.0, 16.0), ARENA_TITLE + "\n" + ARENA_HINT)

	# sticky tape practice: two platforms, a 6 m gap
	b.block(5.0, 9.0, 0.0, 1.0, 8.5, 11.5, C_CARD)
	b.block(15.0, 19.0, 0.0, 1.0, 8.5, 11.5, C_CARD)
	b.label(Vector3(12.0, 5.0, 10.0), "STICKY TAPE: stand at the edge and press X (tape tool, D-pad left). It bridges to a platform at the same height.")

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
	b.label(Vector3(18.0, 6.5, 44.0), "ROLL, POP & CHARGE\nRT or LT to curl, hold B or X to charge")

	# checker ledge (right)
	b.block(9.0, 13.0, 0.0, 4.0, 30.0, 34.0, C_PUR)
	b.label(Vector3(11.0, 6.5, 32.0), "SPARE BUTTONS: D-pad right, then X (infinite here)\nAir = drop, ground = toss, blink (B) onto one")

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
	b.label(Vector3(-18.5, 10.5, 22.0), "MARBLE RUNNER\nClimb the tower from the glass platform,\ncurl up and roll down")

	# characters: step on a pedestal to switch (Knit has every move plus yarn; Taw has the old set)
	b.character_pedestal(Vector3(-6.0, 0.0, 13.0), "taw", Color(0.25, 0.45, 1.0))
	b.label(Vector3(-6.0, 3.0, 13.0), "TAW\nthe old all-rounder")
	b.character_pedestal(Vector3(0.0, 0.0, 13.5), "button", Color(0.15, 0.68, 0.7))
	b.label(Vector3(0.0, 3.0, 13.5), "BUTTON\nslow and precise: snap + spare buttons")
	b.character_pedestal(Vector3(6.0, 0.0, 13.0), "knit", Color(1.0, 0.55, 0.82))
	b.label(Vector3(6.0, 3.0, 13.0), "KNIT\nfast: charge + pin swing")

	# pivot pins for Knit's swing (right middle)
	for pp in [Vector3(8.0, 0.0, 15.0), Vector3(12.5, 0.0, 21.0), Vector3(7.5, 0.0, 25.0), Vector3(12.0, 0.0, 27.5)]:
		b.pivot_pin(pp)
	b.label(Vector3(10.0, 4.8, 20.0), "PINS (Knit, X / E)\nAs the ball: hold X near a pin to spin round it, let go to FLING.\nOn foot: jump, then hold X under an overhead pin to hang")

	# the swing gap: overhead pins stuck in a cork beam across a 12 m drop (off the east edge)
	b.block(30.6, 37.0, -1.0, 0.0, 19.0, 27.0, C_GRN)
	b.block(19.0, 32.0, 7.4, 8.0, 22.6, 23.4, Color(0.72, 0.52, 0.34))  # cork beam
	b.block(31.2, 32.0, 0.0, 7.4, 22.6, 23.4, Color(0.72, 0.52, 0.34))  # post on the far side
	b.overhead_pin(Vector3(23.0, 7.0, 23.0), Vector3.DOWN)
	b.overhead_pin(Vector3(27.5, 7.0, 23.0), Vector3.DOWN)
	b.label(Vector3(25.0, 10.0, 23.0), "SWING GAP (Knit)\nJump off the edge, hold X near an overhead pin\nto hang and swing, let go to fling across")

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
		{"from": 260, "to": 700, "input": "curl"},           # Marble
		{"from": 300, "to": 372, "input": "b"},              # ground charge 0.6 s, launch forward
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


var _paint_max := [0.0, 0.0]  # --autotest-paint: highest point on felt, then on jelly


func _autotest_tick() -> void:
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
	if _tick == 480 and "--autotest-tools" in OS.get_cmdline_user_args():
		print("tools walk final pos=%s (wall at z=70.1)" % [player.global_position])
	if "--autotest-pawn" in OS.get_cmdline_user_args():
		if _tick == 45:
			set_meta("pawn_x0", player.global_position.x)
		elif _tick == 120:
			var dx: float = player.global_position.x - float(get_meta("pawn_x0"))
			print("pawn hop dx=%.2f %s" % [dx, "OK" if dx > 1.2 else "BAD"])
		elif _tick == 245:
			print("pawn stamp vy=%.1f stamping=%s %s" % [player.velocity.y, player.stamping, "OK" if player.stamping and player.velocity.y < -20.0 else "BAD"])
	if _tick == 590 and "--autotest-fall" in OS.get_cmdline_user_args():  # respawned and standing: must face away from the camera
		var km := player.get("_knit_model") as Node3D
		var fwd: Vector3 = km.global_basis.z if km != null else Vector3.ZERO
		print("fall respawn facing %s (facing=%s model=%s)" % ["OK" if player.facing.z < -0.9 and fwd.z < -0.9 else "BAD", player.facing, fwd])
	if _tick == 480 and "--autotest-bridge" in OS.get_cmdline_user_args():
		print("bridge walk final pos=%s" % [player.global_position])
	if _tick == 100 and "--autotest-crafts" in OS.get_cmdline_user_args():  # on to the droppable panel
		player.global_position = Vector3(15.5, 0.85, 50.9)
		player.set("facing", Vector3.LEFT)
		rig.yaw = PI * 0.5
	if _tick == 300 and "--autotest-crafts" in OS.get_cmdline_user_args():
		for pnl in get_tree().get_nodes_in_group("droppable"):
			var pp: Vector3 = (pnl as Node3D).global_position
			print("panel %s y=%.2f pin_out=%s" % ["dropped" if pp.y < 2.0 else "NOT dropped", pp.y, player.pin_out])
	if "--autotest-paint" in OS.get_cmdline_user_args():
		var y := player.global_position.y
		if _tick < 150:
			_paint_max[0] = maxf(_paint_max[0], y)
		elif _tick > 175 and _tick < 420:
			_paint_max[1] = maxf(_paint_max[1], y)
		if _tick == 170:
			var pads := get_tree().get_nodes_in_group("paintable")
			print("pad painted=%s jelly=%s" % [pads[0].get("painted"), pads[0].is_in_group("jelly")])
		if _tick == 420:
			print("paint felt max_y=%.2f jelly max_y=%.2f -> %s" % [_paint_max[0], _paint_max[1],
				"PAINT OK" if _paint_max[1] > 5.5 and _paint_max[0] < 4.0 else "PAINT BAD"])
	if _tick == 600:
		var placed := get_tree().get_nodes_in_group("placed_checker").size()
		var kinged := get_tree().get_nodes_in_group("kinged").size()
		print("placed checkers=%d kinged=%d stack=%d" % [placed, kinged, player.checker_stack])
	if _tick >= 900:
		print("AUTOTEST DONE deaths=%d" % player.deaths)
		get_tree().quit()
