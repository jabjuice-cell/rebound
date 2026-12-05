extends BiomeLevel

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/bead-reef/level_26_the_chime_current.json"))
