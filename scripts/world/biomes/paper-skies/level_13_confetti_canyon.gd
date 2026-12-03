extends BiomeLevel

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/paper-skies/level_13_confetti_canyon.json"))
