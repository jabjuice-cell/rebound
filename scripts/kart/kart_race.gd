extends BoardBase
## Cotton Reel Run only. Later tracks wait for the user's driving feedback.
var track: KartTrack
var racers: Array[ReelKart] = []
var chase: KartCamera
var save: KartSave
var race_ticks: int = 0
var countdown: int = 0
var waiting := false
var testing := false
var preview := false
var test_route := 0
var test_solo := false
var status_label: Label
var hint_label: Label
var countdown_label: Label
var card: Control
var ui: CanvasLayer
var skip_button: Button
var travel_button: Button
var place: int = 0
var finish_s: float = 0.0
var look_stage: int = -1
var look_frames: int = 0
var recorded: Array[KartInput] = []
var playback := false

func _ready() -> void:
	testing = "--autotest-level" in OS.get_cmdline_user_args()
	preview = "--kart-preview" in OS.get_cmdline_user_args()
	setup_world()
	hud.visible = false
	hud.set_process_unhandled_input(false)
	rig.set_physics_process(false)
	player.set_physics_process(false)
	player.set_process(false)
	player.visible = false
	player.get("_yarn").visible = false
	player.collision_layer = 0
	player.collision_mask = 0
	track = KartTrack.new()
	add_child(track)
	finish_s = track.curve.get_closest_offset(Vector3(0,0,-1765))
	var colors := [Color("26b7c1"),Color("efae31"),Color("8c65c5"),Color("62a44a")]
	for i in 4:
		var k := ReelKart.new()
		k.name = "PlayerKart" if i == 0 else "Rival%d" % i
		k.track = track
		k.thread_color = colors[i]
		add_child(k)
		racers.append(k)
	player.reparent(racers[0])
	player.position = Vector3(0,0.65,0)
	player.scale = Vector3.ONE * 0.65
	chase = KartCamera.new()
	chase.target = racers[0]
	chase.far = 2600
	add_child(chase)
	chase.make_current()
	if testing:
		save = KartSave.new("user://kart-autotest-%d.json" % OS.get_process_id())
	else:
		save = KartSave.new()
	_build_ui()
	_restart()
	if testing:
		_run_tests.call_deferred()
	elif bool(save.data.won):
		waiting = true
		_show_card("SEWING BOX UNLOCKED", "Travel instantly, or try for a faster time.", true)
	if "--kart-look" in OS.get_cmdline_user_args():
		waiting = true
		look_stage = 0
		racers[0].reset_at(30)
		chase.initialized = false
		chase.step(1.0/120)

func _process(_dt: float) -> void:
	if look_stage < 0:
		return
	look_frames += 1
	if look_frames % 20 != 0:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://output/kart/view-%d.png" % look_stage)
	look_stage += 1
	if look_stage == 4:
		get_tree().quit()
		return
	racers[0].reset_at([30.0,300.0,1150.0,1900.0][look_stage])
	chase.initialized = false
	chase.step(1.0/120)
	_update_ui()

func _restart() -> void:
	if is_instance_valid(card):
		card.queue_free()
		card = null
	finished = false
	waiting = false
	race_ticks = 0
	place = 0
	countdown = int(float(Rules.kart.countdown_seconds) * Engine.physics_ticks_per_second)
	for i in racers.size():
		racers[i].reset_at(8.0 if i < 2 else 4.0, -0.8 if i%2 == 0 else 0.8)
	chase.initialized = false
	chase.step(1.0/120)
	_update_ui()
	travel_button.visible = save.can_skip()

func _physics_process(dt: float) -> void:
	if waiting:
		if look_stage==1:
			var f := _driver(racers[0],0)
			f.drift = true
			racers[0].step(f,dt)
			chase.step(dt)
			_update_ui()
		return
	if countdown > 0:
		countdown -= 1
		countdown_label.text = str(ceili(float(countdown) / Engine.physics_ticks_per_second)) if countdown > 0 else "GO!"
	else:
		race_ticks += 1
		for i in racers.size():
			var k := racers[i]
			if k.finish_tick > 0 or (test_solo and i > 0):
				continue
			var f: KartInput
			if i == 0:
				f = _driver(k, test_route) if testing or preview else KartInput.human(-chase.global_basis.z)
				if testing and playback and race_ticks <= recorded.size():
					f = recorded[race_ticks-1]
				elif testing and not playback and test_route == 0:
					recorded.append(f)
				if finished:
					f = KartInput.new()
			else:
				var offsets: Array = Rules.kart.rival_offsets
				var speeds: Array = Rules.kart.rival_speeds
				# Gold: fast and wide. Violet: steady centre. Green: conservative inside.
				f = KartInput.follow(k,track.curve,float(offsets[i-1]),float(speeds[i-1]))
			k.step(f,dt)
			if k.progress >= finish_s and k.position.z < -1763:
				k.finish_tick = race_ticks
				if i == 0 and not testing:
					_finish()
		if not test_solo:
			_bumps()
		countdown_label.text = "" if race_ticks > 120 else "GO!"
	chase.step(dt)
	player.rotation.y = PI - racers[0].heading
	_update_ui()

func _bumps() -> void:
	for i in racers.size():
		for j in range(i+1,racers.size()):
			var a := racers[i]
			var other := racers[j]
			var d := a.position-other.position
			d.y = 0
			var diameter := float(Rules.kart.body_radius)*2
			if d.length() < diameter and d.length() > 0.001 and a.bump_wait <= 0 and other.bump_wait <= 0:
				var n := d.normalized()
				a.position += n*(diameter-d.length())*0.5
				other.position -= n*(diameter-d.length())*0.5
				a.velocity += n*float(Rules.kart.bump_speed)
				other.velocity -= n*float(Rules.kart.bump_speed)
				a.bump_wait = float(Rules.kart.bump_cooldown)
				other.bump_wait = float(Rules.kart.bump_cooldown)

func _driver(k: ReelKart, route: int) -> KartInput:
	return KartInput.follow(k,track.routes[route])

func _finish() -> void:
	finished = true
	place = 1
	for k in racers.slice(1):
		if k.finish_tick > 0 and k.finish_tick <= racers[0].finish_tick:
			place += 1
	if not preview:
		save.result(place, racers[0].finish_tick)
	_show_card("PLACE %d / 4" % place, "Time  %s     Best  %s\n%s" % [_time(racers[0].finish_tick),_time(int(save.data.best_ticks)),"Sewing Box unlocked!" if place <= 2 else "Top two win. Drift through the bends or balance on the tape."], place <= 2)

func _continue(skip: bool = false) -> void:
	if skip:
		if not save.can_skip():
			return
		save.skip()
	if bool(save.data.won):
		carried_character = player.character
		load_board(1)

func _time(ticks: int) -> String:
	var seconds := float(ticks)/Engine.physics_ticks_per_second
	return "%d:%05.2f" % [int(seconds)/60, fmod(seconds,60)]

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_label = Label.new()
	status_label.position = Vector2(24,22)
	status_label.add_theme_font_size_override("font_size",28)
	status_label.add_theme_color_override("font_shadow_color",Color("263137"))
	status_label.add_theme_constant_override("shadow_offset_x",2)
	status_label.add_theme_constant_override("shadow_offset_y",2)
	root.add_child(status_label)
	hint_label = Label.new()
	root.add_child(hint_label)
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -90
	hint_label.offset_left = 24
	hint_label.add_theme_font_size_override("font_size",22)
	hint_label.add_theme_color_override("font_outline_color",Color("172129"))
	hint_label.add_theme_constant_override("outline_size",6)
	hint_label.text = "ROLL  Left stick / WASD     JUMP  A / Space     DRIFT  Hold B / Q\nRelease the stick to coast · Pull back to brake     RECOVER  Back / Backspace     F2  Debug"
	countdown_label = Label.new()
	root.add_child(countdown_label)
	countdown_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	countdown_label.add_theme_font_size_override("font_size",64)
	travel_button = Button.new()
	travel_button.text = "Skip race → Sewing Box"
	travel_button.position = Vector2(24,190)
	travel_button.pressed.connect(_continue.bind(true))
	root.add_child(travel_button)
	travel_button.visible = save.can_skip()

func _update_ui() -> void:
	var k := racers[0]
	var rank := 1
	for other in racers.slice(1):
		if other.progress > k.progress:
			rank += 1
	var part := 1 if k.position.z > -320 else (2 if k.position.z > -780 else (3 if k.position.z > -1360 else 4))
	status_label.text = "MARBLE RUN - COTTON REEL RUN   |   %d / 4\n%s     %.0f m/s     %d%%\n%s" % [rank,_time(k.finish_tick if k.finish_tick>0 else race_ticks),absf(k.speed),clampi(int(k.progress/finish_s*100),0,100),["Roller Rise - roll up, race down, A to jump", "The switchbacks - hold B to drift", "Thread the needle - balance on narrow sticky tape", "The home stitch - aim for the sewing box"][part-1]]

func _show_card(title: String, detail: String, won: bool) -> void:
	card = CenterContainer.new()
	ui.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("23313a")
	style.set_content_margin_all(30)
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel",style)
	card.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",20)
	panel.add_child(rows)
	for text in [title,detail]:
		var label := Label.new()
		label.text = text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",28)
		rows.add_child(label)
	var focus: Button
	if won:
		focus = _button(rows,"Continue to Board 1",_continue)
	var again := _button(rows,"Race again",_restart)
	if not won:
		focus = again
	if save.can_skip():
		skip_button = _button(rows,"Skip race → Sewing Box",_continue.bind(true))
	focus.grab_focus()

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(500,56)
	button.add_theme_font_size_override("font_size",24)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

# Tests drive the real controller one physics tick at a time. No route teleporting.
func _race_test(route: int, solo: bool = false) -> Dictionary:
	_restart()
	test_route = route
	test_solo = solo
	countdown = 0
	while race_ticks < 18000:
		await get_tree().physics_frame
		if racers[0].finish_tick > 0 and (solo or racers.all(func(k: ReelKart) -> bool: return k.finish_tick > 0)):
			break
	var result := {"ticks":racers[0].finish_tick,"falls":racers[0].recoveries,"height_range":racers[0].max_height-racers[0].min_height,"rivals":racers.slice(1).all(func(k: ReelKart) -> bool: return k.finish_tick > 0)}
	print("KART ROUTE %d: %s pos=%s" % [route,result,racers[0].position])
	return result

func _run_tests() -> void:
	_autotest = true
	var main: Dictionary = await _race_test(0)
	check(int(main.ticks) >= 7200 and int(main.ticks) <= 14400 and int(main.falls) == 0,"main route driven in 60–120 seconds without recovery")
	check(bool(main.rivals),"all three rivals finish")
	playback = true
	var repeat: Dictionary = await _race_test(0)
	playback = false
	check(int(repeat.ticks) == int(main.ticks) and int(main.ticks)>0,"same driving inputs and grid give identical finish tick")
	var cut1: Dictionary = await _race_test(1)
	check(int(cut1.ticks)>0 and int(cut1.ticks)<int(main.ticks) and int(cut1.falls)==0,"Needle's Eye is drivable and faster than the main road")
	var cut2: Dictionary = await _race_test(2)
	check(int(cut2.ticks)>0 and int(cut2.ticks)<int(main.ticks) and int(cut2.falls)==0,"Sky Thread narrow tape is drivable and saves time")
	waiting = true
	check(float(main.height_range)>20.0,"main route physically climbs and drops more than twenty metres")
	check(float(Rules.kart.track_width)<5.0 and float(Rules.kart.shortcut_width)<1.5,"winding road is tight and tape shortcuts are very narrow")
	await _wall_tests()
	await _handling_tests()
	var k := racers[0]
	k.reset_at(80)
	k.position.y = track.curve.sample_baked(80).y-3
	var recovery_start := Engine.get_physics_frames()
	await get_tree().physics_frame
	k.step(KartInput.new(),1.0/120)
	check(k.recoveries==1 and k.position.y>track.curve.sample_baked(k.progress).y and k.forward().dot(Vector3(track.tangent(track.curve,k.progress).x,0,track.tangent(track.curve,k.progress).z).normalized())>0.99 and Engine.get_physics_frames()-recovery_start<30,"fall recovery is forward-facing within one physics tick")
	save.data = {"won":false,"losses":0,"best_ticks":0}
	save.result(4,12000)
	save.result(3,11000)
	check(not save.can_skip(),"skip unavailable before three losses")
	save.result(4,13000)
	_show_card("LOSS TEST","",false)
	check(save.can_skip() and is_instance_valid(skip_button) and skip_button.visible,"third loss displays Skip race button")
	var loaded := KartSave.new(save.path)
	check(int(loaded.data.best_ticks)==11000 and int(loaded.data.losses)==3,"test save reload preserves best time and losses")
	loaded.result(2,10000)
	check(bool(KartSave.new(save.path).data.won),"top-two result persists the travel unlock")
	# Activate the same button as the player: Board 1 must actually load.
	skip_button.pressed.emit()
	check(bool(save.data.won),"skip persists the Board 1 unlock")
	var verifier := KartExitCheck.new()
	verifier.failures = _check_fails.duplicate()
	verifier.checks = _check_count
	verifier.test_path = save.path
	get_tree().root.add_child(verifier)

func _settle(k: ReelKart, s: float = 40.0) -> void:
	k.reset_at(s)
	for i in 20:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)

func _wall_tests() -> void:
	var k := racers[0]
	for felt in [false,true]:
		for wall in get_tree().get_nodes_in_group("kart_wall"):
			if felt:
				wall.add_to_group("felt")
		await _settle(k)
		k.velocity = Vector3(12,0,-18)
		for i in 100:
			await get_tree().physics_frame
			k.step(KartInput.new(),1.0/120)
			if k.wall_hits>0:
				break
		check(k.wall_hits>0 and k.boost_left==0 and (absf(k.velocity.dot(k.last_wall_normal))<0.1 if felt else k.velocity.dot(k.last_wall_normal)>1.0),"felt absorbs wall contact" if felt else "wall rebounds automatically without pressing A or granting a boost")
		for wall in get_tree().get_nodes_in_group("kart_wall"):
			wall.remove_from_group("felt")

func _handling_tests() -> void:
	var k := racers[0]
	await _settle(k)
	var start_y := k.position.y
	var jump := KartInput.new()
	jump.jump = true
	k.step(jump,1.0/120)
	var peak := k.position.y
	for i in 80:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
		peak = maxf(peak,k.position.y)
	check(k.jumps==1 and peak>start_y+1.0 and k.boost_left==0,"A jumps using the shared Marble jump and never triggers a rebound boost")
	await _settle(k)
	for i in 80:
		await get_tree().physics_frame
		var f := KartInput.follow(k,track.curve)
		f.drift = true
		k.step(f,1.0/120)
	check(k.drift_amount>0.9 and k.visual.scale.z>k.visual.scale.x*1.5,"holding B makes the rolling marble visibly oblong")
	check(k.skid.samples.size()>2 and k.skid.mesh.get_surface_count()>0,"grounded B drift draws real skid streak geometry")
	k.step(KartInput.new(),1.0/120)
	check(k.boost_left>0,"releasing a charged drift gives a small speed burst")
	for i in 30:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
	check(k.visual.scale.distance_to(Vector3.ONE)<0.01,"releasing B restores the round marble")
	await _settle(k)
	k.velocity = Vector3(0,0,-20)
	var initial_speed := k.velocity.length()
	for i in 12:
		await get_tree().physics_frame
		var f := KartInput.new()
		f.move = Vector2(0,1)
		k.step(f,1.0/120)
	check(k.velocity.length()<initial_speed*0.8,"opposite stick direction brakes like the existing Marble")
	var surface := track.curve.sample_baked(45)
	var pad := b.box(surface+Vector3(0,0.25,0),Vector3(4,0.5,8),LevelBuilder.JELLY,["jelly"])
	k.reset_at(45)
	k.position = surface+Vector3(0,1.6,0)
	k.velocity = Vector3.DOWN*3
	var bounced := false
	for i in 45:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
		bounced = bounced or k.velocity.y>10
	check(bounced,"global pink jelly physically bounces the marble upward")
	pad.queue_free()
