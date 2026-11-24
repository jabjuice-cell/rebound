class_name Player
extends CharacterBody3D
## The Pawn and its Marble form, plus the decided pieces.
## Pawn: A jump + double jump, B = King's Step (with cooldown clock), X = drop a Checker.
## Marble (hold RT or LT): A = jump / tap at impact for a PERFECT, B (hold) = charge (ground or air, horizontal only).
## Reads one InputFrame per physics tick from an InputSource, so a playtester can drive it exactly like a human.
## Every tuning number comes from Rules (data/rules/physics.json, data/pieces/pieces.json).

signal died
signal feedback(text: String, color: Color)
signal status_changed

enum Form { FOOT, MARBLE }
enum Grade { PASSIVE, GOOD, PERFECT }

const FOOT_RADIUS := 0.4
const FOOT_HEIGHT := 1.6
const MARBLE_RADIUS := 0.5
const MASK_WORLD := 1
const MASK_THIN := 4
const MASK_HAZARD := 8
const CHAIN_SEMITONES := [0, 2, 4, 5, 7, 9, 11, 12]
const GOLD := Color(1.0, 0.8, 0.2)
const PIECE_COLORS := {
	"": Color(0.96, 0.94, 0.88),
	"king": Color(1.0, 0.78, 0.2),
	"checker": Color(0.92, 0.16, 0.2),
}
const EYE_COLORS := {
	"": Color(1.0, 0.5, 0.08),
	"king": Color(1.0, 0.85, 0.15),
	"checker": Color(0.95, 0.15, 0.25),
}

var input_source: InputSource = HumanInputSource.new()
var camera_basis: Basis = Basis.IDENTITY  # written by the camera rig
var aim_screen_plane: bool = false  # kept for camera zones (unused by the horizontal charge)
var shake_request: float = 0.0  # read by the camera rig
var fov_kick: float = 0.0  # read by the camera rig (no longer used by the blink)

var form: Form = Form.FOOT
var pieces_owned: Array[String] = []
var checker_stack: int = 0
var infinite_checkers: bool = false  # practice arena
var deaths: int = 0
var facing: Vector3 = Vector3.FORWARD

# --- tuning (filled from Rules) ---
var run_speed: float
var ground_accel: float
var air_accel: float
var jump_cut: float
var coyote_time: float
var jump_buffer_time: float
var max_fall: float
var air_jumps_max: int
var double_jump_velocity: float
var roll_max_speed: float
var roll_accel: float
var slope_gain: float
var charge_time_max: float
var launch_min: float
var launch_max: float
var pop_height: float
var tap_before: float
var tap_after: float
var perfect_e: float
var perfect_boost: float
var good_e: float
var wall_bonus: float
var max_apex: float
var max_speed: float
var jelly_bonus: float
var jelly_min_apex: float
var jelly_max_apex: float
var turn_rate: float
var brake_decel: float
var brake_angle: float
var air_control: float
var coast_decel: float
var ac_keep: float
var ac_gravity: float
var ac_full: float
var ac_auto: float
var ac_min: float
var ac_max: float
var dash_time: float
var dash_exit_mult: float
var ac_preview: float
var blink_distance: float
var blink_invuln: float
var blink_cooldown: float
var checker_max: int
var checker_radius: float
var checker_lead: float
var kinged_mult: float

# --- state ---
var coyote: float = 0.0
var jump_buffer: float = 0.0
var jump_cut_done: bool = false
var air_jumps_left: int = 1
var charge_ready: bool = true  # one AIR charge per airtime (ground charges are unlimited)
var charging: bool = false
var charge_on_ground: bool = false
var charge_t: float = 0.0
var charge_entry: Vector3 = Vector3.ZERO
var charge_cling: Vector3 = Vector3.ZERO
var charge_dir: Vector3 = Vector3.FORWARD
var dash_t: float = 0.0
var tapped: bool = false  # A tapped in the air, waiting for an impact
var tap_age: float = 0.0
var late_t: float = -1.0  # time since an untapped impact (a tap now still = perfect)
var late_v: Vector3 = Vector3.ZERO
var late_n: Vector3 = Vector3.ZERO
var late_collider: Object = null
var perfect_chain: int = 0
var king_cooldown: float = 0.0
var invuln: float = 0.0
var freeze_ticks: int = 0
var blink_buffer: float = 0.0  # a B press during the cooldown fires as soon as it's ready
var zip_ticks: int = 0  # the blink is a very fast zip, not a teleport
var zip_total: int = 7
var zip_from: Vector3 = Vector3.ZERO
var zip_to: Vector3 = Vector3.ZERO
var zip_velocity: Vector3 = Vector3.ZERO
var zip_snapped: bool = false
var _brake_fx_t: float = 0.0

# --- nodes ---
var _shape: CollisionShape3D
var _capsule := CapsuleShape3D.new()
var _sphere := SphereShape3D.new()
var _visual: Node3D
var _pawn: Node3D
var _pawn_mat: StandardMaterial3D
var _marble: Node3D
var _eye_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _shadow: MeshInstance3D
var _preview: Array[MeshInstance3D] = []
var _arrow: Node3D
var _arrow_mat: StandardMaterial3D
var _charge_ring: MeshInstance3D
var _clock: MeshInstance3D
var _clock_mat: ShaderMaterial
var _glint: MeshInstance3D
var _prev_on_floor: bool = true
var _snd_crack: AudioStreamPlayer
var _snd_chime: AudioStreamPlayer
var _form_tw: Tween


func _ready() -> void:
	add_to_group("player")
	_load_tuning()
	collision_layer = 2
	collision_mask = MASK_WORLD | MASK_THIN
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	_capsule.radius = FOOT_RADIUS
	_capsule.height = FOOT_HEIGHT
	_sphere.radius = MARBLE_RADIUS
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	add_child(_shape)
	_build_visuals()
	_snd_crack = _make_audio("res://audio/sfx/crack.wav")
	_snd_chime = _make_audio("res://audio/sfx/chime.wav")


func _load_tuning() -> void:
	var p: Dictionary = Rules.physics
	var foot: Dictionary = p["foot"]
	var m: Dictionary = p["marble"]
	var rb: Dictionary = m["rebound"]
	var ac: Dictionary = m["air_charge"]
	var st: Dictionary = m.get("steering", {})
	var jelly: Dictionary = p["surfaces"]["jelly"]
	run_speed = foot["run_speed"]
	ground_accel = foot["ground_accel"]
	air_accel = foot["air_accel"]
	jump_cut = foot["jump_cut_multiplier"]
	coyote_time = foot["coyote_time"]
	jump_buffer_time = foot["jump_buffer"]
	max_fall = foot["max_fall_speed"]
	air_jumps_max = int(foot.get("air_jumps", 1))
	double_jump_velocity = sqrt(2.0 * Rules.gravity_up * float(foot.get("double_jump_height", 1.8)))
	roll_max_speed = m["roll_max_speed"]
	roll_accel = m["roll_accel"]
	slope_gain = m["slope_gain"]
	charge_time_max = m["charge_time_max"]
	launch_min = m["launch_speed_min"]
	launch_max = m["launch_speed_max"]
	pop_height = m["pop_height"]
	tap_before = rb.get("tap_window_before", 0.15)
	tap_after = rb.get("tap_window_after", 0.15)
	perfect_e = rb["perfect_restitution"]
	perfect_boost = rb["perfect_boost"]
	good_e = rb["good_restitution"]
	wall_bonus = rb["wall_perfect_vertical_bonus"]
	max_apex = rb["max_apex_above_contact"]
	max_speed = rb["max_speed"]
	jelly_bonus = jelly["rebound_bonus"]
	jelly_min_apex = jelly.get("min_apex", 6.0)
	jelly_max_apex = jelly.get("max_apex", 9.0)
	turn_rate = st.get("turn_rate", 7.0)
	brake_decel = st.get("brake_decel", 60.0)
	brake_angle = deg_to_rad(st.get("brake_angle_deg", 130.0))
	air_control = st.get("air_control", 1.0)
	coast_decel = st.get("coast_decel", 4.0)
	ac_keep = ac["hang_momentum_keep"]
	ac_gravity = ac["hang_gravity_scale"]
	ac_full = ac["charge_time_full"]
	ac_auto = ac["auto_release"]
	ac_min = ac["launch_speed_min"]
	ac_max = ac["launch_speed_max"]
	dash_time = ac.get("dash_time", 0.2)
	dash_exit_mult = ac.get("dash_exit_mult", 0.5)
	ac_preview = ac["preview_time"]
	var king: Dictionary = Rules.piece_params("king")
	blink_distance = king.get("distance", 2.0)
	blink_invuln = king.get("invuln_after", 0.1)
	blink_cooldown = king.get("cooldown", 0.5)
	var checker: Dictionary = Rules.piece_params("checker")
	checker_max = int(checker.get("max_stack", 8))
	checker_radius = float(checker.get("platform_diameter", 1.7)) * 0.5
	checker_lead = checker.get("air_drop_lead_time", 0.12)
	kinged_mult = checker.get("kinged_jump_mult", 1.4)


# ---------------------------------------------------------------- main loop

func _physics_process(delta: float) -> void:
	var f := input_source.sample()
	if freeze_ticks > 0:  # hit-stop after a perfect wall crack
		freeze_ticks -= 1
		return
	if f.restart:
		die()
		return
	_tick_timers(delta)
	if zip_ticks > 0:
		_zip_step()
		return
	if form == Form.FOOT:
		if f.b_pressed and has_piece("king"):
			blink_buffer = 0.15
		if blink_buffer > 0.0 and king_cooldown <= 0.0:
			blink_buffer = 0.0
			_king_blink(f)
			if zip_ticks > 0:
				return
		if f.checker_pressed and has_piece("checker"):
			_checker_drop()
		_physics_foot(f, delta)
	else:
		_physics_marble(f, delta)
	_check_landing()


func _process(delta: float) -> void:
	_update_visuals(delta)


func _tick_timers(delta: float) -> void:
	king_cooldown = maxf(king_cooldown - delta, 0.0)
	blink_buffer = maxf(blink_buffer - delta, 0.0)
	_brake_fx_t = maxf(_brake_fx_t - delta, 0.0)
	if invuln > 0.0:
		invuln -= delta
		if invuln <= 0.0 and _danger_at(global_position):
			die()


# ---------------------------------------------------------------- pawn

func _physics_foot(f: InputFrame, delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor:
		coyote = coyote_time
		_refill_air()
		perfect_chain = 0
	else:
		coyote -= delta
	jump_buffer = jump_buffer_time if f.jump_pressed else jump_buffer - delta

	var wish := _wish_dir(f.move)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var target := wish * run_speed
	if on_floor:
		hv = hv.move_toward(target, ground_accel * delta)
	elif hv.length() > run_speed:
		if wish.length() > 0.1:  # keep pop / launch momentum, but let the stick steer it
			hv = hv.move_toward(wish.normalized() * hv.length(), air_accel * delta)
	else:
		hv = hv.move_toward(target, air_accel * delta)
	velocity.x = hv.x
	velocity.z = hv.z

	var g: float = Rules.gravity_up if velocity.y > 0.0 else Rules.gravity_down
	velocity.y = maxf(velocity.y - g * delta, -max_fall)

	if jump_buffer > 0.0 and coyote > 0.0:
		var mult := 1.0
		if on_floor and _floor_in_group("kinged"):
			mult = kinged_mult
			_say("Kinged spring!", GOLD)
		velocity.y = Rules.jump_velocity * sqrt(mult)
		jump_buffer = 0.0
		coyote = 0.0
		jump_cut_done = false
	elif f.jump_pressed and not on_floor and coyote <= 0.0 and air_jumps_left > 0:
		velocity.y = double_jump_velocity
		air_jumps_left -= 1
		jump_buffer = 0.0
		jump_cut_done = false
		_burst(global_position - Vector3.UP * 0.8, Color(1, 1, 1, 0.8), 1.4)
		_play(_snd_crack, 1.5, -16.0)
		_flip_pawn(0.25)
	if f.jump_released and velocity.y > 0.0 and not jump_cut_done:
		velocity.y *= jump_cut
		jump_cut_done = true

	if wish.length() > 0.1:
		facing = wish.normalized()
	if f.curl_held:
		_set_form(Form.MARBLE)
	move_and_slide()


# ---------------------------------------------------------------- marble

func _physics_marble(f: InputFrame, delta: float) -> void:
	var on_floor := is_on_floor()

	# A tap just AFTER an impact also counts as a perfect.
	if late_t >= 0.0:
		late_t += delta
		if f.jump_pressed and late_t <= tap_after:
			late_t = -1.0
			_rebound(late_v, late_n, Grade.PERFECT, late_collider)
			move_and_slide()
			return
		if late_t > tap_after:
			late_t = -1.0

	if not f.curl_held:
		_end_charge()
		_uncurl(on_floor)
		move_and_slide()
		return

	if charging:
		_charge_update(f, delta, on_floor)
	elif on_floor:
		_refill_air()
		tapped = false
		perfect_chain = 0
		dash_t = 0.0
		if f.jump_pressed:
			velocity.y = Rules.jump_velocity  # the Marble can jump too
			_play(_snd_crack, 1.2, -14.0)
		_roll(f, delta)
		if f.b_pressed or f.checker_pressed:  # B or X charges the Marble
			_charge_begin(true)
	else:
		_air_marble(f, delta)
		if (f.b_pressed or f.checker_pressed) and charge_ready and not charging:
			_charge_begin(false)

	var v_before := velocity
	move_and_slide()
	_marble_contacts(v_before, on_floor)


func _roll(f: InputFrame, delta: float) -> void:
	var n := get_floor_normal()
	var gvec := Vector3.DOWN * Rules.gravity_up
	var along := gvec - n * gvec.dot(n)
	velocity += along * slope_gain * delta
	_steer(_wish_dir(f.move), delta, 1.0, along.length() > 0.8)
	if _floor_in_group("felt"):
		velocity = velocity.move_toward(Vector3.ZERO, 25.0 * delta)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.5:
		facing = flat.normalized()
	if velocity.length() > max_speed:
		velocity = velocity.normalized() * max_speed


## Arcade steering: the rolling direction turns toward the stick; flicking the stick the other way brakes hard.
func _steer(wish: Vector3, delta: float, strength: float, on_slope: bool = false) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	if wish.length() > 0.1:
		var wdir := wish.normalized()
		if speed > 0.5:
			var cur := flat / speed
			var ang := cur.signed_angle_to(wdir, Vector3.UP)
			if absf(ang) > brake_angle:
				speed = maxf(speed - brake_decel * strength * delta, 0.0)
				if speed > 2.0 and _brake_fx_t <= 0.0 and is_on_floor():
					_brake_fx_t = 0.06
					_burst(global_position - Vector3.UP * 0.45 + cur * 0.4, Color(1.0, 0.95, 0.7), 0.7)
					_play(_snd_crack, 2.2, -22.0)
			else:
				var max_turn := turn_rate * strength * delta
				cur = cur.rotated(Vector3.UP, clampf(ang, -max_turn, max_turn))
			flat = cur * speed
		if speed < roll_max_speed * wish.length():
			flat += wdir * roll_accel * strength * delta
		elif speed > roll_max_speed and dash_t <= 0.0:
			flat -= flat.normalized() * minf(8.0 * delta, speed - roll_max_speed)
	elif strength >= 1.0 and not on_slope:  # no coasting friction on slopes: let it roll
		flat = flat.move_toward(Vector3.ZERO, coast_decel * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _air_marble(f: InputFrame, delta: float) -> void:
	if dash_t > 0.0:
		dash_t -= delta
		velocity.y = 0.0  # the dash flies flat
		if dash_t <= 0.0:
			velocity.x *= dash_exit_mult
			velocity.z *= dash_exit_mult
	else:
		var g: float = Rules.gravity_up if velocity.y > 0.0 else Rules.gravity_down
		velocity.y = maxf(velocity.y - g * delta, -max_fall)
		_steer(_wish_dir(f.move), delta, air_control * 0.6)
	if f.jump_pressed:
		tapped = true
		tap_age = 0.0
	if tapped:
		tap_age += delta
		if tap_age > tap_before:
			tapped = false  # tapped too early


# ---------------------------------------------------------------- charge (B as the Marble)

func _charge_begin(on_ground: bool) -> void:
	charging = true
	charge_on_ground = on_ground
	charge_t = 0.0
	charge_entry = velocity
	charge_cling = Vector3.ZERO
	charge_dir = facing
	dash_t = 0.0
	tapped = false
	if not on_ground:
		charge_ready = false


func _charge_update(f: InputFrame, delta: float, on_floor: bool) -> void:
	charge_t += delta
	if charge_on_ground and on_floor:
		velocity = velocity.move_toward(Vector3.ZERO, 30.0 * delta)  # spin up in place
	elif charge_cling != Vector3.ZERO:
		velocity = Vector3.ZERO  # clinging to a wall
	else:
		velocity = velocity.lerp(charge_entry * ac_keep, 1.0 - exp(-12.0 * delta))
		velocity.y -= Rules.gravity_down * ac_gravity * delta
	# horizontal aim only
	var wish := _wish_dir(f.move)
	if wish.length() > 0.2:
		charge_dir = wish.normalized()
	if charge_cling != Vector3.ZERO and charge_dir.dot(charge_cling) < 0.0:
		var flat_n := Vector3(charge_cling.x, 0.0, charge_cling.z).normalized()
		charge_dir = (charge_dir - flat_n * 2.0 * charge_dir.dot(flat_n)).normalized()
	facing = charge_dir
	var full := charge_time_max if charge_on_ground else ac_full
	var t := clampf(charge_t / full, 0.0, 1.0)
	var speed := lerpf(launch_min, launch_max, t) if charge_on_ground else lerpf(ac_min, ac_max, t)
	_show_charge(charge_dir, t, speed)
	if not (f.b_held or f.checker_held):  # no auto-launch: you choose the moment
		velocity = charge_dir * speed
		if not charge_on_ground:
			dash_t = dash_time
		_end_charge()
		_play(_snd_crack, 0.5, lerpf(-10.0, -2.0, t))
		_burst(global_position - charge_dir * 0.6, Color(0.5, 0.9, 1.0), 1.0 + t)
		_say("Charge! %d%%" % int(t * 100.0), Color(0.5, 0.9, 1.0))


func _end_charge() -> void:
	charging = false
	charge_cling = Vector3.ZERO
	_hide_charge()


func _marble_contacts(v_before: Vector3, was_on_floor: bool) -> void:
	var best_vn := 0.0
	var best_n := Vector3.ZERO
	var best_c: Object = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		var vn := v_before.dot(n)
		if vn < best_vn:
			best_vn = vn
			best_n = n
			best_c = c.get_collider()
	if best_c == null:
		return
	if charging:
		if not charge_on_ground and absf(best_n.y) < 0.7:
			charge_cling = best_n  # wall charge: cling, then launch off it
			velocity = Vector3.ZERO
		return
	if was_on_floor and best_n.y > 0.7:
		return  # just rolling
	if best_vn > -2.0:
		return  # grazing touch
	dash_t = 0.0
	# Tap at impact: tapped in the window = PERFECT. Untapped walls rebound (GOOD), untapped floors land.
	var grade := Grade.PASSIVE
	if tapped:
		grade = Grade.PERFECT
	elif absf(best_n.y) < 0.7:
		grade = Grade.GOOD
	_rebound(v_before, best_n, grade, best_c)
	if grade != Grade.PERFECT:
		late_t = 0.0
		late_v = v_before
		late_n = best_n
		late_collider = best_c


func _rebound(v_in: Vector3, n: Vector3, grade: Grade, collider: Object) -> void:
	tapped = false
	var node: Node = null
	if collider != null and is_instance_valid(collider):
		node = collider as Node
	var is_wall := absf(n.y) < 0.7
	if node != null and node.has_method("bump"):
		node.call("bump")
	if node != null and node.is_in_group("track") and grade != Grade.PERFECT:
		var along_wall := v_in - n * v_in.dot(n)
		if along_wall.length() > 0.01:
			velocity = along_wall.normalized() * v_in.length() * 0.97  # runner walls steer you round the bends, keeping speed
		return
	if node != null and node.is_in_group("felt"):
		velocity = (v_in - n * v_in.dot(n)) * (1.0 if is_wall else 0.3)
		perfect_chain = 0
		_play(_snd_crack, 0.45, -16.0)
		return
	if node != null and node.is_in_group("glass") and grade == Grade.PERFECT:
		node.call("shatter")
		velocity = v_in
		_play(_snd_crack, 1.6, 2.0)
		_say("Smash!", Color(0.7, 0.95, 1.0))
		return
	var jelly := node != null and node.is_in_group("jelly")
	if jelly:
		grade = Grade.PERFECT  # jelly always bounces perfectly
	var e := 0.0
	if grade == Grade.PERFECT:
		e = perfect_e
	elif grade == Grade.GOOD:
		e = good_e
	if jelly:
		e += jelly_bonus
	var vn := v_in.dot(n)
	var vt := v_in - n * vn
	var out := vt + n * (-vn * e)
	if grade == Grade.PERFECT:
		out += n * perfect_boost
		if is_wall:
			var nh := Vector3(n.x, 0.0, n.z).normalized()
			var outward := out.dot(nh)
			if outward < 9.0:
				out += nh * (9.0 - outward)
			out.y = maxf(v_in.y, 0.0) * 0.5 + sqrt(2.0 * Rules.gravity_up * wall_bonus)
	elif grade == Grade.PASSIVE:
		out = vt  # floors just land
	var apex_cap := max_apex
	if jelly and not is_wall:
		out.y = maxf(out.y, sqrt(2.0 * Rules.gravity_up * jelly_min_apex))  # jelly bounces the Marble high
		apex_cap = jelly_max_apex
	out.y = minf(out.y, sqrt(2.0 * Rules.gravity_up * apex_cap))
	if out.length() > max_speed:
		out = out.normalized() * max_speed
	velocity = out

	var hit_pos := global_position - n * MARBLE_RADIUS
	var loud := clampf(absf(vn) / 20.0, 0.0, 1.0)
	match grade:
		Grade.PERFECT:
			perfect_chain += 1
			_refill_air()
			var semis: int = CHAIN_SEMITONES[mini(perfect_chain - 1, CHAIN_SEMITONES.size() - 1)]
			_play(_snd_crack, randf_range(0.97, 1.03), lerpf(-6.0, 2.0, loud))
			_play(_snd_chime, pow(2.0, semis / 12.0), -4.0)
			if perfect_chain == 8:
				_say("OCTAVE!  x8 PERFECT", GOLD)
			else:
				_say("PERFECT x%d" % perfect_chain, GOLD)
			_burst(hit_pos, GOLD, 2.2)
			if is_wall:
				freeze_ticks = 3
				shake_request = 0.12
		Grade.GOOD:
			perfect_chain = 0
			_play(_snd_crack, randf_range(0.82, 0.88), lerpf(-10.0, -3.0, loud))
			_burst(hit_pos, Color(0.7, 0.9, 1.0), 1.2)
		_:
			perfect_chain = 0
			if absf(vn) > 4.0:
				_play(_snd_crack, randf_range(0.66, 0.72), lerpf(-20.0, -10.0, loud))


func _uncurl(on_floor: bool) -> void:
	_set_form(Form.FOOT)
	if not on_floor:
		velocity.y = maxf(velocity.y, sqrt(2.0 * Rules.gravity_up * pop_height))
		jump_cut_done = true
		_play(_snd_crack, 1.3, -12.0)


# ---------------------------------------------------------------- pieces

func has_piece(id: String) -> bool:
	return id in pieces_owned


func grant_piece(id: String) -> void:
	if has_piece(id):
		return
	pieces_owned.append(id)
	_say("PROMOTED: %s!" % id.capitalize(), GOLD)
	_play(_snd_chime, 1.0, 0.0)
	_apply_piece_color()
	status_changed.emit()


func add_checker() -> bool:
	if checker_stack >= checker_max:
		return false
	checker_stack += 1
	_play(_snd_chime, 1.5, -10.0)
	status_changed.emit()
	return true


## King's Step (Pawn only): blink one square, then a short cooldown shown by the clock over your head.
## King's Step: a very fast zip (about 0.06 s) in the exact stick direction, leaving a ghost trail.
## Snaps perfectly onto a checker you aim at; shortens itself instead of failing when something's in the way.
func _king_blink(f: InputFrame) -> void:
	var wish := _wish_dir(f.move)
	var dir := wish.normalized() if wish.length() > 0.2 else facing
	dir.y = 0.0
	dir = dir.normalized()
	var from := global_position
	var target := Vector3.INF
	var snapped := false
	# 1) aimed at a checker? land exactly on top of it
	var snap := _find_checker_snap(from, dir)
	if snap != Vector3.INF and not _danger_at(snap) and not _blink_blocked(from, snap):
		target = snap
		snapped = true
	# 2) otherwise the full blink, carrying through bullet walls, else the furthest clear spot
	if target == Vector3.INF:
		var full := from + dir * blink_distance
		if _overlaps(full, MASK_HAZARD, true):
			_refuse("CHECK!  Can't blink into a hazard")
			return
		var dists: Array = [blink_distance]
		if _bullets_at(full):
			dists = []
			for k in range(1, 9):
				dists.append(blink_distance + 0.25 * k)
		else:
			for k in range(1, 6):
				dists.append(blink_distance - 0.25 * k)
		for d in dists:
			var t := from + dir * float(d)
			for lift in [0.0, 0.6]:  # also try stepping up onto a low ledge
				var t2 := t + Vector3.UP * float(lift)
				if not _danger_at(t2) and not _blink_blocked(from, t2):
					target = t2
					break
			if target != Vector3.INF:
				break
	if target == Vector3.INF:
		_refuse("Blocked: only thin bars can be blinked through")
		return
	facing = dir
	zip_from = from
	zip_to = target
	zip_ticks = zip_total
	zip_snapped = snapped
	zip_velocity = Vector3.ZERO if snapped else velocity
	invuln = blink_invuln + float(zip_total) / 120.0
	king_cooldown = blink_cooldown
	_play(_snd_crack, 3.0, -18.0)  # soft whoosh
	_blink_through_thin(from, target)


func _zip_step() -> void:
	zip_ticks -= 1
	var k := 1.0 - float(zip_ticks) / float(zip_total)
	var e := 1.0 - pow(1.0 - k, 3.0)  # fast out, gentle in
	global_position = zip_from.lerp(zip_to, e)
	if zip_ticks % 2 == 1 or zip_ticks == zip_total - 1:
		_ghost(global_position, k)
	if zip_ticks == 0:
		global_position = zip_to
		velocity = zip_velocity
		_blink_arrive_fx(zip_to, zip_snapped)


func _find_checker_snap(from: Vector3, dir: Vector3) -> Vector3:
	var feet_y := from.y - _half_height()
	var nominal := from + dir * blink_distance
	var best := Vector3.INF
	var best_score := 1e9
	for c in get_tree().get_nodes_in_group("placed_checker"):
		var n3 := c as Node3D
		if n3 == null or n3.is_queued_for_deletion():
			continue
		var top := n3.global_position + Vector3.UP * 0.15
		var flat := Vector3(top.x - from.x, 0.0, top.z - from.z)
		var dist := flat.length()
		if dist < 0.6 or dist > 4.2:  # a ground toss lands 3-4 m ahead
			continue
		if flat.normalized().dot(dir) < cos(deg_to_rad(35.0)):
			continue
		var dy := top.y - feet_y
		if dy < -2.5 or dy > 2.5:
			continue
		var score := Vector2(top.x - nominal.x, top.z - nominal.z).length() - top.y * 0.01
		if score < best_score:
			best_score = score
			best = top + Vector3.UP * (_half_height() + 0.02)
	return best


func _refuse(msg: String) -> void:
	_say(msg, Color(1.0, 0.35, 0.35))
	_play(_snd_chime, 0.6, -14.0)


## Bars you slipped through twang, spark and ping.
func _blink_through_thin(from: Vector3, to: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var dir := (to - from).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var ex: Array[RID] = [get_rid()]
	var hits := 0
	for k in 11:  # a fan of rays across the body, so no bar slips between them
		for h in [-0.4, 0.3]:
			var o := side * (-0.35 + 0.07 * float(k)) + Vector3.UP * float(h)
			for i in 4:
				var q := PhysicsRayQueryParameters3D.create(from + o, to + o, MASK_THIN, ex)
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				ex.append(hit["rid"])
				hits += 1
				var c: Object = hit["collider"]
				if c != null and c.has_method("twang"):
					c.call("twang", dir)
				_sparks(hit["position"], dir)
	if hits > 0:
		_play(_snd_chime, 3.2, -10.0)  # metallic ping
		_play(_snd_crack, 2.6, -16.0)
		_say("Slipped through!", GOLD)


func _sparks(pos: Vector3, dir: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	for i in 6:
		var mat := _unshaded(Color(1.0, 0.9, 0.4, 1.0))
		var s := MeshInstance3D.new()
		s.mesh = sm
		s.material_override = mat
		parent.add_child(s)
		s.global_position = pos
		var ang := TAU * float(i) / 6.0
		var out := (dir * 0.6 + Vector3(cos(ang), sin(ang) + 0.3, sin(ang * 2.0) * 0.3)).normalized() * 0.7
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "global_position", pos + out, 0.22).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
		tw.chain().tween_callback(s.queue_free)


## Checker (Pawn only). In the air: drops just ahead of your feet. On the ground: tossed ~3 m ahead in an arc.
func _checker_drop() -> void:
	if checker_stack <= 0 and not infinite_checkers:
		_say("Out of checkers! Land on loose ones to pick them up", Color(0.7, 0.7, 0.7))
		_play(_snd_crack, 0.4, -16.0)
		return
	var level := get_tree().get_first_node_in_group("level")
	if level == null:
		return
	if is_on_floor():
		var flat_v := Vector3(velocity.x, 0.0, velocity.z)
		var toss := facing * 8.0 + Vector3.UP * 5.0 + flat_v * 0.4
		level.call("toss_checker", global_position + Vector3.UP * 0.4 + facing * 0.6, toss)
		_play(_snd_crack, 1.4, -10.0)
	else:
		var feet := global_position.y - _half_height()
		var lead := Vector3(velocity.x, 0.0, velocity.z) * checker_lead
		if lead.length() > 0.6:  # fast after a charge or pop: never fling it far ahead
			lead = lead.normalized() * 0.6
		level.call("place_checker", Vector3(global_position.x, feet - 0.16, global_position.z) + lead)
		_play(_snd_crack, 0.55, -4.0)
	if not infinite_checkers:
		checker_stack -= 1
	status_changed.emit()


# ---------------------------------------------------------------- life & death

func hit_hazard() -> void:
	if invuln > 0.0:
		return
	die()


func die() -> void:
	deaths += 1
	died.emit()


func respawn(xf: Transform3D, stack: int) -> void:
	_set_form(Form.FOOT, true)
	global_transform = xf
	velocity = Vector3.ZERO
	facing = -xf.basis.z
	_end_charge()
	dash_t = 0.0
	tapped = false
	late_t = -1.0
	perfect_chain = 0
	freeze_ticks = 0
	zip_ticks = 0
	blink_buffer = 0.0
	invuln = 0.0
	king_cooldown = 0.0
	jump_buffer = 0.0
	_refill_air()
	checker_stack = stack
	status_changed.emit()


## True if a sphere at p (radius r) touches the player's body. Used by bullet emitters.
func touches_sphere(p: Vector3, r: float) -> bool:
	var c := global_position
	if form == Form.MARBLE:
		return c.distance_to(p) < r + MARBLE_RADIUS
	var half := FOOT_HEIGHT * 0.5 - FOOT_RADIUS
	var y := clampf(p.y, c.y - half, c.y + half)
	return Vector3(c.x, y, c.z).distance_to(p) < r + FOOT_RADIUS


## Landing on a placed checker bumps it down a touch.
func _check_landing() -> void:
	var now := is_on_floor()
	if now and not _prev_on_floor:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y > 0.7:
				var node := c.get_collider() as Node
				if node != null and node.has_method("bump"):
					node.call("bump")
	_prev_on_floor = now


func _refill_air() -> void:
	charge_ready = true
	air_jumps_left = air_jumps_max


func _set_form(new_form: Form, instant: bool = false) -> void:
	if new_form == form:
		return
	form = new_form
	var drop := FOOT_HEIGHT * 0.5 - MARBLE_RADIUS
	if form == Form.MARBLE:
		_shape.shape = _sphere
		global_position.y -= drop  # keep the bottom where it was
		floor_stop_on_slope = false
	else:
		_shape.shape = _capsule
		global_position.y += drop
		floor_stop_on_slope = true
		_end_charge()
		tapped = false
		dash_t = 0.0
	_animate_form(instant)
	status_changed.emit()


# ---------------------------------------------------------------- helpers

func _wish_dir(move: Vector2) -> Vector3:
	var fwd := -camera_basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var right := camera_basis.x
	right.y = 0.0
	right = right.normalized()
	var v := right * move.x + fwd * (-move.y)
	return v.normalized() if v.length() > 1.0 else v


func _half_height() -> float:
	return FOOT_HEIGHT * 0.5 if form == Form.FOOT else MARBLE_RADIUS


func _floor_in_group(group: String) -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.7:
			var node := c.get_collider() as Node
			if node != null and node.is_in_group(group):
				return true
	return false


func _overlaps(at: Vector3, mask: int, areas: bool) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.collision_mask = mask
	q.collide_with_areas = areas
	q.collide_with_bodies = not areas
	var ex: Array[RID] = [get_rid()]
	q.exclude = ex
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Hazard areas or live bullets at this position?
func _danger_at(at: Vector3) -> bool:
	return _overlaps(at, MASK_HAZARD, true) or _bullets_at(at)


func _bullets_at(at: Vector3) -> bool:
	var r := FOOT_RADIUS if form == Form.FOOT else MARBLE_RADIUS
	var half := FOOT_HEIGHT * 0.5 - FOOT_RADIUS if form == Form.FOOT else 0.0
	for e in get_tree().get_nodes_in_group("emitter"):
		if e.call("danger_at", at, r + 0.1, half):
			return true
	return false


func _blink_blocked(from: Vector3, to: Vector3) -> bool:
	var ex: Array[RID] = [get_rid()]
	var q := PhysicsRayQueryParameters3D.create(from, to, MASK_WORLD, ex)
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return true
	return _overlaps(to + Vector3.UP * 0.05, MASK_WORLD | MASK_THIN, false)


func _say(text: String, color: Color = Color.WHITE) -> void:
	feedback.emit(text, color)


func _make_audio(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.max_polyphony = 6
	if ResourceLoader.exists(path):
		p.stream = load(path)
	add_child(p)
	return p


func _play(p: AudioStreamPlayer, pitch: float, volume_db: float) -> void:
	if p == null or p.stream == null:
		return
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


# ---------------------------------------------------------------- visuals

func _glossy(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.22
	m.clearcoat_enabled = true
	m.clearcoat = 0.8
	return m


func _unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


func _mesh(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos
	return mi


func _build_visuals() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	# the Pawn
	_pawn = Node3D.new()
	_visual.add_child(_pawn)
	_pawn_mat = _glossy(PIECE_COLORS[""])
	var base := CylinderMesh.new()
	base.top_radius = 0.22
	base.bottom_radius = 0.4
	base.height = 1.0
	_mesh(base, _pawn_mat, _pawn, Vector3(0, -0.3, 0))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.3
	collar.bottom_radius = 0.3
	collar.height = 0.1
	_mesh(collar, _pawn_mat, _pawn, Vector3(0, 0.22, 0))
	var head := SphereMesh.new()
	head.radius = 0.3
	head.height = 0.6
	_mesh(head, _pawn_mat, _pawn, Vector3(0, 0.5, 0))

	# the Marble: clear glass, a twisted cat's-eye ribbon inside, tiny air bubbles and a glint
	_marble = Node3D.new()
	_visual.add_child(_marble)
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = EYE_COLORS[""]
	_eye_mat.roughness = 0.15
	_eye_mat.emission_enabled = true
	_eye_mat.emission = EYE_COLORS[""] * 0.45
	var petal := SphereMesh.new()
	petal.radius = 0.36
	petal.height = 0.9
	for i in 4:
		var vane := _mesh(petal, _eye_mat, _marble, Vector3.ZERO)
		vane.scale = Vector3(0.55, 1.0, 0.07)
		vane.rotation = Vector3(0.0, PI * float(i) / 4.0, 0.45 * (1.0 if i % 2 == 0 else -1.0))
	var core := SphereMesh.new()
	core.radius = 0.07
	core.height = 0.14
	_mesh(core, _eye_mat, _marble, Vector3.ZERO)
	var bubble := SphereMesh.new()
	bubble.radius = 0.035
	bubble.height = 0.07
	var bmat := _unshaded(Color(1, 1, 1, 0.55))
	for bp in [Vector3(0.22, 0.18, 0.1), Vector3(-0.15, -0.25, 0.2), Vector3(0.05, 0.3, -0.24)]:
		_mesh(bubble, bmat, _marble, bp)
	var glass := SphereMesh.new()
	glass.radius = MARBLE_RADIUS
	glass.height = MARBLE_RADIUS * 2.0
	glass.radial_segments = 48
	glass.rings = 24
	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.albedo_color = Color(0.1, 0.3, 0.85, 0.45)  # deep cobalt glass
	gmat.roughness = 0.0
	gmat.metallic_specular = 1.0
	gmat.clearcoat_enabled = true
	gmat.clearcoat = 1.0
	gmat.clearcoat_roughness = 0.0
	gmat.rim_enabled = true
	gmat.rim = 0.5
	gmat.rim_tint = 0.2
	gmat.refraction_enabled = true
	gmat.refraction_scale = 0.06
	_mesh(glass, gmat, _marble, Vector3.ZERO)
	var shine := SphereMesh.new()  # a fixed glint, like light catching glass (doesn't spin)
	shine.radius = 0.08
	shine.height = 0.16
	_glint = _mesh(shine, _unshaded(Color(1, 1, 1, 0.85)), _visual, Vector3(-0.2, 0.28, 0.24))
	_glint.scale = Vector3(1.0, 0.6, 0.4)
	_glint.visible = false
	_marble.visible = false

	# landing / tap ring
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.55
	_ring_mat = _unshaded(Color.WHITE)
	_ring = _mesh(torus, _ring_mat, self, Vector3.ZERO)
	_ring.top_level = true
	_ring.visible = false

	# blob shadow
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.02
	_shadow = _mesh(disc, _unshaded(Color(0, 0, 0, 0.35)), self, Vector3.ZERO)
	_shadow.top_level = true

	# charge: a big arrow, a filling ring and a dotted path
	_arrow = Node3D.new()
	add_child(_arrow)
	_arrow.top_level = true
	_arrow_mat = _unshaded(Color(1, 1, 1, 0.95))
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.09
	shaft.bottom_radius = 0.09
	shaft.height = 1.0
	var s := _mesh(shaft, _arrow_mat, _arrow, Vector3(0, 0, -0.5))
	s.rotation.x = PI * 0.5
	var head_cone := CylinderMesh.new()
	head_cone.top_radius = 0.0
	head_cone.bottom_radius = 0.26
	head_cone.height = 0.5
	var h := _mesh(head_cone, _arrow_mat, _arrow, Vector3(0, 0, -1.25))
	h.rotation.x = -PI * 0.5
	h.name = "Head"
	_arrow.visible = false
	var cr := TorusMesh.new()
	cr.inner_radius = 0.62
	cr.outer_radius = 0.72
	_charge_ring = _mesh(cr, _arrow_mat, self, Vector3.ZERO)
	_charge_ring.top_level = true
	_charge_ring.visible = false
	var dot := SphereMesh.new()
	dot.radius = 0.09
	dot.height = 0.18
	var dot_mat := _unshaded(Color(0.4, 0.9, 1.0, 0.9))
	for i in 12:
		var d := _mesh(dot, dot_mat, self, Vector3.ZERO)
		d.top_level = true
		d.visible = false
		_preview.append(d)

	# blink cooldown: a radial icon on the character that fills clockwise
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	_clock_mat = ShaderMaterial.new()
	_clock_mat.shader = load("res://shaders/radial_fill.gdshader")
	_clock = _mesh(quad, _clock_mat, self, Vector3.ZERO)
	_clock.top_level = true
	_clock.visible = false

func _apply_piece_color() -> void:
	var last: String = pieces_owned.back() if not pieces_owned.is_empty() else ""
	_pawn_mat.albedo_color = PIECE_COLORS.get(last, PIECE_COLORS[""])
	var eye: Color = EYE_COLORS.get(last, EYE_COLORS[""])
	_eye_mat.albedo_color = eye
	_eye_mat.emission = eye * 0.3


## Very fast spinning flip into (or out of) the ball. Purely visual: control switches instantly.
func _animate_form(instant: bool) -> void:
	if _form_tw != null:
		_form_tw.kill()
	_pawn.rotation = Vector3.ZERO
	_pawn.scale = Vector3.ONE
	_marble.scale = Vector3.ONE
	if instant:
		_pawn.visible = form == Form.FOOT
		_marble.visible = form == Form.MARBLE
		_glint.visible = _marble.visible
		return
	_pawn.visible = true
	_marble.visible = true
	_form_tw = create_tween().set_parallel(true)
	if form == Form.MARBLE:
		_marble.scale = Vector3.ONE * 0.3
		_form_tw.tween_property(_pawn, "rotation:x", -TAU, 0.11)
		_form_tw.tween_property(_pawn, "scale", Vector3.ONE * 0.25, 0.11)
		_form_tw.tween_property(_marble, "scale", Vector3.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_pawn.scale = Vector3.ONE * 0.3
		_pawn.rotation.x = TAU
		_form_tw.tween_property(_pawn, "rotation:x", 0.0, 0.11)
		_form_tw.tween_property(_pawn, "scale", Vector3.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_form_tw.tween_property(_marble, "scale", Vector3.ONE * 0.2, 0.08)
	_form_tw.chain().tween_callback(func() -> void:
		_pawn.visible = form == Form.FOOT
		_marble.visible = form == Form.MARBLE
		_glint.visible = _marble.visible
		_pawn.rotation = Vector3.ZERO
		_pawn.scale = Vector3.ONE
		_marble.scale = Vector3.ONE)
	_burst(global_position, Color(1, 1, 1, 0.6), 1.3)


## A quick flip for the double jump.
func _flip_pawn(time: float) -> void:
	if _form_tw != null and _form_tw.is_running():
		return
	_pawn.rotation.x = 0.0
	var tw := create_tween()
	tw.tween_property(_pawn, "rotation:x", -TAU, time)
	tw.tween_callback(func() -> void: _pawn.rotation.x = 0.0)


func _update_visuals(delta: float) -> void:
	if form == Form.MARBLE:
		var flat := Vector3(velocity.x, 0.0, velocity.z)
		var spin_axis := Vector3.UP.cross(flat.normalized()) if flat.length() > 0.1 else Vector3.ZERO
		var spin := flat.length() / MARBLE_RADIUS
		if charging:  # spin up hard while charging, in the aim direction
			spin_axis = Vector3.UP.cross(charge_dir)
			spin = 10.0 + 40.0 * clampf(charge_t / ac_full, 0.0, 1.0)
		if spin_axis.length() > 0.01:
			_marble.rotate(_visual.global_transform.basis.inverse() * spin_axis.normalized(), spin * delta)
	elif Vector3(velocity.x, 0.0, velocity.z).length() > 0.5:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-14.0 * delta))
	_update_shadow()
	_update_ring()
	_update_clock()


func _update_shadow() -> void:
	var ex: Array[RID] = [get_rid()]
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 40.0, MASK_WORLD | MASK_THIN, ex)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	_shadow.visible = not hit.is_empty()
	if _shadow.visible:
		_shadow.global_position = hit["position"] + Vector3.UP * 0.02


func _update_ring() -> void:
	if form != Form.MARBLE or is_on_floor() or charging or dash_t > 0.0:
		_ring.visible = false
		return
	var hit := _predict_contact(0.6)
	if hit.is_empty():
		_ring.visible = false
		return
	var t: float = hit["t"]
	var n: Vector3 = hit["normal"]
	_ring.visible = true
	_ring.global_transform = Transform3D(_basis_from_up(n), hit["position"] + n * 0.04)
	var s := clampf(t / (tap_before * 2.0), 0.12, 1.6)
	_ring.scale = Vector3(s, 1.0, s)
	if tapped:
		_ring_mat.albedo_color = GOLD
	elif t <= tap_before:
		_ring_mat.albedo_color = Color(0.3, 1.0, 0.4)  # tap now!
	else:
		_ring_mat.albedo_color = Color(1, 1, 1, 0.8)


func _update_clock() -> void:
	var cooling := king_cooldown > 0.0 and has_piece("king")
	if not cooling:
		if _clock.visible:
			_clock.visible = false
			_burst(global_position + Vector3.UP * 0.3, Color(1.0, 0.85, 0.3, 0.8), 0.9)  # ready!
		return
	_clock.visible = true
	_clock.global_position = global_position + Vector3.UP * (0.3 if form == Form.FOOT else 0.0)
	_clock_mat.set_shader_parameter("fill", 1.0 - king_cooldown / blink_cooldown)


func _show_charge(dir: Vector3, t: float, speed: float) -> void:
	var col := Color(1, 1, 1).lerp(Color(0.3, 0.9, 1.0), clampf(t * 2.0, 0.0, 1.0))
	if t >= 1.0:
		col = GOLD
	_arrow_mat.albedo_color = Color(col, 0.95)
	_arrow.visible = true
	var origin := global_position + Vector3.UP * 0.05
	_arrow.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), origin + dir * 0.6)
	_arrow.scale = Vector3(1.0 + t, 1.0 + t, 1.0 + 2.5 * t)
	_charge_ring.visible = true
	_charge_ring.global_position = global_position
	var rs := 1.6 - 0.6 * t
	_charge_ring.scale = Vector3(rs, 1.0, rs)
	# dotted path: a flat dash, then a fall (air) or a flat roll (ground)
	var p := global_position
	var v := dir * speed
	var dt := ac_preview / float(_preview.size())
	var dash_left := dash_time if not charge_on_ground else 99.0
	for d in _preview:
		if dash_left > 0.0:
			dash_left -= dt
			if dash_left <= 0.0:
				v.x *= dash_exit_mult
				v.z *= dash_exit_mult
		else:
			v.y -= Rules.gravity_down * dt
		p += v * dt
		d.global_position = p
		d.visible = true


func _hide_charge() -> void:
	if _arrow == null:
		return
	_arrow.visible = false
	_charge_ring.visible = false
	for d in _preview:
		d.visible = false


func _predict_contact(max_t: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = [get_rid()]
	var p := global_position
	var v := velocity
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < max_t:
		var g: float = Rules.gravity_up if v.y > 0.0 else Rules.gravity_down
		var np := p + v * dt
		v.y -= g * dt
		var seg := np - p
		if seg.length() > 0.0001:
			var q := PhysicsRayQueryParameters3D.create(p, np + seg.normalized() * MARBLE_RADIUS, MASK_WORLD | MASK_THIN, ex)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				return {"t": t, "position": hit["position"], "normal": hit["normal"]}
		p = np
		t += dt
	return {}


func _basis_from_up(n: Vector3) -> Basis:
	var x := n.cross(Vector3.FORWARD)
	if x.length() < 0.1:
		x = n.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(n).normalized()
	return Basis(x, n, z)


func _burst(pos: Vector3, color: Color, size: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	var mat := _unshaded(color)
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size, 0.25)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.chain().tween_callback(mi.queue_free)


## One ghost in the blink trail: a gold, see-through copy of the Pawn that fades fast.
func _ghost(pos: Vector3, k: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var g := Node3D.new()
	parent.add_child(g)
	g.global_position = pos
	g.rotation.y = _visual.rotation.y
	var mat := _unshaded(Color(1.0, 0.86, 0.35, 0.55 - 0.25 * k))
	for c in _pawn.get_children():
		if c is MeshInstance3D:
			var m := MeshInstance3D.new()
			m.mesh = (c as MeshInstance3D).mesh
			m.material_override = mat
			g.add_child(m)
			m.position = (c as MeshInstance3D).position
	var tw := g.create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.tween_property(g, "scale", Vector3(0.85, 1.05, 0.85), 0.28)
	tw.chain().tween_callback(g.queue_free)


## Arrival: crown flash, a soft burst, a light "ting" and a tiny settle. No camera movement.
func _blink_arrive_fx(to: Vector3, snapped: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var crown := Node3D.new()
	parent.add_child(crown)
	crown.global_position = to + Vector3.UP * (_half_height() + 0.5)
	var cmat := _unshaded(Color(1.0, 0.82, 0.2, 1.0))
	var band := TorusMesh.new()
	band.inner_radius = 0.22
	band.outer_radius = 0.3
	_mesh(band, cmat, crown, Vector3.ZERO)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.07
	spike.height = 0.25
	for i in 5:
		var ang := TAU * float(i) / 5.0
		_mesh(spike, cmat, crown, Vector3(cos(ang) * 0.26, 0.13, sin(ang) * 0.26))
	var ctw := crown.create_tween().set_parallel(true)
	ctw.tween_property(crown, "position:y", crown.position.y + 0.5, 0.35)
	ctw.tween_property(cmat, "albedo_color:a", 0.0, 0.25).set_delay(0.1)
	ctw.chain().tween_callback(crown.queue_free)
	_burst(to, Color(1.0, 0.95, 0.7, 0.7), 1.4)
	_play(_snd_chime, 2.6, -16.0)  # light, airy ting
	if snapped:
		_say("Perfect landing!", GOLD)
		_burst(to - Vector3.UP * _half_height(), GOLD, 2.0)
		_play(_snd_chime, 2.0, -12.0)
	_visual.scale = Vector3(1.1, 0.9, 1.1)
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
