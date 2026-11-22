extends Node3D
## TL-00 Move Lab: a hand-built, deliberately tricky test level that teaches every decided move.
## Each section has a sign in the world and the same explanation in the HUD.
## Run with `-- --autotest` to drive the player with a scripted input sequence and print its state.

const KILL_Y := -22.0

const C_CARD := Color(0.92, 0.78, 0.55)
const C_PAD := Color(0.55, 0.85, 1.0)
const C_BLUE := Color(0.35, 0.62, 0.98)
const C_YEL := Color(1.0, 0.8, 0.25)
const C_GRN := Color(0.42, 0.82, 0.45)
const C_ORG := Color(1.0, 0.56, 0.26)
const C_PUR := Color(0.64, 0.48, 0.95)
const C_IVORY := Color(0.96, 0.94, 0.88)
const C_WALL := Color(0.78, 0.7, 0.92)

var b: LevelBuilder
var player: Player
var rig: CameraRig
var hud: Hud
var sections: Array = []  # [{title, hint, spawn}]
var current: int = 0
var section_stack: int = 0
var tokens_banked: int = 0
var tokens_pending: Array = []
var start_ms: int = 0
var finished: bool = false

var _autotest: bool = false
var _tick: int = 0


func _ready() -> void:
	add_to_group("level")
	b = LevelBuilder.new(self)
	b.environment()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	rig = CameraRig.new()
	add_child(rig)
	rig.target = player
	hud = Hud.new()
	add_child(hud)
	player.died.connect(_on_player_died)
	player.feedback.connect(hud.flash)
	_build()
	enter_section(0, true)
	player.respawn(sections[0]["spawn"], 0)
	rig.snap_to_target()
	start_ms = Time.get_ticks_msec()
	if "--autotest" in OS.get_cmdline_user_args():
		_start_autotest()
	elif "--autotest-pieces" in OS.get_cmdline_user_args():
		_start_autotest_pieces()


func _physics_process(_delta: float) -> void:
	if player.global_position.y < KILL_Y:
		player.die()
	_refresh_hud()
	if _autotest:
		_autotest_tick()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()


# ---------------------------------------------------------------- sections & death

func _section(title: String, hint: String, pad_center_top: Vector3, pad_size: Vector2, spawn: Vector3) -> void:
	var i := sections.size()
	sections.append({"title": title, "hint": hint, "spawn": Transform3D(Basis.IDENTITY, spawn)})
	b.section_trigger(i, pad_center_top + Vector3(0, 2.0, 0), Vector3(pad_size.x, 4.0, pad_size.y), self)
	b.signpost(pad_center_top + Vector3(-6.2, 3.4, 0), title + "\n" + hint)


func enter_section(i: int, force: bool = false) -> void:
	if i <= current and not force:
		return
	current = i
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
	for n in get_tree().get_nodes_in_group("resettable"):
		n.call("reset")
	player.respawn(sections[current]["spawn"], section_stack)
	rig.snap_to_target()


func token_collected(t: Node) -> void:
	tokens_pending.append(t)
	hud.flash("Token! (banked at the next section)", LevelBuilder.GOLD)


func place_checker(center: Vector3) -> void:
	var best: Node3D = null
	for c in get_tree().get_nodes_in_group("placed_checker"):
		var cn := c as Node3D
		if cn.is_queued_for_deletion():
			continue
		var d := Vector2(cn.global_position.x - center.x, cn.global_position.z - center.z).length()
		if d < 0.8 and absf(cn.global_position.y - center.y) < 0.8:
			if best == null or cn.global_position.y > best.global_position.y:
				best = cn
	if best != null:
		b.placed_checker(best.global_position + Vector3(0, 0.3, 0), true)
	else:
		b.placed_checker(center, false)


func finish() -> void:
	if finished:
		return
	finished = true
	var secs := (Time.get_ticks_msec() - start_ms) / 1000.0
	hud.set_section("BOARD CLEARED!", "Deaths: %d\nTime: %.1f s\nTokens: %d / 3\n\nEvery move works. Press Back / Backspace to replay the last section, or Esc to quit." % [player.deaths, secs, tokens_banked + tokens_pending.size()])
	hud.flash("BOARD CLEARED!", LevelBuilder.GOLD)


func _refresh_hud() -> void:
	var pieces := "none yet"
	if not player.pieces_owned.is_empty():
		pieces = ""
		for i in player.pieces_owned.size():
			var n := player.pieces_owned[i].capitalize()
			pieces += ("[%s]  " % n) if i == player.piece_index else ("%s  " % n)
	var form := "Pawn" if player.form == Player.Form.FOOT else "Marble"
	if player.primed:
		form += " (primed)"
	if player.air_charging:
		form += " (charging)"
	hud.set_status("Form: %s\nPieces: %s\nCheckers: %d / %d\nAir Charge: %s    Blink: %s\nPerfect chain: %d\nDeaths: %d    Tokens: %d (+%d held)\nSection %d / %d" % [
		form, pieces, player.checker_stack, player.checker_max,
		"ready" if player.air_charge_ready else "used",
		"ready" if player.king_air_ready else "used",
		player.perfect_chain, player.deaths, tokens_banked, tokens_pending.size(),
		current + 1, sections.size()])


# ---------------------------------------------------------------- the level

func _build() -> void:
	# ---- 1: Run & Jump --------------------------------------------------
	b.plat(0, 0.0, 3.0, -3.0, 6.0, C_PAD)
	_section("1 - RUN & JUMP",
		"Move: Left stick / WASD.  Camera: Right stick / Arrow keys.\n"
		+ "Jump: A / Space. Hold for a full jump, tap for a short hop.\n"
		+ "You can still jump a split second after leaving a ledge, and an early press is remembered.\n"
		+ "Gaps get wider and landings smaller. Die and you're back here instantly.\n"
		+ "Restart a section any time: Back / Backspace.\n"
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
		"Hold RT / Shift to curl into the Marble. Let go to stand back up.\n"
		+ "Roll down the slope to build speed: the Marble keeps its momentum.\n"
		+ "POP: let go of RT / Shift while in the AIR for a small hop that keeps all your speed.\n"
		+ "The gap at the bottom is too long to just roll off. Roll off the edge, THEN pop.",
		Vector3(0, 2.0, -26.4), Vector2(6, 4), Vector3(0, 2.85, -25.4))
	b.ramp(Vector3(0, 2.0, -28.4), Vector3(0, -2.0, -44.4), 4.0, C_YEL)
	b.plat(0, -2.0, -44.4, -48.4, 4.0, C_YEL)

	# ---- 3: Charge launch ------------------------------------------------
	b.plat(0, -2.5, -53.6, -59.6, 6.0, C_PAD)
	_section("3 - CHARGE LAUNCH",
		"As the Marble ON THE GROUND: hold A / Space to charge (up to 0.6 s), release to launch.\n"
		+ "Aim with the stick (no stick = the way you're facing).\n"
		+ "Only a FULL charge up the kicker ramp clears this gap.\n"
		+ "The grey felt pad kills all bounce, so you stop dead on it.",
		Vector3(0, -2.5, -56.6), Vector2(6, 6), Vector3(0, -1.65, -54.6))
	b.ramp(Vector3(0, -2.5, -59.6), Vector3(0, -1.3, -62.1), 4.0, C_ORG, 0.5)
	b.plat(0, -4.0, -68.6, -74.6, 6.0, LevelBuilder.FELT, ["felt"])

	# ---- 4: Prime, slam & rebound -----------------------------------------
	b.plat(0, -4.0, -74.6, -78.6, 6.0, C_PAD)
	_section("4 - PRIME, SLAM & REBOUND",
		"As the Marble in the AIR, TAP A / Space to PRIME: you'll rebound off the next surface.\n"
		+ "A ring shows where you'll land. It shrinks to nothing at impact and turns GREEN when it's time: tap then.\n"
		+ "PERFECT (last 0.1 s) = more height than you fell.  GOOD = less.  No tap = you just land.\n"
		+ "SLAM: LT / Ctrl drops you straight down, fast. Slam + Prime turns height into a big bounce.\n"
		+ "Drop into the pit, slam, prime, and rebound onto the HIGHER ledge ahead.\n"
		+ "SECRET: glass breaks if you slam it.",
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
		"A primed Marble rebounds off WALLS with a sharp CRACK. Perfect wall hits lift you higher.\n"
		+ "Start: jump, curl in the air, push toward a wall, and tap A / Space just before you hit it.\n"
		+ "Keep tapping just before each wall: crack, crack, crack. Every perfect in a row plays the next note.\n"
		+ "Pink jelly bands make any primed hit a perfect.  At the top, steer forward onto the ledge.\n"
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
	_section("6 - AIR CHARGE",
		"As the Marble in the AIR, HOLD A / Space: you hang almost still while it charges.\n"
		+ "Aim with the stick: push = that way (slightly upward). No stick = straight up. Hold LT / Ctrl = aim downward.\n"
		+ "Release to blast off: stronger the longer you hold (full at 0.5 s). Dots preview your path.\n"
		+ "One per jump. It refills when you land OR on any PERFECT rebound.\n"
		+ "Part 1: jump, curl, Air Charge across the gap.\n"
		+ "Part 2: drop onto the pink jelly (perfect rebound = Air Charge refilled), then Air Charge across again.",
		Vector3(0, 7.0, -95.6), Vector2(6, 6), Vector3(0, 7.85, -94.0))
	b.plat(0, 4.5, -107.6, -111.6, 4.0, C_GRN)
	b.plat(0, 0.0, -113.6, -117.6, 4.0, LevelBuilder.JELLY, ["jelly"])

	# ---- 7: King -----------------------------------------------------------
	b.plat(0, 1.5, -124.6, -129.6, 6.0, C_PAD)
	_section("7 - PROMOTION: KING",
		"Step on the gold pedestal to become the KING.\n"
		+ "KING'S STEP: X / E + stick = blink one square (2 m) in any of 8 directions. You keep your speed.\n"
		+ "Blinks pass through THIN YELLOW BARS (not solid walls). You're briefly invulnerable.\n"
		+ "CAN'T MOVE INTO CHECK: a blink into a hazard is refused. Find the safe square.\n"
		+ "One blink per jump (refills on landing or a perfect). Blink MID-JUMP to cross the long gap at the end.",
		Vector3(0, 1.5, -127.1), Vector2(6, 5), Vector3(0, 2.35, -125.4))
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
	_section("8 - PROMOTION: CHECKER",
		"Step on the red pedestal to gain the CHECKER. You keep the King: swap instantly with LB / RB (Q / R).\n"
		+ "Walk over or land on loose checkers to stack them on your head (max 8).\n"
		+ "X / E as Checker: in the AIR = drop one under your feet (a foothold = another jump). On the GROUND = drop one in front.\n"
		+ "Drop onto a placed checker to stack it: 2 high = KINGED, a springy jump (gold rim).\n"
		+ "Cross the big gap on footholds, then build your way up the wall. Run out and you're stuck, so don't waste them!",
		Vector3(0, 1.5, -154.1), Vector2(6, 4), Vector3(0, 2.35, -152.6))
	b.pedestal(Vector3(-1.8, 1.5, -154.6), "checker", Color(0.92, 0.16, 0.2))
	for x in [-0.6, 0.6, 1.8, 2.4]:
		b.checker_pickup(Vector3(x, 2.1, -155.4))
	b.plat(0, 1.5, -168.1, -172.1, 6.0, C_PUR)
	b.checker_pickup(Vector3(-1.0, 2.1, -170.0))
	b.checker_pickup(Vector3(1.0, 2.1, -170.0))

	# ---- 9: Finale ---------------------------------------------------------
	b.block(-3.0, 3.0, 0.5, 5.0, -172.1, -178.1, C_PAD)
	_section("9 - FINALE: SWAP!",
		"Everything at once. Jump off the edge, BLINK through the hanging bars mid-air (King),\n"
		+ "swap to the Checker (LB / RB), drop a foothold, jump again to the far platform.\n"
		+ "Then reach the gold flag on the high platform any way you like: Air Charge, blink or checkers.\n"
		+ "Swapping is instant and keeps your speed and charges.",
		Vector3(0, 5.0, -175.1), Vector2(6, 6), Vector3(0, 5.85, -173.4))
	b.checker_pickup(Vector3(-1.0, 5.6, -176.5))
	b.checker_pickup(Vector3(1.0, 5.6, -176.5))
	b.bars(-2.9, 2.9, -182.6, 3.0, 10.0)
	b.plat(0, 5.0, -187.1, -191.1, 5.0, C_GRN)
	b.plat(0, 6.5, -196.1, -200.1, 5.0, LevelBuilder.GOLD)
	b.finish(Vector3(0, 6.5, -198.1), self)


# ---------------------------------------------------------------- autotest

func _start_autotest() -> void:
	_autotest = true
	player.grant_piece("king")
	player.grant_piece("checker")
	player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
	player.input_source = ScriptedInputSource.new([
		{"from": 30, "to": 60, "input": "jump"},             # full jump
		{"from": 100, "to": 101, "input": "swap_prev"},      # -> King
		{"from": 110, "to": 111, "input": "ability"},        # blink forward on the ground
		{"from": 140, "to": 141, "input": "swap_next"},      # -> Checker
		{"from": 160, "to": 190, "input": "jump"},
		{"from": 180, "to": 181, "input": "ability"},        # no checkers yet: "stack empty"
		{"from": 260, "to": 700, "input": "curl"},           # Marble
		{"from": 300, "to": 372, "input": "jump"},           # ground charge 0.6 s, launch forward
		{"from": 380, "to": 381, "input": "jump"},           # prime in the air
		{"from": 400, "to": 460, "input": "jump"},           # Air Charge (hold), straight up
		{"from": 520, "to": 521, "input": "slam"},
	])


func _start_autotest_pieces() -> void:
	# Starts in front of the second fence in section 7 with both pieces and 3 checkers.
	_autotest = true
	player.grant_piece("king")
	player.grant_piece("checker")
	player.feedback.connect(func(text: String, _c: Color) -> void: print("[t=%d] feedback: %s" % [_tick, text]))
	player.global_position = Vector3(0.0, 2.3, -137.2)
	player.checker_stack = 3
	player.input_source = ScriptedInputSource.new([
		{"from": 20, "to": 21, "input": "swap_prev"},                      # -> King
		{"from": 30, "to": 31, "input": "ability"},                        # blink forward into the pins: CHECK!
		{"from": 40, "to": 61, "input": "move", "value": Vector2(1, 0)},   # walk right into the safe lane
		{"from": 118, "to": 122, "input": "move", "value": Vector2(0, -1)},
		{"from": 120, "to": 121, "input": "ability"},                      # blink forward: allowed
		{"from": 163, "to": 167, "input": "move", "value": Vector2(0, -1)},
		{"from": 165, "to": 166, "input": "ability"},                      # blink through the exit fence (after the 0.3 s ground cooldown)
		{"from": 180, "to": 181, "input": "swap_next"},                    # -> Checker
		{"from": 200, "to": 240, "input": "jump"},
		{"from": 230, "to": 231, "input": "ability"},                      # foothold under feet mid-air
		{"from": 330, "to": 331, "input": "ability"},                      # ground drop in front
		{"from": 360, "to": 361, "input": "ability"},                      # drop again: stacks (kinged)
	])


func _autotest_tick() -> void:
	_tick += 1
	if _tick % 30 == 0:
		var p := player.global_position
		print("[t=%d] pos=(%.2f, %.2f, %.2f) vel=(%.1f, %.1f, %.1f) form=%s floor=%s deaths=%d section=%d" % [
			_tick, p.x, p.y, p.z, player.velocity.x, player.velocity.y, player.velocity.z,
			"FOOT" if player.form == Player.Form.FOOT else "MARBLE", player.is_on_floor(), player.deaths, current + 1])
	if _tick == 600:
		var placed := get_tree().get_nodes_in_group("placed_checker").size()
		var kinged := get_tree().get_nodes_in_group("kinged").size()
		print("placed checkers=%d kinged=%d stack=%d" % [placed, kinged, player.checker_stack])
	if _tick >= 900:
		print("AUTOTEST DONE deaths=%d" % player.deaths)
		get_tree().quit()
