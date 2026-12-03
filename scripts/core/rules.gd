extends Node
## Autoload "Rules": loads the data files that are the single source of truth for movement.
## The player controller, the generator and the playtester all read from here.

var physics: Dictionary = {}
var pieces: Dictionary = {}
var design: Dictionary = {}
var kart: Dictionary = {}

var gravity_up: float = 0.0
var gravity_down: float = 0.0
var jump_velocity: float = 0.0


func _ready() -> void:
	load_all()


func load_all() -> void:
	physics = _load_json("res://data/rules/physics.json")
	pieces = _load_json("res://data/pieces/pieces.json")
	design = _load_json("res://data/rules/design.json")
	kart = _load_json("res://data/rules/kart.json")
	var foot: Dictionary = physics.get("foot", {})
	var h: float = foot.get("jump_height", 2.2)
	var t: float = foot.get("jump_time_to_apex", 0.36)
	gravity_up = 2.0 * h / (t * t)
	jump_velocity = 2.0 * h / t
	gravity_down = gravity_up * float(foot.get("fall_gravity_multiplier", 1.6))


func piece(id: String) -> Dictionary:
	for p in pieces.get("pieces", []):
		if p.get("id", "") == id:
			return p
	return {}


func piece_params(id: String) -> Dictionary:
	return piece(id).get("params", {})


func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Rules: could not parse %s" % path)
		return {}
	return data
