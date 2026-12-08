class_name Player
extends CharacterBody3D
## Taw, a living shooter marble (design/12-character.md), and its rolled-up Marble form, plus the decided pieces.
## Pawn: A jump + double jump, B = King's Step (with cooldown clock), X = drop a Checker.
## Marble (hold RT or LT): A = jump / tap at impact for a PERFECT, B (hold) = charge (ground or air, horizontal only).
## Reads one InputFrame per physics tick from an InputSource, so a playtester can drive it exactly like a human.
## Every tuning number comes from Rules (data/rules/physics.json, data/pieces/pieces.json).

signal stamp_landed(hits: int)  # Tap Down landed; hits = buttons / glass the shockwave reached
signal died
signal barked(text: String, character: String)  # a spoken line (English subtitle; the sound is babble)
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
const MASK_EYE := 32  # needle-eye gates: solid for walkers, ignored by Knit's unravelling needle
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

const KNIT_YARN := Color(1.0, 0.5, 0.78)  # the glowing glass thread
## What each character can do. Knit: fast and far. Dama: careful and precise. Taw: the old all-rounder.
const CHARACTER_MOVES := {
	"knit": ["charge", "swing", "pins"],
	"yeoyo": ["swing", "pins", "punch"],  # Yeo-Yo: Knit's moves (no ball dash) plus X = Punch, a rolled-jump latch, a hook, hover and reel
	"button": ["blink", "checker", "charge"],
	"taw": ["blink", "checker", "charge"],
}
const CHARACTER_NAMES := {"knit": "Knit", "yeoyo": "Yeo-Yo", "button": "Button", "taw": "Taw"}
const CHARACTER_COLORS := {"knit": Color(1.0, 0.55, 0.82), "yeoyo": Color("e8408a"), "button": Color(0.2, 0.75, 0.75), "taw": Color(0.4, 0.6, 1.0)}
## Knit's craft tools (X uses the selected one; B always blinks). Paint is shown but not built yet.
const TOOLS := ["pins", "buttons", "tape", "scissors", "paint"]
const TOOL_NAMES := {"pins": "Pins", "buttons": "Spare buttons", "tape": "Sticky tape", "scissors": "Scissors", "paint": "Paint brush"}
const YARN_PALETTE := [Color(0.93, 0.68, 0.12), Color(1.0, 0.45, 0.72), Color(0.3, 0.85, 0.92), Color(1.0, 0.78, 0.25), Color(0.65, 0.52, 1.0),
	Color(0.45, 0.88, 0.5), Color(1.0, 0.45, 0.35), Color(0.95, 0.95, 1.0)]
const GLASS_CANDY := [Color(1.0, 0.45, 0.72), Color(0.3, 0.88, 0.92), Color(1.0, 0.82, 0.3), Color(0.62, 0.5, 1.0)]

var input_source: InputSource = HumanInputSource.new()
var character: String = "knit"  # "knit" (yarn creature: every move + yarn moves) or "taw" (glass marble: the old set)
var latched: bool = false
var latch_mode: String = ""  # "orbit" (ball round a floor pin), "pendulum" (hanging from an overhead pin), "yank" (on foot, pulled to a pin)
var latch_t: float = 0.0
var rope_len: float = 4.0
var curl_toggled: bool = false
var tool: String = "pins"
var wheel_open: bool = false
var wheel_pick: int = 0
var yarn_col: Color = Color(0.93, 0.68, 0.12)  # Knit's yarn colour (player's choice; mustard like the reference art)
var _yarn_i: int = 0
var pin_out: bool = false  # Knit carries ONE pin: false = in hand, true = flying or stuck somewhere
var pin_target: Vector3 = Vector3.ZERO  # pins tool auto-aim: nearest soft surface in view (valid when pin_target_ok)
var pin_target_normal: Vector3 = Vector3.UP
var pin_target_ok: bool = false
var camera_reset_yaw: float = INF  # set on respawn: the camera rig snaps to this yaw, then clears it
var pin_aiming: bool = false
const AIM_MOVE := 0.45  # walk speed while aiming
var _aim_point := Vector3.ZERO  # what the crosshair is on: the pin flies there
var pin_back_t: float = 0.0  # the pin is on its way back (visual only): the hand stays empty until it lands
var _pin_pop: float = 0.0
var _curl_block: bool = false
var _pin_far_t: float = 0.0
var taping: bool = false  # steering sticky tape from a dispenser
var tape_head: Vector3 = Vector3.ZERO
var tape_heading: Vector3 = Vector3.FORWARD
var tape_points: Array = []
var tape_len: float = 0.0
var dispenser: Node3D  # set by a tape dispenser while you stand at it
var _tape_start: Object
var _tape_ribbon: MeshInstance3D
var _tape_base: float = 0.0
var _tape_rise: float = 0.0
var _tape_target: Vector3 = Vector3.ZERO
var _tape_has_target: bool = false
var _tape_t: float = 0.0
var pin_pos: Vector3 = Vector3.ZERO
# Knit's needle: X thrust, RT spear in the air, RT held on the ground = unravel (a yarn ball steered like tape)
var needle_ext: float = 0.0  # how far the thrust needle is out right now
var _needle_t: float = -1.0
var _needle_cd: float = 0.0
var _needle_dir: Vector3 = Vector3.FORWARD
var _k_rt_prev: bool = false
var unravelling: bool = false
var ur_head: Vector3 = Vector3.ZERO
var ur_heading: Vector3 = Vector3.FORWARD
var ur_points: Array = []
var ur_used: float = 0.0
var ur_scale: float = 1.0
var _ur_start: Vector3 = Vector3.ZERO
var _ur_guide: Array = []
var _ur_gi: int = 0
var _needle_node: Node3D
var _yarn_line: MeshInstance3D
var swing_radius: float = 2.0
var swing_dir: float = 1.0
var latch_range: float = 4.5
var latch_min_radius: float = 1.2
var spin_accel: float = 22.0
var spin_max: float = 20.0
var swing_min_speed: float = 7.0
var _yarn: YarnFx
var _base_tuning: Dictionary = {}
var _charge_path := PackedVector3Array()
var _disc_orient: Node3D  # Dama: turns the disc onto its edge to roll like a wheel
var _fx_t: float = 0.0
var _last_step_sin: float = 0.0
var _last_streak: float = 0.0
var _last_charge_fx: float = 0.0
var _last_yaw: float = 0.0
var _turn_tilt: float = 0.0
var camera_basis: Basis = Basis.IDENTITY  # written by the camera rig
var aim_screen_plane: bool = false  # kept for camera zones (unused by the horizontal charge)
var shake_request: float = 0.0  # read by the camera rig
var fov_kick: float = 0.0  # read by the camera rig (no longer used by the blink)

var form: Form = Form.FOOT
var pieces_owned: Array[String] = []
var checker_stack: int = 0
var button_styles: Array = []  # the looks of the buttons you picked up, newest last: the same ones come back out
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
var glide_t: float = 0.0  # after a charge launch: gravity is lighter so the ball arcs down slowly
var glide_time: float = 0.9
var glide_gravity: float = 0.4
var tapped: bool = false  # A tapped in the air, waiting for an impact
var tap_age: float = 0.0
var late_t: float = -1.0  # time since an untapped impact (a tap now still = perfect)
var late_v: Vector3 = Vector3.ZERO
var late_n: Vector3 = Vector3.ZERO
var late_collider: Object = null
var perfect_chain: int = 0
var king_cooldown: float = 0.0
# Yeo-Yo only: Punch (X), the roll latch (stay rolled after a rolled jump), the hook (RT in the air) and the B tap-blink.
var _ram_t := 0.0
var _ram_cd := 0.0
var _ram_dir := Vector3.FORWARD
var _roll_latched := false
var _rt_edge := false  # RT went down this tick (Taw's air charge, Yeo-Yo's hook / reel)
var _tick := 0  # physics ticks since spawn: the seed of Yeo-Yo's deterministic ball wobble
var _wobble := 0.0  # -1..1, Yeo-Yo's ball wobble this tick (also drives the wobble visual)
var _bounce_armed := false  # Taw: launched from the air, the next floor landing can be a combo bounce
var _bounce_off_t := -1.0
var _sleep_ok := false  # Yeo-Yo: a double jump or a fling lets him hover once
var _sleeping := false
var _sleep_t := 0.0
var _taw_stretch := 0.0
var _reel_ok := false  # Yeo-Yo: one reel boost after each fling
var _hook_used := false
var _rt_prev := false
var _b_pend := false
var _b_pend_t := 0.0
var invuln: float = 0.0
var freeze_ticks: int = 0
var blink_buffer: float = 0.0  # a B press during the cooldown fires as soon as it's ready
# combos: chain moves in the air (double jump, blink, curl, charge, perfect, pop, swing). Each move works once
# per airtime; landing, a perfect rebound or a swing fling refreshes them all. Presses made during a blink are
# buffered and fire the moment it ends, and an air blink ends with a little hop so the next move flows on.
var combo_n: int = 0
var combo_best: int = 0
var _combo_last: String = ""
var _air_jump_buf: float = 0.0
var pop_ready: bool = true
# Pawn moves (Y in the air): En Passant side-hop (stick held) and Tap Down stamp (stick neutral), once per airtime each
var hop_ready: bool = true
var stamp_ready: bool = true
var stamping: bool = false
var _hop_t: float = 0.0
var _hop_dir := Vector3.ZERO
var _hop_keep := Vector3.ZERO  # horizontal speed before the hop, given back after it
const BLINK_HOP := 3.2  # upward speed an air blink leaves you with (a beat to chain the next move)
const COMBO_NAMES := {"double": "Double jump", "blink": "Blink", "curl": "Curl", "charge": "Charge", "perfect": "Perfect",
	"pop": "Pop", "swing": "Fling", "jump": "Jump", "hop": "En passant", "stamp": "Tap down"}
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
# idle animations (visual only) and barks
var idle_delay := 6.0  # seconds without input, standing, before the idle animation
var idle_anim := ""  # "" = none, else "trick" / "tangle" / "spin" / "scarf"
var _idle_input_t := 0.0
var _idle_anim_t := 0.0
var _idle_count := 0
var _idle_spin := 0.0
var _idle_base_y := 0.0
var _idle_scarf: MeshInstance3D
var _bark_counts := {}
var _snd_bark: AudioStreamPlayer
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _shadow: MeshInstance3D
var _preview: Array[MeshInstance3D] = []
var _arrow: Node3D
var _arrow_mat: StandardMaterial3D
var _charge_ring: MeshInstance3D
var _clock: MeshInstance3D
var _clock_mat: ShaderMaterial
var _prev_on_floor: bool = true
var _snd_crack: AudioStreamPlayer
var _snd_chime: AudioStreamPlayer
var _snd_snip: AudioStreamPlayer
var _tail_attach: BoneAttachment3D  # on Knit's torso bone: the yarn tail is tied here
var _tail_off := Vector3.ZERO
const TAIL_ROOT := Vector3(0.1, -0.36, -0.37)  # on the model: the lower back, just off centre
var _snd_whizz: AudioStreamPlayer
var _snip_n: int = 0
var _held_button: MeshInstance3D
const PIN_SCALE := 3.0
const SCISSORS_SCALE := 3.2  # the scissors are big: easy to read from the camera
const SCISSORS_CUT_SCALE := 5.0  # and bigger still while they cut along the line
var _form_tw: Tween

# --- Taw: a glass marble body with fold-out wooden limbs (procedural animation) ---
var _body: Node3D  # the marble body; sits on the legs as Taw, drops to the centre as the Marble
var _spin: Node3D  # rolls with the Marble: glass, eye, band and seams
var _iris: Node3D
var _pupil: Node3D
var _iris_mat: StandardMaterial3D
var _glass_mat: StandardMaterial3D
var _limbs_root: Node3D
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _shoulders: Array[Node3D] = []
var _crown_top: Node3D
var _limb_out: float = 1.0  # 1 = limbs out (Taw), 0 = folded into the seams (Marble)
var _pop_offset: float = 0.0  # hides the physics jump when the collision shape changes
var _walk_phase: float = 0.0
var _squash: float = 0.0  # spring: + squashed, - stretched
var _squash_v: float = 0.0
var _last_vy: float = 0.0
var _vis_on_floor: bool = true
var _eye_blink_t: float = 2.5
var _eye_blink: float = 0.0
var _eye_blinks: int = 0
var _eye_wide: float = 0.0
var _slam_t: float = -1.0
var _slam_n := Vector3.ZERO
var _slam_k: float = 0.0
# double-jump spins: [axis, turns, second axis, turns, seconds]; one is picked at random each time (visual only)
const FLIPS := [
	[Vector3.RIGHT, 1.0, Vector3.UP, 0.0, 0.34],  # front flip
	[Vector3.RIGHT, -1.0, Vector3.UP, 0.0, 0.38],  # back flip
	[Vector3.UP, 2.0, Vector3.UP, 0.0, 0.44],  # double twist
	[Vector3(0.7071, 0.0, 0.7071), 1.0, Vector3.UP, 0.0, 0.4],  # diagonal spin
	[Vector3(0.7071, 0.0, -0.7071), 1.0, Vector3.UP, 0.0, 0.4],  # the other diagonal
	[Vector3.BACK, 1.0, Vector3.UP, 0.0, 0.38],  # cartwheel
	[Vector3.UP, 1.0, Vector3.RIGHT, 1.0, 0.46],  # corkscrew
]
var _flip_i: int = 0
var _flip_t: float = -1.0
var _idle_t: float = 0.0
var _lean: float = 0.0


func _ready() -> void:
	add_to_group("player")
	_load_tuning()
	collision_layer = 2
	collision_mask = MASK_WORLD | MASK_THIN | MASK_EYE
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	_capsule.radius = FOOT_RADIUS
	_capsule.height = FOOT_HEIGHT
	_sphere.radius = MARBLE_RADIUS
	_shape = CollisionShape3D.new()
	_shape.shape = _capsule
	add_child(_shape)
	_build_visuals()
	_yarn = YarnFx.new()
	add_child(_yarn)
	_yarn.set_color(yarn_col)  # the tail is the same yarn as Knit
	_yarn.setup(yarn_col)  # the tail is the same yarn as Knit
	_yarn.trail_life = Rules.physics.get("yarn", {}).get("trail_life", 6.0)
	_yarn.trail_spacing = Rules.physics.get("yarn", {}).get("trail_spacing", 0.22)
	_snd_crack = _make_audio("res://audio/sfx/crack.wav")
	_snd_chime = _make_audio("res://audio/sfx/chime.wav")
	_snd_snip = _make_audio("res://audio/sfx/snip.wav")
	_snd_whizz = _make_audio("res://audio/sfx/whizz.wav")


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
	var gl: Dictionary = Rules.physics["marble"].get("charge_glide", {})
	glide_time = gl.get("time", 0.9)
	glide_gravity = gl.get("gravity_scale", 0.4)
	ac_preview = ac["preview_time"]
	var yarn: Dictionary = p.get("yarn", {})
	latch_range = yarn.get("latch_range", 4.5)
	latch_min_radius = yarn.get("min_radius", 1.2)
	spin_accel = yarn.get("spin_accel", 22.0)
	spin_max = yarn.get("spin_max", 20.0)
	swing_min_speed = yarn.get("min_speed", 7.0)
	var king: Dictionary = Rules.piece_params("king")
	blink_distance = king.get("distance", 2.0)
	blink_invuln = king.get("invuln_after", 0.1)
	blink_cooldown = king.get("cooldown", 0.5)
	var checker: Dictionary = Rules.piece_params("checker")
	checker_max = int(checker.get("max_stack", 8))
	checker_radius = float(checker.get("platform_diameter", 1.7)) * 0.5
	checker_lead = checker.get("air_drop_lead_time", 0.12)
	kinged_mult = checker.get("kinged_jump_mult", 1.4)
	_base_tuning = {"roll_max_speed": roll_max_speed, "roll_accel": roll_accel, "turn_rate": turn_rate,
		"launch_min": launch_min, "launch_max": launch_max, "ac_min": ac_min, "ac_max": ac_max,
		"brake_angle_deg": st.get("brake_angle_deg", 130.0)}
	_apply_character_tuning()


func can(move: String) -> bool:
	return move in CHARACTER_MOVES.get(character, [])


func _apply_character_tuning() -> void:
	if _base_tuning.is_empty():
		return
	var c: Dictionary = Rules.physics.get("characters", {}).get("knit" if character == "yeoyo" else character, {})
	roll_max_speed = _base_tuning["roll_max_speed"] * float(c.get("roll_speed_mult", 1.0))
	var t: Dictionary = Rules.physics.get("taw", {}) if character == "taw" else {}  # Taw: instant direction changes
	var y: Dictionary = Rules.physics.get("yeoyo", {}) if character == "yeoyo" else {}  # Yeo-Yo: a sluggish, wide-turning ball
	roll_accel = _base_tuning["roll_accel"] * float(c.get("roll_accel_mult", 1.0)) * float(t.get("accel_mult", 1.0)) * float(y.get("ball_accel_mult", 1.0))
	turn_rate = _base_tuning["turn_rate"] * float(c.get("turn_mult", 1.0)) * float(t.get("turn_mult", 1.0)) * float(y.get("ball_turn_mult", 1.0))
	brake_angle = deg_to_rad(float(t.get("brake_angle_deg", _base_tuning["brake_angle_deg"])))
	var cm := float(c.get("charge_mult", 1.0))
	launch_min = _base_tuning["launch_min"] * cm
	launch_max = _base_tuning["launch_max"] * cm
	ac_min = _base_tuning["ac_min"] * cm
	ac_max = _base_tuning["ac_max"] * cm


# ---------------------------------------------------------------- main loop

func _physics_process(delta: float) -> void:
	var f := input_source.sample()
	_idle_watch(f, delta)
	var rt_phys := f.curl_held  # the physical RT / Shift (Knit's needle moves; he curls with RB only)
	var k_edge := rt_phys and not _k_rt_prev
	_k_rt_prev = rt_phys
	if f.curl_toggle_pressed and not pin_aiming:
		curl_toggled = not curl_toggled  # RB: ball mode on / off
	if character == "knit":
		f.curl_held = curl_toggled or f.ball_held
	elif f.ball_held:  # scripted "be a ball" intent: the others ball up on RT
		f.curl_held = true
	if curl_toggled:
		f.curl_held = true
	if _curl_block:  # RT just fired a pin: ignore it until released
		if f.curl_held:
			f.curl_held = false
		else:
			_curl_block = false
	var rt_raw := f.curl_held
	var rt_edge := rt_raw and not _rt_prev
	_rt_prev = rt_raw
	_rt_edge = rt_edge
	if character == "taw":
		f.curl_held = true  # Taw never uncurls: RT only matters for the air charge
	if character == "yeoyo" and _roll_latched:
		if not rt_raw and f.jump_pressed:  # A after a rolled jump: unroll (the foot / pop code below does the rest)
			_roll_latched = false
			if is_on_floor():
				jump_buffer = jump_buffer_time
		else:
			f.curl_held = true
	elif character != "yeoyo":
		_roll_latched = false
	if freeze_ticks > 0:  # hit-stop after a perfect wall crack
		freeze_ticks -= 1
		return
	if f.restart:
		die()
		return
	_tick += 1
	_tick_timers(delta)
	_knit_extras(delta)
	_pin_upkeep(delta)
	_update_pin_aim(f)
	_needle_tick(delta)
	if zip_ticks > 0:
		if f.jump_pressed:  # presses during the blink are kept and fire the moment it ends
			jump_buffer = jump_buffer_time
			_air_jump_buf = 0.2
		if f.b_pressed:
			blink_buffer = 0.35
		_zip_step()
		return
	if cut_wall != null:
		if f.b_pressed:
			_cut_cancel()  # blinking drops the scissors; the wall stays uncut
			blink_buffer = 0.15
		else:
			_cut_step(delta)
			return
	if taping:
		_tape_step(f, delta)
		return
	if unravelling:
		_unravel_step(f, rt_phys, delta)
		return
	if character == "knit" and k_edge and not latched and not charging and form == Form.FOOT:
		if is_on_floor():
			_start_unravel()
			return
		_throw_spear(f)
	if character == "knit" and f.spear_at != Vector3.INF and not pin_out and not latched:
		_aim_point = f.spear_at
		_fire_pin()
	if f.y_pressed and form == Form.FOOT and not is_on_floor() and not latched:
		_pawn_move(f)  # Y in the air: side-hop or stamp
	elif f.y_pressed and dispenser != null and form == Form.FOOT:
		_start_tape()
		return
	if f.color_pressed and character == "knit":
		cycle_yarn_color()
	if f.select_tool != "":
		select_tool(f.select_tool)
	if f.tool_direct != "":
		select_tool(f.tool_direct)
	if f.tool_cycle != 0:
		_cycle_tool(f.tool_cycle)
	if f.wheel_held:  # the tool wheel: stand still, point the stick at a tool
		wheel_open = true
		if f.move.length() > 0.5:
			var ang := atan2(f.move.x, -f.move.y)
			wheel_pick = posmod(int(round(ang / (TAU / float(TOOLS.size())))), TOOLS.size())
		var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, ground_accel * delta)
		velocity = Vector3(hv.x, maxf(velocity.y - Rules.gravity_down * delta, -max_fall), hv.z)
		move_and_slide()
		return
	elif wheel_open:
		wheel_open = false
		select_tool(TOOLS[wheel_pick])
	if character == "yeoyo":
		if is_on_floor():
			_hook_used = false
		if f.checker_pressed:  # X is Punch for Yeo-Yo (nothing else)
			if _ram_cd <= 0.0 and not latched and not charging:
				_start_ram()
			f.checker_pressed = false
			f.checker_held = false
		if _ram_t > 0.0:
			_ram_step(delta)
			return
	if latched:
		var hold := f.checker_held and (latch_mode == "yank" or form == Form.MARBLE or latch_mode == "pendulum")
		if character == "yeoyo":
			hold = rt_raw  # the hook holds while RT is held
		if not hold or (form == Form.FOOT and latch_mode == "orbit"):
			_release_latch()
		else:
			_latched_step(f, delta)
			return
	elif f.checker_pressed and can("swing") and not charging and not pin_aiming:
		_try_latch()
		if latched:
			_latched_step(f, delta)
			return
	elif character == "yeoyo" and rt_edge and _roll_latched and form == Form.MARBLE and not is_on_floor() and (not _hook_used or _reel_ok):
		if not _hook_used:
			_hook_used = true  # one hook attempt per jump (a fling gives it back)
			_try_latch()
		if latched:
			_reel_ok = false
			_latched_step(f, delta)
			return
		if _reel_ok:  # no hook in range: reel the cord back for one boost
			_reel_ok = false
			velocity.y = maxf(velocity.y, 0.0) + Rules.jump_velocity * float(Rules.physics.get("yeoyo", {}).get("reel_boost", 0.8))
			_fx_ring(global_position, Color(0.96, 0.9, 0.74, 0.9), 2.0, 0.3)
			_play(_snd_whizz, 1.6, -8.0)
			_say("Reel!", Color(0.96, 0.9, 0.74))
	if pin_aiming and (form != Form.FOOT or f.b_pressed or pin_out or tool != "pins"):
		pin_aiming = false  # blinking or switching tools stops aiming
	if character != "knit" and form == Form.FOOT and tool == "pins" and not pin_out and (pin_aiming or f.checker_pressed):
		# X = aim: the camera comes in over the shoulder and looks anywhere. RT fires at the crosshair, X again stops.
		if pin_aiming and f.checker_pressed:
			pin_aiming = false
			f.checker_pressed = false
			_curl_block = f.curl_held
			f.curl_held = false
		elif pin_aiming and f.fire_pressed:
			pin_aiming = false
			_fire_pin()
			f.checker_pressed = false
			_curl_block = true  # RT fired: don't curl until it's let go
			f.curl_held = false
		else:
			if not pin_aiming:
				_say("Aiming: RT / Shift fires, X / E stops", yarn_col)
			pin_aiming = true
			f.curl_held = false
			f.move *= AIM_MOVE
			_physics_foot(f, delta)
			var cf := -camera_basis.z
			cf.y = 0.0
			if cf.length() > 0.01:
				facing = cf.normalized()
			_check_landing()
			return
	if character == "yeoyo" and _sleep_step(f, delta):
		return
	if character == "taw" and f.checker_pressed and not is_on_floor() and stamp_ready and not stamping and not charging:
		_taw_slam()  # X in the air: Slam (tentative)
	if form == Form.FOOT:
		if f.checker_pressed and _use_tool(f):  # X uses the selected tool (an overhead pin to hang from came first)
			return
		if f.b_pressed and character != "yeoyo":  # B always blinks (Yeo-Yo only blinks while rolled)
			blink_buffer = 0.15
		if blink_buffer > 0.0 and king_cooldown <= 0.0:
			blink_buffer = 0.0
			_king_blink(f)
			if zip_ticks > 0:
				return
		_physics_foot(f, delta)
	else:
		if (character == "yeoyo" or character == "taw") and _marble_blink(f):
			return
		_physics_marble(f, delta)
	_check_landing()


func _process(delta: float) -> void:
	_update_visuals(delta)
	_idle_visual(delta)
	_update_yarn(delta)


func _tick_timers(delta: float) -> void:
	king_cooldown = maxf(king_cooldown - delta, 0.0)
	_ram_cd = maxf(_ram_cd - delta, 0.0)
	if _bounce_off_t > 0.0:
		_bounce_off_t -= delta
		if _bounce_off_t <= 0.0:
			_bounce_armed = false
	blink_buffer = maxf(blink_buffer - delta, 0.0)
	_air_jump_buf = maxf(_air_jump_buf - delta, 0.0)
	_brake_fx_t = maxf(_brake_fx_t - delta, 0.0)
	if invuln > 0.0:
		invuln -= delta
		if invuln <= 0.0 and _danger_at(global_position):
			die()


# ---------------------------------------------------------------- pawn

func _physics_foot(f: InputFrame, delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and stamping:
		_stamp_land()
	if on_floor:
		coyote = coyote_time
		_refill_air()
		perfect_chain = 0
		if combo_n > 0 and velocity.y <= 0.0:
			_combo_land()
	else:
		coyote -= delta
	jump_buffer = jump_buffer_time if f.jump_pressed else jump_buffer - delta

	var wish := _wish_dir(f.move)
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var m := f.move.length()  # stick push: walk gently, run when pushed fully (keyboard = full)
	var target := Vector3.ZERO
	if m >= 0.15 and wish.length() > 0.001:
		target = wish.normalized() * run_speed * lerpf(0.3, 1.0, clampf((m - 0.15) / 0.85, 0.0, 1.0))
	if on_floor:
		hv = hv.move_toward(target, ground_accel * delta)
	elif hv.length() > run_speed:
		if wish.length() > 0.1:  # keep pop / launch momentum, but let the stick steer it
			hv = hv.move_toward(wish.normalized() * hv.length(), air_accel * delta)
	else:
		hv = hv.move_toward(target, air_accel * delta)
	if _hop_t > 0.0:  # En Passant: a fixed quick slide sideways, then your old momentum comes back
		var ep: Dictionary = Rules.physics.get("pawn_moves", {}).get("en_passant", {})
		_hop_t -= delta
		hv = _hop_dir * float(ep.get("distance", 1.8)) / float(ep.get("time", 0.14))
		if _hop_t <= 0.0:
			hv = _hop_keep
	if stamping:
		hv = Vector3.ZERO
	velocity.x = hv.x
	velocity.z = hv.z

	if stamping:  # straight down at the stamp speed, no steering, no jumps
		velocity.y = -float(Rules.physics.get("pawn_moves", {}).get("tap_down", {}).get("speed", 25.0))
		if wish.length() > 0.1:
			facing = wish.normalized()
		move_and_slide()
		return
	var g: float = Rules.gravity_up if velocity.y > 0.0 else Rules.gravity_down
	velocity.y = maxf(velocity.y - g * delta, -max_fall)

	if jump_buffer > 0.0 and coyote > 0.0:
		var mult := 1.0
		if on_floor and _floor_in_group("kinged"):
			mult = kinged_mult
			_say("Kinged spring!", GOLD)
		velocity.y = Rules.jump_velocity * sqrt(mult)
		jump_buffer = 0.0
		_air_jump_buf = 0.0
		coyote = 0.0
		jump_cut_done = false
		_combo("jump")
	elif (f.jump_pressed or _air_jump_buf > 0.0) and not on_floor and coyote <= 0.0 and air_jumps_left > 0:
		velocity.y = double_jump_velocity
		air_jumps_left -= 1
		jump_buffer = 0.0
		_air_jump_buf = 0.0
		_combo("double")
		if character == "yeoyo":
			_sleep_ok = true  # hold A at the top to hover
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
	if stamping:  # Taw's Slam: straight down, shockwave on landing
		if on_floor:
			_stamp_land()
		else:
			velocity = Vector3(0.0, -float(Rules.physics.get("pawn_moves", {}).get("tap_down", {}).get("speed", 25.0)), 0.0)
			move_and_slide()
			return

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
		if combo_n > 0:
			_combo_land()
		dash_t = 0.0
		if Vector2(velocity.x, velocity.z).length() <= roll_max_speed + 0.5:
			glide_t = 0.0  # a dash keeps its flat flight for the ledge it rolls off
		if f.jump_pressed:
			velocity.y = Rules.jump_velocity  # the Marble can jump too
			if character == "yeoyo":
				_roll_latched = true  # stays rolled after RT is released, until A is pressed again
			_play(_snd_crack, 1.2, -14.0)
		_roll(f, delta)
		if character != "taw" and can("charge") and (f.b_pressed or (f.checker_pressed and not can("swing"))):  # B (or X, if X isn't the swing) charges
			_charge_begin(true)
	else:
		_wobble = 0.0
		_air_marble(f, delta)

	var v_before := velocity
	move_and_slide()
	_marble_contacts(v_before, on_floor)


func _roll(f: InputFrame, delta: float) -> void:
	var n := get_floor_normal()
	var gvec := Vector3.DOWN * Rules.gravity_up
	var along := gvec - n * gvec.dot(n)
	velocity += along * slope_gain * delta
	_steer(_wish_dir(f.move), delta, 1.0, along.length() > 0.8)
	if character == "yeoyo":  # the wobble: a deterministic pseudo-random sideways nudge (tick counter only)
		var tk := float(_tick)
		_wobble = sin(tk * 0.09) * 0.5 + sin(tk * 0.231 + 1.7) * 0.3 + sin(tk * 0.517 + 4.1) * 0.2
		var wf := Vector3(velocity.x, 0.0, velocity.z)
		if wf.length() > 1.0:
			velocity += Vector3.UP.cross(wf.normalized()) * _wobble * float(Rules.physics.get("yeoyo", {}).get("wobble_accel", 30.0)) * delta
	if _floor_in_group("felt"):
		velocity = velocity.move_toward(Vector3.ZERO, 25.0 * delta)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.5:
		facing = flat.normalized()
	if velocity.length() > max_speed:
		velocity = velocity.normalized() * max_speed


# ---------------------------------------------------------------- pin swing (Knit)

## Yeo-Yo's X: a quick shove forward. Every balloon in the front cone within ram_radius is knocked away and stunned.
func _start_ram() -> void:
	var c: Dictionary = Rules.physics.get("yeoyo", {})
	_ram_t = float(c.get("ram_time", 0.18))
	_ram_cd = float(c.get("ram_cooldown", 0.5))
	_ram_dir = Vector3(facing.x, 0.0, facing.z).normalized() if Vector3(facing.x, 0.0, facing.z).length() > 0.01 else Vector3.FORWARD
	var cos_half := cos(deg_to_rad(float(c.get("ram_cone", 100.0)) * 0.5))
	for n in get_tree().get_nodes_in_group("balloon"):
		var bl := n as Node3D
		if bl == null or bl.get("burst"):
			continue
		var to := bl.global_position - global_position
		var flat := Vector3(to.x, 0.0, to.z)
		if to.length() > float(c.get("ram_radius", 3.2)) or (flat.length() > 0.3 and flat.normalized().dot(_ram_dir) < cos_half):
			continue
		var away := (flat.normalized() if flat.length() > 0.05 else _ram_dir) + Vector3.UP * 0.25
		bl.call("knock", away, float(c.get("ram_knock", 14.0)))
	_fx_ring(global_position + _ram_dir * 0.8, Color(1.0, 0.8, 0.4, 0.8), 2.2, 0.3)
	_play(_snd_crack, 0.8, -6.0)


func _ram_step(delta: float) -> void:
	var c: Dictionary = Rules.physics.get("yeoyo", {})
	_ram_t -= delta
	velocity.x = _ram_dir.x * float(c.get("ram_speed", 10.0))
	velocity.z = _ram_dir.z * float(c.get("ram_speed", 10.0))
	velocity.y = maxf(velocity.y - Rules.gravity_down * delta, -max_fall)
	facing = _ram_dir
	move_and_slide()
	if _ram_t <= 0.0:
		var hv := Vector3(velocity.x, 0.0, velocity.z).limit_length(run_speed if form == Form.FOOT else roll_max_speed)
		velocity = Vector3(hv.x, velocity.y, hv.z)
	_check_landing()


## Yeo-Yo and Taw, as the ball: B blinks (a press during the cooldown fires when it's ready). True on the tick a blink starts.
func _marble_blink(f: InputFrame) -> bool:
	if f.b_pressed:
		blink_buffer = 0.15
	if blink_buffer > 0.0 and king_cooldown <= 0.0:
		blink_buffer = 0.0
		_end_charge()
		_king_blink(f)
		return zip_ticks > 0
	return false


## Yeo-Yo's air hover ("sleep"): after a double jump or a fling, hold A at the top to spin in place and hang.
func _sleep_step(f: InputFrame, delta: float) -> bool:
	if is_on_floor() or latched:
		_sleeping = false
		return false
	var c: Dictionary = Rules.physics.get("yeoyo", {})
	if not _sleeping:
		if not (_sleep_ok and f.jump_held and velocity.y <= 0.5):
			return false
		_sleeping = true
		_sleep_ok = false  # once per airtime
		_sleep_t = 0.0
		_say("Zzz...", Color(0.7, 0.8, 1.0))
	_sleep_t += delta
	if not f.jump_held or _sleep_t >= float(c.get("sleep_time", 1.2)):
		_sleeping = false
		return false
	var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, 14.0 * delta)
	velocity = Vector3(hv.x, -float(c.get("sleep_sink", 0.4)), hv.z)
	move_and_slide()
	_check_landing()
	return true


## Taw's X in the air: the Pawn's Tap Down stamp as the ball (tentative move).
func _taw_slam() -> void:
	stamp_ready = false
	stamping = true
	_end_charge()
	dash_t = 0.0
	glide_t = 0.0
	tapped = false
	velocity = Vector3(0.0, -float(Rules.physics.get("pawn_moves", {}).get("tap_down", {}).get("speed", 25.0)), 0.0)
	_play(_snd_crack, 0.8, -12.0)
	_combo("stamp")


func _try_latch() -> void:
	var best: Node3D = null
	var best_score := 1e9
	for n in get_tree().get_nodes_in_group("pivot_pin"):
		var node := n as Node3D
		var pp := node.global_position
		var overhead: bool = node.get_meta("overhead", false)
		if form == Form.FOOT and (not overhead or is_on_floor()):
			continue  # on foot, X pulls pins (below) and hangs from overhead ones mid-air
		var score := 0.0
		if overhead:
			var d3 := pp.distance_to(global_position)
			if d3 > 8.0 or pp.y < global_position.y + 0.5:
				continue
			score = d3
		else:
			var dist := Vector2(pp.x - global_position.x, pp.z - global_position.z).length()
			if dist > latch_range or dist < 0.8:
				continue
			score = dist
		if score < best_score:
			best = node
			best_score = score
	if best == null:
		if form == Form.FOOT:
			return  # nothing to hang from: the caller uses the selected tool instead
		_say("No pin in reach", Color(0.8, 0.8, 0.8))
		return
	latched = true
	latch_t = 0.0
	pin_pos = best.global_position
	_end_charge()
	dash_t = 0.0
	glide_t = 0.0
	tapped = false
	if best.get_meta("overhead", false):
		latch_mode = "pendulum"  # hang from it and swing across
		rope_len = clampf(pin_pos.distance_to(global_position), 2.0, 7.0)
		_say("Swing! Let go of X to fling", KNIT_YARN)
	elif form == Form.MARBLE:
		latch_mode = "orbit"  # tetherball round it
		swing_radius = clampf(best_score, latch_min_radius, latch_range)
		var to := global_position - pin_pos
		to.y = 0.0
		var tangent := Vector3.UP.cross(to.normalized())
		swing_dir = 1.0 if Vector3(velocity.x, 0.0, velocity.z).dot(tangent) >= 0.0 else -1.0
		_say("Latched! Hold to spin, let go to fling", KNIT_YARN)
	else:
		latch_mode = "yank"  # on foot: the yarn yanks you to the pin and you vault over it
		_say("Yank!", KNIT_YARN)
	_play(_snd_chime, 1.8, -10.0)


func _latched_step(f: InputFrame, delta: float) -> void:
	latch_t += delta
	match latch_mode:
		"orbit":
			_orbit(delta)
			move_and_slide()
			var off := global_position - pin_pos
			off.y = 0.0
			if off.length() > 0.01:
				global_position = Vector3(pin_pos.x, global_position.y, pin_pos.z) + off.normalized() * swing_radius
		"pendulum":
			velocity.y -= Rules.gravity_up * delta
			velocity += _wish_dir(f.move) * 11.0 * delta  # pump with the stick
			move_and_slide()
			var off := global_position - pin_pos
			if off.length() > rope_len:  # the yarn goes taut
				global_position = pin_pos + off.normalized() * rope_len
				var n := off.normalized()
				var outward := velocity.dot(n)
				if outward > 0.0:
					velocity -= n * outward
			facing = Vector3(velocity.x, 0.0, velocity.z).normalized() if Vector3(velocity.x, 0.0, velocity.z).length() > 0.5 else facing
		"yank":
			var target := pin_pos + Vector3.UP * 2.2
			var to := target - global_position
			velocity = to.normalized() * minf(18.0, to.length() * 10.0)
			move_and_slide()
			if to.length() < 0.9 or latch_t > 0.6:
				var fwd := Vector3(to.x, 0.0, to.z)
				fwd = fwd.normalized() if fwd.length() > 0.1 else facing
				velocity = fwd * 9.0 + Vector3.UP * 9.0  # vault up and over
				latched = false
				_say("Vault!", KNIT_YARN)
				_fx_ring(global_position, Color(KNIT_YARN, 0.8), 1.8, 0.3)


## Tetherball round a floor pin: speed builds while you hold, the yarn keeps you on the circle.
func _orbit(delta: float) -> void:
	var to := global_position - pin_pos
	to.y = 0.0
	var radial := to.normalized() if to.length() > 0.01 else Vector3.RIGHT
	var tangent := Vector3.UP.cross(radial) * swing_dir
	var speed := maxf(Vector3(velocity.x, 0.0, velocity.z).dot(tangent), swing_min_speed)
	speed = minf(speed + spin_accel * delta, spin_max)
	var vy := velocity.y
	if is_on_floor():
		vy = minf(vy, 0.0)
	else:
		vy -= Rules.gravity_down * delta
	velocity = tangent * speed + Vector3.UP * vy
	facing = tangent


func _release_latch() -> void:
	if not latched:
		return
	latched = false
	if latch_mode == "pendulum":
		velocity *= 1.35  # a strong fling off the swing
	_refill_air()  # a fling gives you every move back
	if character == "yeoyo":
		_sleep_ok = true  # hover, reel and hook again
		_reel_ok = true
		_hook_used = false
	_combo("swing")
	_play(_snd_crack, 1.6, -8.0)
	_say("Fling! %d m/s" % int(Vector3(velocity.x, 0.0, velocity.z).length()), KNIT_YARN)
	_burst(global_position, KNIT_YARN, 1.4)


func _update_yarn(delta: float) -> void:
	if _yarn == null:
		return
	_yarn.visible = character == "knit" or character == "yeoyo"
	if character == "yeoyo":
		_update_cord(delta)
		return
	if character != "knit":
		return
	var body := _body.global_position
	var fwd := _visual.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else facing
	var side := fwd.cross(Vector3.UP).normalized()
	var anchor := body - fwd * 0.38 + side * 0.24 + Vector3.DOWN * 0.22  # low, behind, off to one side
	if is_instance_valid(_tail_attach) and _tail_attach.is_inside_tree():
		anchor = _tail_attach.global_transform * _tail_off  # tied to the knitted back, so it moves with the body
	var bottom := global_position - Vector3.UP * _half_height()
	var attach := pin_pos if latch_mode != "orbit" else Vector3(pin_pos.x, global_position.y, pin_pos.z)
	_yarn.lay = not (charging or dashing())
	_yarn.update(delta, anchor, form == Form.MARBLE, bottom, false, charge_dir, 0.0, latched, global_position, attach, _charge_path)


## Yeo-Yo's cord: tied at the axle, trails behind (never aims a charge, never lays a strand); taut to the pin while swinging.
func _update_cord(delta: float) -> void:
	var fwd := _visual.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else facing
	var anchor := _body.global_position - fwd * 0.4 + Vector3.DOWN * 0.2
	var bottom := global_position - Vector3.UP * _half_height()
	var attach := pin_pos if latch_mode != "orbit" else Vector3(pin_pos.x, global_position.y, pin_pos.z)
	_yarn.update(delta, anchor, false, bottom, false, charge_dir, 0.0, latched, global_position, attach, _charge_path)


## Switch between Knit (yarn creature) and Taw (glass marble).
func set_character(id: String) -> void:
	if id == character:
		return
	_idle_cancel()
	character = id
	latched = false
	_roll_latched = false
	_ram_t = 0.0
	_b_pend = false
	if _visual != null:
		_visual.queue_free()
	_hips.clear()
	_knees.clear()
	_shoulders.clear()
	_disc_orient = null
	_build_character()
	_apply_character_tuning()
	_apply_piece_color()
	if id == "taw" and _shape != null:
		_set_form(Form.MARBLE, true)  # Taw is always the ball
	_animate_form(true)
	if _yarn != null:
		var cord := character == "yeoyo"
		_yarn.set_cord(cord)
		_yarn.set_color(Color(0.96, 0.9, 0.74) if cord else yarn_col)
		_yarn.reset()
	_say("Now playing: %s" % CHARACTER_NAMES.get(character, character), CHARACTER_COLORS.get(character, Color.WHITE))
	status_changed.emit()


# ---------------------------------------------------------------- Knit's crafts: yarn colour, pins, tape

func tool_unlocked(t: String) -> bool:
	match t:
		"buttons":
			return has_piece("checker")
	return true


func select_tool(t: String) -> void:
	if not t in TOOLS:
		return
	if not tool_unlocked(t):
		_say("%s: locked" % TOOL_NAMES[t], Color(0.8, 0.8, 0.8))
		return
	if tool == t:
		return
	tool = t
	_say("Tool: %s" % TOOL_NAMES[t], yarn_col)
	_play(_snd_crack, 2.4, -16.0)
	status_changed.emit()


func _cycle_tool(dir: int) -> void:
	var i := TOOLS.find(tool)
	for k in TOOLS.size():
		i = posmod(i + dir, TOOLS.size())
		if tool_unlocked(TOOLS[i]):
			select_tool(TOOLS[i])
			return


## Scissors: cut a paper wall along its dotted line (a timed sequence, see _cut_step).
func _cut() -> void:
	var wall: Node = null
	var best := 1.6
	if form == Form.FOOT and is_on_floor():
		for n in get_tree().get_nodes_in_group("paper_wall"):
			if not n.has_method("cuttable") or not n.call("cuttable"):
				continue
			var pth: Array[Vector3] = n.call("cut_path")
			for i in pth.size() - 1:
				var a := Vector2(pth[i].x, pth[i].z)
				var ab := Vector2(pth[i + 1].x, pth[i + 1].z) - a
				var p := Vector2(global_position.x, global_position.z)
				var t := 0.0 if ab.length_squared() < 0.0001 else clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var to := a + ab * t - p
				if to.length() < best and (to.length() < 0.2 or to.normalized().dot(Vector2(facing.x, facing.z).normalized()) > 0.3):
					best = to.length()
					wall = n
	if wall == null:
		_snip_start()
		_say("Nothing to cut: stand at a dotted line and face it", Color(0.85, 0.85, 0.85))
		return
	cut_wall = wall
	cut_ticks = 0
	cut_total = int(ceil(clampf(float(wall.call("path_length")) / 1.4, 0.8, 2.0) * Engine.physics_ticks_per_second))
	var nrm: Vector3 = (wall as Node3D).global_basis.z
	cut_side = 1.0 if (global_position - (wall as Node3D).global_position).dot(nrm) >= 0.0 else -1.0
	wall.call("begin_cut", cut_side)
	_say("Cutting along the dotted line", yarn_col)


## One tick of the cut: the scissors tip follows the dotted path, Knit slides along the wall base.
func _cut_step(delta: float) -> void:
	cut_ticks += 1
	var t := float(cut_ticks) / float(cut_total)
	var wall := cut_wall as Node3D
	var tip: Vector3 = wall.call("point_at", t)
	var nrm := wall.global_basis.z * cut_side
	var look := tip - global_position  # Knit stays put and watches the scissors work along the line
	look.y = 0.0
	if look.length() > 0.05:
		facing = look.normalized()
	velocity = Vector3(0.0, maxf(velocity.y - Rules.gravity_down * delta, -max_fall), 0.0)
	move_and_slide()
	wall.call("cut_progress", t)
	if cut_ticks % 6 == 0:
		_pop_speck(tip + nrm * 0.1)
	if cut_ticks % CUT_SNIP_TICKS == 0:  # each time the blades snap shut
		_snip_sound()
	if cut_ticks >= cut_total:
		wall.call("finish_cut")
		cut_wall = null
		_snip_start()
		_say("Snip!", yarn_col)
		_play(_snd_crack, 3.2, -6.0)
		_fx_ring(tip + nrm * 0.1, Color(1, 1, 1, 0.8), 1.6, 0.25)


## Paint brush: X paints the primed felt pad you stand on or face into pink jelly (X again washes it back to felt).
## Jelly bounces the Marble high, felt deadens it: same surface rules as everywhere else.
func _paint() -> void:
	_brush_t = 0.0
	if form != Form.FOOT:
		return
	var reach := float(Rules.physics.get("paint", {}).get("reach", 1.6))
	var feet := global_position + Vector3.DOWN * _half_height()
	var pad: Node = null
	var best := reach
	for n in get_tree().get_nodes_in_group("paintable"):
		var d: float = n.call("reach_to", feet + facing * 0.5)
		if d < best:
			best = d
			pad = n
	if pad == null:
		_say("Nothing to paint: stand on or next to a felt pad with a pink border", Color(0.85, 0.85, 0.85))
		return
	var at := feet + facing * 0.6
	if pad.get("painted"):
		pad.call("wash")
		_say("Washed back to felt", Color(0.9, 0.88, 0.82))
		_fx_puff(at, Color(0.9, 0.88, 0.82, 0.8), 1.2, 0.4, 0.6)
	else:
		pad.call("paint")
		_say("Painted jelly! Curl and bounce on it", LevelBuilder.JELLY)
		_fx_ring(at + Vector3.UP * 0.05, Color(LevelBuilder.JELLY, 0.8), 1.8, 0.3)
		for i in 5:
			var a := i * TAU / 5.0
			_fx_puff(at + Vector3(cos(a), 0.1, sin(a)) * 0.5, LevelBuilder.JELLY, 0.9, 0.45, 0.8)
	_play(_snd_chime, 1.3, -10.0)


const CUT_SNIP_TICKS := 30  # one chomp of the blades every 30 ticks (4 a second at 120 Hz)


func _snip_sound() -> void:
	_snip_n += 1
	_play(_snd_snip, [1.0, 0.92, 1.06, 0.97][_snip_n % 4], -3.0)


func _cut_cancel() -> void:
	if cut_wall != null:
		cut_wall.call("reset")
		cut_wall = null


func cycle_yarn_color() -> void:
	_yarn_i = (_yarn_i + 1) % YARN_PALETTE.size()
	yarn_col = YARN_PALETTE[_yarn_i]
	_rebuild_visuals()
	if _yarn != null:
		_yarn.set_color(yarn_col)
	_say("Yarn colour", yarn_col)


func _rebuild_visuals() -> void:
	var rot := _visual.rotation.y if _visual != null else 0.0
	if _visual != null:
		_visual.queue_free()
	_hips.clear()
	_knees.clear()
	_shoulders.clear()
	_disc_orient = null
	_build_character()
	_visual.rotation.y = rot
	_apply_piece_color()
	_animate_form(true)


## X on foot: use the selected tool. True if the tick is used up (the tape starts).
func _use_tool(f: InputFrame) -> bool:
	match tool:
		"pins":
			if pin_out:
				_recall_pin()
			elif character == "knit":
				_needle_thrust(f)
		"buttons":
			_checker_drop()
		"tape":
			if is_on_floor():
				_start_tape()
				return true
		"scissors":
			_cut()
			return cut_wall != null
		"paint":
			_paint()
	return false


func _live_node(group: String) -> Node3D:
	for n in get_tree().get_nodes_in_group(group):
		if not n.is_queued_for_deletion():
			return n as Node3D
	return null


## Each tick: if the pin vanished (void, timeout) it is back in hand; a stuck pin out of reach for 3 s comes back too.
func _pin_upkeep(delta: float) -> void:
	if not pin_out:
		_pin_far_t = 0.0
		return
	var stuck := _live_node("player_pin")
	if stuck == null and _live_node("thrown_pin") == null:
		give_pin()
		return
	if stuck != null and stuck.global_position.distance_to(global_position) > float(Rules.physics.get("pins", {}).get("pull_range", 12.0)):
		_pin_far_t += delta
		if _pin_far_t >= 3.0:
			var level := get_tree().get_first_node_in_group("level")
			if level != null:
				level.call("lose_pin", stuck)
			give_pin()
	else:
		_pin_far_t = 0.0


## While aiming: what is the crosshair on? The pin flies exactly there, no auto-aim. pin_target_ok = it would stick.
func _update_pin_aim(f: InputFrame) -> void:
	pin_target_ok = false
	if not pin_aiming:
		return
	var o := global_position + Vector3.UP * 0.45
	var d := facing
	if f.aim_at != Vector3.INF:
		d = (f.aim_at - o).normalized()
	else:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var mid := get_viewport().get_visible_rect().size * 0.5
			d = cam.project_ray_normal(mid)
			o = cam.project_ray_origin(mid)
			o += d * maxf((global_position - o).dot(d), 0.0)  # start level with Knit, not on things behind
	_aim_point = o + d * 40.0
	var ex: Array[RID] = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 60.0, MASK_WORLD, ex))
	if hit.is_empty():
		return
	_aim_point = hit["position"]
	var c := hit["collider"] as Node
	if c != null and (c.is_in_group("soft") or c.is_in_group("felt")):
		pin_target = hit["position"]
		pin_target_normal = hit["normal"]
		pin_target_ok = true


## RT while aiming: the pin flies to the crosshair (lobbed a touch, so it lands exactly there).
func _fire_pin() -> void:
	var level := get_tree().get_first_node_in_group("level")
	if level == null:
		return
	var p: Dictionary = Rules.physics.get("pins", {})
	var speed := float(p.get("speed", 45.0))
	var origin := global_position + Vector3.UP * 0.45
	var t := origin.distance_to(_aim_point) / speed
	var dir := (_aim_point + Vector3.UP * 0.5 * float(p.get("gravity", 6.0)) * t * t - origin).normalized()
	level.call("fire_pin", origin + dir * 0.6, dir * speed)
	pin_out = true
	_play(_snd_crack, 2.6, -8.0)
	status_changed.emit()


## X (pins tool, pin out): a flying pin just returns; a stuck one is pulled back with the yarn.
func _recall_pin() -> void:
	var flying := _live_node("thrown_pin")
	if flying != null:
		_fx_streak(global_position + Vector3.UP * 0.2, flying.global_position, Color(yarn_col, 0.95), 0.25, 0.05)
		var fb := get_tree().get_first_node_in_group("level").get("b") as LevelBuilder
		fb.return_pin(flying.global_position, Vector3.ZERO, self)
		flying.queue_free()
		give_pin()
		return
	_pull_pin()


## The yarn whips out to your pin and pulls it back to your hand. A pin stuck in a felt crate drags the crate,
## one stuck in a droppable panel makes it fall (the level handles that).
func _pull_pin() -> void:
	var node := _live_node("player_pin")
	if node == null:
		give_pin()
		return
	if node.global_position.distance_to(global_position) > float(Rules.physics.get("pins", {}).get("pull_range", 12.0)):
		_say("Pin too far to pull", Color(0.8, 0.8, 0.8))
		return
	var level := get_tree().get_first_node_in_group("level")
	_fx_streak(global_position + Vector3.UP * 0.2, node.global_position, Color(yarn_col, 0.95), 0.25, 0.05)
	_play(_snd_crack, 2.0, -10.0)
	if level != null:
		var lb := level.get("b") as LevelBuilder  # the pin strains, pops out and whips home; its cork (or crate) yanks
		lb.return_pin(node.get_meta("hit", node.global_position), node.get_meta("normal", Vector3.UP), self)
		if is_instance_valid(node.get_meta("stuck_in", null)):
			lb.yank(node.get_meta("stuck_in"), global_position - node.global_position)
		level.call("pull_pin", node, global_position)


## The stuck pin pops out of whatever it was in (called by the returning pin, visual only).
func pin_popped(pos: Vector3, normal: Vector3) -> void:
	_burst(pos, Color(1.0, 0.95, 0.85, 0.8), 1.3)
	var r := _fx_ring(pos + normal * 0.05, Color(1.0, 0.9, 0.7, 0.9), 1.5, 0.3)
	if r != null and normal.length() > 0.5:
		r.global_basis = _basis_from_up(normal)
	_play(_snd_crack, 1.7, -4.0)
	shake_request = maxf(shake_request, 0.08)


func pin_hand() -> Vector3:
	return _hand.global_position if is_instance_valid(_hand) and _hand.is_inside_tree() else global_position + Vector3.UP * 0.2


## The pin is back in Knit's hand.
func give_pin() -> void:
	pin_out = false
	_pin_far_t = 0.0
	status_changed.emit()


# ---------------------------------------------------------------- Knit's needle

func _knit_cfg() -> Dictionary:
	return Rules.physics.get("knit", {})


## X: thrust the needle a short way (stick direction, else facing) and draw it back. Bursts balloons on the way.
func _needle_thrust(f: InputFrame) -> void:
	if _needle_cd > 0.0 or _needle_t >= 0.0:
		return
	var d := _wish_dir(f.move)
	d.y = 0.0
	_needle_dir = d.normalized() if d.length() > 0.2 else facing
	facing = _needle_dir
	_needle_t = 0.0
	_needle_cd = float(_knit_cfg().get("needle_cooldown", 0.5))
	_play(_snd_crack, 2.2, -8.0)


## Each tick: the thrust needle's out-and-back (pops balloons on its path), and the yarn trailing a flying spear.
func _needle_tick(delta: float) -> void:
	_needle_cd = maxf(_needle_cd - delta, 0.0)
	if unravelling:
		return
	var o := global_position + Vector3.UP * 0.1
	var pts: Array = []
	var tip := o
	if _needle_t >= 0.0:
		var k := _knit_cfg()
		var dur := float(k.get("needle_time", 0.25))
		var reach := float(k.get("needle_range", 3.5))
		var ex: Array[RID] = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + _needle_dir * reach, MASK_WORLD, ex))
		if not hit.is_empty():
			reach = o.distance_to(hit["position"])
		_needle_t += delta
		needle_ext = reach * sin(PI * clampf(_needle_t / dur, 0.0, 1.0))
		tip = o + _needle_dir * needle_ext
		LevelBuilder.Balloon.pop_along(get_tree(), o, tip)
		pts = [o, tip]
		if _needle_t >= dur:
			_needle_t = -1.0
			needle_ext = 0.0
	else:
		needle_ext = 0.0
		var flying := _live_node("thrown_pin")
		if pin_out and flying != null:
			tip = flying.global_position
			pts = [o, tip]
	_knit_visuals(pts, tip, tip - o)


## The needle model at the tip and a yarn line along `pts` (empty hides both).
func _knit_visuals(pts: Array, tip: Vector3, dir: Vector3) -> void:
	if not is_instance_valid(_yarn_line):
		_yarn_line = MeshInstance3D.new()
		_yarn_line.top_level = true
		_yarn_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_yarn_line.material_override = _yarn_material()
		add_child(_yarn_line)
		_needle_node = Node3D.new()
		_needle_node.top_level = true
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025
		cm.bottom_radius = 0.025
		cm.height = 0.9
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.rotation.x = PI * 0.5
		mi.position.z = 0.45
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.87, 0.92)
		m.metallic = 0.8
		m.roughness = 0.25
		mi.material_override = m
		_needle_node.add_child(mi)
		add_child(_needle_node)
	(_yarn_line.material_override as StandardMaterial3D).albedo_color = yarn_col
	var show := pts.size() >= 2
	_yarn_line.visible = show
	_needle_node.visible = show
	if not show:
		return
	_yarn_line.global_transform = Transform3D.IDENTITY
	_yarn_line.mesh = _yarn_tube(pts, 0.04)
	if dir.length() > 0.01:
		_needle_node.global_transform = Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT), tip)


func _yarn_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = yarn_col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## A thin square tube along the points: the yarn.
static func _yarn_tube(points: Array, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		if a.distance_to(b) < 0.001:
			continue
		var d := (b - a).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized() * r
		var v := d.cross(u).normalized() * r
		var c := [u + v, u - v, -u - v, -u + v]
		for k in 4:
			for q in [a + c[k], b + c[k], b + c[(k + 1) % 4], a + c[k], b + c[(k + 1) % 4], a + c[(k + 1) % 4]]:
				st.add_vertex(q)
				n += 1
	if n == 0:
		return null
	st.generate_normals()
	return st.commit()


## RT in the air: throw the needle like a spear (an upward arc). It sticks into soft / felt and bursts balloons.
func _throw_spear(f: InputFrame) -> void:
	var level := get_tree().get_first_node_in_group("level")
	if level == null or pin_out:
		return
	var k := _knit_cfg()
	var d := _wish_dir(f.move)
	d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else facing
	facing = d
	var speed := float(k.get("spear_speed", 32.0))
	level.call("fire_pin", global_position + Vector3.UP * 0.45 + d * 0.6, d * speed + Vector3.UP * speed * float(k.get("spear_arc", 0.25)))
	pin_out = true
	_play(_snd_crack, 2.6, -8.0)
	status_changed.emit()


## RT held on the ground: Knit unravels into a yarn ball and the needle leads, steered like the sticky tape.
func _start_unravel() -> void:
	unravelling = true
	_ur_start = global_position
	_set_form(Form.MARBLE, true)
	velocity = Vector3.ZERO
	ur_heading = Vector3(facing.x, 0.0, facing.z).normalized() if Vector2(facing.x, facing.z).length() > 0.01 else Vector3.FORWARD
	ur_head = global_position + ur_heading * 0.6
	ur_points = [global_position]
	ur_used = 0.6
	ur_scale = 1.0
	_ur_guide = []
	_ur_gi = 0
	_say("Unravelling: steer the needle, let go of RT to ravel back", yarn_col)


func _unravel_step(f: InputFrame, rt_held: bool, delta: float) -> void:
	var k := _knit_cfg()
	velocity = Vector3.ZERO
	if not rt_held:
		_ravel_at(ur_head)
		return
	var ex: Array[RID] = [get_rid()]
	var space := get_world_3d().direct_space_state
	var guided := not _ur_guide.is_empty()
	if guided:  # threading guide holes: the yarn steers itself along their line
		var want: Vector3 = _ur_guide[_ur_gi] - ur_head
		want.y = 0.0
		if want.length() < 0.25:
			_ur_gi += 1
			if _ur_gi >= _ur_guide.size():
				_ur_guide = []
				guided = false
			else:
				want = _ur_guide[_ur_gi] - ur_head
				want.y = 0.0
		if guided:
			ur_heading = want.normalized()
	if not guided:
		ur_heading = ur_heading.rotated(Vector3.UP, -f.move.x * float(k.get("thread_turn_rate", 2.4)) * delta).normalized()
		_ur_try_guide(float(k.get("guide_radius", 0.6)))
	var step := ur_heading * float(k.get("thread_speed", 6.0)) * delta
	if not guided:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(ur_head, ur_head + ur_heading * 0.4, MASK_WORLD, ex))
		if not hit.is_empty():
			var c := hit["collider"] as Node
			if c != null and (c.is_in_group("soft") or c.is_in_group("felt")):  # the needle sticks: ravel here
				ur_head = hit["position"]
				_ravel_at(hit["position"] - ur_heading * (FOOT_RADIUS + 0.15))
				return
			step = Vector3.ZERO  # a hard wall: the needle waits for you to steer away
	ur_head += step
	ur_used += step.length()
	if ur_head.distance_to(ur_points.back()) >= 0.3:
		ur_points.append(ur_head)
	ur_scale = lerpf(1.0, float(k.get("min_scale", 0.45)), clampf(ur_used / float(k.get("yarn_length", 18.0)), 0.0, 1.0))
	global_position = _ur_ball_pos(float(k.get("ball_lag", 1.2)))
	_knit_visuals(ur_points + [ur_head], ur_head, ur_heading)
	if ur_used >= float(k.get("yarn_length", 18.0)):
		_end_unravel(_ur_start, "Out of yarn: back where you started")


## The ball sits `lag` metres back along the yarn from the needle head.
func _ur_ball_pos(lag: float) -> Vector3:
	var poly := ur_points + [ur_head]
	var total := 0.0
	for i in poly.size() - 1:
		total += (poly[i] as Vector3).distance_to(poly[i + 1])
	var s := maxf(total - lag, 0.0)
	for i in poly.size() - 1:
		var a: Vector3 = poly[i]
		var b: Vector3 = poly[i + 1]
		var l := a.distance_to(b)
		if s <= l or i == poly.size() - 2:
			return a.lerp(b, clampf(s / maxf(l, 0.001), 0.0, 1.0))
		s -= l
	return ur_head


## Entering the first of a row of guide holes hands the steering to the yarn.
func _ur_try_guide(radius: float) -> void:
	for n in get_tree().get_nodes_in_group("guide_hole"):
		if int(n.get_meta("index", -1)) != 0:
			continue
		var p := (n as Node3D).global_position
		if Vector2(p.x - ur_head.x, p.z - ur_head.z).length() < radius and absf(p.y - ur_head.y) < 0.8:
			_ur_guide = n.get_meta("chain")
			_ur_gi = 1
			if _ur_guide.size() < 2:
				_ur_guide = []
			return


## Let go of RT or the needle stuck: Knit ravels back into a bear at `spot`, if there is floor and standing room; else he goes home.
func _ravel_at(spot: Vector3) -> void:
	var drop := float(_knit_cfg().get("ravel_drop", 1.5))
	var ex: Array[RID] = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.3, spot + Vector3.DOWN * (drop + 0.3), MASK_WORLD, ex))
	if not hit.is_empty() and hit["normal"].y > 0.7:
		var at: Vector3 = hit["position"] + Vector3.UP * (FOOT_HEIGHT * 0.5 + 0.02)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _capsule
		q.transform = Transform3D(Basis.IDENTITY, at)
		q.collision_mask = MASK_WORLD | MASK_EYE
		q.exclude = ex
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			_end_unravel(at, "Ravelled!")
			return
	_end_unravel(_ur_start, "No room to ravel: back where you started")


func _end_unravel(at: Vector3, msg: String) -> void:
	var heading := ur_heading
	_cancel_unravel()
	_set_form(Form.FOOT)
	global_position = at
	velocity = Vector3.ZERO
	facing = heading
	_knit_visuals([], at, Vector3.ZERO)
	_fx_ring(at - Vector3.UP * (FOOT_HEIGHT * 0.5 - 0.05), Color(yarn_col, 0.9), 1.6, 0.3)
	_say(msg, yarn_col)


func _cancel_unravel() -> void:
	unravelling = false
	ur_scale = 1.0
	ur_points = []
	_ur_guide = []
	_needle_t = -1.0
	if is_instance_valid(_yarn_line):
		_knit_visuals([], Vector3.ZERO, Vector3.ZERO)


func _start_tape() -> void:
	taping = true
	if dispenser != null:
		# from the dispenser's mouth, just above the floor: the trigger area sits 1 m up, and a tape that high
		# could never find a ledge within stick_drop below it
		var mouth: Vector3 = dispenser.get("mouth") if dispenser.get("mouth") != null else dispenser.global_position + Vector3.DOWN
		tape_head = mouth + Vector3.UP * 0.35
		tape_heading = dispenser.get_meta("facing", Vector3.FORWARD)
	else:  # the tape tool: lay it from Knit's feet, the way it's facing
		tape_head = global_position + Vector3.DOWN * (_half_height() - 0.35) + facing * 0.8
		tape_heading = facing
	tape_points = [tape_head]
	tape_len = 0.0
	_tape_t = 0.0
	velocity = Vector3.ZERO
	var q := PhysicsRayQueryParameters3D.create(tape_head, tape_head + Vector3.DOWN * 1.5, MASK_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	_tape_start = hit["collider"] if not hit.is_empty() else null
	var start_y := tape_head.y - 0.35
	if dispenser == null:
		start_y = global_position.y - _half_height()
	elif not hit.is_empty():
		start_y = hit["position"].y
	_find_bridge(start_y)
	if _tape_has_target:  # a bridge lies flush on both platforms: no gap, no step
		var dir := _tape_target - tape_head
		dir.y = 0.0
		dir = dir.normalized()
		tape_heading = dir
		var feet := Vector3(global_position.x, start_y, global_position.z)
		var space := get_world_3d().direct_space_state
		var ex: Array[RID] = [get_rid()]
		var ground := func(at: Vector3) -> bool:
			var q2 := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, MASK_WORLD, ex)
			return not space.intersect_ray(q2).is_empty()
		var edge := 0.0  # where the start platform ends, to the centimetre
		while edge < 4.0 and ground.call(feet + dir * edge):
			edge += 0.05
		while edge > 0.0 and not ground.call(feet + dir * edge):
			edge -= 0.01
		tape_head = feet + dir * maxf(edge - TAPE_OVERLAP, 0.0)
		tape_head.y = start_y + TAPE_LIFT
		var far := Vector3(_tape_target.x, start_y, _tape_target.z)  # and the far platform's near edge
		var back := 0.0
		while back < 0.5 and ground.call(far - dir * (back + 0.01)):
			back += 0.01
		_tape_target = far - dir * back + dir * TAPE_OVERLAP
		_tape_target.y = tape_head.y
		tape_points = [tape_head]
	else:  # steered tape: starts flat on the floor too, and only lifts once it is out over the gap
		var floor_at := func(at: Vector3) -> Dictionary:
			var ex2: Array[RID] = [get_rid()]
			return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(at.x, start_y + 0.3, at.z), Vector3(at.x, start_y - 0.3, at.z), MASK_WORLD, ex2))
		for k in 9:  # at the very edge, start from the last bit of floor
			if not (floor_at.call(tape_head) as Dictionary).is_empty():
				break
			tape_head -= tape_heading * 0.1
		tape_head.y = start_y + TAPE_LIFT
		tape_points = [tape_head]
	_tape_base = start_y
	_tape_rise = 0.0
	_say("Steer the tape with the stick. It sticks to the next ledge (Y to cancel)", Color(1.0, 0.85, 0.5))


const TAPE_OVERLAP := 0.22  # a bridge sticks down onto each platform, past its rounded edge
const TAPE_LIFT := 0.008  # tape lies flat on the floor: no lip to trip on
const TAPE_RISE := 0.3  # steered tape climbs this much over a gap, so it can reach a slightly higher ledge


## Look for a platform top at the start height across a gap, in a fan round the heading (nearest wins).
func _find_bridge(start_y: float) -> void:
	_tape_has_target = false
	var t: Dictionary = Rules.physics.get("tape", {})
	var rng := float(t.get("bridge_range", 12.0))
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = [get_rid()]
	var best := INF
	var o := tape_head
	for i in 21:  # 0, +5, -5, +10, -10 ... +-50 degrees
		var deg := ((i + 1) / 2) * 5.0 * (1.0 if i % 2 == 1 else -1.0)
		var dir := tape_heading.rotated(Vector3.UP, deg_to_rad(deg))
		var gap := 0
		var d := 0.75
		while d <= rng:
			var p := o + dir * d
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, start_y + 0.4, p.z), Vector3(p.x, start_y - 0.4, p.z), MASK_WORLD, ex)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				gap += 1
			else:
				if gap >= 3 and hit["normal"].y > 0.8 and absf(hit["position"].y - start_y) <= 0.12:
					if d < best:
						var goal := Vector3(hit["position"].x, tape_head.y, hit["position"].z)
						var line := PhysicsRayQueryParameters3D.create(tape_head, goal, MASK_WORLD, ex)
						if space.intersect_ray(line).is_empty():
							best = d
							_tape_target = goal
							_tape_has_target = true
				break
			d += 0.25


func _tape_step(f: InputFrame, delta: float) -> void:
	var t: Dictionary = Rules.physics.get("tape", {})
	if f.y_pressed:
		_end_tape(false)
		return
	var turn := float(t.get("turn_rate", 2.4)) * delta
	if _tape_has_target:
		var want := _tape_target - tape_head
		want.y = 0.0
		if want.length() < 0.15:
			tape_points.append(tape_head)
			_end_tape(true)
			return
		tape_heading = tape_heading.rotated(Vector3.UP, clampf(tape_heading.signed_angle_to(want, Vector3.UP), -turn, turn)).normalized()
	else:
		tape_heading = tape_heading.rotated(Vector3.UP, -f.move.x * turn).normalized()
	_tape_t += delta
	var ramp := lerpf(float(t.get("launch_frac", 0.55)), 1.0, clampf(_tape_t / float(t.get("launch_ramp", 0.6)), 0.0, 1.0))
	var step := tape_heading * float(t.get("speed", 7.0)) * ramp * delta
	var space := get_world_3d().direct_space_state
	var wall := PhysicsRayQueryParameters3D.create(tape_head, tape_head + tape_heading * 0.4, MASK_WORLD)
	if not space.intersect_ray(wall).is_empty():
		_end_tape(false)
		return
	tape_head += step
	tape_len += step.length()
	if not _tape_has_target:
		var ex: Array[RID] = [get_rid()]
		var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(tape_head + Vector3.UP * 0.2, tape_head + Vector3.DOWN * 0.2, MASK_WORLD, ex))
		if under.is_empty() or under["collider"] != _tape_start:
			_tape_rise = move_toward(_tape_rise, TAPE_RISE, step.length() * 0.22)
		tape_head.y = _tape_base + TAPE_LIFT + _tape_rise
	var last: Vector3 = tape_points.back()
	if tape_head.distance_to(last) >= 0.3:
		tape_points.append(tape_head)
	_tape_draw()
	if tape_len > 2.0 and not _tape_has_target:  # a bridge runs on to its overlap point instead
		var down := PhysicsRayQueryParameters3D.create(tape_head, tape_head + Vector3.DOWN * float(t.get("stick_drop", 0.8)), MASK_WORLD)
		var hit := space.intersect_ray(down)
		if not hit.is_empty() and hit["collider"] != _tape_start and not (hit["collider"] as Node).is_in_group("tape"):
			tape_points.append(tape_head)
			_tape_touch_down(hit["position"].y + TAPE_LIFT)
			_end_tape(true)
			return
	if tape_len > float(t.get("max_length", 26.0)):
		_end_tape(false)


func _end_tape(stuck: bool) -> void:
	taping = false
	if is_instance_valid(_tape_ribbon):
		_tape_ribbon.queue_free()
	_tape_ribbon = null
	if stuck:
		var level := get_tree().get_first_node_in_group("level")
		if level != null:
			level.call("build_tape", tape_points.duplicate())
		_say("Stuck! Walk across the tape", Color(1.0, 0.85, 0.5))
		_play(_snd_crack, 1.6, -6.0)
	else:
		_say("The tape snapped back", Color(0.85, 0.85, 0.85))
	tape_points = []


func _tape_draw() -> void:
	if not is_instance_valid(_tape_ribbon):
		_tape_ribbon = MeshInstance3D.new()
		_tape_ribbon.material_override = LevelBuilder.tape_material()
		_tape_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(_tape_ribbon)
		_tape_ribbon.global_transform = Transform3D.IDENTITY
	_tape_ribbon.mesh = LevelBuilder.tape_ribbon(tape_points + [tape_head])


## The steered tape has found a ledge: run it on in a gentle slope until it lies flat on it.
func _tape_touch_down(y: float) -> void:
	var run := clampf((tape_head.y - y) * 3.0, 0.4, 2.2)
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = [get_rid()]
	while run > 0.3:
		var at := tape_head + tape_heading * run
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, y + 0.3, at.z), Vector3(at.x, y - 0.3, at.z), MASK_WORLD, ex))
		if not down.is_empty():
			break
		run -= 0.1
	tape_points.append(Vector3(tape_head.x + tape_heading.x * run, y, tape_head.z + tape_heading.z * run))


## A press-stud snapping shut: Button's blink start and end.
func _fx_snap(pos: Vector3) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.28
	cyl.bottom_radius = 0.32
	cyl.height = 0.06
	var r := _fx_mesh(cyl, Color(0.85, 0.88, 0.92, 1.0), pos)
	if r.is_empty():
		return
	var mi: MeshInstance3D = r[0]
	var mat: StandardMaterial3D = r[1]
	var stud := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.12
	stud.mesh = sm
	stud.material_override = mat
	mi.add_child(stud)
	stud.position.y = 0.05
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 1.1, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.15)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)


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
	if (_rt_edge if character == "taw" else f.b_pressed) and charge_ready and can("charge"):  # Taw: RT charges in the air, B blinks
		_charge_begin(false)
		_charge_update(f, delta, false)
		return
	if dash_t > 0.0:
		dash_t -= delta
		velocity.y = 0.0  # the dash flies flat
		if dash_t <= 0.0:
			velocity.x *= dash_exit_mult
			velocity.z *= dash_exit_mult
	else:
		var g: float = Rules.gravity_up if velocity.y > 0.0 else Rules.gravity_down
		if glide_t > 0.0:
			glide_t -= delta
			g *= glide_gravity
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
	glide_t = 0.0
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
		if character == "taw" and not charge_on_ground:  # Taw hangs: never rises, sinks very slowly
			velocity.y = -float(Rules.physics.get("taw", {}).get("charge_fall_speed", 1.2))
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
	var held := _rt_prev if character == "taw" else (f.b_held or (f.checker_held and not can("swing")))
	if not held:  # no auto-launch: you choose the moment
		velocity = charge_dir * speed
		if not charge_on_ground:
			dash_t = dash_time
			_bounce_armed = character == "taw"  # land and tap A in time: the combo bounce
			_combo("charge")
		glide_t = glide_time
		_end_charge()
		_play(_snd_crack, 0.5, lerpf(-10.0, -2.0, t))
		_play(_snd_whizz, lerpf(0.9, 1.25, t), lerpf(-8.0, 0.0, t))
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
	var armed_floor := _bounce_armed and best_n.y > 0.7
	if best_vn > -2.0 and not armed_floor:
		return  # grazing touch
	if armed_floor:
		_bounce_off_t = tap_after + 0.05
	var was_dashing := dashing()
	dash_t = 0.0
	glide_t = 0.0
	# Tap at impact: tapped in the window = PERFECT. Untapped walls rebound (GOOD), untapped floors land.
	var grade := Grade.PASSIVE
	if tapped:
		grade = Grade.PERFECT
	elif absf(best_n.y) < 0.7:
		grade = Grade.GOOD
	_rebound(v_before, best_n, grade, best_c)
	if absf(best_n.y) < 0.7 and velocity.dot(best_n) > 1.0:  # sprang off a wall (felt, track and smashed glass don't)
		if was_dashing:
			_dash_rebound(v_before, best_n, grade)
		_slam(best_n, clampf(-best_vn / 24.0, 0.2, 1.0))
	if grade != Grade.PERFECT:
		late_t = 0.0
		late_v = v_before
		late_n = best_n
		late_collider = best_c


## Charging, or still flying / rolling fast from a charge.
func dashing() -> bool:
	return dash_t > 0.0 or glide_t > 0.0


## A charged ball springs straight back off a wall with nearly all its speed, a little lift, and flies flat again.
func _dash_rebound(v_in: Vector3, n: Vector3, grade: Grade) -> void:
	var r: Dictionary = Rules.physics["marble"].get("dash_rebound", {})
	if grade != Grade.PERFECT:
		var flat_n := Vector3(n.x, 0.0, n.z).normalized()
		var flat := Vector3(v_in.x, 0.0, v_in.z)
		flat = (flat - 2.0 * flat.dot(flat_n) * flat_n) * float(r.get("keep_speed", 0.92))
		velocity = Vector3(flat.x, maxf(velocity.y, float(r.get("lift", 4.5))), flat.z)
		freeze_ticks = 5
	glide_t = glide_time * float(r.get("glide_frac", 0.6))
	facing = Vector3(velocity.x, 0.0, velocity.z).normalized()
	_play(_snd_whizz, 1.35, -6.0)
	fov_kick += 6.0
	shake_request = maxf(shake_request, 0.16)


## Wall hit (visual only): the ball squashes flat against the wall, then springs out long and wobbles back to round.
func _slam(n: Vector3, strength: float) -> void:
	_slam_t = 0.0
	_slam_n = n
	_slam_k = strength
	var at := global_position - n * MARBLE_RADIUS
	for k in 2:
		var ring := _fx_ring(at + n * 0.04, Color(1.0, 0.95, 0.75, 0.9), (1.6 + 1.4 * k) * (0.6 + 0.6 * strength), 0.22 + 0.14 * k)
		if ring != null:
			ring.global_basis = _basis_from_up(n).scaled_local(Vector3(0.4, 1.0, 0.4))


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
	if _bounce_armed and not is_wall and grade == Grade.PERFECT and not jelly:  # Taw's combo bounce
		_bounce_armed = false
		out.y = Rules.jump_velocity * float(Rules.physics.get("taw", {}).get("bounce_jump_mult", 1.6))
		var ring := _fx_ring(global_position - Vector3.UP * (MARBLE_RADIUS - 0.04), Color(1.0, 0.85, 0.25, 0.95), 4.5, 0.6)
		if ring != null:
			ring.add_to_group("bounce_ring")
		_say("BOUNCE!", GOLD)
	if out.length() > max_speed:
		out = out.normalized() * max_speed
	velocity = out

	var hit_pos := global_position - n * MARBLE_RADIUS
	var loud := clampf(absf(vn) / 20.0, 0.0, 1.0)
	match grade:
		Grade.PERFECT:
			_combo("perfect")
			perfect_chain += 1
			_refill_air()
			_eye_wide = 1.0
			var semis: int = CHAIN_SEMITONES[mini(perfect_chain - 1, CHAIN_SEMITONES.size() - 1)]
			_play(_snd_crack, randf_range(0.97, 1.03), lerpf(-6.0, 2.0, loud))
			_play(_snd_chime, pow(2.0, semis / 12.0), -4.0)
			if perfect_chain == 8:
				_say("OCTAVE!  x8 PERFECT", GOLD)
			else:
				_say("PERFECT x%d" % perfect_chain, GOLD)
			_burst(hit_pos, GOLD, 2.2)
			_fx_ring(hit_pos, Color(1.0, 0.9, 0.4, 0.9), 2.8, 0.3)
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
	if not on_floor and pop_ready:  # one pop per airtime (landing, a perfect or a fling gives it back)
		pop_ready = false
		velocity.y = maxf(velocity.y, sqrt(2.0 * Rules.gravity_up * pop_height))
		jump_cut_done = true
		_play(_snd_crack, 1.3, -12.0)
		_combo("pop")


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


func add_checker(style: Dictionary = {}) -> bool:
	if checker_stack >= checker_max:
		return false
	checker_stack += 1
	if not style.is_empty():
		button_styles.append(style)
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
	stamping = false  # a blink cancels a Tap Down
	_hop_t = 0.0
	if not snapped and not is_on_floor():  # an air blink carries you on with a little hop, ready for the next move
		var hv := Vector3(zip_velocity.x, 0.0, zip_velocity.z)
		var along := maxf(hv.dot(dir), run_speed * 0.8)
		hv = hv - dir * hv.dot(dir) + dir * along
		zip_velocity = Vector3(hv.x, maxf(zip_velocity.y, BLINK_HOP), hv.z)
		_combo("blink")
	invuln = blink_invuln + float(zip_total) / 120.0
	king_cooldown = blink_cooldown
	_play(_snd_crack, 3.0, -18.0)  # soft whoosh
	_ghost(from, 0.0, 0.7, 1.25)  # an echo left at the start that swells and fades
	_fx_streak(from, target, Color(1.0, 0.95, 0.75, 0.9), 0.3, 0.22)
	_fx_ring(from - Vector3.UP * (_half_height() - 0.05), Color(1.0, 0.9, 0.5, 0.8), 1.8, 0.35)
	_fx_snap(from - Vector3.UP * (_half_height() - 0.02))
	_blink_through_thin(from, target)


func _zip_step() -> void:
	zip_ticks -= 1
	var k := 1.0 - float(zip_ticks) / float(zip_total)
	var e := 1.0 - pow(1.0 - k, 3.0)  # fast out, gentle in
	global_position = zip_from.lerp(zip_to, e)
	_ghost(global_position, k)  # a ghost every tick: a solid, glowing trail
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
## The look of the next button out of the hand.
func next_button() -> Dictionary:
	return button_styles.back() if not button_styles.is_empty() else LevelBuilder.button_style(false)


func _checker_drop() -> void:
	if checker_stack <= 0 and not infinite_checkers:
		_say("Out of buttons! Land on loose ones to pick them up", Color(0.7, 0.7, 0.7))
		_play(_snd_crack, 0.4, -16.0)
		return
	var level := get_tree().get_first_node_in_group("level")
	if level == null:
		return
	var style := next_button()
	LevelBuilder.next_style = style
	if button_styles.is_empty():
		LevelBuilder.button_style(true)
	else:
		button_styles.pop_back()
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
	_btn_hide = 0.25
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
	bark("death")
	died.emit()


func respawn(xf: Transform3D, stack: int) -> void:
	stamping = false
	_hop_t = 0.0
	combo_n = 0
	pin_aiming = false
	_cancel_unravel()
	_set_form(Form.FOOT, true)
	global_transform = xf
	if character == "taw":
		_set_form(Form.MARBLE, true)
	velocity = Vector3.ZERO
	facing = -xf.basis.z
	_end_charge()
	_bounce_armed = false
	_sleeping = false
	_sleep_ok = false
	_reel_ok = false
	dash_t = 0.0
	glide_t = 0.0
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
	latched = false
	_roll_latched = false
	_hook_used = false
	_ram_t = 0.0
	_b_pend = false
	curl_toggled = false
	wheel_open = false
	pin_out = false
	pin_target_ok = false
	if taping:
		_end_tape(false)
	_cut_cancel()
	if _yarn != null:
		_yarn.reset()
	_limb_out = 1.0
	_pop_offset = 0.0
	_flip_t = -1.0
	# face the way you respawn, with nothing left over from the fall: no spin, lean or tilt, standing pose
	_visual.rotation = Vector3(0.0, atan2(facing.x, facing.z), 0.0)
	_last_yaw = _visual.rotation.y
	_turn_tilt = 0.0
	if _spin != null:
		_spin.basis = Basis.IDENTITY
	if is_instance_valid(_knit_anim):
		_knit_clip = ""
		_knit_play("idle", 0.0)
	camera_reset_yaw = atan2(facing.x, facing.z) + PI  # initial view hint; the rig preserves the player's angle on retries
	checker_stack = stack
	button_styles = button_styles.slice(0, stack)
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
					if node.is_in_group("placed_checker"):  # landing on a button: a springy boing and a puff
						_play(_snd_chime, 0.62, -10.0)
						_play(_snd_crack, 0.7, -16.0)
						_fx_ring(global_position - Vector3.UP * (_half_height() - 0.05), Color(1, 1, 1, 0.7), 1.6, 0.25)
						shake_request = maxf(shake_request, 0.06)
	_prev_on_floor = now


func _refill_air() -> void:
	charge_ready = true
	air_jumps_left = air_jumps_max
	pop_ready = true
	hop_ready = true
	stamp_ready = true
	_sleep_ok = false
	_sleeping = false


## Y in the air. Stick held: En Passant, a quick sideways (any way) hop with a little lift. Stick neutral: Tap Down,
## a straight stamp to the ground that sends out a shockwave when you land.
func _pawn_move(f: InputFrame) -> void:
	var pm: Dictionary = Rules.physics.get("pawn_moves", {})
	var wish := _wish_dir(f.move)
	if f.move.length() >= 0.3 and wish.length() > 0.01:
		if not hop_ready:
			return
		var ep: Dictionary = pm.get("en_passant", {})
		hop_ready = false
		stamping = false
		_hop_dir = Vector3(wish.x, 0.0, wish.z).normalized()
		_hop_keep = Vector3(velocity.x, 0.0, velocity.z)
		_hop_t = float(ep.get("time", 0.14))
		velocity.y = maxf(velocity.y, float(ep.get("hop_up", 4.0)))
		facing = _hop_dir
		_ghost(global_position, 0.0, 0.35, 1.0)
		_play(_snd_crack, 2.2, -14.0)
		_combo("hop")
	else:
		if not stamp_ready or stamping:
			return
		stamp_ready = false
		stamping = true
		_hop_t = 0.0
		velocity = Vector3(0.0, -float(pm.get("tap_down", {}).get("speed", 25.0)), 0.0)
		_play(_snd_crack, 0.8, -12.0)
		_combo("stamp")


## Landing from a Tap Down: a shockwave that bumps buttons and breaks glass in reach.
func _stamp_land() -> void:
	stamping = false
	var r := float(Rules.physics.get("pawn_moves", {}).get("tap_down", {}).get("shockwave_radius", 2.0))
	var feet := global_position - Vector3.UP * (_half_height() - 0.1)
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = r
	q.shape = sph
	q.transform = Transform3D(Basis.IDENTITY, feet)
	q.collision_mask = MASK_WORLD
	q.exclude = [get_rid()]
	var hit_count := 0
	for h in get_world_3d().direct_space_state.intersect_shape(q, 32):
		var c := h["collider"] as Node
		if c == null:
			continue
		if c.is_in_group("glass") and c.has_method("shatter"):
			c.call("shatter")
			hit_count += 1
		elif c.has_method("bump"):
			c.call("bump")
			hit_count += 1
	_fx_ring(feet, Color(1.0, 0.95, 0.8, 0.9), r * 1.4, 0.3)
	_burst(feet, Color(1, 1, 1, 0.8), 1.6)
	_play(_snd_crack, 0.55, -2.0)
	shake_request = maxf(shake_request, 0.25)
	stamp_landed.emit(hit_count)


## One move in a chain. A combo is every move since you last stood on the ground; from 2 moves up each one
## rings the next note of the scale, sparkles a little bigger and calls out the count.
func _combo(move: String) -> void:
	if move == "jump":
		combo_n = 0
	combo_n += 1
	combo_best = maxi(combo_best, combo_n)
	_combo_last = move
	if combo_n < 2 or move == "perfect":  # perfects call out their own chain
		return
	var semis: int = CHAIN_SEMITONES[mini(combo_n - 2, CHAIN_SEMITONES.size() - 1)]
	_play(_snd_chime, pow(2.0, semis / 12.0) * 0.5, -12.0 + minf(combo_n, 8.0))
	var col := Color(0.5, 0.9, 1.0).lerp(GOLD, clampf(float(combo_n - 2) / 5.0, 0.0, 1.0))
	_say("%s  x%d" % [COMBO_NAMES.get(move, move), combo_n], col)
	_burst(global_position, col, 0.8 + 0.15 * minf(combo_n, 8.0))
	fov_kick += minf(float(combo_n), 6.0) * 0.6


## Back on the ground: a combo of 3 or more gets a closing call-out.
func _combo_land() -> void:
	if combo_n >= 3:
		_say("COMBO x%d!" % combo_n, GOLD)
		_play(_snd_chime, 2.0, -8.0)
		_fx_ring(global_position - Vector3.UP * (_half_height() - 0.05), Color(1.0, 0.9, 0.4, 0.9), 2.4, 0.35)
	combo_n = 0
	_combo_last = ""


func _set_form(new_form: Form, instant: bool = false) -> void:
	if new_form == form:
		return
	form = new_form
	var drop := FOOT_HEIGHT * 0.5 - MARBLE_RADIUS
	if form == Form.MARBLE and not instant and not is_on_floor():
		_combo("curl")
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
		glide_t = 0.0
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


## A line for this event (deterministic: cycles through the character's list), subtitled and babbled.
func bark(event: String) -> void:
	var n: int = _bark_counts.get(event, 0)
	_bark_counts[event] = n + 1
	var text := Babble.line(character, event, n)
	if text == "":
		return
	barked.emit(text, character)
	if _snd_bark == null:
		_snd_bark = AudioStreamPlayer.new()
		add_child(_snd_bark)
	_snd_bark.stream = Babble.stream(character, text)
	_snd_bark.play()


func _idle_watch(f: InputFrame, delta: float) -> void:
	var busy := f.move.length() > 0.05 or f.jump_held or f.jump_pressed or f.curl_held or f.curl_toggle_pressed or f.ball_held \
		or f.b_held or f.b_pressed or f.checker_held or f.checker_pressed or f.y_held or f.y_pressed or f.restart or f.fire_pressed \
		or f.wheel_held or f.tool_cycle != 0 or f.tool_direct != "" or f.color_pressed
	var still := is_on_floor() and Vector2(velocity.x, velocity.z).length() < 0.3 and not charging and not latched and not unravelling
	if busy or not still:
		_idle_input_t = 0.0
		if idle_anim != "":
			_idle_cancel()
		return
	_idle_input_t += delta
	if idle_anim == "" and _idle_input_t >= idle_delay and _visual != null:
		_idle_count += 1
		_idle_anim_t = 0.0
		_idle_spin = 0.0
		_idle_base_y = _visual.rotation.y
		match character:
			"yeoyo":
				idle_anim = "tangle" if _idle_count % 3 == 0 else "trick"
			"taw":
				idle_anim = "spin"
			_:
				idle_anim = "scarf"
				_idle_scarf = MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.1, 1.0, 0.03)
				_idle_scarf.mesh = bm
				var sm := StandardMaterial3D.new()
				sm.albedo_color = Color(0.9, 0.3, 0.35)
				_idle_scarf.material_override = sm
				_visual.add_child(_idle_scarf)


func _idle_cancel() -> void:
	if idle_anim == "":
		return
	idle_anim = ""
	_idle_input_t = 0.0
	if is_instance_valid(_idle_scarf):
		_idle_scarf.queue_free()
	_idle_scarf = null
	if _visual != null:
		_visual.rotation.x = 0.0
		_visual.rotation.z = 0.0


## Pose overlay applied after the normal visuals; never touches physics state.
func _idle_visual(delta: float) -> void:
	if idle_anim == "" or _visual == null:
		return
	_idle_anim_t += delta
	var t := _idle_anim_t
	var dur := 4.5
	match idle_anim:
		"trick":  # swing the cord arm round and round
			dur = 4.0
			if _shoulders.size() == 2:
				_shoulders[1].rotation.z = 2.0 + sin(t * 10.0) * 0.6
			if _yo_wheel != null:
				_yo_wheel.rotation.x += 12.0 * delta
		"tangle":  # wobble, trip over the cord, lie there, untangle, huff
			dur = 3.8
			var tilt := 0.0
			if t < 1.2:
				tilt = sin(t * 14.0) * 0.12
			elif t < 1.5:
				tilt = lerpf(0.0, 1.5, (t - 1.2) / 0.3)
			elif t < 3.0:
				tilt = 1.5 + sin(t * 18.0) * 0.1
			elif t < 3.6:
				tilt = lerpf(1.5, 0.0, (t - 3.0) / 0.6)
			_visual.rotation.z = tilt
		"spin":  # faster and faster, then dizzy
			if t < 3.0:
				_idle_spin += lerpf(2.0, 30.0, pow(t / 3.0, 2.0)) * delta
			var k := clampf((t - 3.0) / 1.5, 0.0, 1.0)
			_visual.rotation.y = _idle_base_y + _idle_spin
			_visual.rotation.z = sin(t * 7.0) * 0.18 * (1.0 - k) if t > 3.0 else 0.0
			_visual.rotation.x = cos(t * 5.0) * 0.12 * (1.0 - k) if t > 3.0 else 0.0
		_:  # knit a tiny scarf, then hold it up
			if is_instance_valid(_idle_scarf):
				var g := clampf(t / 3.0, 0.05, 1.0)
				_idle_scarf.scale = Vector3(1.0, g * 0.5, 1.0)
				_idle_scarf.position = Vector3(0.0, 0.55 - g * 0.25, 0.3)
			_visual.rotation.z = sin(t * 6.0) * 0.05
	if t >= dur:
		_idle_cancel()
		bark("idle")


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
	_build_character()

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
	quad.size = Vector2(0.38, 0.38)
	_clock_mat = ShaderMaterial.new()
	_clock_mat.shader = load("res://shaders/radial_fill.gdshader")
	_clock = _mesh(quad, _clock_mat, self, Vector3.ZERO)
	_clock.top_level = true
	_clock.visible = false

func _build_character() -> void:
	if character == "knit":
		_build_knit()
	elif character == "yeoyo":
		_build_yeoyo()
	elif character == "button":
		_build_button()
	else:
		_build_taw()


## Taw: fused cobalt glass with an amber cat's-eye and floating, handmade gloves and sneakers.
func _build_taw() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	_body = Node3D.new()
	_visual.add_child(_body)
	_body.position.y = 0.25
	_spin = Node3D.new()
	_body.add_child(_spin)

	# glass: deep cobalt, glossy, slightly refractive
	var glass := SphereMesh.new()
	glass.radius = MARBLE_RADIUS
	glass.height = MARBLE_RADIUS * 2.0
	glass.radial_segments = 48
	glass.rings = 24
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.albedo_color = Color(0.25, 0.65, 0.95, 0.18)
	_glass_mat.roughness = 0.06
	_glass_mat.metallic_specular = 1.0
	_glass_mat.clearcoat_enabled = true
	_glass_mat.clearcoat = 1.0
	_glass_mat.clearcoat_roughness = 0.0
	_glass_mat.rim_enabled = true
	_glass_mat.rim = 0.25
	_glass_mat.rim_tint = 0.2
	_glass_mat.refraction_enabled = false
	_glass_mat.refraction_scale = 0.06
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(0.05, 0.15, 0.5)
	_glass_mat.emission_energy_multiplier = 0.0

	# Opaque fused-glass core avoids overlapping transparent ribbons and their sorting artefacts.
	var core := SphereMesh.new()
	core.radius = MARBLE_RADIUS * 0.985
	core.height = core.radius * 2.0
	core.radial_segments = 48
	core.rings = 24
	var core_mat := ShaderMaterial.new()
	core_mat.shader = preload("res://shaders/taw_glass_core.gdshader")
	_mesh(core, core_mat, _spin, Vector3.ZERO)
	_mesh(glass, _glass_mat, _spin, Vector3.ZERO)
	var ink := _unshaded(Color("172539"))
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("e0ae56")
	brass.metallic = 0.75
	brass.roughness = 0.24
	# A layered amber iris: dark outline, fine brass bezel, radial fibres and a slit pupil.
	_iris_mat = StandardMaterial3D.new()
	_iris_mat.albedo_color = EYE_COLORS[""]
	_iris_mat.roughness = 0.2
	_iris_mat.emission_enabled = true
	_iris_mat.emission = EYE_COLORS[""] * 0.5
	_iris = Node3D.new()
	_spin.add_child(_iris)
	_iris.position = Vector3(0, 0.075, 0.465)
	_iris.scale.z = 0.3
	_yo_pad(_iris, ink, Vector3(0, 0, -0.025), Vector3(0.268, 0.268, 0.23), 64)
	_yo_pad(_iris, brass, Vector3.ZERO, Vector3(0.25, 0.25, 0.245), 64)
	_yo_pad(_iris, _iris_mat, Vector3(0, 0, 0.035), Vector3(0.232, 0.232, 0.25), 64)
	var fibre := _unshaded(Color("a65b25"))
	for i in 32:
		var a := TAU * float(i) / 32.0
		var inner := Vector3(cos(a) * 0.148, sin(a) * 0.148, 0.239)
		var outer := Vector3(cos(a + 0.045) * 0.212, sin(a + 0.045) * 0.212, 0.145)
		_yo_thread(_iris, fibre if i % 3 else brass, inner, outer, 0.003)
	var pupil_m := SphereMesh.new()
	pupil_m.radius = 0.11
	pupil_m.height = 0.22
	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.03, 0.02, 0.05)
	pupil_mat.roughness = 0.1
	_pupil = _mesh(pupil_m, pupil_mat, _spin, Vector3(0, 0.075, 0.553))
	_pupil.scale = Vector3(0.35, 1.0, 0.3)
	var shine := _unshaded(Color("fff9e8"))
	_yo_pad(_iris, shine, Vector3(-0.065, 0.085, 0.43), Vector3(0.035, 0.046, 0.018))
	_yo_pad(_iris, shine, Vector3(0.05, -0.07, 0.43), Vector3(0.014, 0.02, 0.012))
	# A short asymmetric smile and a raised brow give the single eye a friendly expression.
	var smile := Node3D.new()
	_spin.add_child(smile)
	smile.position = Vector3(0, -0.275, 0.49)
	var smile_mat := _unshaded(Color("c4e6ed"))
	smile_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_yo_stroke(smile, smile_mat, Vector2(-0.12, 0.015), Vector2(0.015, -0.075), Vector2(0.13, 0.03), 0.018)
	var brow := Node3D.new()
	_spin.add_child(brow)
	brow.position = Vector3(0, 0.365, 0.355)
	_yo_stroke(brow, ink, Vector2(-0.14, 0), Vector2(0, 0.06), Vector2(0.14, 0.012), 0.023)
	# Curved studio glints sit on the glass surface and rotate with the marble.
	var streak := SurfaceTool.new()
	streak.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var vertices: Array[Vector3] = []
		for t in [float(i) / 20.0, float(i + 1) / 20.0]:
			var y: float = 0.16 + t * 0.2
			var width: float = 0.014 * sin(PI * t) + 0.001
			for side in [-1.0, 1.0]:
				var x: float = -0.32 + t * 0.06 + width * side
				vertices.append(Vector3(x, y, sqrt(maxf(0.0, 0.504 * 0.504 - x * x - y * y))))
		for index in [0, 1, 2, 2, 1, 3]:
			streak.set_normal(vertices[index].normalized())
			streak.add_vertex(vertices[index])
	var streak_mat := _unshaded(Color("e9faff"))
	streak_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(streak.commit(), streak_mat, _spin, Vector3.ZERO)

	# Floating tailored gloves and oxblood sneakers tuck into the marble on the existing rig.
	var cream := _yo_mat(CraftMat.felt(Color("fff1d9")))
	var glove_mat := _yo_mat(CraftMat.felt(Color("f3eee1")))
	var navy := _yo_mat(CraftMat.felt(Color("253c60")))
	var red := _yo_mat(CraftMat.felt(Color("aa3b47")))
	var thread := _yo_mat(CraftMat.felt(Color("b7a78d")))
	var gold_trim := _yo_mat(CraftMat.felt(Color("d6a84e")))
	_limbs_root = Node3D.new()
	_body.add_child(_limbs_root)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		_limbs_root.add_child(hip)
		hip.position = Vector3(0.2 * side, -0.36, 0.0)
		var knee := Node3D.new()
		hip.add_child(knee)
		knee.position = Vector3(0, -0.3, 0)
		var foot := Node3D.new()
		knee.add_child(foot)
		foot.position = Vector3(0, -0.25, 0.05)
		_yo_build_shoe(foot, side, red, cream, navy, gold_trim)
		_hips.append(hip)
		_knees.append(knee)
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		_limbs_root.add_child(sh)
		sh.position = Vector3(0.48 * side, 0.0, 0.0)
		var glove := Node3D.new()
		sh.add_child(glove)
		glove.position = Vector3(0, -0.25, 0)
		_yo_build_glove(glove, side, glove_mat, cream, thread, navy)
		sh.rotation.z = 0.5 * side
		_shoulders.append(sh)

	# Promotion trinket: the King's crown floats above the glass.
	_crown_top = Node3D.new()
	_body.add_child(_crown_top)
	_crown_top.position = Vector3(0, 0.5, 0)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.metallic = 1.0
	gold.roughness = 0.2
	var cband := TorusMesh.new()
	cband.inner_radius = 0.12
	cband.outer_radius = 0.17
	_mesh(cband, gold, _crown_top, Vector3.ZERO)
	var cspike := CylinderMesh.new()
	cspike.top_radius = 0.0
	cspike.bottom_radius = 0.045
	cspike.height = 0.14
	for i in 5:
		var ang := TAU * float(i) / 5.0
		_mesh(cspike, gold, _crown_top, Vector3(cos(ang) * 0.145, 0.08, sin(ang) * 0.145))
	_crown_top.visible = false


## Knit: a ball wound from candy-coloured glass thread round a softly glowing core, with a big friendly
## cartoon face and floating glass mitts and boots (no limbs). Its glowing thread points its charges.
func _build_knit() -> void:
	_knit_model = null
	_knit_anim = null
	_knit_clip = ""
	_visual = Node3D.new()
	add_child(_visual)
	_body = Node3D.new()
	_visual.add_child(_body)
	_body.position.y = 0.25
	_spin = Node3D.new()
	_body.add_child(_spin)

	# the glowing core and a clear glass skin (glows brighter while charging)
	var core := SphereMesh.new()
	core.radius = 0.3
	core.height = 0.6
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = yarn_col.lightened(0.35)
	core_mat.emission_enabled = true
	core_mat.emission = yarn_col
	core_mat.emission_energy_multiplier = 0.6
	_mesh(core, core_mat, _spin, Vector3.ZERO)
	var skin := SphereMesh.new()
	skin.radius = MARBLE_RADIUS * 0.95
	skin.height = MARBLE_RADIUS * 1.9
	skin.radial_segments = 40
	skin.rings = 20
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.albedo_color = Color(0.96, 0.9, 1.0, 0.16)
	_glass_mat.roughness = 0.0
	_glass_mat.metallic_specular = 1.0
	_glass_mat.clearcoat_enabled = true
	_glass_mat.clearcoat = 1.0
	_glass_mat.rim_enabled = true
	_glass_mat.rim = 0.4
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(1.0, 0.6, 0.85)
	_glass_mat.emission_energy_multiplier = 0.0
	_mesh(skin, _glass_mat, _spin, Vector3.ZERO)

	# glass yarn wound loosely round and round in one colour (shades vary a little), some loops standing proud
	var thread := TorusMesh.new()
	thread.inner_radius = 0.45
	thread.outer_radius = 0.51
	thread.rings = 48
	thread.ring_segments = 8
	var tmat := StandardMaterial3D.new()
	tmat.vertex_color_use_as_albedo = true
	tmat.roughness = 0.08
	tmat.metallic_specular = 1.0
	tmat.clearcoat_enabled = true
	tmat.clearcoat = 1.0
	thread.material = tmat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = thread
	var count := 42
	mm.instance_count = count
	for w in count:
		var yy := 1.0 - (float(w) + 0.5) / float(count) * 2.0
		var rr := sqrt(maxf(0.0, 1.0 - yy * yy))
		var th := float(w) * 2.39996
		var n := Vector3(cos(th) * rr, yy, sin(th) * rr).normalized()
		var x := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
		var z := x.cross(n).normalized()
		var sc := 0.97 + 0.09 * absf(sin(float(w) * 1.7))  # loose: some loops sit proud of the ball
		var off := n * 0.02 * sin(float(w) * 3.1)
		mm.set_instance_transform(w, Transform3D(Basis(x * sc, n * sc, z * sc), off))
		var shade := 0.14 * sin(float(w) * 2.3)
		mm.set_instance_color(w, yarn_col.lightened(shade) if shade > 0.0 else yarn_col.darkened(-shade))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	_spin.add_child(mmi)

	# a big friendly cartoon face: shiny eyes, rosy cheeks, a happy open mouth
	var face := Node3D.new()
	_spin.add_child(face)
	var eyes := Node3D.new()
	face.add_child(eyes)
	eyes.position = Vector3(0, 0.1, 0.5)  # out on the surface, in front of the threads
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1, 1, 1)
	white.roughness = 0.15
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.12, 0.08, 0.2)
	ink.roughness = 0.1
	var eye_m := SphereMesh.new()
	eye_m.radius = 0.14
	eye_m.height = 0.28
	var pupil_m := SphereMesh.new()
	pupil_m.radius = 0.065
	pupil_m.height = 0.14
	var shine_m := SphereMesh.new()
	shine_m.radius = 0.024
	shine_m.height = 0.048
	var shine_mat := _unshaded(Color(1, 1, 1, 1))
	for side in [-1.0, 1.0]:
		var e := _mesh(eye_m, white, eyes, Vector3(0.15 * side, 0, 0))
		e.scale = Vector3(1.0, 1.0, 0.55)
		var pp := _mesh(pupil_m, ink, eyes, Vector3(0.15 * side + 0.01, -0.01, 0.055))
		pp.scale = Vector3(1.0, 1.1, 0.5)
		_mesh(shine_m, shine_mat, eyes, Vector3(0.15 * side + 0.035, 0.035, 0.09))
		_mesh(shine_m, shine_mat, eyes, Vector3(0.15 * side - 0.01, -0.035, 0.088)).scale = Vector3.ONE * 0.55
	_iris = eyes  # blinks (squash), widens on a perfect, narrows while charging
	_pupil = Node3D.new()
	face.add_child(_pupil)
	var mouth_m := SphereMesh.new()
	mouth_m.radius = 0.07
	mouth_m.height = 0.14
	var mouth := _mesh(mouth_m, ink, face, Vector3(0, -0.12, 0.5))
	mouth.scale = Vector3(1.3, 0.75, 0.35)
	var tongue := _mesh(mouth_m, _unshaded(Color(1.0, 0.45, 0.55, 1.0)), face, Vector3(0, -0.145, 0.515))
	tongue.scale = Vector3(0.7, 0.35, 0.3)
	var cheek_m := SphereMesh.new()
	cheek_m.radius = 0.07
	cheek_m.height = 0.14
	var cheek_mat := _unshaded(Color(1.0, 0.45, 0.6, 0.55))
	for side in [-1.0, 1.0]:
		var ch := _mesh(cheek_m, cheek_mat, face, Vector3(0.29 * side, -0.05, 0.44))
		ch.scale = Vector3(1.2, 0.7, 0.4)

	# floating glass boots and mitts (no limbs): they swing, bob and tuck exactly like the old legs
	_iris_mat = StandardMaterial3D.new()  # mitts take your latest piece's colour
	_iris_mat.albedo_color = Color(0.3, 0.88, 0.92)
	_iris_mat.roughness = 0.05
	_iris_mat.metallic_specular = 1.0
	_iris_mat.clearcoat_enabled = true
	_iris_mat.clearcoat = 1.0
	_iris_mat.emission_enabled = true
	_iris_mat.emission = Color(0.3, 0.88, 0.92) * 0.25
	var boot_mat := StandardMaterial3D.new()
	boot_mat.albedo_color = Color(1.0, 0.45, 0.72)
	boot_mat.roughness = 0.05
	boot_mat.metallic_specular = 1.0
	boot_mat.clearcoat_enabled = true
	boot_mat.clearcoat = 1.0
	boot_mat.emission_enabled = true
	boot_mat.emission = Color(1.0, 0.45, 0.72) * 0.25
	_limbs_root = Node3D.new()
	_body.add_child(_limbs_root)
	var boot := SphereMesh.new()
	boot.radius = 0.14
	boot.height = 0.28
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		_limbs_root.add_child(hip)
		hip.position = Vector3(0.2 * side, -0.36, 0.0)
		var knee := Node3D.new()
		hip.add_child(knee)
		knee.position = Vector3(0, -0.28, 0)
		var bt := _mesh(boot, boot_mat, knee, Vector3(0, -0.28, 0.06))
		bt.scale = Vector3(1.0, 0.62, 1.4)
		_hips.append(hip)
		_knees.append(knee)
	var mitt := SphereMesh.new()
	mitt.radius = 0.13
	mitt.height = 0.26
	var thumb := SphereMesh.new()
	thumb.radius = 0.045
	thumb.height = 0.09
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		_limbs_root.add_child(sh)
		sh.position = Vector3(0.5 * side, -0.02, 0.0)
		_mesh(mitt, _iris_mat, sh, Vector3(0.0, -0.22, 0.0))
		_mesh(thumb, _iris_mat, sh, Vector3(0.0, -0.16, 0.08))
		sh.rotation.z = 0.5 * side
		_shoulders.append(sh)
	_build_crown()
	_apply_knit_model()


## The Blender Knit (art/blender/build_knit.py): one skinned mesh with clips idle, run, jump, fall and curl.
## Its AnimationPlayer is advanced by hand every physics tick (deterministic); "curl" is scrubbed by the curl amount.
const KNIT_MODEL := "res://art/models/knit.glb"
const KNIT_CLIPS := ["idle", "walk", "run", "jump", "fall", "curl"]
static var _knit_scene: PackedScene
static var _knit_scene_loaded := false
var _knit_model: Node3D
var _knit_anim: AnimationPlayer
var _knit_names: Dictionary = {}  # clip -> animation name in the imported player
var _knit_clip := ""
var _tool_holder: Node3D
var _tool_models: Dictionary = {}  # tool -> Node3D
var _hand: Node3D  # Knit: a BoneAttachment3D on the right hand; Yeo-Yo: a node on the right mitt
var _blades: Array = []
var _confetti: Array = []
var _curls: YarnCurls
var _snip_t: float = -1.0  # seconds into the snip animation, -1 = idle
var _speck_age: Array[float] = []  # per confetti quad: seconds since it popped, -1 = idle
var _speck_org: Array[Vector3] = []
var _speck_n := 0
var cut_wall: Node = null  # the paper wall being cut along its dotted line
var cut_ticks := 0
var cut_total := 1
var cut_side := 1.0
var _btn_hide: float = 0.0
const SNIP_TIME := 0.36
const BRUSH_TIME := 0.4  # one paint stroke
const BRUSH_TILT := -0.5  # the brush is held tip-up
var _brush_t: float = -1.0  # seconds into the paint stroke, -1 = idle


func _knit_packed() -> PackedScene:
	if not _knit_scene_loaded:
		_knit_scene_loaded = true
		if ResourceLoader.exists(KNIT_MODEL):
			_knit_scene = load(KNIT_MODEL) as PackedScene
	return _knit_scene


func _apply_knit_model() -> void:
	var ps := _knit_packed()
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	var anim := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var names := {}
	if anim != null:
		for n in anim.get_animation_list():
			for c in KNIT_CLIPS:
				if String(n).begins_with(c) and not names.has(c):
					names[c] = n
	if names.size() < KNIT_CLIPS.size():
		inst.free()  # incomplete export: keep the primitive Knit
		return
	# hide the primitive Knit (the crown stays)
	var stack: Array = [_visual]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if (n is MeshInstance3D or n is MultiMeshInstance3D) and not (is_instance_valid(_crown_top) and (n == _crown_top or _crown_top.is_ancestor_of(n))):
			(n as Node3D).visible = false
	# tint the yarn with the chosen colour; the body's yarn glows while charging
	var yarn: StandardMaterial3D = null
	var wound: StandardMaterial3D = null
	stack = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if mat == null:
				continue
			if mat.resource_name.begins_with("knit_yarn"):
				if yarn == null:
					yarn = _knit_tint(mat)
				mi.set_surface_override_material(s, yarn)
			elif mat.resource_name.begins_with("knit_wound"):
				if wound == null:
					wound = _knit_tint(mat)
				mi.set_surface_override_material(s, wound)
			elif mat.resource_name.begins_with("knit_muzzle"):  # muzzle, inner ears, tummy: pale cream of the yarn
				var pale := _knit_tint(mat)
				pale.albedo_color = yarn_col.lerp(Color(1.0, 0.96, 0.88), 0.72)
				mi.set_surface_override_material(s, pale)
	if yarn != null:
		_glass_mat = yarn
	_spin.add_child(inst)
	inst.position = Vector3(0.0, -_body.position.y, 0.0)  # the model's origin is the capsule centre
	for c in ["idle", "walk", "run", "fall"]:
		anim.get_animation(names[c]).loop_mode = Animation.LOOP_LINEAR
	for c in ["jump", "curl"]:
		anim.get_animation(names[c]).loop_mode = Animation.LOOP_NONE
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_knit_model = inst
	_knit_anim = anim
	_tool_holder = null
	_curls = null
	var skel := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel != null:
		var hand := BoneAttachment3D.new()
		hand.bone_name = "hand_1"
		skel.add_child(hand)
		_build_tool_holder(hand, inst)
		var hair := StandardMaterial3D.new()  # thick soft yarn strands, the same colour as Knit
		hair.albedo_color = yarn_col
		hair.roughness = 0.9
		hair.rim_enabled = true
		hair.rim = 0.5
		hair.rim_tint = 0.6
		var curls := YarnCurls.new()
		if curls.setup(skel, inst, hair):
			inst.add_child(curls)
			_curls = curls
		else:
			curls.free()
		# the loose yarn tail is tied to Knit's back (low on the torso, a little to one side) and follows the body
		_tail_attach = null
		var torso := skel.find_bone("torso")
		if torso >= 0:
			_tail_attach = BoneAttachment3D.new()
			_tail_attach.bone_name = "torso"
			skel.add_child(_tail_attach)
			var skel_in_model := Transform3D()
			var n: Node = skel
			while n != inst and n is Node3D:
				skel_in_model = (n as Node3D).transform * skel_in_model
				n = n.get_parent()
			_tail_off = skel.get_bone_global_rest(torso).affine_inverse() * skel_in_model.affine_inverse() * TAIL_ROOT
	_knit_names = names
	_knit_clip = ""
	_knit_play("idle", 0.0)


func _tool_mat(c: Color, metal := 0.0, rough := 0.5, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.metallic = metal
	m.roughness = rough
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _tool_part(mesh: Mesh, mat: Material, parent: Node3D, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := _mesh(mesh, mat, parent, pos)
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A BoneAttachment3D on the right hand holds one small procedural model per tool; only the selected one shows.
func _build_tool_holder(hand: Node3D, confetti_parent: Node3D) -> void:
	_hand = hand
	_tool_holder = Node3D.new()
	_hand.add_child(_tool_holder)
	_tool_models.clear()
	_blades.clear()
	_confetti.clear()
	var steel := _tool_mat(Color(0.78, 0.8, 0.84), 0.9, 0.25)
	# pin: shaft pointing forward, pink head at the back
	var pin := Node3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.012
	shaft.bottom_radius = 0.012
	shaft.height = 0.38
	shaft.radial_segments = 8
	_tool_part(shaft, steel, pin, Vector3(0, 0, 0.19), Vector3(PI * 0.5, 0, 0))
	var head := SphereMesh.new()
	head.radius = 0.045
	head.height = 0.09
	head.radial_segments = 12
	head.rings = 6
	_tool_part(head, _tool_mat(Color(1.0, 0.45, 0.7), 0.0, 0.3), pin, Vector3.ZERO)
	pin.scale = Vector3.ONE * PIN_SCALE
	_tool_models["pins"] = pin
	# spare button: teal disc with four dark holes
	var btn := Node3D.new()
	var tilt := Node3D.new()
	tilt.rotation.x = 0.6
	btn.add_child(tilt)
	_held_button = _tool_part(LevelBuilder.button_meshes()[0], null, tilt, Vector3.ZERO)  # shows the very button you'll put down
	_held_button.scale = Vector3.ONE * 0.11
	btn.scale = Vector3.ONE * 3.0  # big and readable, like the scissors
	_tool_models["buttons"] = btn
	# tape roll: clear glossy ring round a beige card core
	var roll := Node3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.06
	ring.outer_radius = 0.12
	ring.rings = 20
	ring.ring_segments = 8
	_tool_part(ring, _tool_mat(Color(1.0, 0.86, 0.5), 0.0, 0.05, 0.75), roll, Vector3.ZERO, Vector3(0, 0, PI * 0.5))  # amber tape
	var core := CylinderMesh.new()
	core.top_radius = 0.065
	core.bottom_radius = 0.065
	core.height = 0.05
	core.radial_segments = 16
	_tool_part(core, _tool_mat(Color(0.85, 0.75, 0.55)), roll, Vector3.ZERO, Vector3(0, 0, PI * 0.5))
	var loose := BoxMesh.new()  # a loose end of tape hanging off the roll
	loose.size = Vector3(0.05, 0.004, 0.09)
	_tool_part(loose, _tool_mat(Color(1.0, 0.86, 0.5), 0.0, 0.05, 0.6), roll, Vector3(0.0, -0.1, 0.06), Vector3(-0.6, 0, 0))
	roll.scale = Vector3.ONE * 2.8
	_tool_models["tape"] = roll
	# scissors: two blades pivoting about a screw, red finger loops
	var sc := Node3D.new()
	var halves := _scissors_halves()
	if halves.size() == 2:  # the modelled scissors (art/blender/build_scissors.py): two halves turning on the screw
		for mesh in halves:
			var pivot := Node3D.new()
			sc.add_child(pivot)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivot.add_child(mi)
			_blades.append(pivot)
	else:
		var blades := []  # tapered blades: a straight cutting edge on the inside, pointed tips
		for ltr in [0.0, 1.0]:
			var pm := PrismMesh.new()
			pm.size = Vector3(0.055, 0.2, 0.007)
			pm.left_to_right = ltr
			blades.append(pm)
		var loop := TorusMesh.new()
		loop.inner_radius = 0.022
		loop.outer_radius = 0.036
		loop.rings = 12
		loop.ring_segments = 6
		for side in [1.0, -1.0]:
			var pivot := Node3D.new()
			sc.add_child(pivot)
			_tool_part(blades[0 if side > 0.0 else 1], steel, pivot, Vector3(side * 0.02, 0, 0.1), Vector3(PI * 0.5, 0, 0))
			_tool_part(loop, _tool_mat(Color(0.9, 0.15, 0.15), 0.0, 0.35), pivot, Vector3(side * 0.02, 0, -0.045))
			_blades.append(pivot)
		var screw := SphereMesh.new()
		screw.radius = 0.014
		screw.height = 0.028
		screw.radial_segments = 8
		screw.rings = 4
		_tool_part(screw, steel, sc, Vector3(0, 0.008, 0))
	sc.scale = Vector3.ONE * SCISSORS_SCALE
	_tool_models["scissors"] = sc
	# paint brush: wooden handle, silver ferrule, pink bristles (the felt tool badge), held tip-up and forward
	var brush := Node3D.new()
	var bpivot := Node3D.new()
	brush.add_child(bpivot)
	var handle := CylinderMesh.new()
	handle.top_radius = 0.016
	handle.bottom_radius = 0.012
	handle.height = 0.2
	handle.radial_segments = 10
	_tool_part(handle, _tool_mat(Color(0.72, 0.48, 0.26), 0.0, 0.35), bpivot, Vector3(0, 0, -0.06), Vector3(PI * 0.5, 0, 0))
	var knob := SphereMesh.new()
	knob.radius = 0.014
	knob.height = 0.028
	_tool_part(knob, _tool_mat(Color(0.95, 0.3, 0.55), 0.0, 0.3), bpivot, Vector3(0, 0, -0.16))
	var ferrule := CylinderMesh.new()
	ferrule.top_radius = 0.022
	ferrule.bottom_radius = 0.017
	ferrule.height = 0.05
	ferrule.radial_segments = 12
	_tool_part(ferrule, steel, bpivot, Vector3(0, 0, 0.06), Vector3(PI * 0.5, 0, 0))
	var bristles := CylinderMesh.new()
	bristles.top_radius = 0.006
	bristles.bottom_radius = 0.026
	bristles.height = 0.08
	bristles.radial_segments = 12
	_tool_part(bristles, _tool_mat(Color(1.0, 0.45, 0.72), 0.0, 0.9), bpivot, Vector3(0, 0, 0.125), Vector3(PI * 0.5, 0, 0))
	bpivot.rotation.x = BRUSH_TILT
	brush.scale = Vector3.ONE * 2.8
	_tool_models["paint"] = brush
	for k in _tool_models:
		_tool_holder.add_child(_tool_models[k])
	# paper confetti: fixed pattern, top level so it stays where it popped
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var cm := _tool_mat(Color.WHITE)
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	for i in 8:
		var q := _tool_part(quad, cm, confetti_parent, Vector3.ZERO)
		q.top_level = true
		q.visible = false
		_confetti.append(q)
	_snip_t = -1.0
	_speck_age.clear()
	_speck_org.clear()
	for i in _confetti.size():
		_speck_age.append(-1.0)
		_speck_org.append(Vector3.ZERO)
	_btn_hide = 0.0


static var _scissor_meshes: Array = []


## The two halves of the scissors model (half_a, half_b), or [] if it isn't imported.
static func _scissors_halves() -> Array:
	if _scissor_meshes.is_empty() and ResourceLoader.exists("res://art/models/scissors.glb"):
		var ps := load("res://art/models/scissors.glb") as PackedScene
		if ps != null:
			var inst := ps.instantiate()
			for nm in ["half_a", "half_b"]:
				var mi := inst.find_child(nm, true, false) as MeshInstance3D
				if mi != null:
					_scissor_meshes.append(mi.mesh)
			inst.free()
	return _scissor_meshes


## Every tick: the held tool (follows the hand, stays upright), the scissors snip and the head curls.
func _knit_extras(delta: float) -> void:
	if (not is_instance_valid(_knit_anim) and character != "yeoyo") or _visual == null:
		return
	var out := _limb_out >= 0.6
	_btn_hide = maxf(_btn_hide - delta, 0.0)
	if pin_back_t > 0.0:
		pin_back_t -= delta
		if pin_back_t <= 0.0:  # caught
			_pin_pop = 1.0
			_play(_snd_crack, 2.4, -10.0)
	_pin_pop = move_toward(_pin_pop, 0.0, delta * 4.0)
	if is_instance_valid(_held_button) and tool == "buttons":
		var nb := next_button()
		_held_button.mesh = nb["mesh"]
		_held_button.material_override = LevelBuilder.button_material(nb["color"])
	if is_instance_valid(_tool_holder):
		var lunge := 0.0
		var open := 0.05
		if _snip_t >= 0.0:
			_snip_t += delta
			if _snip_t >= SNIP_TIME:
				_snip_t = -1.0
			else:
				var k := _snip_t / SNIP_TIME
				open = 0.04 + 0.95 * pow(sin(3.0 * PI * k), 2.0)  # three big wide snips
				lunge = 0.35 * sin(PI * k)
		var brush := _tool_models.get("paint") as Node3D
		if brush != null:  # the paint stroke: tip swings down to the floor and back, with a lunge
			var tilt := BRUSH_TILT
			if _brush_t >= 0.0:
				_brush_t += delta
				if _brush_t >= BRUSH_TIME:
					_brush_t = -1.0
				else:
					var kb := sin(PI * _brush_t / BRUSH_TIME)
					tilt = BRUSH_TILT + 1.5 * kb
					lunge = 0.3 * kb
			(brush.get_child(0) as Node3D).rotation.x = tilt
		var cutting := cut_wall != null
		var punch := 1.0
		var jab := 0.0
		if cutting:  # open wide slowly, then SNAP shut (the sound plays on the snap), with a punch and a jab forward
			var ph := float(cut_ticks % CUT_SNIP_TICKS) / float(CUT_SNIP_TICKS)
			if ph < 0.7:
				var e := ph / 0.7
				open = 0.04 + 0.92 * (1.0 - (1.0 - e) * (1.0 - e))
			else:
				var e2 := (ph - 0.7) / 0.3
				open = 0.96 - 0.92 * e2 * e2
			punch = 1.0 + 0.22 * exp(-ph * 14.0)
			jab = 0.18 * exp(-ph * 10.0)
		if _blades.size() == 2:
			(_blades[0] as Node3D).rotation.y = open
			(_blades[1] as Node3D).rotation.y = -open
		var fwd := _visual.global_basis.z.normalized()
		_tool_holder.global_basis = _visual.global_basis
		_tool_holder.global_position = _hand.global_position + fwd * (0.06 + lunge)
		if pin_aiming:  # the pin points where you look
			_tool_holder.global_basis = Basis(-camera_basis.x, camera_basis.y, -camera_basis.z)
			_tool_holder.global_position = global_position + camera_basis.x * 0.72 + Vector3.UP * 0.35 - camera_basis.z * 0.1
		(_tool_models["pins"] as Node3D).rotation = Vector3.ZERO if pin_aiming else Vector3(-1.05, 0.0, 0.0)  # carried upright like a spear
		(_tool_models["pins"] as Node3D).scale = Vector3.ONE * PIN_SCALE * (1.0 + 0.5 * sin(_pin_pop * PI))
		var sc_model := _tool_models.get("scissors") as Node3D
		if sc_model != null:
			sc_model.scale = Vector3.ONE * (SCISSORS_CUT_SCALE * punch if cutting else SCISSORS_SCALE)
		if cutting:  # like real scissors: at right angles to the paper, one blade each side, handles leaning out to Knit
			var wall := cut_wall as Node3D
			var into := -wall.global_basis.z * cut_side
			var k := float(cut_ticks) / float(cut_total)
			var tp: Vector3 = wall.call("point_at", k)
			var ahead: Vector3 = wall.call("point_at", minf(k + 0.02, 1.0)) - tp
			if ahead.length() < 0.001:
				ahead = tp - (wall.call("point_at", maxf(k - 0.02, 0.0)) as Vector3)
			var along := (ahead - into * ahead.dot(into)).normalized()
			var screw := into.cross(along).normalized()  # the blades turn about a line that lies in the paper
			var point := along * cos(0.6) + into * sin(0.6)
			_tool_holder.global_basis = Basis(screw.cross(point).normalized(), screw, point)
			_tool_holder.global_position = tp + into * 0.12 - point * (0.2 * SCISSORS_CUT_SCALE - jab)
		_tool_holder.visible = out or cutting
		for k in _tool_models:
			var vis: bool = k == tool
			if k == "pins" and (pin_out or pin_back_t > 0.0):
				vis = false
			elif k == "buttons" and _btn_hide > 0.0:
				vis = false
			elif k == "tape" and taping:
				vis = false
			(_tool_models[k] as Node3D).visible = vis
		for i in _speck_age.size():
			if _speck_age[i] < 0.0:
				continue
			_speck_age[i] += delta
			var q := _confetti[i] as Node3D
			var age := _speck_age[i]
			q.visible = age < 0.6
			var a := (i + _speck_n) * 2.4
			var v := Vector3(cos(a) * 0.9, 0.9 + 0.15 * (i % 3), sin(a) * 0.9)
			q.global_position = _speck_org[i] + v * age + Vector3.DOWN * 3.0 * age * age
			if age >= 0.6:
				_speck_age[i] = -1.0
	if is_instance_valid(_curls):
		_curls.global_transform = Transform3D.IDENTITY
		_curls.tick(delta, out)


func _snip_start() -> void:
	_snip_t = 0.0
	_snip_sound()


## One paper speck pops from the tip (round-robin over the confetti quads; drift pattern is fixed).
func _pop_speck(at: Vector3) -> void:
	if _speck_age.is_empty():
		return
	var i := _speck_n % _speck_age.size()
	_speck_n += 1
	_speck_age[i] = 0.0
	_speck_org[i] = at


func _knit_tint(src: StandardMaterial3D) -> StandardMaterial3D:
	var mat := src.duplicate() as StandardMaterial3D
	mat.albedo_color = yarn_col
	mat.emission_enabled = true
	mat.emission = Color.BLACK
	return mat


func _knit_play(clip: String, blend: float) -> void:
	if _knit_clip == clip:
		return
	_knit_clip = clip
	_knit_anim.play(_knit_names[clip], blend)


## Pick the clip from the controller's state. Curling scrubs the curl clip by the curl amount,
## so tucking in and unrolling are the same animation run forwards and backwards.
func _knit_animate(delta: float) -> void:
	var curl_k := clampf(1.0 - _limb_out, 0.0, 1.0)
	if curl_k > 0.01:
		_knit_play("curl", 0.0)
		_knit_anim.seek(_knit_anim.current_animation_length * curl_k, true)
		return
	var flat := Vector2(velocity.x, velocity.z).length()
	var rate := 1.0
	if not is_on_floor():
		_knit_play("jump" if velocity.y > 0.0 else "fall", 0.1)
	elif flat > 0.4 and flat < 0.55 * run_speed:
		_knit_play("walk", 0.18)
		rate = clampf(flat / (0.4 * run_speed), 0.6, 1.4)
	elif flat > 0.4:
		_knit_play("run", 0.18)
		rate = clampf(flat / run_speed, 0.7, 1.5)
	else:
		_knit_play("idle", 0.2)
	_knit_anim.advance(delta * rate)


## Yeo-Yo: a candy-pink felt yo-yo. Two chunky domed halves stand on edge (discs left and right) round a dark axle,
## with a big cartoon face on the front of the rim, floating white felt mitts and chunky felt shoes (no limbs).
## Same moveset as Knit; the same limbs / tools machinery drives it. Its cord is the YarnFx tail (cream, longer).
var _yo_wheel: Node3D  # halves, face and axle: spins about the axle (local X) as the body rolls
var _yo_eyes: Node3D
var _yo_brows: Array[Node3D] = []
var _yo_smile: Node3D
var _yo_spin := 0.0
var _yo_flourish := -1.0  # seconds/0.9 into the idle "sleeper" spin, -1 = none
var _yo_idle := 0.0


func _yo_mat(base: StandardMaterial3D, coat := 0.0) -> StandardMaterial3D:
	var m := base.duplicate() as StandardMaterial3D  # the shared craft material is cached: never edit it
	m.uv1_world_triplanar = false  # the felt travels with the body instead of swimming past it
	m.uv1_scale = Vector3.ONE * 3.0
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.2
	return m


func _build_yeoyo() -> void:
	_knit_model = null
	_knit_anim = null
	_knit_clip = ""
	_tool_holder = null
	_curls = null
	_tail_attach = null
	_visual = Node3D.new()
	add_child(_visual)
	_body = Node3D.new()
	_visual.add_child(_body)
	_body.position.y = 0.25
	_spin = Node3D.new()
	_body.add_child(_spin)
	_yo_wheel = Node3D.new()
	_spin.add_child(_yo_wheel)
	var pink := Color("e8408a")
	var teal := Color("3cc8c8")
	_glass_mat = _yo_mat(CraftMat.felt(pink.lightened(0.25)), 0.8)  # glossy clearcoat on the halves; glows while charging
	_glass_mat.emission_enabled = true
	_glass_mat.emission = pink
	_glass_mat.emission_energy_multiplier = 0.0
	var band_mat := _yo_mat(CraftMat.wool(teal.lightened(0.3)))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.09, 0.05, 0.14)
	dark.roughness = 0.35
	var r := 0.45
	var rim := CylinderMesh.new()
	rim.top_radius = r
	rim.bottom_radius = r
	rim.height = 0.205  # the two halves meet at the middle: one unbroken disc, so the face has no groove across it
	rim.radial_segments = 40
	var dome := SphereMesh.new()
	dome.radius = r
	dome.height = r * 2.0
	dome.radial_segments = 40
	dome.rings = 20
	var cap := SphereMesh.new()
	cap.radius = 0.1
	cap.height = 0.2
	for side in [-1.0, 1.0]:
		_mesh(rim, _glass_mat, _yo_wheel, Vector3(0.1 * side, 0, 0)).rotation.z = PI * 0.5
		_mesh(dome, _glass_mat, _yo_wheel, Vector3(0.18 * side, 0, 0)).scale = Vector3(0.31, 1.0, 1.0)
		_mesh(cap, band_mat, _yo_wheel, Vector3(0.31 * side, 0, 0)).scale = Vector3(0.4, 1.0, 1.0)
	# Applique face: warm ivory eyes, turquoise irises and a stitched, lopsided smile.
	_yo_brows.clear()
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("fff6e5")
	white.roughness = 0.4
	var ink := _unshaded(Color("30213e"))
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var iris_mat := _yo_mat(CraftMat.felt(teal.darkened(0.15)), 0.35)
	var shine := _unshaded(Color.WHITE)
	_yo_eyes = Node3D.new()
	_yo_wheel.add_child(_yo_eyes)
	_yo_eyes.position = Vector3(0, 0.075, 0.445)
	var eye_m := SphereMesh.new()
	eye_m.radius = 0.13
	eye_m.height = 0.26
	var pupil_m := SphereMesh.new()
	pupil_m.radius = 0.075
	pupil_m.height = 0.15
	var shine_m := SphereMesh.new()
	shine_m.radius = 0.021
	shine_m.height = 0.042
	for side in [-1.0, 1.0]:
		var eye_pos := Vector3(0.155 * side, 0, 0)
		_mesh(eye_m, ink, _yo_eyes, eye_pos).scale = Vector3(0.93, 1.12, 0.32)
		_mesh(eye_m, white, _yo_eyes, eye_pos + Vector3(0, 0, 0.012)).scale = Vector3(0.82, 1.01, 0.32)
		var gaze := eye_pos + Vector3(-0.009 * side, -0.005, 0.052)
		_mesh(pupil_m, iris_mat, _yo_eyes, gaze).scale = Vector3(0.86, 1.05, 0.3)
		_mesh(pupil_m, ink, _yo_eyes, gaze + Vector3(0, 0, 0.017)).scale = Vector3(0.5, 0.73, 0.22)
		_mesh(shine_m, shine, _yo_eyes, gaze + Vector3(-0.016, 0.03, 0.035)).scale.z = 0.35
		_mesh(shine_m, shine, _yo_eyes, gaze + Vector3(0.018, -0.025, 0.034)).scale = Vector3(0.38, 0.38, 0.2)
		var brow := Node3D.new()
		_yo_wheel.add_child(brow)
		brow.position = Vector3(0.155 * side, 0.255 + (0.015 if side > 0 else 0.0), 0.415)
		_yo_stroke(brow, ink, Vector2(-0.075, 0), Vector2(0, 0.045), Vector2(0.075, 0.008), 0.024)
		_yo_brows.append(brow)
	_yo_smile = Node3D.new()
	_yo_wheel.add_child(_yo_smile)
	_yo_smile.position = Vector3(0, -0.10, 0.476)
	_yo_stroke(_yo_smile, ink, Vector2(-0.145, 0), Vector2(0.015, -0.145), Vector2(0.16, 0.025), 0.026)
	# Small upturned corners keep the grin legible at gameplay distance.
	for side in [-1.0, 1.0]:
		var corner := _mesh(shine_m, ink, _yo_smile, Vector3(0.15 * side, 0.013 if side > 0 else 0.0, 0))
		corner.scale = Vector3(0.7, 1.0, 0.3)
	_iris = Node3D.new()  # the shared eye code squashes these; Yeo-Yo's eyes are animated in _yeoyo_animate
	_yo_wheel.add_child(_iris)
	_pupil = Node3D.new()
	_yo_wheel.add_child(_pupil)

	# floating felt shoes and mitts (no limbs): same rig as Knit's, so they swing, bob and tuck the same way
	_iris_mat = _yo_mat(CraftMat.felt(Color.WHITE))  # mitts
	var shoe_mat := _yo_mat(CraftMat.felt(teal.darkened(0.2)))
	var cream := _yo_mat(CraftMat.felt(Color("fff1d9")))
	var seam := _yo_mat(CraftMat.felt(Color("a9b7bd")))
	var sole_mat := _yo_mat(CraftMat.felt(Color("244853")))
	var trim := _yo_mat(CraftMat.felt(pink))
	_limbs_root = Node3D.new()
	_body.add_child(_limbs_root)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		_limbs_root.add_child(hip)
		hip.position = Vector3(0.2 * side, -0.33, 0.0)
		var knee := Node3D.new()
		hip.add_child(knee)
		knee.position = Vector3(0, -0.28, 0)
		var foot := Node3D.new()
		knee.add_child(foot)
		foot.position = Vector3(0, -0.29, 0.06)
		_yo_build_shoe(foot, side, shoe_mat, cream, sole_mat, trim)
		_hips.append(hip)
		_knees.append(knee)
	var hand: Node3D = null
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		_limbs_root.add_child(sh)
		sh.position = Vector3(0.47 * side, -0.02, 0.0)
		var glove := Node3D.new()
		sh.add_child(glove)
		glove.position = Vector3(0, -0.22, 0)
		_yo_build_glove(glove, side, _iris_mat, cream, seam, trim)
		sh.rotation.z = 0.5 * side
		_shoulders.append(sh)
		if side < 0.0:  # the right hand (screen right, seen from behind) holds the tools
			hand = Node3D.new()
			sh.add_child(hand)
			hand.position = Vector3(0.0, -0.22, 0.0)
	_build_crown()
	_build_tool_holder(hand, _visual)


## Soft sculpted panels. Small components keep a rounded, stuffed-felt silhouette.
func _yo_pad(parent: Node3D, mat: Material, pos: Vector3, size: Vector3, segments := 16) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = segments
	sphere.rings = maxi(8, segments / 2)
	var part := _mesh(sphere, mat, parent, pos)
	part.scale = size
	return part


## Raised thread, piping and laces; all positions stay local to the animated mitt or shoe.
func _yo_thread(parent: Node3D, mat: Material, a: Vector3, b: Vector3, radius := 0.004) -> void:
	var thread := CylinderMesh.new()
	thread.top_radius = radius
	thread.bottom_radius = radius
	thread.height = a.distance_to(b)
	thread.radial_segments = 6
	var part := _mesh(thread, mat, parent, (a + b) * 0.5)
	part.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))


func _yo_build_shoe(foot: Node3D, side: float, teal: Material, cream: Material, sole: Material, pink: Material) -> void:
	# Layered sneaker: tread, ivory welt, teal upper, toe cap and padded ankle collar.
	_yo_pad(foot, sole, Vector3(0, -0.09, 0.04), Vector3(0.195, 0.055, 0.28))
	_yo_pad(foot, cream, Vector3(0, -0.057, 0.04), Vector3(0.2, 0.045, 0.284))
	_yo_pad(foot, teal, Vector3.ZERO, Vector3(0.184, 0.13, 0.25))
	_yo_pad(foot, cream, Vector3(0, -0.008, 0.19), Vector3(0.176, 0.088, 0.112))
	_yo_pad(foot, teal, Vector3(0, 0.1, -0.09), Vector3(0.12, 0.04, 0.12))  # plain teal collar
	# Pink heel tab and a matching side applique tie the shoes to the body colour.
	_yo_pad(foot, pink, Vector3(0, 0.09, -0.205), Vector3(0.042, 0.07, 0.018))
	_yo_pad(foot, pink, Vector3(0.174 * side, 0.015, -0.015), Vector3(0.018, 0.048, 0.07))
	for z in [0.0, 0.07]:  # two thin laces, the colour of the upper
		_yo_thread(foot, teal, Vector3(-0.078, 0.127, z), Vector3(0.078, 0.127, z), 0.007)
	# Evenly spaced contrasting stitches around the toe welt.
	for i in 9:
		var a := float(i) / 8.0 * PI
		var p := Vector3(cos(a) * 0.184, -0.052, 0.07 + sin(a) * 0.242)
		_yo_thread(foot, sole, p, p + Vector3(0, 0.018, -0.006), 0.003)


func _yo_build_glove(glove: Node3D, side: float, white: Material, cream: Material, seam: Material, pink: Material) -> void:
	# A soft palm and three overlapping fingers, with an inward-facing curved thumb.
	_yo_pad(glove, white, Vector3.ZERO, Vector3(0.112, 0.11, 0.078))
	for i in 3:
		var x := (i - 1) * 0.062
		var length := 0.066 if i == 1 else 0.055
		_yo_pad(glove, white, Vector3(x, -0.074, 0.005), Vector3(0.041, length, 0.071))
	var thumb := _yo_pad(glove, white, Vector3(-0.113 * side, -0.002, 0.04), Vector3(0.052, 0.075, 0.055))
	thumb.rotation.z = -side * 0.5
	# Rolled ivory cuff with a pink binding and tiny blanket stitches.
	_yo_pad(glove, cream, Vector3(0, 0.105, 0), Vector3(0.108, 0.04, 0.082))
	_yo_pad(glove, pink, Vector3(0, 0.13, 0), Vector3(0.095, 0.013, 0.071))
	for i in 5:
		var x := (i - 2) * 0.034
		_yo_thread(glove, seam, Vector3(x, 0.086, 0.074), Vector3(x + 0.008, 0.11, 0.077), 0.003)
	# Three embroidered glove darts and two finger divisions, visible from the front and back.
	for front in [-1.0, 1.0]:
		for i in 3:
			var x := (i - 1) * 0.039
			_yo_thread(glove, seam, Vector3(x, 0.045, 0.077 * front), Vector3(x * 1.2, -0.016, 0.079 * front), 0.0035)
		for x in [-0.032, 0.032]:
			_yo_thread(glove, seam, Vector3(x, -0.067, 0.069 * front), Vector3(x, -0.107, 0.065 * front), 0.003)


## Smooth quadratic ribbon for the embroidered smile and eyebrows, in the local face plane.
func _yo_stroke(parent: Node3D, mat: Material, a: Vector2, b: Vector2, c: Vector2, width: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var ends: Array[Vector3] = []
		for t in [float(i) / 20.0, float(i + 1) / 20.0]:
			var p: Vector2 = (1.0 - t) * (1.0 - t) * a + 2.0 * (1.0 - t) * t * b + t * t * c
			var tangent: Vector2 = ((1.0 - t) * (b - a) + t * (c - b)).normalized()
			var n := Vector2(-tangent.y, tangent.x) * width * 0.5
			ends.append(Vector3(p.x + n.x, p.y + n.y, 0))
			ends.append(Vector3(p.x - n.x, p.y - n.y, 0))
		for index in [0, 1, 2, 2, 1, 3]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(ends[index])
	_mesh(st.commit(), mat, parent, Vector3.ZERO)


## Visual layer on top of the shared limb rig (runs at the end of _update_visuals; time only, never gameplay).
func _yeoyo_animate(delta: float, speed: float, on_floor: bool, flat: Vector3) -> void:
	var marble := form == Form.MARBLE
	var swing := clampf(speed / run_speed, 0.0, 1.0)
	var ck := clampf(charge_t / ac_full, 0.0, 1.0) if charging else 0.0
	var lid := 1.0 - 0.9 * sin(_eye_blink * PI) if _eye_blink > 0.0 else 1.0
	var wide := 1.0 + 0.35 * _eye_wide
	_yo_eyes.scale = Vector3(wide, wide * lid * (1.0 - 0.35 * ck), 1.0)
	for i in _yo_brows.size():
		var side := -1.0 if i == 0 else 1.0
		_yo_brows[i].rotation.z = side * (0.32 * ck - 0.12 * _eye_wide)
		_yo_brows[i].position.y = 0.255 + (0.015 if i == 1 else 0.0) - 0.035 * ck + 0.025 * _eye_wide
	_yo_smile.scale.y = 1.0 - 0.25 * ck + 0.25 * _eye_wide
	_yo_wheel.scale = Vector3.ONE * (1.0 + 0.11 * clampf(1.0 - _limb_out, 0.0, 1.0))  # the ball fills its collision sphere
	_yo_wheel.position.y = -0.18 * clampf(_limb_out, 0.0, 1.0)  # the discs sit low, close over the shoes
	_spin.basis = Basis.IDENTITY
	var flourish := 0.0
	if marble:
		# a wheel: the discs face sideways to the heading and spin about the axle, rate = speed / radius
		if speed > 0.5:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-12.0 * delta))
		var rate := speed / MARBLE_RADIUS
		if charging:
			rate = 10.0 + 40.0 * ck
		_yo_spin = wrapf(_yo_spin + rate * delta, -PI, PI)
		_yo_idle = 0.0
		if speed > 1.0 and on_floor:
			_body.rotation.z = _wobble * 0.16  # the ball wobbles
	elif _sleeping:
		_yo_spin = wrapf(_yo_spin + 36.0 * delta, -PI, PI)  # asleep: the wheel spins fast in place
	else:
		_yo_spin = lerpf(wrapf(_yo_spin, -PI, PI), 0.0, 1.0 - exp(-10.0 * delta))
		if on_floor and speed < 0.3 and not charging:
			_yo_idle += delta
			if _yo_flourish < 0.0 and _yo_idle >= 8.0:
				_yo_flourish = 0.0  # the "sleeper": a quick spin in place, every ~8 s of standing
		else:
			_yo_idle = 0.0
		# bouncy hop gait, a bigger lean and tilt, gentle bob when still, stretch in the air
		_body.position.y += (absf(sin(_walk_phase)) * 0.1 * swing if on_floor else 0.0) + sin(_idle_t * 2.4) * 0.02 * (1.0 - swing)
		if _flip_t < 0.0:
			_body.rotation = Vector3(_lean * 1.4, 0.0, sin(_walk_phase) * 0.14 * swing + _turn_tilt)
		if not on_floor:
			var st := absf(clampf(velocity.y / 12.0, -1.0, 1.0))
			_body.scale *= Vector3(1.0 - 0.06 * st, 1.0 + 0.12 * st, 1.0 - 0.06 * st)
			if velocity.y < -1.0 and not latched:  # falling: both hands up
				for i in _shoulders.size():
					var sd := -1.0 if i == 0 else 1.0
					_shoulders[i].rotation.z = lerp_angle(_shoulders[i].rotation.z, 2.4 * sd, 1.0 - exp(-18.0 * delta))
	if _yo_flourish >= 0.0:
		_yo_flourish += delta / 0.9
		var e := 1.0 - pow(1.0 - minf(_yo_flourish, 1.0), 3.0)
		flourish = TAU * 3.0 * e
		_body.position.y += sin(PI * minf(_yo_flourish, 1.0)) * 0.1
		if _yo_flourish >= 1.0:
			_yo_flourish = -1.0
			_yo_idle = 0.0
	_yo_wheel.rotation.x = _yo_spin + flourish


## Button: a big glossy sewing button with a raised rim and four thread holes. Its top two holes are its eyes,
## a thread stitch between the bottom two is its smile. It stands on its edge and only ever rolls on its side, wobbling.
func _build_button() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	_body = Node3D.new()
	_visual.add_child(_body)
	_body.position.y = 0.25
	_spin = Node3D.new()
	_body.add_child(_spin)
	_disc_orient = Node3D.new()
	_spin.add_child(_disc_orient)
	_glass_mat = StandardMaterial3D.new()  # glossy resin; glows while charging
	_glass_mat.albedo_color = Color(0.15, 0.68, 0.7)
	_glass_mat.roughness = 0.1
	_glass_mat.clearcoat_enabled = true
	_glass_mat.clearcoat = 1.0
	_glass_mat.emission_enabled = true
	_glass_mat.emission = Color(0.4, 1.0, 0.95)
	_glass_mat.emission_energy_multiplier = 0.0
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.1, 0.5, 0.52)
	rim_mat.roughness = 0.15
	rim_mat.clearcoat_enabled = true
	rim_mat.clearcoat = 1.0
	var disc := CylinderMesh.new()  # stands up: faces point forward and back
	disc.top_radius = MARBLE_RADIUS
	disc.bottom_radius = MARBLE_RADIUS
	disc.height = 0.24
	disc.radial_segments = 48
	var dm := _mesh(disc, _glass_mat, _disc_orient, Vector3.ZERO)
	dm.rotation.x = PI * 0.5
	var rim := TorusMesh.new()  # the raised rim, front and back
	rim.inner_radius = 0.41
	rim.outer_radius = 0.5
	rim.rings = 48
	for zz in [-0.12, 0.12]:
		var r := _mesh(rim, rim_mat, _disc_orient, Vector3(0, 0, zz))
		r.rotation.x = PI * 0.5
	# four thread holes: the top two are the eyes
	var hole := CylinderMesh.new()
	hole.top_radius = 0.085
	hole.bottom_radius = 0.085
	hole.height = 0.26
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.08, 0.1)
	var eyes := Node3D.new()
	_disc_orient.add_child(eyes)
	eyes.position = Vector3(0, 0.12, 0.0)
	var shine_m := SphereMesh.new()
	shine_m.radius = 0.03
	shine_m.height = 0.06
	var shine := _unshaded(Color(1, 1, 1, 1))
	for side in [-1.0, 1.0]:
		var h := _mesh(hole, dark, eyes, Vector3(0.13 * side, 0, 0))
		h.rotation.x = PI * 0.5
		_mesh(shine_m, shine, eyes, Vector3(0.13 * side + 0.03, 0.03, 0.125))
	_iris = eyes
	_pupil = Node3D.new()
	_disc_orient.add_child(_pupil)
	for side in [-1.0, 1.0]:
		var h2 := _mesh(hole, dark, _disc_orient, Vector3(0.13 * side, -0.14, 0))
		h2.rotation.x = PI * 0.5
	var stitch := CapsuleMesh.new()  # the smile: thread sewn between the bottom holes
	stitch.radius = 0.028
	stitch.height = 0.32
	var thread_mat := StandardMaterial3D.new()
	thread_mat.albedo_color = Color(1.0, 0.92, 0.8)
	var st := _mesh(stitch, thread_mat, _disc_orient, Vector3(0, -0.15, 0.125))
	st.rotation.z = PI * 0.5
	var cheek_m := SphereMesh.new()
	cheek_m.radius = 0.06
	cheek_m.height = 0.12
	var cheek_mat := _unshaded(Color(1.0, 0.5, 0.6, 0.6))
	for side in [-1.0, 1.0]:
		var ch2 := _mesh(cheek_m, cheek_mat, _disc_orient, Vector3(0.28 * side, -0.02, 0.12))
		ch2.scale = Vector3(1.2, 0.7, 0.3)
	_build_floating_limbs(Color(1.0, 0.85, 0.5), Color(0.1, 0.5, 0.52))
	_build_crown()


## Big friendly cartoon eyes, a happy open mouth and rosy cheeks (shared by Knit and Dama).
func _build_face(face: Node3D, ink_color: Color) -> void:
	var eyes := Node3D.new()
	face.add_child(eyes)
	eyes.position = Vector3(0, 0.1, 0.5)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1, 1, 1)
	white.roughness = 0.15
	var ink := StandardMaterial3D.new()
	ink.albedo_color = ink_color
	ink.roughness = 0.1
	var eye_m := SphereMesh.new()
	eye_m.radius = 0.14
	eye_m.height = 0.28
	var pupil_m := SphereMesh.new()
	pupil_m.radius = 0.065
	pupil_m.height = 0.14
	var shine_m := SphereMesh.new()
	shine_m.radius = 0.024
	shine_m.height = 0.048
	var shine_mat := _unshaded(Color(1, 1, 1, 1))
	for side in [-1.0, 1.0]:
		var e := _mesh(eye_m, white, eyes, Vector3(0.15 * side, 0, 0))
		e.scale = Vector3(1.0, 1.0, 0.55)
		var pp := _mesh(pupil_m, ink, eyes, Vector3(0.15 * side + 0.01, -0.01, 0.06))
		pp.scale = Vector3(1.0, 1.1, 0.5)
		_mesh(shine_m, shine_mat, eyes, Vector3(0.15 * side + 0.035, 0.035, 0.095))
		_mesh(shine_m, shine_mat, eyes, Vector3(0.15 * side - 0.01, -0.035, 0.093)).scale = Vector3.ONE * 0.55
	_iris = eyes
	_pupil = Node3D.new()
	face.add_child(_pupil)
	var mouth_m := SphereMesh.new()
	mouth_m.radius = 0.07
	mouth_m.height = 0.14
	var mouth := _mesh(mouth_m, ink, face, Vector3(0, -0.12, 0.5))
	mouth.scale = Vector3(1.3, 0.75, 0.35)
	var tongue := _mesh(mouth_m, _unshaded(Color(1.0, 0.45, 0.55, 1.0)), face, Vector3(0, -0.145, 0.515))
	tongue.scale = Vector3(0.7, 0.35, 0.3)
	var cheek_m := SphereMesh.new()
	cheek_m.radius = 0.07
	cheek_m.height = 0.14
	var cheek_mat := _unshaded(Color(1.0, 0.45, 0.6, 0.55))
	for side in [-1.0, 1.0]:
		var ch := _mesh(cheek_m, cheek_mat, face, Vector3(0.29 * side, -0.05, 0.44))
		ch.scale = Vector3(1.2, 0.7, 0.4)


## Floating glossy mitts and boots, no limbs. They swing, bob and tuck with the walk animation.
func _build_floating_limbs(mitt_color: Color, boot_color: Color) -> void:
	_iris_mat = StandardMaterial3D.new()  # mitts take your latest piece's colour
	_iris_mat.albedo_color = mitt_color
	_iris_mat.roughness = 0.05
	_iris_mat.metallic_specular = 1.0
	_iris_mat.clearcoat_enabled = true
	_iris_mat.clearcoat = 1.0
	_iris_mat.emission_enabled = true
	_iris_mat.emission = mitt_color * 0.25
	var boot_mat := StandardMaterial3D.new()
	boot_mat.albedo_color = boot_color
	boot_mat.roughness = 0.05
	boot_mat.metallic_specular = 1.0
	boot_mat.clearcoat_enabled = true
	boot_mat.clearcoat = 1.0
	boot_mat.emission_enabled = true
	boot_mat.emission = boot_color * 0.25
	_limbs_root = Node3D.new()
	_body.add_child(_limbs_root)
	var boot := SphereMesh.new()
	boot.radius = 0.14
	boot.height = 0.28
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		_limbs_root.add_child(hip)
		hip.position = Vector3(0.2 * side, -0.36, 0.0)
		var knee := Node3D.new()
		hip.add_child(knee)
		knee.position = Vector3(0, -0.28, 0)
		var bt := _mesh(boot, boot_mat, knee, Vector3(0, -0.28, 0.06))
		bt.scale = Vector3(1.0, 0.62, 1.4)
		_hips.append(hip)
		_knees.append(knee)
	var mitt := SphereMesh.new()
	mitt.radius = 0.13
	mitt.height = 0.26
	var thumb := SphereMesh.new()
	thumb.radius = 0.045
	thumb.height = 0.09
	for side in [-1.0, 1.0]:
		var sh := Node3D.new()
		_limbs_root.add_child(sh)
		sh.position = Vector3(0.5 * side, -0.02, 0.0)
		_mesh(mitt, _iris_mat, sh, Vector3(0.0, -0.22, 0.0))
		_mesh(thumb, _iris_mat, sh, Vector3(0.0, -0.16, 0.08))
		sh.rotation.z = 0.5 * side
		_shoulders.append(sh)


func _build_crown() -> void:
	_crown_top = Node3D.new()
	_body.add_child(_crown_top)
	_crown_top.position = Vector3(0, 0.5, 0)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.metallic = 1.0
	gold.roughness = 0.2
	var cband := TorusMesh.new()
	cband.inner_radius = 0.12
	cband.outer_radius = 0.17
	_mesh(cband, gold, _crown_top, Vector3.ZERO)
	var cspike := CylinderMesh.new()
	cspike.top_radius = 0.0
	cspike.bottom_radius = 0.045
	cspike.height = 0.14
	for c in 5:
		var ang := TAU * float(c) / 5.0
		_mesh(cspike, gold, _crown_top, Vector3(cos(ang) * 0.145, 0.08, sin(ang) * 0.145))
	_crown_top.visible = false


func _apply_piece_color() -> void:
	var last: String = pieces_owned.back() if not pieces_owned.is_empty() else ""
	var eye: Color = EYE_COLORS.get(last, EYE_COLORS[""])
	if character == "knit" and last == "":
		eye = Color(0.3, 0.88, 0.92)  # aqua glass mitts until promoted
	elif character == "button" and last == "":
		eye = Color(1.0, 0.85, 0.5)  # cream mitts
	elif character == "yeoyo":
		eye = Color.WHITE  # white felt mitts, whatever the piece
	_iris_mat.albedo_color = eye
	_iris_mat.emission = eye * 0.5


## Curl / uncurl: the limbs snap into (or out of) the brass seams in about 0.1 s while the body drops onto (or
## rises off) the ground. Purely visual: control switches on the very first frame.
func _animate_form(instant: bool) -> void:
	var drop := FOOT_HEIGHT * 0.5 - MARBLE_RADIUS
	if instant:
		_limb_out = 1.0 if form == Form.FOOT else 0.0
		_pop_offset = 0.0
		return
	_pop_offset += drop if form == Form.MARBLE else -drop
	if form == Form.MARBLE:
		for i in 3:  # click, click, click
			get_tree().create_timer(0.025 * float(i)).timeout.connect(func() -> void: _play(_snd_crack, 2.8 + 0.2 * float(i), -18.0))
		_burst(global_position, Color(1, 1, 1, 0.5), 1.2)
	else:
		_play(_snd_crack, 2.2, -16.0)
		_eye_wide = 0.6


## Double jump: a tucked front flip.
func _flip_pawn(_time: float) -> void:
	_flip_t = 0.0
	_flip_i = (_flip_i + 1 + randi() % (FLIPS.size() - 1)) % FLIPS.size()  # any spin but the last one


# ---------------------------------------------------------------- little animation details (visual only)

func _update_fx(delta: float, speed: float, on_floor: bool) -> void:
	_fx_t += delta
	var col: Color = CHARACTER_COLORS.get(character, Color.WHITE)
	# a dust puff each time a foot plants
	if form == Form.FOOT and on_floor and speed > 1.0:
		var s := sin(_walk_phase)
		if _last_step_sin != 0.0 and signf(s) != signf(_last_step_sin):
			var right := _visual.global_transform.basis.x
			var side := 1.0 if s > 0.0 else -1.0
			_fx_puff(global_position - Vector3.UP * 0.75 + right * 0.2 * side, Color(1, 1, 1, 0.55), 0.7, 0.35, 0.18)
		_last_step_sin = s
	else:
		_last_step_sin = 0.0
	# speed lines and glints when rolling fast
	if form == Form.MARBLE and speed > 11.0 and _fx_t - _last_streak > 0.04:
		_last_streak = _fx_t
		var back := -Vector3(velocity.x, 0.0, velocity.z).normalized()
		var off := back.cross(Vector3.UP).normalized() * sin(_fx_t * 37.0) * 0.4 + Vector3.UP * cos(_fx_t * 23.0) * 0.25
		_fx_streak(global_position + off + back * 0.6, global_position + off + back * (0.6 + speed * 0.07), Color(1, 1, 1, 0.55), 0.18, 0.035)
		_fx_puff(global_position + Vector3(sin(_fx_t * 41.0), cos(_fx_t * 29.0), sin(_fx_t * 17.0)) * 0.45, col.lightened(0.3), 0.25, 0.3, 0.25)
		if on_floor:
			_fx_puff(global_position - Vector3.UP * 0.45 + back * 0.4, Color(1, 1, 1, 0.4), 0.5, 0.3, 0.1)
	# charging: sparkles rush into the ball
	if charging and _fx_t - _last_charge_fx > 0.045:
		_last_charge_fx = _fx_t
		var dir := Vector3(cos(_fx_t * 11.0), sin(_fx_t * 7.0) * 0.6 + 0.2, sin(_fx_t * 13.0)).normalized()
		_fx_sparkle_in(global_position + dir * 1.4, col.lightened(0.4))
	# dust while swinging round a pin
	if latched and on_floor and _fx_t - _last_streak > 0.06:
		_last_streak = _fx_t
		_fx_puff(global_position - Vector3.UP * 0.45, Color(1, 1, 1, 0.5), 0.6, 0.3, 0.12)


func _fx_mesh(mesh: Mesh, color: Color, pos: Vector3) -> Array:
	var parent := get_parent()
	if parent == null:
		return []
	var mat := _unshaded(color)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = pos
	return [mi, mat]


func _fx_puff(pos: Vector3, color: Color, size: float, life: float, rise: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	var r := _fx_mesh(sm, color, pos)
	if r.is_empty():
		return
	var mi: MeshInstance3D = r[0]
	var mat: StandardMaterial3D = r[1]
	mi.scale = Vector3.ONE * size
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size * 2.2, life).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "global_position", pos + Vector3.UP * rise, life)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)


func _fx_ring(pos: Vector3, color: Color, r_end: float, life: float) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	var r := _fx_mesh(tm, color, pos)
	if r.is_empty():
		return null
	var mi: MeshInstance3D = r[0]
	var mat: StandardMaterial3D = r[1]
	mi.scale = Vector3(0.4, 1.0, 0.4)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r_end, 0.6, r_end), life).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)
	return mi


func _fx_streak(a: Vector3, b: Vector3, color: Color, life: float, width: float) -> void:
	if a.distance_to(b) < 0.01:
		return
	var bm := BoxMesh.new()
	bm.size = Vector3(width, width, a.distance_to(b))
	var r := _fx_mesh(bm, color, (a + b) * 0.5)
	if r.is_empty():
		return
	var mi: MeshInstance3D = r[0]
	var mat: StandardMaterial3D = r[1]
	mi.look_at_from_position((a + b) * 0.5, b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(0.2, 0.2, 1.0), life)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)


func _fx_sparkle_in(from: Vector3, color: Color) -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	var r := _fx_mesh(sm, color, from)
	if r.is_empty():
		return
	var mi: MeshInstance3D = r[0]
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "global_position", global_position, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.3, 0.18)
	tw.chain().tween_callback(mi.queue_free)


func _fx_land(strength: float) -> void:
	var feet := global_position - Vector3.UP * (_half_height() - 0.04)
	_fx_ring(feet, Color(1, 1, 1, 0.7), 1.2 + 1.4 * strength, 0.3)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + 0.3
		_fx_puff(feet + Vector3(cos(ang), 0.0, sin(ang)) * 0.45, Color(1, 1, 1, 0.55), 0.5 + 0.4 * strength, 0.35, 0.12)


func _ease_out_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


func _update_visuals(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	var on_floor := is_on_floor()
	_idle_t += delta

	# --- curl / uncurl: fold the limbs and move the body ---
	var target_out := 1.0 if form == Form.FOOT else 0.0
	_limb_out = move_toward(_limb_out, target_out, (12.0 if form == Form.MARBLE else 9.0) * delta)
	_pop_offset = move_toward(_pop_offset, 0.0, 3.2 * delta)
	var out_e := _ease_out_back(_limb_out) if form == Form.FOOT else _limb_out
	_limbs_root.visible = _limb_out > 0.02
	_limbs_root.scale = Vector3.ONE * maxf(out_e, 0.01)
	_crown_top.visible = has_piece("king") and _limb_out > 0.6 and not is_instance_valid(_knit_anim) and character != "yeoyo"
	if is_instance_valid(_knit_anim):
		_knit_animate(delta)

	# --- squash & stretch spring (landings, jumps) ---
	if on_floor and not _vis_on_floor:
		_squash_v += clampf(-_last_vy * 0.06, 0.0, 1.6)  # land: squash by impact
		if _last_vy < -4.0:
			_fx_land(clampf(-_last_vy / 16.0, 0.3, 1.6))
	elif not on_floor and _vis_on_floor and velocity.y > 4.0:
		_squash_v -= 1.0  # take-off: stretch
		_fx_ring(global_position - Vector3.UP * (_half_height() - 0.04), Color(1, 1, 1, 0.6), 1.3, 0.25)
	_vis_on_floor = on_floor
	_last_vy = velocity.y
	_squash_v += (-220.0 * _squash - 14.0 * _squash_v) * delta
	_squash += _squash_v * delta
	var sq := clampf(_squash, -0.25, 0.35)

	if form == Form.MARBLE:
		# rolling: spin the glass; charging spins it up hard in the aim direction
		var spin_axis := Vector3.UP.cross(flat.normalized()) if speed > 0.1 else Vector3.ZERO
		var spin := speed / MARBLE_RADIUS
		if charging:
			spin_axis = Vector3.UP.cross(charge_dir)
			spin = 10.0 + 40.0 * clampf(charge_t / ac_full, 0.0, 1.0)
		if spin_axis.length() > 0.01:
			_spin.rotate((_visual.global_transform.basis.orthonormalized().inverse() * spin_axis).normalized(), spin * delta)  # (a blink squashes the visual)
		var csq := 0.25 * clampf(charge_t / ac_full, 0.0, 1.0) if charging else 0.0
		_body.scale = Vector3(1.0 + sq * 0.5 + csq * 0.5, 1.0 - sq - csq, 1.0 + sq * 0.5 + csq * 0.5) * ur_scale  # unravelling shrinks the ball
		if unravelling:  # the ball rolls along its yarn
			var ahead := ur_head - global_position
			if ahead.length() > 0.05:
				_spin.rotate(Vector3.RIGHT, -6.0 * delta)
		_body.position.y = lerpf(0.0, 0.25, _limb_out) + _pop_offset
		_body.rotation = Vector3.ZERO
		_taw_stretch = move_toward(_taw_stretch, 1.0 if (character == "taw" and charging and not charge_on_ground) else 0.0, delta * 12.0)
		if _taw_stretch > 0.0:  # Taw charging: long and thin, pointing where he aims
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(charge_dir.x, charge_dir.z), 1.0 - exp(-25.0 * delta))
			_body.scale = _body.scale.lerp(Vector3(0.7, 0.7, 1.6), _taw_stretch)
	else:
		# stand the eye back up, facing forward
		_spin.basis = _spin.basis.orthonormalized().slerp(Basis.IDENTITY, 1.0 - exp(-14.0 * delta))
		if speed > 0.5:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-14.0 * delta))
		# walk cycle
		var swing := clampf(speed / run_speed, 0.0, 1.0)
		if on_floor and speed > 0.3:
			_walk_phase += delta * (7.0 + speed * 1.5)
		var bob := absf(sin(_walk_phase)) * 0.06 * swing if on_floor else 0.0
		var breathe := sin(_idle_t * 2.3) * 0.015 * (1.0 - swing)
		for i in 2:
			var s := sin(_walk_phase + PI * float(i))
			var hip_x := -s * 0.75 * swing
			var knee_x := maxf(0.0, s) * 1.0 * swing
			if not on_floor:
				hip_x = -0.55 if velocity.y > 0.0 else 0.15  # tuck rising, reach falling
				knee_x = 1.0 if velocity.y > 0.0 else 0.25
			_hips[i].rotation.x = lerp_angle(_hips[i].rotation.x, hip_x, 1.0 - exp(-20.0 * delta))
			_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, knee_x, 1.0 - exp(-20.0 * delta))
			var side := -1.0 if i == 0 else 1.0
			var arm_x := s * 0.7 * swing
			var arm_z := (0.5 + 0.1 * swing) * side
			if latched and latch_mode != "orbit":
				arm_x = -2.6  # both mitts up, holding the yarn
				arm_z = 0.3 * side
			elif not on_floor:
				arm_x = -0.3
				arm_z = (1.6 if velocity.y > 0.0 else 1.1) * side  # arms up in the air
			_shoulders[i].rotation.x = lerp_angle(_shoulders[i].rotation.x, arm_x, 1.0 - exp(-18.0 * delta))
			_shoulders[i].rotation.z = lerp_angle(_shoulders[i].rotation.z, arm_z, 1.0 - exp(-18.0 * delta))
		# lean into speed, rock with each step, flip on a double jump
		_lean = lerpf(_lean, 0.18 * swing if on_floor else 0.05, 1.0 - exp(-10.0 * delta))
		_body.position.y = lerpf(0.0, 0.25, _limb_out) + _pop_offset + bob - sq * 0.12
		_body.scale = Vector3(1.0 + sq * 0.5, 1.0 - sq + breathe, 1.0 + sq * 0.5)
		if _flip_t >= 0.0:
			var fl: Array = FLIPS[_flip_i]
			_flip_t += delta / float(fl[4])
			var e := 1.0 - pow(1.0 - minf(_flip_t, 1.0), 3.0)
			_body.rotation = (Basis(fl[0], TAU * float(fl[1]) * e) * Basis(fl[2], TAU * float(fl[3]) * e)).get_euler()
			if _flip_t >= 1.0:
				_flip_t = -1.0
				_body.rotation = Vector3.ZERO
		else:
			_body.rotation = Vector3(_lean, 0.0, sin(_walk_phase) * 0.06 * swing + _turn_tilt)

	if _slam_t >= 0.0:
		_slam_t += delta
		var amp := _slam_k * exp(-8.0 * _slam_t) * cos(26.0 * _slam_t)
		var nl := (_visual.global_basis.inverse() * _slam_n).normalized()
		_body.position = Vector3(0.0, _body.position.y, 0.0)
		if form != Form.MARBLE or _slam_t > 0.6:
			_slam_t = -1.0
		else:  # squash along the wall's normal, bulge sideways
			var sa := 1.0 - 0.6 * amp
			var sb := 1.0 + 0.32 * amp
			_body.basis = Basis(Vector3.RIGHT * sb + nl * nl.x * (sa - sb), Vector3.UP * sb + nl * nl.y * (sa - sb), Vector3.BACK * sb + nl * nl.z * (sa - sb))
			_body.position -= nl * MARBLE_RADIUS * maxf(1.0 - sa, 0.0) * exp(-25.0 * _slam_t)  # stays against the wall at first

	# --- the eye: blinks, narrows when charging, pops wide on a perfect ---
	_eye_blink_t -= delta
	if _eye_blink_t <= 0.0:
		_eye_blink = 1.0
		_eye_blinks += 1
		_eye_blink_t = 2.2 + float(_eye_blinks % 3) * 0.9
	_eye_blink = move_toward(_eye_blink, 0.0, delta / 0.12)
	_eye_wide = move_toward(_eye_wide, 0.0, delta * 2.5)
	var lid := 1.0 - 0.9 * sin(_eye_blink * PI) if _eye_blink > 0.0 else 1.0
	var charge_k := clampf(charge_t / ac_full, 0.0, 1.0) if charging else 0.0
	var wide := 1.0 + 0.35 * _eye_wide
	_iris.scale = Vector3(wide, wide * lid * (1.0 - 0.35 * charge_k), 0.3)
	_pupil.scale = Vector3(0.35 * (1.0 - 0.6 * charge_k) * (1.0 + 0.8 * _eye_wide), lid * (1.0 - 0.2 * charge_k), 0.3)
	_glass_mat.emission_energy_multiplier = 2.0 * charge_k

	# Dama: flip the disc onto its edge as it curls; roll like a wheel along its heading
	if _disc_orient != null:
		_disc_orient.rotation.y = (1.0 - _limb_out) * PI * 0.5
		# Button wobbles like a rolling coin (more when slow), and sways a little standing
		var wob := 0.0
		if form == Form.MARBLE:
			wob = sin(_fx_t * 9.0) * (0.06 + 0.22 * (1.0 - clampf(speed / 6.0, 0.0, 1.0))) * clampf(speed, 0.0, 1.0)
		else:
			wob = sin(_fx_t * 2.0) * 0.03
		_disc_orient.rotation.z = wob
		if form == Form.MARBLE and speed > 0.5:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-12.0 * delta))
	if character == "yeoyo":
		_yeoyo_animate(delta, speed, on_floor, flat)
	# lean into turns
	var yaw_rate := wrapf(_visual.rotation.y - _last_yaw, -PI, PI) / maxf(delta, 0.001)
	_last_yaw = _visual.rotation.y
	_turn_tilt = lerpf(_turn_tilt, clampf(-yaw_rate * 0.045, -0.35, 0.35), 1.0 - exp(-10.0 * delta))
	_update_fx(delta, speed, on_floor)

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
	var cooling := king_cooldown > 0.0
	if not cooling:
		if _clock.visible:
			_clock.visible = false
			_burst(global_position + Vector3.UP * 0.3, Color(1.0, 0.85, 0.3, 0.8), 0.9)  # ready!
		return
	_clock.visible = true
	_clock.global_position = global_position + Vector3.UP * (0.05 if form == Form.FOOT else -0.2)  # on the chest, below the eye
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
	# the path: a flat dash then a fall (air), or a flat roll (ground)
	_charge_path.clear()
	var p := global_position + dir * 0.5
	var v := dir * speed
	var steps := 32
	var dt := 0.7 / float(steps)
	var dash_left := dash_time if not charge_on_ground else 99.0
	var glide_left := glide_time
	_charge_path.append(p)
	for i in steps:
		if dash_left > 0.0:
			dash_left -= dt
			if dash_left <= 0.0:
				v.x *= dash_exit_mult
				v.z *= dash_exit_mult
		else:
			v.y -= Rules.gravity_down * dt * (glide_gravity if glide_left > 0.0 else 1.0)
			glide_left -= dt
		p += v * dt
		_charge_path.append(p)
	for k in _preview.size():
		var dot := _preview[k]
		dot.visible = true
		var idx := mini(int(float(k + 1) * float(steps) * (ac_preview / 0.7) / float(_preview.size())), steps)
		dot.global_position = _charge_path[idx]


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


## One ghost in the blink trail: a glowing see-through copy of the character (body, mitts, boots) that lingers.
func _ghost(pos: Vector3, k: float, life: float = 0.45, grow: float = 1.0) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var col: Color = CHARACTER_COLORS.get(character, GOLD).lerp(GOLD, 0.35)
	var mat := _unshaded(Color(col, 0.7 - 0.3 * k))
	var g := Node3D.new()
	parent.add_child(g)
	g.global_position = pos
	var offset := pos - global_position
	var sph := SphereMesh.new()
	sph.radius = MARBLE_RADIUS
	sph.height = MARBLE_RADIUS * 2.0
	var body := MeshInstance3D.new()
	body.mesh = sph
	body.material_override = mat
	g.add_child(body)
	body.global_position = _body.global_position + offset
	if _limb_out > 0.5:
		var small := SphereMesh.new()
		small.radius = 0.13
		small.height = 0.26
		for holder in _knees + _shoulders:
			for c in holder.get_children():
				if c is MeshInstance3D:
					var m := MeshInstance3D.new()
					m.mesh = small
					m.material_override = mat
					g.add_child(m)
					m.global_position = (c as Node3D).global_position + offset
					break
	var tw := g.create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.tween_property(g, "scale", Vector3.ONE * grow, life)
	tw.chain().tween_callback(g.queue_free)


## Arrival: crown flash, a soft burst, a light "ting" and a tiny settle. No camera movement.
func _blink_arrive_fx(to: Vector3, snapped: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	_fx_snap(to - Vector3.UP * (_half_height() - 0.02))
	_play(_snd_crack, 3.4, -8.0)  # snap!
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
