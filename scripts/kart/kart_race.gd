extends BoardBase
## Cotton Reel Run only. Later tracks wait for the user's driving feedback.
var track: KartTrack
var start_gate: MarbleStartGate
var finish_tray: MarbleFinishTray
var finish_age := 0.0
var racers: Array[ReelKart] = []
var chase: KartCamera
var save: KartSave
var race_ticks: int = 0
var countdown: int = 0
var waiting := false
var testing := false
var preview := false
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
var look_age: int = 0
var recorded: Array[KartInput] = []
var playback := false
var grid_variant := 0
var rival_lanes: Array[float] = [0,0,0,0]
var handled_jumps: Array[int] = [0,0,0,0]
var cosmos: MarbleSpace
var finish_look := false

func _ready() -> void:
	testing = "--autotest-level" in OS.get_cmdline_user_args()
	finish_look = "--finish-look" in OS.get_cmdline_user_args()
	preview = "--kart-preview" in OS.get_cmdline_user_args() or finish_look
	setup_world()
	cosmos = MarbleSpace.new()
	add_child(cosmos)
	cosmos.build(self)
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
	start_gate = MarbleStartGate.new()
	add_child(start_gate)
	start_gate.build(track)
	finish_tray = MarbleFinishTray.new()
	add_child(finish_tray)
	finish_tray.build(track)
	finish_s = track.curve.get_closest_offset(Vector3(0,0,-1765))
	var colors := [Color("16cbef"),Color("f53c6a"),Color("ffb91f"),Color("9455ef")]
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
	chase.far = 16000
	add_child(chase)
	chase.make_current()
	if testing or preview or "--kart-look" in OS.get_cmdline_user_args():
		save = KartSave.new("user://kart-autotest-%d.json" % OS.get_process_id())
	else:
		save = KartSave.new()
	_build_ui()
	_restart(not bool(save.data.won))
	if testing:
		_run_tests.call_deferred()
	elif bool(save.data.won):
		waiting = true
		_show_card("SEWING BOX UNLOCKED", "Travel instantly, or try for a faster time.", true)
	if "--kart-look" in OS.get_cmdline_user_args():
		waiting = true
		look_stage = 0
		_place_look(0)
		chase.initialized = false
		chase.step(1.0/120)

	if finish_look:
		countdown = 0
		start_gate.release()
		start_gate.step(1)
		var s := track.offset_at_z(track.curve,-1760)
		for i in racers.size():
			racers[i].reset_at(s-float(i/2)*2,-0.75 if i%2==0 else 0.75)
			racers[i].velocity = track.tangent(track.curve,s)*(36-float(i)*2)
		chase.initialized = false

func _process(_dt: float) -> void:
	if finish_look:
		look_frames += 1
		if look_frames in [80,140]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://output/kart/finish-%d.png" % look_frames)
			print("FINISH CAPTURE frame=",look_frames," card=",is_instance_valid(card)," positions=",racers.map(func(k: ReelKart) -> Vector3: return k.position))
		if look_frames>=140:
			get_tree().quit()
		return
	if look_stage < 0:
		return
	look_frames += 1
	if look_frames % 12 != 0:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://output/kart/view-%d.png" % look_stage)
	look_stage += 1
	if look_stage == 6:
		get_tree().quit()
		return
	_place_look(look_stage)

func _place_look(stage: int) -> void:
	look_age = 0
	var z: float = [12.0,-339.0,-1364.0,-525.0,-400.0,12.0][stage]
	var s := track.offset_at_z(track.curve,z)
	racers[0].reset_at(s)
	if stage==0:
		racers[1].reset_at(s,1.3)
		start_gate.reset()
	elif stage==5:
		start_gate.release()
	elif stage==1:
		racers[0].velocity = track.tangent(track.curve,s)*24
	elif stage==2:
		racers[1].reset_at(s+1.8)
		racers[0].velocity = track.tangent(track.curve,s)*20
		racers[1].velocity = track.tangent(track.curve,s)*19
	chase.initialized = false
	chase.step(1.0/120)
	_update_ui()

func _style_for_slot(slot: int) -> int:
	return posmod(slot-1+grid_variant,3)

func _restart(record_attempt: bool = true) -> void:
	if is_instance_valid(card):
		card.queue_free()
		card = null
	if not testing and not preview and not "--kart-look" in OS.get_cmdline_user_args() and record_attempt:
		grid_variant = posmod(save.begin_attempt(),3)
	finished = false
	finish_age = 0
	waiting = false
	race_ticks = 0
	place = 0
	start_gate.reset()
	handled_jumps = [0,0,0,0]
	countdown = int(float(Rules.kart.countdown_seconds) * Engine.physics_ticks_per_second)
	for i in racers.size():
		racers[i].reset_at(8.0 if i < 2 else 4.0, -0.8 if i%2 == 0 else 0.8)
		rival_lanes[i] = 0 if i==0 else float(Rules.kart.rival_offsets[_style_for_slot(i)])
	chase.initialized = false
	chase.step(1.0/120)
	_update_ui()
	travel_button.visible = save.can_skip()

func _physics_process(dt: float) -> void:
	cosmos.step(dt,chase)
	if waiting:
		if look_stage==5:
			start_gate.step(dt)
			look_age += 1
		if look_stage in [1,2]:
			var f := _driver(racers[0])
			f.jump = (look_stage==1 and look_age==0) or (look_stage==2 and look_age==12)
			racers[0].step(f,dt)
			if look_stage==2:
				racers[1].step(KartInput.follow(racers[1],track.curve),dt)
				_jump_pulses()
				_bumps()
			look_age += 1
			chase.step(dt)
			_update_ui()
		return
	start_gate.step(dt)
	if countdown > 0:
		for k in racers:
			k.step(KartInput.new(),dt)
		_bumps()
		countdown -= 1
		if countdown==0:
			start_gate.release()
		countdown_label.text = str(ceili(float(countdown) / Engine.physics_ticks_per_second)) if countdown > 0 else "GO!"
	else:
		race_ticks += 1
		if "--trace" in OS.get_cmdline_user_args() and race_ticks%1200==0:
			print("MARBLE t=",race_ticks," pos=",racers[0].position," speed=",racers[0].speed)
		for i in racers.size():
			var k := racers[i]
			if test_solo and i>0:
				continue
			if k.finish_tick>0:
				k.step(KartInput.new(),dt)
				continue
			var f: KartInput
			if i == 0:
				f = _driver(k) if testing or preview else KartInput.human(racers[0].forward())
				if testing and playback and race_ticks <= recorded.size():
					f = recorded[race_ticks-1]
				elif testing and not playback:
					recorded.append(f)
				if finished:
					f = KartInput.new()
			else:
				f = _rival_input(k,i,dt)
			k.step(f,dt)
			if k.progress >= finish_s and k.position.z < -1763:
				k.finish_tick = race_ticks
				finish_tray.bell.play()
				if i == 0 and not testing:
					_finish()
		_jump_pulses()
		if not test_solo:
			_bumps()
		countdown_label.text = "" if race_ticks > 120 else "GO!"
		if finished:
			finish_age += dt
			countdown_label.text = "FINISH!  %d / 4" % place if not is_instance_valid(card) else ""
			if not is_instance_valid(card) and finish_age>=float(Rules.kart.finish_result_delay) and finish_tray.contains(racers[0].position):
				_present_result()
	chase.step(dt)
	player.rotation.y = PI - racers[0].heading
	_update_ui()

func _bumps() -> void:
	# Equal-mass, restitution-based contact. Positions resolve against the actual walls.
	for i in racers.size():
		for j in range(i+1,racers.size()):
			var a := racers[i]
			var other := racers[j]
			var d := a.position-other.position
			var diameter := float(Rules.kart.body_radius)*2
			if d.length()>=diameter or d.length()<0.001:
				continue
			var normal := d.normalized()
			var overlap := diameter-d.length()
			a.move_and_collide(normal*overlap*0.5)
			other.move_and_collide(-normal*overlap*0.5)
			var closing := (a.velocity-other.velocity).dot(normal)
			if closing<0:
				var impulse := -(1.0+float(Rules.kart.ball_restitution))*closing/2
				a.velocity += normal*impulse
				other.velocity -= normal*impulse
			if closing<0 and a.bump_wait<=0 and other.bump_wait<=0:
				if a.play_impact(-closing):
					a.bump_wait = float(Rules.kart.impact_cooldown)
					other.bump_wait = float(Rules.kart.impact_cooldown)

func _jump_pulses() -> void:
	var c := Rules.kart
	for i in racers.size():
		var source := racers[i]
		if source.jumps<=handled_jumps[i]:
			continue
		handled_jumps[i] = source.jumps
		for other in racers:
			if other==source or other.finish_tick>0:
				continue
			var delta := other.position-source.position
			var distance := delta.length()
			delta.y = 0
			if distance>=float(c.jump_repel_radius) or delta.length()<0.001:
				continue
			var falloff := 1.0-smoothstep(float(c.body_radius)*2,float(c.jump_repel_radius),distance)
			other.velocity += delta.normalized()*float(c.jump_repel_impulse)*falloff
			source.jump_repel_hits += 1

func _driver(k: ReelKart) -> KartInput:
	return KartInput.follow(k,track.curve)

func _rival_input(k: ReelKart, slot: int, dt: float) -> KartInput:
	var c := Rules.kart
	var style := _style_for_slot(slot)
	var lane := float(c.rival_offsets[style])
	if track.width_at_z(k.position.z)>5.8:
		for other in racers:
			if other==k or other.finish_tick>0:
				continue
			var delta := other.position-k.position
			var ahead := delta.dot(k.forward())
			if ahead>1 and ahead<float(c.rival_overtake_distance) and absf(delta.dot(k.forward().cross(Vector3.UP)))<1.2:
				lane += float(c.rival_lane_shift)*(-1.0 if style%2==0 else 1.0)
				break
	rival_lanes[slot] = move_toward(rival_lanes[slot],lane,dt*float(c.rival_lane_shift))
	var f := KartInput.follow(k,track.curve,rival_lanes[slot],float(c.rival_speeds[style]),float(c.rival_corner_margins[style]),float(c.rival_responses[style]),true)
	return f


func _finish() -> void:
	finished = true
	place = 1
	for k in racers.slice(1):
		if k.finish_tick > 0 and k.finish_tick <= racers[0].finish_tick:
			place += 1
	if not preview:
		save.result(place, racers[0].finish_tick)

func _present_result() -> void:
	_show_card("PLACE %d / 4" % place, "Time  %s     Best  %s\n%s" % [_time(racers[0].finish_tick),_time(int(save.data.best_ticks)),"Sewing Box unlocked!" if place <= 2 else "Top two win. Steer, jump the gaps and jostle through the squeeze."], place <= 2)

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
	hint_label.text = "STEER  Stick / A D     ACCELERATE  RT / Forward / W     BRAKE  LT / Back / S\nJUMP + NEARBY NUDGE  A / Space     RECOVER  Back / Backspace     F2  Debug"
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
		if k.finish_tick>0:
			if other.finish_tick>0 and other.finish_tick<k.finish_tick:
				rank += 1
		elif other.progress>k.progress:
			rank += 1
	var part := 1 if k.position.z > -320 else (2 if k.position.z > -780 else (3 if k.position.z > -1360 else 4))
	status_label.text = "MARBLE RUN - COTTON REEL RUN   |   %d / 4\n%s     %.0f m/s     %d%%\n%s" % [rank,_time(k.finish_tick if k.finish_tick>0 else race_ticks),absf(k.speed),clampi(int(k.progress/finish_s*100),0,100),["Downhill switchbacks - steer against your momentum", "Jump the gaps - A / Space", "Space run - bank through the planets", "Quick squeezes - brake and time your jump"][part-1]]
	if k.finish_tick>0:
		status_label.text = "MARBLE RUN - COTTON REEL RUN   |   %d / 4\n%s\nFinish - felt catch tray" % [rank,_time(k.finish_tick)]
	else:
		status_label.text += "\nA / Space: jump + nearby repel"
	hint_label.visible = k.finish_tick==0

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
func _race_test(solo: bool = false) -> Dictionary:
	_restart()
	test_solo = solo
	while race_ticks < 18000:
		await get_tree().physics_frame
		if racers[0].finish_tick > 0 and (solo or racers.all(func(k: ReelKart) -> bool: return k.finish_tick > 0)):
			break
	var result := {"ticks":racers[0].finish_tick,"falls":racers[0].recoveries,"height_range":racers[0].max_height-racers[0].min_height,"jumps":racers[0].jumps,"rival_jumps":racers.slice(1).all(func(k: ReelKart) -> bool: return k.jumps>=3),"rival_ticks":[racers[1].finish_tick,racers[2].finish_tick,racers[3].finish_tick],"rival_falls":racers.slice(1).map(func(k: ReelKart) -> int: return k.recoveries),"rivals":racers.slice(1).all(func(k: ReelKart) -> bool: return k.finish_tick > 0)}
	print("MARBLE RACE: %s pos=%s" % [result,racers[0].position])
	return result

func _run_tests() -> void:
	_autotest = true
	if "--effects-check" in OS.get_cmdline_user_args():
		waiting = true
		await _effects_tests()
		await _finish_tray_tests()
		autotest_done()
		return
	var grid_arg := OS.get_cmdline_user_args().find("--rival-check")
	if grid_arg>=0:
		grid_variant = int(OS.get_cmdline_user_args()[grid_arg+1])%3
		var result: Dictionary = await _race_test()
		check(int(result.ticks)>0 and bool(result.rivals) and bool(result.rival_jumps) and result.rival_falls.all(func(falls: int) -> bool: return falls==0),"rival grid %d: every racer finishes and jumps with no rival recoveries" % grid_variant)
		autotest_done()
		return
	if "--surface-check" in OS.get_cmdline_user_args():
		waiting = true
		await _surface_flow_tests()
		await _wall_tests()
		autotest_done()
		return
	if "--design-check" in OS.get_cmdline_user_args():
		waiting = true
		await _marble_run_tests()
		autotest_done()
		return
	var main: Dictionary = await _race_test()
	check(int(main.ticks) >= 7200 and int(main.ticks) <= 14400 and int(main.falls) == 0,"main route driven in 60–120 seconds without recovery")
	check(bool(main.rivals),"all three rivals finish")
	check(main.rival_falls.all(func(falls: int) -> bool: return falls==0),"all three rivals drive the full course without recovery")
	check(main.rival_ticks.all(func(ticks: int) -> bool: return ticks>0 and ticks<int(main.ticks)),"all three competitive rivals beat the clean baseline driver")
	check(int(main.rival_ticks[0])<7514,"lead rival is faster than the previous strongest driver")
	playback = true
	var repeat: Dictionary = await _race_test()
	playback = false
	check(int(repeat.ticks) == int(main.ticks) and int(main.ticks)>0,"same driving inputs and grid give identical finish tick")
	waiting = true
	check(float(main.height_range)>100.0,"main route physically descends more than one hundred metres")
	check(track.collision_strips.size()==1,"one physical road remains, with no tape shortcut meshes")
	check(int(main.jumps)>=3 and bool(main.rival_jumps),"player and every rival jump all three physical gaps")
	check(_profile_ok(),"profile descends overall with only gentle momentum-fed rises")
	await _marble_run_tests()
	await _spin_tests()
	await _effects_tests()
	await _finish_tray_tests()
	await _new_features_tests()
	await _surface_flow_tests()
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
		await _settle(k,track.offset_at_z(track.curve,-1364))
		k.velocity = Vector3(12,0,-18)
		for i in 100:
			await get_tree().physics_frame
			k.step(KartInput.new(),1.0/120)
			if k.wall_hits>0:
				break
		check(k.wall_hits>0 and (absf(k.velocity.dot(k.last_wall_normal))<0.1 if felt else absf(k.velocity.dot(k.last_wall_normal))<0.5 and k.speed>10),"felt absorbs wall contact" if felt else "joined cardboard side guides momentum without stopping or boosting")
		for wall in get_tree().get_nodes_in_group("kart_wall"):
			wall.remove_from_group("felt")

func _profile_ok() -> bool:
	var rising_samples := 0
	for z in range(-40,-1780,-1):
		var rise := track.height_at_z(z-1)-track.height_at_z(z)
		if rise>0.0001:
			rising_samples += 1
			if rise>0.15:
				return false
	return rising_samples>5 and rising_samples<80

func _new_features_tests() -> void:
	check(track.collision_strips.size()==1,"shortcut branches and their signs are removed")
	var narrow_ok: bool = Rules.kart.narrow_sections.size()>=4
	for section in Rules.kart.narrow_sections:
		narrow_ok = narrow_ok and float(section.front)-float(section.back)<=20 and track.width_at_z((float(section.front)+float(section.back))/2)<2.0
	check(narrow_ok,"four short walled squeezes replace the long narrow corridor")
	var max_bank := 0.0
	for z in track.bank_by_z:
		max_bank = maxf(max_bank,absf(float(track.bank_by_z[z])))
	check(max_bank>deg_to_rad(15),"curved deck collision is banked by more than fifteen degrees")
	var k := racers[0]
	var bank_z := -140.0
	for z in track.bank_by_z:
		if absf(float(track.bank_by_z[z]))>deg_to_rad(18) and track.width_at_z(float(z))>=4.8:
			bank_z = float(z)
			break
	var bank_s := track.curve.get_closest_offset(Vector3(0,track.height_at_z(bank_z),bank_z))
	await _settle(k,bank_s)
	var right := track.tangent(track.curve,bank_s).cross(Vector3.UP).normalized()
	check(k.is_on_floor() and absf(k.get_floor_normal().dot(right))>0.15,"real floor contact tilts with the banked curve")
	await _settle(k)
	k.velocity = Vector3(0,-1,-14)
	var rt := InputEventJoypadMotion.new()
	rt.device = 0
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 0.75
	Input.parse_input_event(rt)
	await get_tree().physics_frame
	var accelerate := KartInput.human(k.forward())
	var start := k.velocity.length()
	k.step(accelerate,1.0/120)
	check(accelerate.throttle>0.5 and k.velocity.length()>start,"RT produces analogue acceleration")
	rt.axis_value = 0
	Input.parse_input_event(rt)
	var lt := InputEventJoypadMotion.new()
	lt.device = 0
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 1
	Input.parse_input_event(lt)
	await get_tree().physics_frame
	var brake := KartInput.human(k.forward())
	start = k.velocity.length()
	k.step(brake,1.0/120)
	check(brake.brake>0.9 and k.velocity.length()<start,"LT brakes the moving marble")
	lt.axis_value = 0
	Input.parse_input_event(lt)
	k.velocity = Vector3(16,0,-8)
	k.heading = atan2(16,8)
	chase.initialized = false
	chase.step(1.0/120)
	check((chase.position-k.position).dot(k.forward())< -float(Rules.kart.camera_distance)*0.9,"chase camera stays behind the actual travel direction")

func _surface_flow_tests() -> void:
	check(track.rail_seams_connected(),"floor and walls share collision vertices along every guarded seam")
	check(track.open_fraction()>0.5,"more than half the actual track length has no walls")
	print("OPEN FRACTION ",track.open_fraction())
	var min_width := INF
	var max_width := 0.0
	for z in range(-40,-1760,-2):
		min_width = minf(min_width,track.width_at_z(z))
		max_width = maxf(max_width,track.width_at_z(z))
	check(min_width<1.9 and max_width>8.0,"road width ranges from single-file necks to broad passing decks")
	check(Rules.kart.rival_speeds.all(func(pace: float) -> bool: return pace>=34),"every computer marble is competitive; no weak driver")
	var k := racers[0]
	for section in [Vector2(-65,-185),Vector2(-514,-537),Vector2(-1053,-1078)]:
		var start := track.offset_at_z(track.curve,section.x)
		await _settle(k,start)
		k.velocity = track.tangent(track.curve,start)*(36.0 if "--full-throttle" in OS.get_cmdline_user_args() else 30.0)
		var lowest := 100.0
		var completed := false
		for i in 1400:
			await get_tree().physics_frame
			var flow_input := KartInput.new()
			flow_input.throttle = 1.0 if "--full-throttle" in OS.get_cmdline_user_args() else 0.0
			k.step(flow_input,1.0/120)
			lowest = minf(lowest,k.speed)
			if k.speed<0.5:
				print("STALL pos=",k.position," velocity=",k.velocity," floor=",k.get_floor_normal())
				for collision_i in k.get_slide_collision_count():
					print("STALL NORMAL ",k.get_slide_collision(collision_i).get_normal())
				break
			if k.position.z<section.y:
				completed = true
				break
		print("RAIL FLOW ",section," min_speed=",lowest," recoveries=",k.recoveries)
		check(completed and k.recoveries==0 and lowest>10,"guarded bank flows at speed without steering or braking: %s" % section)
	# An open bend demands speed control: drive the exact same corner fast and braked.
	var open_s := track.offset_at_z(track.curve,-1520)
	var outcomes: Array[int] = []
	for controlled in [false,true]:
		await _settle(k,open_s)
		k.velocity = track.tangent(track.curve,open_s)*36
		for i in 900:
			await get_tree().physics_frame
			var f := KartInput.follow(k,track.curve,0,13) if controlled else KartInput.new()
			if not controlled:
				var s := track.curve.get_closest_offset(k.position)
				var wish := track.surface_point(track.curve,minf(track.length,s+12))-k.position
				wish.y = 0
				var flat := Vector3(k.velocity.x,0,k.velocity.z).normalized()
				var right := flat.cross(Vector3.UP)
				var angle := flat.signed_angle_to(wish.normalized(),Vector3.UP)
				f.move = Vector2(right.x,right.z)*clampf(-angle*8,-1,1)
				f.throttle = 1
			k.step(f,1.0/120)
			if k.recoveries>0 or k.position.z< -1620:
				break
		outcomes.append(k.recoveries)
	check(outcomes[0]>0 and outcomes[1]==0,"open corner defeats full-throttle steering; braking holds the road")

func _handling_tests() -> void:
	var k := racers[0]
	await _settle(k)
	var initial := k.position
	for i in 180:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
	print("GRAVITY ",initial," -> ",k.position," speed=",k.speed)
	check(k.position.z<initial.z-2 and k.speed>2,"gravity rolls the marble downhill with no movement input")
	# Real W input stays world-forward as the track turns; it must hit the outside rail.
	k.reset_at(8)
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.pressed = true
	Input.parse_input_event(event)
	var max_error := 0.0
	for i in 1100:
		await get_tree().physics_frame
		k.step(KartInput.human(),1.0/120)
		var road := track.nearest_road(k.position)
		max_error = maxf(max_error,Vector2(k.position.x-road.x,k.position.z-road.z).length())
	event = InputEventKey.new()
	event.physical_keycode = KEY_W
	event.pressed = false
	Input.parse_input_event(event)
	check(k.wall_hits>0 and max_error>1.0,"holding W alone hits the rail and does not follow the centre line")
	# Test the same real gap with and without an A jump.
	for jump_enabled in [false,true]:
		var z: float = track.gaps[0].front_z+3
		var start := track.curve.get_closest_offset(Vector3(0,track.height_at_z(z),z))
		await _settle(k,start)
		k.velocity = Vector3(0,-2,-22)
		for i in 100:
			await get_tree().physics_frame
			var f := KartInput.new()
			f.jump = jump_enabled and i==0
			k.step(f,1.0/120)
		check(k.recoveries==0 and k.jumps==1 and k.position.z<float(track.gaps[0].back_z)-1 if jump_enabled else k.recoveries>0,"A clears the real missing-deck jump" if jump_enabled else "not jumping falls into the gap and returns before it")
	# A narrow corridor still transfers momentum through ordinary physical contacts.
	var pinch_s := track.offset_at_z(track.curve,-1364)
	var victim := racers[1]
	k.reset_at(pinch_s)
	victim.reset_at(pinch_s+1.05)
	k.velocity = Vector3(0,-2,-24)
	victim.velocity = Vector3(0,-2,-12)
	_bumps()
	check(victim.velocity.z< -18 and k.velocity.z> -20,"single-file squeeze transfers momentum between colliding marbles")
	check(track.width_at_z(-1364)<float(Rules.kart.body_radius)*4,"walled squeeze is too narrow for two marbles side by side")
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

func _marble_run_tests() -> void:
	var min_radius := INF
	for s in range(4,int(track.length)-4,2):
		var a := track.tangent(track.curve,s-2)
		var b := track.tangent(track.curve,s+2)
		var angle := absf(Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z)))
		min_radius = minf(min_radius,4.0/maxf(angle,0.00001))
	print("MINIMUM TURN RADIUS ",min_radius)
	check(min_radius>25,"main road has continuous broad curves with no tight hairpins")
	var wide := true
	for z in range(0,-886,-1):
		if track.guard_at_z(z)<0.01:
			wide = wide and track.width_at_z(z)>=6.5
	check(wide,"unguarded first-half main road is at least 6.5 metres wide")
	var k := racers[0]
	start_gate.reset()
	k.reset_at(8)
	for i in 360:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
	check(k.position.z>start_gate.position.z and k.position.z<start_gate.position.z+1.5 and k.wall_hits>0,"closed wooden gate physically holds a rolling marble")
	start_gate.release()
	for i in 240:
		await get_tree().physics_frame
		start_gate.step(1.0/120)
		k.step(KartInput.new(),1.0/120)
	check(start_gate.plank.position.y>3 and k.position.z<start_gate.position.z-3 and k.recoveries==0,"wooden plank rises and the marble rolls underneath without teleporting")
	await _settle(k,track.offset_at_z(track.curve,-320))
	var apex := 0.0
	var base := k.position.y
	for i in 100:
		await get_tree().physics_frame
		var f := KartInput.new()
		f.jump = i==0
		k.step(f,1.0/120)
		apex = maxf(apex,k.position.y-base)
	print("SMALL JUMP APEX ",apex)
	check(k.jumps==1 and apex>0.5 and apex<0.9,"A produces a small hop below one metre")


func _finish_tray_tests() -> void:
	var main_vertices: PackedVector3Array = track.collision_strips[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mouth_connected := true
	for mouth in finish_tray.mouth_vertices:
		var nearest := INF
		for road in main_vertices:
			nearest = minf(nearest,mouth.distance_to(road))
		mouth_connected = mouth_connected and nearest<0.0001
	check(mouth_connected,"catch tray floor and walls meet the road at matching physical vertices")
	# Release a real pack before the timing line, then let inertia and felt stop it.
	var start := track.offset_at_z(track.curve,-1760)
	for i in racers.size():
		racers[i].reset_at(start-float(i/2)*2.0,-0.75 if i%2==0 else 0.75)
		racers[i].velocity = track.tangent(track.curve,start)*(36-float(i)*2)
	var settled_impacts: Array[int] = []
	for tick in 960:
		await get_tree().physics_frame
		for k in racers:
			k.step(KartInput.new(),1.0/120)
			if k.position.z< -1765 and k.finish_tick==0:
				k.finish_tick = tick+1
		_bumps()
		if tick==720:
			for k in racers:
				settled_impacts.append(k.impact_count)
	check(racers.all(func(k: ReelKart) -> bool: return k.finish_tick>0 and k.recoveries==0 and finish_tray.contains(k.position) and k.is_on_floor()),"four fast marbles cross the line and physically enter the catch tray without recovery")
	check(racers.all(func(k: ReelKart) -> bool: return k.speed<0.2),"felt receiver stops and retains the pack instead of freezing it at the line")
	check(racers.map(func(k: ReelKart) -> int: return k.impact_count)==settled_impacts,"settled finish tray produces no repeated impact sounds")
	print("FINISH TRAY ",racers.map(func(k: ReelKart) -> Vector3: return k.position))

func _pcm_rms(stream: AudioStreamWAV) -> float:
	var sum := 0.0
	for i in range(0,stream.data.size()-1,2):
		var sample := float(stream.data.decode_s16(i))/32768.0
		sum += sample*sample
	return sqrt(sum/maxi(1,stream.data.size()/2))

func _spin_tests() -> void:
	var k := racers[0]
	var s := track.offset_at_z(track.curve,-1300)
	await _settle(k,s)
	k.velocity = track.tangent(track.curve,s)*12
	var before := k.orb.basis.get_rotation_quaternion()
	var start := k.position
	await get_tree().physics_frame
	k.step(KartInput.new(),1.0/120)
	var angle := before.angle_to(k.orb.basis.get_rotation_quaternion())
	var distance := (k.position-start).slide(k.get_floor_normal()).length()
	check(angle>0.05 and absf(angle-distance/float(Rules.kart.body_radius))<0.002,"rolling spin advances by travelled distance divided by the marble radius")
	var resting := k.orb.global_basis.get_rotation_quaternion()
	k.heading += PI*0.5
	k.velocity = Vector3.ZERO
	var brake := KartInput.new()
	brake.brake = 1
	await get_tree().physics_frame
	k.step(brake,1.0/120)
	check(resting.angle_to(k.orb.global_basis.get_rotation_quaternion())<0.002,"changing steering heading cannot yaw a stationary marble's glass or swirls")
	k.velocity = track.tangent(track.curve,s)*14
	for i in 6:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
	var jump := KartInput.new()
	jump.jump = true
	await get_tree().physics_frame
	k.step(jump,1.0/120)
	var takeoff := k.orb.basis.get_rotation_quaternion()
	for i in 8:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
	check(not k.is_on_floor() and takeoff.angle_to(k.orb.basis.get_rotation_quaternion())>0.1,"a jumping marble keeps its physical rolling spin in the air")
	k.reset_at(s)
	check(k.spin_velocity==Vector3.ZERO and k.orb.basis.is_equal_approx(Basis.IDENTITY),"replay resets angular velocity and orientation cleanly")

func _effects_tests() -> void:
	var recorder: AudioEffectRecord
	var effect_slot := AudioServer.get_bus_effect_count(0)
	if "--record-effects" in OS.get_cmdline_user_args():
		recorder = AudioEffectRecord.new()
		recorder.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(0,recorder)
	finish_tray.bell.stop()
	for racer in racers:
		racer.crack.stop()
		racer.jump_sound.stop()
	var k := racers[0]
	var straight := track.offset_at_z(track.curve,-1300)
	await _settle(k,straight)
	k.velocity = track.tangent(track.curve,straight)*28
	chase.initialized = false
	chase.step(1.0/120)
	if recorder:
		recorder.set_recording_active(true)
	for i in 60:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
		chase.step(1.0/120)
	check(k.speed>20 and k.impact_count==0 and not k.crack.playing and not k.jump_sound.playing,"fast unobstructed rolling is silent")
	if recorder:
		recorder.set_recording_active(false)
		var clip := recorder.get_recording()
		clip.save_to_wav("res://output/kart/motion-silent.wav")
		check(_pcm_rms(clip)<0.00001,"actual audio mixer stays silent while rolling")
	await _settle(k,straight)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_B
	button.pressed = true
	Input.parse_input_event(button)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	Input.parse_input_event(key)
	for i in 6:
		await get_tree().physics_frame
		k.step(KartInput.human(k.forward()),1.0/120)
	check(k.speed<2 and k.jumps==0 and not k.jump_ring.visible,"B and Q no longer trigger a burst, jump or pulse")
	button.pressed = false
	key.pressed = false
	Input.parse_input_event(button)
	Input.parse_input_event(key)
	var pinch := track.offset_at_z(track.curve,-1364)
	await _settle(k,pinch)
	k.velocity = Vector3(8,-2,-18)
	chase.initialized = false
	chase.step(1.0/120)
	if recorder:
		recorder.set_recording_active(true)
	for i in 45:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
		chase.step(1.0/120)
	check(k.wall_hits>0 and k.impact_count>0 and k.impact_count<=2,"real side impact cracks once; tangential sliding does not chatter")
	if recorder:
		recorder.set_recording_active(false)
		var clip := recorder.get_recording()
		clip.save_to_wav("res://output/kart/impact-crack.wav")
		check(_pcm_rms(clip)>0.0001,"real side impact produces nonzero crack audio")
	var victim := racers[1]
	k.reset_at(straight)
	victim.reset_at(straight+1.05)
	k.velocity = Vector3(0,-2,-24)
	victim.velocity = Vector3(0,-2,-12)
	_bumps()
	check(victim.velocity.z< -18 and k.velocity.z> -20 and k.impact_count==1,"marble-to-marble impact transfers momentum and plays one crack")
	handled_jumps = [0,0,0,0]
	for i in racers.size():
		await _settle(racers[i],straight+[0.0,1.45,5.5,-5.5][i])
	var close_before := victim.velocity
	var far_before := racers[2].velocity
	var away := victim.position-k.position
	away.y = 0
	var jump := KartInput.new()
	jump.jump = true
	chase.initialized = false
	chase.step(1.0/120)
	if recorder:
		recorder.set_recording_active(true)
	await get_tree().physics_frame
	k.step(jump,1.0/120)
	_jump_pulses()
	var nudge := victim.velocity-close_before
	check(k.jumps==1 and k.jump_repel_hits==1 and nudge.length()>0.3 and nudge.length()<=float(Rules.kart.jump_repel_impulse)+0.01 and nudge.dot(away)>0,"a real A jump gives a slight outward impulse to a very close marble")
	check(racers[2].velocity.is_equal_approx(far_before),"jump pulse leaves more distant marbles untouched")
	var once := victim.velocity
	_jump_pulses()
	check(victim.velocity.is_equal_approx(once),"one jump cannot repel twice")
	var initial_radius := k.jump_ring.scale.x
	check(k.jump_ring.visible and k.jump_sound.playing,"actual jump displays its pulse and starts the pop sound")
	for i in 10:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
		chase.step(1.0/120)
	check(k.jump_ring.visible and k.jump_ring.scale.x>initial_radius,"jump pulse visibly expands away from the marble")
	for i in 50:
		await get_tree().physics_frame
		k.step(KartInput.new(),1.0/120)
		chase.step(1.0/120)
	check(not k.jump_ring.visible and k.jumps==1,"pulse fades and does not repeat in the air")
	if recorder:
		recorder.set_recording_active(false)
		var clip := recorder.get_recording()
		clip.save_to_wav("res://output/kart/jump-pulse.wav")
		check(_pcm_rms(clip)>0.0001,"jump pulse produces nonzero pop audio")
		AudioServer.remove_bus_effect(0,effect_slot)
