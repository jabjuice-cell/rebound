extends BiomeLevel

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/lantern-quilt/level_34_moon_canal.json"))
