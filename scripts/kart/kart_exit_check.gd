class_name KartExitCheck
extends Node
## Outlives the race so the skip test proves the destination scene really loads.
var failures: Array = []
var checks: int = 0
var test_path: String
var ticks := 0

func _physics_process(_dt: float) -> void:
	ticks += 1
	if ticks < 10:
		return
	var board := get_tree().current_scene as BoardBase
	var ok := board != null and board.level_id()==1
	print("CHECK %s: skip actually opens Board 1" % ("OK" if ok else "FAIL"))
	if not ok:
		failures.append("skip did not open Board 1")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("AUTOTEST DONE deaths=0 checks=%d failed=%d" % [checks+1,failures.size()])
	for failure in failures:
		print("  FAILED: ",failure)
	get_tree().quit(0 if failures.is_empty() else 1)
