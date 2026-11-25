class_name CraftMat
extends RefCounted
## Arts-and-crafts surface materials (CC0 textures in art/textures/), world-triplanar so any box needs no UVs.
## Cached by (kind, colour): every surface of a kind+colour shares one material.

static var _cache := {}


static func _make(key: String, folder: String, scale: float, tint: Color, ao: bool = false) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var p := "res://art/textures/%s/%s_1K-JPG_" % [folder, folder]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(p + "Color.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "NormalGL.jpg")
	m.roughness_texture = load(p + "Roughness.jpg")
	if ao:
		m.ao_enabled = true
		m.ao_texture = load(p + "AmbientOcclusion.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	_cache[key] = m
	return m


static func felt(color: Color) -> StandardMaterial3D:
	return _make("felt_" + color.to_html(), "Fabric034", 0.5, color)


static func paper(color: Color) -> StandardMaterial3D:
	return _make("paper_" + color.to_html(), "Paper001", 0.5, color)


static func creased_paper(color: Color) -> StandardMaterial3D:
	return _make("creased_" + color.to_html(), "Paper003", 0.5, color)


static func kraft() -> StandardMaterial3D:
	return _make("kraft", "Paper006", 0.5, Color.WHITE)


static func cork() -> StandardMaterial3D:
	return _make("cork", "Cork001", 0.7, Color.WHITE, true)


static func cardboard() -> StandardMaterial3D:
	return _make("cardboard", "Cardboard002", 0.5, Color.WHITE)


static func wood(tint: Color = Color.WHITE) -> StandardMaterial3D:
	return _make("wood_" + tint.to_html(), "Wood096", 0.4, tint)


static func wool(color: Color) -> StandardMaterial3D:
	return _make("wool_" + color.to_html(), "Fabric085", 0.5, color, true)
