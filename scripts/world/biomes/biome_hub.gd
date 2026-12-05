class_name BiomeHub
extends BoardBase
## Open hub: freely connected mini-scenes, local fall recovery, tested doors, and stage return spots.
static var return_from := -1
var config: Dictionary
var scenery: BiomeScenery
var doors: Array = []
var secrets: Array = []
var _safe := Vector3(0, 0.85, 24)
var _driver: BiomeRouteInput
var _case := -1
var _case_start := 0
var _case_deaths := 0
var _door_requested := -999
var _trace := false
var _only := -1

func definition() -> Dictionary:
	return {}

func _ready() -> void:
	config = definition()
	setup_world()
	scenery = BiomeScenery.new(self, config)
	kill_y = -8
	_build()
	_section(config.title, "Explore freely. Five stage doors surround the landmark.\nFollow gold pips to secret nooks. Backspace returns to your nearest safe spot.", Vector3(0, 0, 24), Vector2(8, 8), Vector3(0, 0.85, 24), config.tool)
	var signs := find_children("*", "Label3D", true, false)
	var sign: Label3D = signs.back() as Label3D
	sign.text = config.title
	sign.pixel_size = 0.004
	enter_section(0, true)
	for door in doors:
		if int(door.id) == return_from: _safe = door.pos + Vector3(0, 0.85, 4)
	player.respawn(Transform3D(Basis.IDENTITY, _safe), 0)
	rig.snap_to_target()
	_autotest = "--autotest-level" in OS.get_cmdline_user_args()
	var args := OS.get_cmdline_user_args()
	_trace = "--trace" in args
	var only_at := args.find("--only")
	if only_at >= 0 and only_at + 1 < args.size(): _only = int(args[only_at + 1]) - 1
	if "--no-ui" in OS.get_cmdline_user_args(): hud.visible = false

func _build() -> void:
	# Broad safe pages / fabric islands, connected across an open 100 m footprint.
	scenery.platform(Vector3.ZERO, 100, 100, config.biome in ["bead-reef", "paintbox-falls"])
	scenery.landmark(Vector3(0, 0, -3), config.landmark)
	scenery.hub_details()
	b.camera_zone(Vector3(0, 2, 24), Vector3(18, 6, 16), 0, 0.0 if config.biome == "woolly-winter" else -0.05, 20 if config.biome == "woolly-winter" else 13, false, rig)
	for i in 5:
		var angle := -PI * 0.8 + float(i) * TAU / 5.0
		var pos := Vector3(sin(angle) * 38, 0, cos(angle) * 38)
		var anchor := pos * 0.42
		scenery.platform(pos, 22, 22, i % 2 == 0)
		if config.biome == "paintbox-falls":
			var road_colours: Array[Color] = [Color("6d98d2"), Color("87ae73"), Color("e4c2ab"), Color("a2b0bd"), Color("64b6cf")]
			var wash: StaticBody3D = b.ramp(anchor + Vector3(0, 0.035, 0), pos + Vector3(0, 0.035, 0), 4.5, road_colours[i])
			wash.add_to_group("soft")
		else: b.ramp(anchor, pos, 8.0, scenery.palette[i % 3])
		var id: int = int(config.id) + i + 1
		if BOARDS.has(id):
			b.board_door(pos, id, LEVEL_NAMES[id], self)
			doors.append({"pos": pos, "id": id})
		# Physical miniature previews, offset from the door and its sightline.
		scenery.landmark(pos + Vector3(8, 0, -7), config.preview[i], 0.3)
		for pi in 5:
			var pip_offset := Vector3(3.2 if i == 2 else 0, 1, 0)
			b.pip(anchor.lerp(pos, float(pi + 1) / 6.0) + pip_offset, self)
		var height: float = [0.0, 1.1, 2.0, 0.0, 2.7][i]
		var secret := pos + Vector3(-6, height, 6)
		var steps: Array = []
		if config.biome == "lantern-quilt" and i == 1:
			var jump_height := float(Rules.physics.foot.jump_height)
			var jump_range := float(Rules.physics._derived_reference.flat_jump_max_distance)
			steps.append({"pos": Vector3(0, 0, 20), "mode": "walk"})
			steps.append({"pos": Vector3(0, 0, 7), "mode": "walk"})
			for stair in 4:
				var y := jump_height * 0.6 * float(stair + 1)
				if stair == 3: y = jump_height * 2.5 - 0.15
				var stair_at := Vector3(-(jump_range * 0.58 + stair * jump_range * 0.38), y, 7)
				scenery.platform(stair_at, jump_range * 0.56, jump_range * 0.56)
				steps.append({"pos": stair_at, "width": jump_range * 0.56, "depth": jump_range * 0.56, "mode": "jump"})
				b.pip(stair_at + Vector3(0, 1, 0), self)
			secret = Vector3(-15, jump_height * 3.75 - 0.15, 7)
			steps.append({"pos": secret, "width": 10.0, "depth": 10.0, "mode": "walk"})
		elif config.biome == "woolly-winter" and i == 1:
			# The west secret belongs on the hill, not underneath its ramp.
			steps.append({"pos": Vector3(-36, 0, 32), "mode": "walk"})
			steps.append({"pos": Vector3(-43, 0, 32), "mode": "walk"})
			secret = Vector3(-43, (30.0 - 12.0) / 25.0 * 4.0, 12)
			steps.append({"pos": secret, "mode": "duck"})
		elif config.biome == "woolly-winter" and i == 2:
			# A real high secret on the mitten's thumb, approached from its open right side.
			steps.append({"pos": Vector3(20, 0, 20), "mode": "walk"})
			steps.append({"pos": Vector3(18, 0, 25), "mode": "walk"})
			var jump_height := float(Rules.physics.foot.jump_height)
			for stair in 7:
				var stair_at := Vector3(18, jump_height * 0.6 * float(stair + 1), 19 - stair * 3.5)
				scenery.platform(stair_at, 2.8, 2.8)
				steps.append({"pos": stair_at, "width": 2.8, "depth": 2.8, "mode": "jump"})
				b.pip(stair_at + Vector3(0, 1, 0), self)
			var thumb_step := Vector3(14.5, jump_height * 4.7, -3)
			scenery.platform(thumb_step, 2.5, 2.5)
			steps.append({"pos": thumb_step, "width": 2.5, "depth": 2.5, "mode": "jump"})
			secret = Vector3(10, 11, -3)
		elif config.biome == "paintbox-falls" and i == 2:
			var primer := Vector3(12, 0, 20)
			secret = Vector3(12, float(Rules.physics.surfaces.jelly.min_apex) * 0.7, 17)
			b.paint_pad(primer + Vector3(0, 0.04, 0), Vector3(3.2, 0.2, 3.2))
			scenery.platform(secret, 4, 4)
			steps.append({"pos": primer, "width": 3.2, "depth": 3.2, "mode": "walk"})
			steps.append({"pos": secret, "width": 4.0, "depth": 4.0, "mode": "paint"})
			var cue := b.signpost(primer + Vector3(-4, 2.2, 0), "X paints; curl to bounce")
			cue.font_size = 24
			cue.pixel_size = 0.004
		elif height > 0:
			var step := pos + Vector3(-3, height * 0.4, 6)
			scenery.platform(step, 3.0, 3.0)
			steps.append({"pos": step, "width": 3.0, "depth": 3.0, "mode": "jump"})
			scenery.platform(secret, 3.5, 4.0)
		else:
			scenery.cube(secret + Vector3(-2, 1.5, 0), Vector3(0.3, 3, 4), scenery.palette[1], true)
			scenery.cube(secret + Vector3(0, 3, 0), Vector3(4.3, 0.2, 4), scenery.palette[2], true)
		secrets.append({"pos": secret, "node": b.token(secret + Vector3(0, 1, 0), self), "via": anchor, "island": pos})
		secrets.back()["steps"] = steps
		scenery.prop(secret + Vector3(-2, 0, 0), i)
	if int(config.id) == 20:
		for bonus_id in [26, 27]:
			if not BOARDS.has(bonus_id): continue
			var bonus_at := Vector3(-40 if bonus_id == 26 else 40, 0, -8)
			b.board_door(bonus_at, bonus_id, "Bonus: " + LEVEL_NAMES[bonus_id], self)
			doors.append({"pos": bonus_at, "id": bonus_id})
			scenery.landmark(bonus_at + Vector3(6, 0, -7), "chime" if bonus_id == 26 else "compass", 0.22)
	# Move Lab and onward travel are on the safe southern terrace.
	scenery.platform(Vector3(0, 0, 32), 20, 14)
	b.ramp(Vector3(0, 0, 16), Vector3(0, 0, 32), 10, scenery.palette[0])
	var travel_offset := 12.0 if config.biome == "woolly-winter" else 6.0
	b.board_door(Vector3(-travel_offset, 0, 34), 0, "Move Lab", self)
	doors.append({"pos": Vector3(-travel_offset, 0, 34), "id": 0})
	var next: int = int(config.id) + 10
	if next <= 50 and BOARDS.has(next):
		b.board_door(Vector3(travel_offset, 0, 34), next, LEVEL_NAMES[next], self)
		doors.append({"pos": Vector3(travel_offset, 0, 34), "id": next})
	scenery.backdrop(Vector3(0, -12, 0), 70)

func pip_collected(p: Node) -> void:
	p.banked = true

func token_collected(t: Node) -> void:
	t.banked = true
	tokens_banked += 1
	hud.flash("Secret found · %d / 5" % tokens_banked, LevelBuilder.GOLD)

func _physics_process(delta: float) -> void:
	if player.is_on_floor() and player.global_position.y >= 0:
		_safe = player.global_position
	super(delta)

func _respawn() -> void:
	player.respawn(Transform3D(Basis.IDENTITY, _safe), 0)
	rig.yaw = 0

func _refresh_hud() -> void:
	var course_hint := "Five courses · explore in any order"
	if int(config.id) == 20:
		var bonus_count := int(BOARDS.has(26)) + int(BOARDS.has(27))
		if bonus_count > 0: course_hint = "Five courses · %d bonus routes" % bonus_count
	hud.set_status("%s\n%s\nSecrets %d / 5\nTool: %s" % [config.title, course_hint, tokens_banked, Player.TOOL_NAMES[player.tool]])

func load_board(n: int) -> void:
	if _autotest:
		_door_requested = n
		return
	return_from = -1
	if n == 0: load_move_lab()
	else: super(n)

func _start_case(i: int) -> void:
	_case = i
	_case_start = _tick
	_case_deaths = player.deaths
	_door_requested = -999
	var start := Vector3(0, 0, 24)
	var route: Array = [{"pos": start, "mode": "walk"}]
	if i < doors.size():
		var p: Vector3 = doors[i].pos
		if int(doors[i].id) == 26:
			route.append({"pos": Vector3(-34, 0, 24), "mode": "walk"})
			route.append({"pos": Vector3(-46, 0, 20), "mode": "walk"})
			route.append({"pos": Vector3(-46, 0, p.z + 5), "mode": "walk"})
		else:
			var travel_x := 32.0 if config.biome == "woolly-winter" and p.x > 14 and p.x < 25 and p.z < 0 else p.x
			route.append({"pos": Vector3(travel_x, 0, 24), "mode": "walk"})
			route.append({"pos": Vector3(travel_x, 0, p.z + 5), "mode": "walk"})
		route.append({"pos": p + Vector3(0, 0, 5), "mode": "walk"})
		route.append({"pos": p, "mode": "walk"})
	else:
		var secret: Dictionary = secrets[i - doors.size()]
		var travel_x: float = 32.0 if config.biome == "woolly-winter" and i - doors.size() == 4 else secret.island.x
		route.append({"pos": Vector3(travel_x, 0, 24), "mode": "walk"})
		route.append({"pos": Vector3(travel_x, 0, secret.island.z + 6), "mode": "walk"})
		route.append({"pos": secret.island + Vector3(0, 0, 6), "mode": "walk"})
		route.append_array(secret.steps)
		route.append({"pos": secret.pos, "width": 3.5, "depth": 4.0, "mode": "jump" if secret.pos.y > 0 else "walk"})
	player.respawn(Transform3D(Basis.IDENTITY, start + Vector3(0, 0.85, 0)), 0)
	rig.yaw = 0
	rig.snap_to_target()
	_driver = BiomeRouteInput.new(player, route)
	player.input_source = _driver

func _autotest_tick() -> void:
	_tick += 1
	if _tick < 10: return
	if _case < 0:
		for door in doors: check(int(door.id) == 0 or ResourceLoader.exists(BOARDS[int(door.id)]), "door %d points to a real scene" % door.id)
		_start_case(maxi(0, _only))
		return
	if _trace and _tick % 60 == 0: print("HUB TRACE case=%d t=%d waypoint=%d pos=%s floor=%s" % [_case + 1, _tick - _case_start, _driver.index, player.position, player.is_on_floor()])
	var success := _driver.done
	if _case < doors.size(): success = _door_requested == int(doors[_case].id)
	var timeout := _tick - _case_start > 120 * 25
	if not success and not timeout and player.deaths == _case_deaths: return
	check(success and player.is_on_floor() and player.deaths == _case_deaths, "hub route %d reached safely" % (_case + 1))
	if _case >= doors.size():
		check(secrets[_case - doors.size()].node.banked, "hub secret actually collected")
		if config.biome == "woolly-winter" and _case - doors.size() == 1:
			check(_driver.used_ball, "real Marble roll used on the knitted hill")
		if config.biome == "paintbox-falls" and _case - doors.size() == 2:
			check(_driver.used_paint and _driver.used_bounce, "painted a primed pad and bounced to the high hub secret")
	if _case + 1 == doors.size() + secrets.size():
		# Fall recovery uses the last real grounded spot, without resetting to the hub entrance.
		var before := _safe
		player.die()
		check(player.global_position.distance_to(before) < 0.1, "fall recovery stays local")
		autotest_done()
	elif _only >= 0: autotest_done()
	else: _start_case(_case + 1)
