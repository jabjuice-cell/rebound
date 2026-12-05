extends BiomeLevel

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/paintbox-falls/level_55_the_unfinished_masterpiece.json"))
