class_name KartSave
extends RefCounted
## Tests inject their own path. Production times are never touched by tests.
var path: String
var data: Dictionary = {"won": false, "losses": 0, "best_ticks": 0, "course_version": 6, "starts": 0}

func _init(file: String = "user://kart.json") -> void:
	path = file
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			for key in data:
				if parsed.has(key):
					data[key] = parsed[key]
			# Previous course times are incomparable; retain wins/losses and travel access.
			if int(parsed.get("course_version",0)) != 6:
				data.best_ticks = 0
				data.course_version = 6

func begin_attempt() -> int:
	data.starts = int(data.get("starts",0))+1
	write()
	return int(data.starts)

func result(place: int, ticks: int) -> void:
	if place <= 2:
		data.won = true
	else:
		data.losses = int(data.losses) + 1
	if ticks > 0 and (int(data.best_ticks) == 0 or ticks < int(data.best_ticks)):
		data.best_ticks = ticks
	write()

func can_skip() -> bool:
	return int(data.losses) >= int(Rules.kart.losses_before_skip)

func skip() -> void:
	data.won = true
	write()

func write() -> void:
	data.course_version = 6
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
	else:
		push_error("Could not save kart results: %s" % FileAccess.get_open_error())
