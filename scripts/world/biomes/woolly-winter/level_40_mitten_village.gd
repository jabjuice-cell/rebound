extends BiomeHub

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/woolly-winter/level_40_mitten_village.json"))
