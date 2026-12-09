extends Node
## Owns real-time hit-stop and air-aim slow motion. Menus and hit-stop share pause ownership.
var frozen := false
var menu_paused := false
var hit_stop_count := 0
var _until_usec := 0
var _charge_owner: WeakRef
var _base_scale := 1.0
var _owns_scale := false
var _pressed: Dictionary = {}
var _released: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100

func _process(_delta: float) -> void:
	if frozen and Time.get_ticks_usec() >= _until_usec:
		frozen = false
		get_tree().paused = menu_paused
	_update_scale()

func request_hit_stop(seconds: float) -> void:
	if seconds <= 0 or menu_paused:
		return
	hit_stop_count += 1
	_until_usec = maxi(_until_usec, Time.get_ticks_usec() + int(seconds * 1000000))
	frozen = true
	get_tree().paused = true

func set_menu_paused(value: bool) -> void:
	menu_paused = value
	get_tree().paused = menu_paused or frozen
	_update_scale()

func set_air_charge(owner: Node, active: bool) -> void:
	if active:
		_charge_owner = weakref(owner)
	elif _charge_owner != null and _charge_owner.get_ref() == owner:
		_charge_owner = null
	_update_scale()

func _update_scale() -> void:
	var owner: Node = _charge_owner.get_ref() if _charge_owner != null else null
	var valid: bool = is_instance_valid(owner) and owner.is_inside_tree()
	var ground_yarn: bool = valid and owner.get("character") == "knit" and owner.get("knit_moves") != null and owner.knit_moves.state == 6
	var slow: bool = valid and ((owner.get("charging") and not owner.get("charge_on_ground")) or ground_yarn) and not menu_paused
	if slow:
		if not _owns_scale:
			_base_scale = Engine.time_scale
			_owns_scale = true
		Engine.time_scale = _base_scale * (float(Rules.physics.characters.knit.yarn.get("ground_time_scale", 0.65)) if ground_yarn else float(Rules.physics.marble.air_charge.get("time_scale", 0.08)))
	elif _owns_scale:
		Engine.time_scale = _base_scale
		_owns_scale = false

func physics_delta() -> float:
	# Engine.time_scale can change midway through a physics tick.
	return 1.0 / float(Engine.physics_ticks_per_second)

func unscaled_delta(delta: float) -> float:
	return delta / maxf(Engine.time_scale, 0.0001)

func _input(event: InputEvent) -> void:
	if not frozen or menu_paused or event.is_echo():
		return
	for action in ["character_previous", "character_next", "jump", "curl_toggle", "b_action", "checker", "interact", "restart", "fire"]:
		if InputMap.has_action(action):
			if event.is_action_pressed(action): _pressed[action] = true
			if event.is_action_released(action): _released[action] = true

func was_pressed(action: String) -> bool:
	var buffered := _pressed.has(action)
	_pressed.erase(action)
	return buffered or Input.is_action_just_pressed(action)

func was_released(action: String) -> bool:
	var buffered := _released.has(action)
	_released.erase(action)
	return buffered or Input.is_action_just_released(action)

func clear_player(owner: Node) -> void:
	set_air_charge(owner, false)
	_until_usec = 0
	frozen = false
	if is_inside_tree(): get_tree().paused = menu_paused
	_pressed.clear()
	_released.clear()
