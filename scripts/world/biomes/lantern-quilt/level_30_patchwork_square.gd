extends BiomeHub

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/lantern-quilt/level_30_patchwork_square.json"))
