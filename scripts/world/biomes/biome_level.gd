class_name BiomeLevel
extends BoardBase
## Shared machinery, not shared courses: layouts and obstacle sequences are authored in place data.
var config: Dictionary
var scenery: BiomeScenery
var routes: Array = []
var secrets: Array = []
var secret_routes: Array = []
var pips_pending: Array = []
var pips_banked := 0
var pips_total := 0
var _card_layer: CanvasLayer
var _driver: BiomeRouteInput
var _test_case := -1
var _test_start := 0
var _deaths_start := 0
var _only := -1
var _trace := false
var _continuous := false
var _ticks := 0

func definition() -> Dictionary:
	return {}

func _ready() -> void:
	config = definition()
	setup_world()
	scenery = BiomeScenery.new(self, config)
	_build()
	enter_section(0, true)
	player.respawn(sections[0].spawn, 0)
	_face_route(0)
	rig.snap_to_target()
	start_ms = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var review_index := args.find("--review-section")
	if review_index >= 0 and review_index + 1 < args.size() and not "--autotest-level" in args:
		var review_section := clampi(int(args[review_index + 1]) - 1, 0, sections.size() - 1)
		enter_section(review_section, true)
		player.respawn(sections[review_section].spawn, 0)
		_face_route(review_section)
		rig.snap_to_target()
	if "--review-goal" in args and not "--autotest-level" in args:
		# Visual inspection only: autotests always start at real checkpoints and traverse every obstacle.
		var last_route: Array = routes.back()
		var review_direction: Vector3 = last_route[-1].pos - last_route[-2].pos
		review_direction.y = 0
		var review_yaw := atan2(-review_direction.x, -review_direction.z)
		enter_section(sections.size() - 1, true)
		player.respawn(Transform3D(Basis(Vector3.UP, review_yaw), last_route[-2].pos + Vector3(0, 0.85, 0)), 0)
		rig.yaw = review_yaw
		rig.snap_to_target()
	if "--no-ui" in args: hud.visible = false
	_autotest = "--autotest-level" in args
	_trace = "--trace" in args
	if _trace: player.feedback.connect(func(message: String, _color: Color) -> void: print("FEEDBACK t=%d: %s" % [_tick, message]))
	var oi := args.find("--only")
	if oi >= 0 and oi + 1 < args.size(): _only = int(args[oi + 1]) - 1

var planner: CoursePlanner
var footprints: Array = []  # {pos, r}: every pad placed so far, for overlap and head-clearance checks
var overlap_notes := 0
const NUDGES := [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.5, -1.5, 2.2, -2.2, PI, 0.17, -0.17, 0.52, -0.52, 0.87, -0.87, 1.2, -1.2, 1.8, -1.8, 2.6, -2.6]

func _fp(pos: Vector3, w: float, d: float, shape: String) -> void:
	footprints.append({"pos": pos, "r": w * 0.5 if shape == "round" else 0.45 * sqrt(w * w + d * d)})

## True if a pad of radius r here would intersect, or sit under or over, earlier geometry.
func _blocked(pos: Vector3, r: float, ignore: int = 2) -> bool:
	var course: Dictionary = Rules.design.course
	for i in footprints.size() - ignore:
		var f: Dictionary = footprints[i]
		if absf(pos.y - f.pos.y) < float(course.head_clearance) and Vector2(pos.x - f.pos.x, pos.z - f.pos.z).length() < r + float(f.r) + float(course.pad_margin): return true
	return false

## Where a step lands for a given travel angle: distance, rise, pad yaw.
func _geometry(spec: Dictionary, previous: Dictionary, angle: float, rise: float, jump_range: float) -> Dictionary:
	var heading := Vector3.FORWARD.rotated(Vector3.UP, angle)
	var mode: String = spec.mode
	var width: float = spec.w
	var layout: String = config.get("layout", "ridge")
	var yaw := 0.0 if spec.get("yaw0", false) or spec.shape == "round" else angle
	var dist: float
	var dy: float
	if spec.get("anchor", false):
		var step: Array = spec.step
		var gap := jump_range * float(step[2])
		dy = rise * float(step[1])
		if layout in ["ring", "spiral"] and mode != "charge": dy = maxf(dy, rise * 0.22)
		if mode in ["cut", "tape", "swing", "thread", "duck"]: dy = 0.0
		dist = (float(previous.width) + width) / 2.0 + gap
		if mode in ["cut", "walk", "duck", "roll_down"]: dist = 7.0
		if mode == "scarf": dist = float(Rules.physics.tape.bridge_range) * 1.1
		if mode == "tape": dist = (float(previous.width) + width) / 2.0 + float(Rules.physics.tape.bridge_range) * float(step[2])
		if mode == "swing": dist = (float(previous.width) + width) / 2.0 + jump_range * 1.6
		if mode == "paint":
			# Keep the entire primed pad clear of an overhead landing, including diagonals,
			# or the bounce clips the upper pad's side and is thrown back.
			dist = (width + 3.2) * 0.5 / maxf(absf(heading.x), absf(heading.z)) + Player.MARBLE_RADIUS
			dy = float(Rules.physics.surfaces.jelly.min_apex) * 0.7
	else:
		var h2 := Vector2(heading.x, heading.z)
		var this_pad := {"width": width, "depth": spec.d, "shape": spec.shape, "yaw": yaw}
		dist = BiomeRouteInput.ray_edge(previous, h2) + float(spec.gap) + BiomeRouteInput.ray_edge(this_pad, -h2)
		dy = spec.dy
	return {"heading": heading, "angle": angle, "yaw": yaw, "dist": dist, "dy": dy}

func _place(spec: Dictionary, previous: Dictionary, source: Vector3, rise: float, jump_range: float) -> Dictionary:
	var r: float = spec.w * 0.5 if spec.shape == "round" else 0.45 * sqrt(spec.w * spec.w + spec.d * spec.d)
	var first: Dictionary = {}
	for off in ([0.0, PI] if spec.get("fixed", false) else NUDGES):
		var g := _geometry(spec, previous, float(spec.hdg) + off, rise, jump_range)
		var pos: Vector3 = source + g.heading * g.dist + Vector3(0, g.dy, 0)
		g.pos = pos
		if first.is_empty(): first = g
		var skip := 3 if spec.mode == "paint" else 1  # the jelly bounce rises past the pads just behind it
		if not _blocked(pos, r, skip) and not _blocked(source.lerp(pos, 0.5), 1.0, skip): return g
	if spec.mode in ["roll", "roll_down", "walk", "duck"] and not spec.get("fixed", false):
		# Reach past the clutter. Ground moves need no jump, so they may reach far;
		# a rolled gap jump only a little further.
		var extras: Array = [0.75, 1.5] if spec.mode == "roll" else [2.0, 4.0, 6.0, 8.0]
		for extra in extras:
			for off in NUDGES:
				var g := _geometry(spec, previous, float(spec.hdg) + off, rise, jump_range)
				g.dist += extra
				var pos: Vector3 = source + g.heading * g.dist + Vector3(0, g.dy, 0)
				g.pos = pos
				if not _blocked(pos, r, 1) and not _blocked(source.lerp(pos, 0.5), 1.0, 1): return g
	overlap_notes += 1
	print("COURSE_NOTE no clear heading: beat=%s mode=%s at=%s" % [spec.beat, spec.mode, first.pos])
	return first

func _side_free(at: Vector3, r: float, skip: Array = []) -> bool:
	for f in footprints:
		if f.pos in skip: continue
		if absf(at.y - f.pos.y) < 4.0 and Vector2(at.x - f.pos.x, at.z - f.pos.z).length() < r + float(f.r): return false
	return true

func _hazard_strip(center: Vector3, size: Vector3, yaw: float) -> void:
	var area := b._area(LevelBuilder.Hazard.new(), center + Vector3(0, 0.25, 0), size, LevelBuilder.LAYER_HAZARD) as Area3D
	area.rotation.y = yaw
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(size.x, 0.08, size.z)
	base.mesh = base_mesh
	base.material_override = CraftMat.hazard_pins()
	area.add_child(base)
	base.position = Vector3(0, -0.21, 0)
	var pin := CylinderMesh.new()
	pin.top_radius = 0.0
	pin.bottom_radius = 0.1
	pin.height = 0.45
	var x := -size.x * 0.5 + 0.2
	while x < size.x * 0.5:
		var z := -size.z * 0.5 + 0.2
		while z < size.z * 0.5:
			var mi := MeshInstance3D.new()
			mi.mesh = pin
			mi.material_override = CraftMat.hazard_pins()
			area.add_child(mi)
			mi.position = Vector3(x, -0.05, z)
			z += 0.4
		x += 0.4

func _secret_spot(start: Vector3, rise: float) -> Vector3:
	var distance := float(Rules.design.course.secret_distance)
	for angle in [PI * 0.5, -PI * 0.5, PI, 0.0, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75]:
		var spot: Vector3 = start + Vector3.FORWARD.rotated(Vector3.UP, angle) * distance + Vector3(0, rise * 0.35, 0)
		if _side_free(spot, 3.0): return spot
	overlap_notes += 1
	print("COURSE_NOTE no clear heading: secret")
	return start + Vector3(-distance, rise * 0.35, 0)

func _build() -> void:
	var foot: Dictionary = Rules.physics.foot
	var jump_range := float(Rules.physics._derived_reference.flat_jump_max_distance)
	var rise := float(foot.jump_height)
	var cursor := Vector3.ZERO
	var route_min := Vector3.ZERO
	var route_max := Vector3.ZERO
	var section_count: int = config.sections.size()
	planner = CoursePlanner.new(config)
	for si in section_count:
		var desc: Dictionary = config.sections[si]
		if int(config.id) == 53: scenery.paper_fade = float(si) / maxf(1.0, section_count - 1.0)
		if int(config.id) % 10 == 5:
			var motifs: Array = config.get("mix", [])
			if not motifs.is_empty(): scenery.route_motif = motifs[si % motifs.size()]
		var start_round: bool = scenery.route_motif == "cardigan"
		var points: Array = [{"pos": cursor, "width": 7.0, "depth": 7.0, "mode": "walk", "shape": "round" if start_round else "rect", "yaw": 0.0}]
		scenery.platform(cursor, 7, 7, start_round)
		if si == 0: _fp(cursor, 7, 7, "rect")
		_section("%d · %s" % [si + 1, desc.title], _section_hint(desc), cursor, Vector2(5, 5), cursor + Vector3(0, 0.85, 0), config.tool)
		var section_sign: Label3D = find_children("*", "Label3D", true, false).back() as Label3D
		var specs: Array = planner.plan(si, desc)
		for ei in specs.size():
			var spec: Dictionary = specs[ei]
			var mode: String = spec.mode
			var width: float = spec.w
			var depth: float = spec.d
			var previous: Dictionary = points.back()
			var source := cursor
			var placed := _place(spec, previous, source, rise, jump_range)
			var heading: Vector3 = placed.heading
			var yaw: float = placed.yaw
			var pad_round: bool = scenery.route_motif == "cardigan" or (spec.shape == "round" and not spec.get("rest", false)) or (spec.get("anchor", false) and config.get("round", false))
			var pad_shape := "round" if pad_round else "rect"
			if pad_round: yaw = 0.0
			var camera_size := maxf(float(previous.width), float(previous.depth)) + 1.5
			b.camera_zone(source + Vector3(0, 1.5, 0), Vector3(camera_size, 6, camera_size), atan2(-heading.x, -heading.z), -0.48, 9.5, false, rig)
			if mode == "paint": b.paint_pad(source + Vector3(0, 0.04, 0), Vector3(3.2, 0.2, 3.2))
			cursor = placed.pos
			route_min = route_min.min(cursor)
			route_max = route_max.max(cursor)
			scenery.platform(cursor, width, depth, pad_round, yaw)
			_fp(cursor, width, depth, pad_shape)
			if mode in ["walk", "cut", "duck", "roll_down"]:
				var bridge_width := float(spec.bridge) if spec.has("bridge") else minf(float(previous.width), width) * (0.25 if config.landmark == "compass" else 0.3 if config.landmark == "crane" else 0.6)
				var end := cursor - heading * (BiomeRouteInput.ray_edge({"width": width, "depth": depth, "shape": pad_shape, "yaw": yaw}, Vector2(-heading.x, -heading.z)) - 0.05)
				if mode == "walk" and (config.landmark in ["kelp", "quilt", "chime"] or scenery.route_motif in ["kelp", "quilt"]):
					var rope := b.tightrope(source, end, scenery.palette[2])
					rope.remove_from_group("resettable")  # this is permanent scenery, not a player-laid temporary stitch
				else: b.ramp(source, end, bridge_width, scenery.palette[0])
			if mode == "duck":
				var mid := source.lerp(cursor, 0.5)
				var side := Vector3(-heading.z, 0, heading.x)
				var roof: Node3D = scenery.cube(mid + Vector3(0, float(foot.jump_height) * 0.705, 0), Vector3(width + 1.5, 0.4, 2.2), scenery.palette[1], true)
				roof.rotation.y = atan2(-heading.x, -heading.z)
				for direction in [-1, 1]:
					var post: Node3D = scenery.cube(mid + side * direction * (width * 0.5 + 0.4) + Vector3(0, 0.75, 0), Vector3(0.3, 1.5, 2.2), scenery.palette[2], true)
					post.rotation.y = roof.rotation.y
				var cue := b.signpost(mid - side * (width * 0.5 + 1.5) + Vector3(0, 2.6, 0), "Curl under")
				cue.font_size = 24
				cue.pixel_size = 0.003
			if mode == "scarf":
				var end := cursor - heading * (width * 0.5 - 0.05)
				var scarf: StaticBody3D = b.ramp(source, end, 1.5, scenery.palette[1])
				scarf.add_to_group("soft")
				for child in scarf.get_children():
					if child is MeshInstance3D: child.material_override = scenery.craft(scenery.palette[1])
				var side := Vector3(-heading.z, 0, heading.x)
				for stitch in 7:
					var stitch_at := source.lerp(end, float(stitch + 1) / 8.0)
					scenery.rod(stitch_at - side * 0.9 - Vector3(0, 0.12, 0), stitch_at + side * 0.9 - Vector3(0, 0.12, 0), 0.035, scenery.palette[0])
			if mode == "cut":
				var mid := source.lerp(cursor, 0.5)
				var wall := b.paper_wall(mid.x - 3, mid.x + 3, mid.y, mid.y + rise * 2.5, mid.z - 0.1, mid.z + 0.1)
				wall.rotation.y = -atan2(heading.x, -heading.z)
			if mode == "swing":
				var head := source.lerp(cursor, 0.5) + Vector3(0, rise * 3.0, 0)
				b.overhead_pin(head, Vector3.FORWARD)
				scenery.rod(head + Vector3(-5, 0, 0), head + Vector3(5, 0, 0), 0.18, scenery.palette[2])
			if mode == "thread":
				var mid := source.lerp(cursor, 0.5)
				b.ramp(source, cursor, 2.0, scenery.palette[0])
				b.bars(mid.x - 2, mid.x + 2, mid.z, mid.y, mid.y + rise * 2.5)
			if spec.get("hazard", false):
				# Pins in the narrow gap: the hop over them is the beat.
				var exit_edge := BiomeRouteInput.ray_edge(previous, Vector2(heading.x, heading.z))
				var spot := source + heading * (exit_edge + float(spec.gap) * 0.5)
				var floor_y := minf(source.y, cursor.y) - 0.1
				_hazard_strip(Vector3(spot.x, floor_y, spot.z), Vector3(maxf(width, float(previous.width)) + 0.6, 0.5, float(spec.gap) - 0.8), atan2(-heading.x, -heading.z))
			points.append({"pos": cursor, "width": width, "depth": depth, "mode": mode, "shape": pad_shape, "yaw": yaw})
			if spec.get("shortcut", false) and points.size() >= 3:
				# Fork: a small pad on the chord, reachable only by a hard jump on each side; the long way stays safe.
				var from_pad: Dictionary = points[points.size() - 3]
				var chord: Vector3 = (from_pad.pos + cursor) * 0.5
				chord.y = maxf(from_pad.pos.y, cursor.y) + 0.3
				var short_w := maxf(2.4, width * 0.6)
				var to_mid := Vector2(chord.x - from_pad.pos.x, chord.z - from_pad.pos.z)
				var gap_a := to_mid.length() - BiomeRouteInput.ray_edge(from_pad, to_mid.normalized()) - short_w * 0.5
				var gap_b := to_mid.length() - BiomeRouteInput.ray_edge({"width": width, "depth": depth, "shape": pad_shape, "yaw": yaw}, to_mid.normalized()) - short_w * 0.5
				if maxf(gap_a, gap_b) < jump_range * 0.7 and minf(gap_a, gap_b) > 0.8 and _side_free(chord, short_w * 0.5 + 0.5, [from_pad.pos, cursor]):
					scenery.platform(chord, short_w, short_w, true)
					_fp(chord, short_w, short_w, "round")
					b.pip(chord + Vector3(0, 1.15, 0), self)
					pips_total += 1
			for pi in 2:
				b.pip(source.lerp(cursor, float(pi + 1) / 3.0) + Vector3(0, 1.15, 0), self)
				pips_total += 1
			if ei % 2 == 0:
				var side := Vector3(-heading.z, 0, heading.x)
				for direction in [1.0, -1.0]:
					var prop_at: Vector3 = cursor + side * direction * (width / 2.0 + 3.0) - Vector3(0, 0.4, 0)
					if _side_free(prop_at + Vector3(0, 0.4, 0), 1.5):
						scenery.prop(prop_at, ei + si)
						break
		routes.append(points)
		var spawn_direction: Vector3 = points[1].pos - points[0].pos
		spawn_direction.y = 0
		var spawn_transform: Transform3D = sections[si].spawn
		spawn_transform.basis = Basis(Vector3.UP, atan2(-spawn_direction.x, -spawn_direction.z))
		sections[si].spawn = spawn_transform
		var sign: Label3D = section_sign
		var sign_side := Vector3(-spawn_direction.z, 0, spawn_direction.x).normalized()
		sign.position = points[0].pos - sign_side * 6.5 + spawn_direction.normalized() * 2.0 + Vector3(0, 2, 0)
		sign.text = desc.title
		sign.font_size = 24
		sign.pixel_size = 0.004
		# Optional secret: three independent out-and-back detours, always from a checkpoint.
		if si in [0, section_count / 2, section_count - 1]:
			var start: Dictionary = points[0]
			var secret_pos := _secret_spot(start.pos, rise)
			scenery.platform(secret_pos, 4, 4)
			_fp(secret_pos, 4, 4, "rect")
			secrets.append(b.token(secret_pos + Vector3(0, 1.0, 0), self))
			var return_pad: Dictionary = start.duplicate()
			return_pad.mode = "jump"
			secret_routes.append({"section": si, "points": [start, {"pos": secret_pos, "width": 4.0, "depth": 4.0, "mode": "jump", "shape": "rect", "yaw": 0.0}, return_pad]})
			scenery.prop(secret_pos + (secret_pos - start.pos).normalized() * 3.0 - Vector3(0, rise * 0.35, 0), si)
			# The prop on the secret shelf is its clue; route pips stay at twenty per section.
	# Final landmarks have a short visible approach onto their crown, rather than a flag beside a prop.
	var finale_direction := Vector3.ZERO
	if int(config.id) % 10 == 5 and config.landmark != "castle":
		finale_direction = cursor - (route_min + route_max) * 0.5
		finale_direction.y = 0
		if finale_direction.length() < 1: finale_direction = Vector3.FORWARD
		finale_direction = finale_direction.normalized()
		for off in NUDGES:
			var trial := finale_direction.rotated(Vector3.UP, off)
			var clear := true
			for i in 4:
				var probe := cursor + trial * 3.75 * float(i + 1) + Vector3(0, 0.625 * float(i + 1), 0)
				if i > 0 and _blocked(probe, 2.2, 2): clear = false
			if clear:
				finale_direction = trial
				break
		scenery.route_motif = config.landmark
		for i in 4:
			cursor += finale_direction * 3.75 + Vector3(0, 0.625, 0)
			var width := 3.0 if i == 3 else 4.0
			scenery.platform(cursor, width, width, true)
			_fp(cursor, width, width, "round")
			routes.back().append({"pos": cursor, "width": width, "depth": width, "mode": "jump", "shape": "round", "yaw": 0.0})
			route_min = route_min.min(cursor)
			route_max = route_max.max(cursor)
	_place_balloons()
	print("COURSE level=%d overlap_fallbacks=%d beats=%s" % [int(config.id), overlap_notes, JSON.stringify(planner.beat_log())])

	# Last route ends on a broad rest pad and a flag; no invisible exit conditions.
	var finish_group := Node3D.new()
	add_child(finish_group)
	finish_group.position = cursor
	var finish_child_start := get_child_count()
	b.finish(cursor, self)
	var finish_parts := get_children().slice(finish_child_start)
	for part in finish_parts: part.reparent(finish_group, true)
	var finish_route: Array = routes.back()
	var finish_direction: Vector3 = finish_route[-1].pos - finish_route[-2].pos
	finish_group.rotation.y = atan2(-finish_direction.x, -finish_direction.z)
	var landmark_pos := cursor + Vector3(14, -3, -7)
	if config.get("layout", "") in ["ring", "spiral", "switchback"]:
		landmark_pos = (route_min + route_max) * 0.5
		landmark_pos.y = maxf(-3, cursor.y * 0.5 - 6)
	if config.landmark == "chalk": landmark_pos.x = route_max.x + 22.0
	if int(config.id) % 10 != 5: landmark_pos = _landmark_spot(landmark_pos, 14.0)
	var landmark_yaw := 0.0
	if int(config.id) % 10 == 5:
		var last_route: Array = routes.back()
		var final_direction: Vector3 = last_route[-1].pos - last_route[-2].pos
		final_direction.y = 0
		final_direction = final_direction.normalized()
		landmark_pos = cursor + final_direction * 12.0 + Vector3(0, -0.6, 0)
		landmark_yaw = atan2(-final_direction.x, -final_direction.z)
		match String(config.landmark):
			"oyster":
				landmark_pos = cursor - Vector3(0, 9.5, 0)
				landmark_yaw += PI  # shell ribs rise beyond the pearl, clear of its approach
			"dragon": landmark_pos = cursor - Vector3(0, 25.5, -8).rotated(Vector3.UP, landmark_yaw)
			"yeti": landmark_pos = cursor - Vector3(0, 29, -8).rotated(Vector3.UP, landmark_yaw)
			"easel": landmark_pos = cursor - Vector3(0, 32, 0)
	scenery.landmark(landmark_pos, config.landmark, 1.0, landmark_yaw)
	# A preview beside the opening checkpoint gives even a long course a landmark to aim for.
	var opening_direction: Vector3 = routes[0][1].pos - routes[0][0].pos
	opening_direction.y = 0
	opening_direction = opening_direction.normalized()
	var opening_side := Vector3(-opening_direction.z, 0, opening_direction.x)
	var preview_heights := {"dragon": 25.5, "loom": 24.0, "train": 21.0, "cardigan": 26.0, "yeti": 30.0, "tube": 26.5, "brushes": 27.0, "easel": 32.0, "chime": 24.0, "compass": 22.0}
	var preview_y := minf(-2.0, 6.0 - float(preview_heights.get(config.landmark, 14.0)) * 0.5)
	scenery.landmark(_landmark_spot(opening_direction * 32.0 + opening_side * 18.0 + Vector3(0, preview_y, 0), 8.0), config.landmark, 0.5, atan2(-opening_direction.x, -opening_direction.z))
	var center := (route_min + route_max) * 0.5
	center.y = -14
	var scenery_extent := maxf(100.0, maxf(route_max.x - route_min.x, route_max.z - route_min.z) * 0.65)
	rig.cam.far = maxf(500.0, scenery_extent * 4.0 + route_max.y * 2.0 + 100.0)
	scenery.backdrop(center, scenery_extent, route_max.y + 45.0)
	scenery.set_colour_reveal_range(route_min.y, route_max.y)
	kill_y = minf(-15, route_min.y - 24)

## Balloons wait beside the route (never in the bot's line): packs ringed round a point well outside every route and its leash.
func _nearest_pad(at: Vector3) -> float:
	var best := INF
	for f in footprints: best = minf(best, Vector2(at.x - f.pos.x, at.z - f.pos.z).length() - float(f.r))
	return best

## Big 3D landmarks have collision: keep them off the wandering route.
func _landmark_spot(want: Vector3, clearance: float) -> Vector3:
	var best := want
	var best_d := _nearest_pad(want)
	if best_d >= clearance: return want
	for ring in range(1, 10):
		for k in 12:
			var cand := want + Vector3.FORWARD.rotated(Vector3.UP, TAU * float(k) / 12.0) * float(ring) * 6.0
			cand.y = want.y
			var d := _nearest_pad(cand)
			if d > best_d:
				best = cand
				best_d = d
			if d >= clearance: return cand
	return best

func _place_balloons() -> void:
	if not b.has_method("balloon_pack"): return
	var cfg_b: Dictionary = Rules.design.course.balloons
	var clearance := float(cfg_b.clearance)
	var lines: Array = routes.duplicate()
	for secret in secret_routes: lines.append(secret.points)
	var rng := RandomNumberGenerator.new()
	for si in routes.size():
		if si < int(cfg_b.from_section): continue
		rng.seed = ("%d:%d:%d:balloons" % [int(config.id), si, CoursePlanner.GENERATOR_VERSION]).hash()
		var route: Array = routes[si]
		var candidates: Array = []
		for k in route.size():
			if minf(float(route[k].width), float(route[k].depth)) >= 4.2: candidates.append(k)
		for pack in rng.randi_range(0, int(cfg_b.max_per_section)):
			if candidates.is_empty(): break
			var k: int = candidates[rng.randi() % candidates.size()]
			var along: Vector3 = route[mini(k + 1, route.size() - 1)].pos - route[maxi(k - 1, 0)].pos
			along.y = 0
			var perp := Vector3(-along.z, 0, along.x).normalized()
			for direction in [1.0, -1.0]:
				var at: Vector3 = route[k].pos + perp * direction * clearance + Vector3(0, 1.6, 0)
				if _route_distance(lines, at) >= clearance - 0.01 and _side_free(at - Vector3(0, 1.6, 0), 1.0):
					b.balloon_pack(at, rng.randi_range(1, 2), self, float(cfg_b.ring_radius))
					break

func _route_distance(lines: Array, at: Vector3) -> float:
	var best := INF
	for line in lines:
		for k in range(1, line.size()):
			var a: Vector3 = line[k - 1].pos
			var seg: Vector3 = line[k].pos - a
			var t := clampf((at - a).dot(seg) / maxf(seg.length_squared(), 0.001), 0.0, 1.0)
			best = minf(best, at.distance_to(a + seg * t))
	return best

func _physics_process(delta: float) -> void:
	_ticks += 1
	super(delta)
	if int(config.id) == 55: scenery.update_colour_reveal(player.global_position.y)

func _section_hint(desc: Dictionary) -> String:
	var modes: Array = []
	for step in desc.steps: modes.append(step[3])
	var key := "Follow the pips; jump at the gaps."
	if "cut" in modes: key = "X snips the dotted gate."
	elif "swing" in modes: key = "Jump first; hold X beneath the pin."
	elif "tape" in modes: key = "X at the edge lays a tape bridge."
	elif "paint" in modes: key = "X paints the pad; curl to bounce."
	elif "thread" in modes: key = "Release Shift; Q blinks through threads."
	elif "charge" in modes: key = "Shift rolls; hold and release Q to launch."
	elif "roll" in modes: key = "Shift curls into the Marble; steer the roll."
	return key + "\n" + String(desc.hint)

func _begin_section(i: int) -> void:
	for p in pips_pending:
		p.banked = true
		pips_banked += 1
	pips_pending.clear()
	super(i)

func pip_collected(p: Node) -> void:
	pips_pending.append(p)

func _on_player_died() -> void:
	pips_pending.clear()
	super()

func _face_route(section_index: int) -> void:
	var points: Array = routes[section_index]
	var direction: Vector3 = points[1].pos - points[0].pos
	direction.y = 0
	direction = direction.normalized()
	var yaw := atan2(-direction.x, -direction.z)
	player.facing = direction
	player.camera_reset_yaw = yaw
	rig.yaw = yaw

func _respawn() -> void:
	super()
	_face_route(current)

func _refresh_hud() -> void:
	hud.set_status("%s\nSection %d / %d\nPips %d (+%d) / %d\nSecrets %d (+%d) / 3\nDeaths %d" % [config.title, current + 1, sections.size(), pips_banked, pips_pending.size(), pips_total, tokens_banked, tokens_pending.size(), player.deaths])
	var unlocked: Array = []
	for tool in Player.TOOLS: unlocked.append(player.tool_unlocked(tool))
	hud.set_wheel(player.wheel_open, player.wheel_pick, unlocked, Player.TOOLS.find(player.tool))

func finish() -> void:
	if finished: return
	finished = true
	_begin_section(sections.size() - 1)
	_card_layer = CanvasLayer.new()
	_card_layer.layer = 10
	add_child(_card_layer)
	var center := CenterContainer.new()
	_card_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	var label := Label.new()
	label.text = "%s cleared\n%.1f seconds · %d deaths\n%d / 3 secrets · %d / %d pips" % [config.title, float(Time.get_ticks_msec() - start_ms) / 1000.0, player.deaths, tokens_banked, pips_banked, pips_total]
	label.add_theme_font_size_override("font_size", 28)
	rows.add_child(label)
	var button := Button.new()
	button.text = "Return to " + config.hub_title
	button.pressed.connect(func() -> void: load_board(config.hub))
	rows.add_child(button)
	if not _autotest: button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if finished and event.is_action_pressed("jump"):
		load_board(config.hub)
		return
	super(event)

func load_board(n: int) -> void:
	BiomeHub.return_from = int(config.id)
	super(n)

func _start_case(i: int) -> void:
	_test_case = i
	_test_start = _tick
	_deaths_start = player.deaths
	finished = false
	if _card_layer != null:
		_card_layer.queue_free()
		_card_layer = null
	for node in get_tree().get_nodes_in_group("resettable"): node.call("reset")
	var points: Array
	var section_index := i
	if i < routes.size(): points = routes[i]
	elif i < routes.size() + secret_routes.size():
		var secret: Dictionary = secret_routes[i - routes.size()]
		points = secret.points
		section_index = secret.section
	else:
		section_index = 0
		points = routes[0].duplicate()
		for ri in range(1, routes.size()): points.append_array(routes[ri].slice(1))
	enter_section(section_index, true)
	player.respawn(sections[section_index].spawn, 0)
	_face_route(section_index)
	rig.snap_to_target()
	_driver = BiomeRouteInput.new(player, points)
	player.input_source = _driver
	print("ROUTE %d start level=%d section=%d" % [i + 1, config.id, section_index + 1])

func _autotest_tick() -> void:
	_tick += 1
	if _tick < 10: return
	if _test_case < 0:
		check(secrets.size() == 3, "three secret routes exist")
		_start_case(maxi(0, _only))
		return
	if _trace and _tick % 30 == 0: print("TRACE t=%d waypoint=%d pos=%s floor=%s target=%s %s" % [_tick - _test_start, _driver.index, player.global_position, player.is_on_floor(), _driver.route[_driver.index].pos, _driver.route[_driver.index].mode])
	if _trace and _tick % 120 == 0 and _driver.index < _driver.route.size():
		var aim: Vector3 = _driver.route[_driver.index].pos - player.global_position
		aim.y = 0
		var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position, player.global_position + aim.normalized() * 1.5, 255, [player.get_rid()]))
		var below := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position, player.global_position + Vector3.DOWN * 3, 1, [player.get_rid()]))
		print("LASTFRAME ", _driver.recording.back().move, _driver.recording.back().jump_pressed, " jumped=", _driver.jumped, " form=", player.form, " latched=", player.latched)
		if not below.is_empty(): print("BELOW %s at %s rot=%s vel=%s" % [below.collider, below.position, below.collider.global_rotation, player.velocity])
		if not wall.is_empty(): print("BLOCKED by %s at %s" % [wall.collider, wall.position])
	if _trace and _tick % 120 == 0:
		var ceiling := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position, player.global_position + Vector3.UP * 10, 1, [player.get_rid()]))
		if not ceiling.is_empty(): print("CEILING at=%s body=%s" % [ceiling.position, ceiling.collider.global_position])
	var timed_out := _tick - _test_start > 120 * maxi(180 if _test_case == routes.size() + secret_routes.size() else 40, 6 * _driver.route.size() + 10)
	if not _driver.done and not timed_out and player.deaths == _deaths_start: return
	check(_driver.done and player.is_on_floor() and player.deaths == _deaths_start, "route %d arrived standing, no deaths (%d ticks)" % [_test_case + 1, _tick - _test_start])
	var modes: Array = []
	for point in _driver.route: modes.append(point.get("mode", "walk"))
	if "swing" in modes: check(_driver.used_swing, "real pin latch and swing used")
	if "roll" in modes or "charge" in modes or "duck" in modes or "roll_down" in modes or "scarf" in modes: check(_driver.used_ball, "real Marble form used on the route")
	if "charge" in modes: check(_driver.used_charge and _driver.used_launch, "real charged Marble launch used")
	if "thread" in modes: check(_driver.used_blink, "real blink through thin threads used")
	if "tape" in modes: check(_driver.used_tape, "real sticky tape bridge laid")
	if "paint" in modes: check(_driver.used_paint and _driver.used_bounce, "painted primed pad and took a real jelly bounce")
	if _test_case >= routes.size() and _test_case < routes.size() + secret_routes.size():
		var secret: Node = secrets[_test_case - routes.size()]
		check(secret.held or secret.banked, "secret collected by actual movement")
	if _test_case == routes.size() + secret_routes.size():
		check(finished and _card_layer != null, "continuous start-to-finish route shows return card")
	var path := "res://output/biome-route-%d-%d.json" % [config.id, _test_case + 1]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(_driver.recording))
	if _only >= 0 or _test_case >= routes.size() + secret_routes.size(): autotest_done()
	else: _start_case(_test_case + 1)
