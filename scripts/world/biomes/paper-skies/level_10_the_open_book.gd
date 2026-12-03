extends BiomeHub

func definition() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://scripts/world/biomes/paper-skies/level_10_the_open_book.json"))
