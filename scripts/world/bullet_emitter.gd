class_name BulletEmitter
extends Node3D
## Rook turret for "bullet hell" moments. Fires deterministic patterns on a fixed tick clock (no randomness),
## so the playtester can solve them and every attempt plays out identically. Resets on death.
## Bullets are drawn with one MultiMesh and hit-tested against the player directly (cheap and exact).
## Patterns:
##   "wall"   - a grid of bullets marching along `direction`. Too tall to jump: blink THROUGH it.
##   "spiral" - rotating arms from the centre. Slip between the arms, blink across when trapped.

const BULLET_RADIUS := 0.25
const BULLET_COLOR := Color(1.0, 0.25, 0.3)
const CUE_COLOR := Color(1.0, 1.0, 0.75)
const CUE_DISTANCE := 2.8  # within this, a blink carries you through the wall

var pattern: String = "wall"
var direction: Vector3 = Vector3.BACK  # travel direction for "wall"
var speed: float = 6.0
var period: float = 1.1  # seconds between volleys
var phase: float = 0.0  # delay before the first volley
var width: float = 6.0  # wall width, across `direction`
var rows: Array = [0.4, 1.3, 2.2]  # heights above the emitter
var spacing: float = 0.5
var arms: int = 3
var spin: float = 1.4  # spiral: radians per second
var max_distance: float = 24.0
var max_bullets: int = 800

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _dist := PackedFloat32Array()
var _tick: int = 0
var _mm: MultiMesh
var _player: Node


func _ready() -> void:
	add_to_group("emitter")
	add_to_group("resettable")
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _ball_bearing_mesh()
	_mm.instance_count = max_bullets
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.top_level = true
	add_child(mmi)
	mmi.global_transform = Transform3D.IDENTITY


## A polished steel ball bearing: mirrors the scene round it (shaders/chrome.gdshader), with a red hazard edge.
static func _ball_bearing_mesh() -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = BULLET_RADIUS
	sm.height = BULLET_RADIUS * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	var chrome := ShaderMaterial.new()
	chrome.shader = load("res://shaders/chrome.gdshader")
	sm.material = chrome
	return sm


## The closest any two turrets' patterns come in this level (design rule: never under min_pattern_gap).
static func least_gap(tree: SceneTree) -> float:
	var es := tree.get_nodes_in_group("emitter")
	var least := INF
	for i in es.size():
		for j in range(i + 1, es.size()):
			least = minf(least, pattern_gap(es[i], es[j]))
	return least


## The flat (x, z) area this turret's bullets ever cover: {"c": centre, "half": Vector2, "r": rounding}.
func cover() -> Dictionary:
	var c := Vector2(global_position.x, global_position.z)
	if pattern == "spiral":
		return {"c": c, "half": Vector2.ZERO, "r": 0.8 + max_distance + BULLET_RADIUS}
	var d := Vector2(direction.x, direction.z).normalized()
	var half := Vector2(absf(d.x), absf(d.y)) * max_distance * 0.5 + Vector2(absf(d.y), absf(d.x)) * width * 0.5
	return {"c": c + d * max_distance * 0.5, "half": half, "r": BULLET_RADIUS}


## Clear space between two turrets' bullet areas (negative = they overlap).
static func pattern_gap(a: BulletEmitter, b: BulletEmitter) -> float:
	if absf(a.global_position.y - b.global_position.y) > 4.0:
		return INF
	var ca := a.cover()
	var cb := b.cover()
	var d: Vector2 = ((ca["c"] as Vector2) - (cb["c"] as Vector2)).abs() - (ca["half"] as Vector2) - (cb["half"] as Vector2)
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0) - float(ca["r"]) - float(cb["r"])


func reset() -> void:
	_tick = 0
	_pos.clear()
	_vel.clear()
	_dist.clear()
	_mm.visible_instance_count = 0


func _physics_process(delta: float) -> void:
	var phase_ticks := int(round(phase / delta))
	var period_ticks := maxi(int(round(period / delta)), 1)
	if _tick >= phase_ticks and (_tick - phase_ticks) % period_ticks == 0:
		_fire(_tick * delta)
	_tick += 1

	var keep := 0
	for i in _pos.size():
		var p := _pos[i] + _vel[i] * delta
		var d := _dist[i] + _vel[i].length() * delta
		if d <= max_distance:
			_pos[keep] = p
			_vel[keep] = _vel[i]
			_dist[keep] = d
			keep += 1
	_pos.resize(keep)
	_vel.resize(keep)
	_dist.resize(keep)

	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if _player != null and float(_player.get("invuln")) <= 0.0:
		for p in _pos:
			if _player.call("touches_sphere", p, BULLET_RADIUS):
				_player.call("hit_hazard")
				break

	var n := mini(_pos.size(), max_bullets)
	var pp := Vector3(1e9, 1e9, 1e9)
	if _player != null:
		pp = (_player as Node3D).global_position
	for i in n:
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _pos[i]))
		# bullets close enough to blink through flash white: that's the cue
		var to_player := pp - _pos[i]
		var near := to_player.length() < CUE_DISTANCE and to_player.dot(_vel[i]) > 0.0
		_mm.set_instance_color(i, CUE_COLOR if near else BULLET_COLOR)
	_mm.visible_instance_count = n


## Would a body (radius r, half-height `half` of its centre segment) at `at` touch any bullet?
func danger_at(at: Vector3, r: float, half: float) -> bool:
	for p in _pos:
		var y := clampf(p.y, at.y - half, at.y + half)
		if Vector3(at.x, y, at.z).distance_to(p) < r + BULLET_RADIUS:
			return true
	return false


func _fire(t: float) -> void:
	var origin := global_position
	match pattern:
		"wall":
			var dir := direction.normalized()
			var right := Vector3.UP.cross(dir).normalized()
			var count := int(round(width / spacing)) + 1
			for h in rows:
				for i in count:
					_spawn(origin + right * (-width * 0.5 + i * spacing) + Vector3.UP * float(h), dir * speed)
		"spiral":
			var base := t * spin
			for a in arms:
				var ang := base + TAU * float(a) / float(arms)
				var dir := Vector3(cos(ang), 0.0, sin(ang))
				for h in rows:
					_spawn(origin + Vector3.UP * float(h) + dir * 0.8, dir * speed)


func _spawn(p: Vector3, v: Vector3) -> void:
	if _pos.size() >= max_bullets:
		return
	_pos.append(p)
	_vel.append(v)
	_dist.append(0.0)
