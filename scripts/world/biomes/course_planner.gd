class_name CoursePlanner
extends RefCounted
## Deterministic beat-based course planner for BiomeLevel. See design/15-level-engine.md.
## plan() turns one JSON section into a list of pad specs: teach -> develop -> twist -> rest.
## Numbers live in data/rules/design.json "course". Seed = hash(level id, section index, GENERATOR_VERSION).
const GENERATOR_VERSION := 1
const MARBLE_SKIP := ["tightrope", "hazard_hop", "zigzag", "strip_run"]
const ANCHOR_HARD := ["swing", "thread", "charge", "tape", "cut", "paint", "scarf", "roll_down"]
const BEATS := {
	"stairs": {"n": 3, "hi": false},
	"sweep": {"n": 4, "hi": false},
	"strip_run": {"n": 2, "hi": false},
	"fork": {"n": 2, "hi": false},
	"hairpin": {"n": 3, "hi": false},
	"tightrope": {"n": 1, "hi": false},
	"long_jump": {"n": 2, "hi": true},
	"zigzag": {"n": 3, "hi": true},
	"drop_climb": {"n": 3, "hi": true},
	"hazard_hop": {"n": 2, "hi": true},
	"tall_step": {"n": 1, "hi": true},
}
var cfg: Dictionary
var rules: Dictionary
var rng := RandomNumberGenerator.new()
var jump_range: float
var jump_h: float
var wander := 0.0
var cum_y := 0.0
var section_count := 1
var base_mode := "jump"
var _beat := ""
var _log: Array = []

func _init(config: Dictionary) -> void:
	cfg = config
	rules = Rules.design.course
	jump_range = float(Rules.physics._derived_reference.flat_jump_max_distance)
	jump_h = float(Rules.physics.foot.jump_height)
	section_count = config.sections.size()

## Which beats a section used, for tests and the design doc.
func beat_log() -> Array:
	return _log

func tier() -> float:
	var id := int(cfg.id)
	return clampf(float((id / 10 - 1) * 5 + (id % 10 - 1)) / 24.0, 0.0, 1.0)

## Level-position difficulty 0..1: rises with section index, small dip after each hard section.
func difficulty(si: int) -> float:
	var t := float(si) / maxf(1.0, section_count - 1.0)
	if si > 0 and (si - 1) % 3 == 2: t -= float(rules.dip)
	return clampf(t, 0.0, 1.0)

func _ctx(t: float, marble: bool) -> Dictionary:
	var k := tier()
	var g := lerpf(float(rules.gap_start), lerpf(float(rules.gap_end[0]), float(rules.gap_end[1]), k), t)
	var s := lerpf(float(rules.pad_start), lerpf(float(rules.pad_end[0]), float(rules.pad_end[1]), k), t)
	var rm := lerpf(float(rules.rise_start), lerpf(float(rules.rise_end[0]), float(rules.rise_end[1]), k), t) * jump_h
	if marble:
		g = minf(g, float(rules.roll_gap_cap))
		s = maxf(s, float(rules.roll_pad_min))
		rm = minf(rm, float(rules.roll_rise_cap) * jump_h)
	return {"g": minf(g, float(rules.gap_hard_cap)), "s": s, "rm": rm, "marble": marble, "t": t}

func _base(si: int, tk: float) -> float:
	var p := (float(si) + tk) / float(section_count)
	match String(cfg.get("layout", "ridge")):
		"ring": return TAU * p
		"spiral": return TAU * 1.45 * p
		"switchback": return [0.0, 2.1, -2.1][si % 3]
		"harbour": return [-0.4, -0.9, 0.4, 0.9, 0.0, 0.0][si % 6]
		"roofs", "market": return [-0.6, 0.6, -0.3, 0.3, 0.0, 0.0][si % 6]
		"zigzag", "forest": return -0.5 if si % 2 else 0.5
	return 0.35 * sin(1.7 * si + int(cfg.id) * 0.7)

func _shape() -> String:
	var round_odds := 0.8 if cfg.get("round", false) else 0.25
	return "round" if rng.randf() < round_odds else "rect"

func _pad(w: float, d: float, gap: float, dy: float, off := 0.0, drift := 0.0, shape := "") -> Dictionary:
	if shape == "": shape = _shape()
	if shape == "round": d = w
	return {"mode": base_mode, "w": w, "d": d, "shape": shape, "gap": gap, "dy": dy, "off": off, "drift": drift, "beat": _beat}

func _climb(c: Dictionary) -> float:
	return clampf(c.rm * rng.randf_range(0.55, 0.9), 0.45, 1.5)

func _beat_specs(name: String, c: Dictionary) -> Array:
	_beat = name
	var g: float = c.g
	var s: float = c.s
	var r := jump_range
	var out: Array = []
	var sign := 1.0 if rng.randf() < 0.5 else -1.0
	match name:
		"stairs":
			for i in 3: out.append(_pad(s * 0.85, s * 0.85, r * g * 0.6, _climb(c), sign * 0.12 * i))
		"long_jump":
			out.append(_pad(maxf(s, 3.2), 4.5, r * g * 0.45, 0.0, 0.0, 0.0, "rect"))
			out.append(_pad(s * 1.8, s * 1.8, r * minf(g * 1.12, float(rules.gap_hard_cap)), rng.randf_range(-0.3, 0.4)))
		"zigzag":
			for i in 3: out.append(_pad(maxf(s * 0.8, 2.4), maxf(s * 0.8, 2.4), r * g * 0.9, rng.randf_range(-0.2, 0.3), sign * 0.8 * (1 if i % 2 == 0 else -1)))
		"drop_climb":
			out.append(_pad(s * 1.2, s * 1.2, r * g * 0.45, -rng.randf_range(1.8, 3.0)))
			out.append(_pad(s, s, r * g * 0.55, _climb(c)))
			out.append(_pad(s, s, r * g * 0.55, _climb(c)))
		"tightrope":
			var p := _pad(s * 1.1, s * 1.1, rng.randf_range(6.5, 9.0), rng.randf_range(-0.4, 0.5), 0.0, 0.0, "round")
			p.mode = "walk"
			p.bridge = lerpf(1.8, 1.2, float(c.t))
			out.append(p)
		"strip_run":
			var strip := _pad(clampf(s * 0.5, 1.9, 2.6), rng.randf_range(8.0, 10.0), r * g * 0.8, 0.0, 0.0, 0.0, "rect")
			out.append(strip)
			out.append(_pad(s, s, r * g * 0.7, rng.randf_range(-0.3, 0.5)))
		"hazard_hop":
			out.append(_pad(s * 1.3, 3.6, r * g * 0.5, 0.0, 0.0, 0.0, "rect"))
			var far := _pad(s * 1.3, 3.6, 1.8, 0.0, 0.0, 0.0, "rect")
			far.hazard = true
			out.append(far)
		"sweep":
			for i in 4: out.append(_pad(s, s, r * g * 0.75, rng.randf_range(0.0, 0.4), 0.0, sign * 0.4, "round"))
		"hairpin":
			out.append(_pad(s * 1.5, s * 1.5, r * g * 0.55, 0.0))
			out.append(_pad(s * 1.1, s * 1.1, r * g * 0.7, rng.randf_range(0.0, 0.5), 0.0, sign * 2.0))
			out.append(_pad(s, s, r * g * 0.7, rng.randf_range(0.0, 0.5)))
		"fork":
			out.append(_pad(s * 1.2, s * 1.2, r * g * 0.6, 0.0, sign * 0.9))
			out.append(_pad(s * 1.2, s * 1.2, r * g * 0.6, 0.2, -sign * 0.9))
			out.back().shortcut = true
		"tall_step":
			out.append(_pad(s * 1.3, s * 1.3, r * minf(g * 0.45, 0.4), minf(c.rm, 0.9 * jump_h)))
	return out

func _approach(step: Array, c: Dictionary) -> Dictionary:
	var width := maxf(float(step[4]), 4.4)
	var p := _pad(width, width, jump_range * float(c.g) * 0.5, 0.0, 0.0, 0.0, "rect")
	p.yaw0 = true
	p.beat = "approach"
	return p

func _anchor(step: Array, beat := "anchor") -> Dictionary:
	var shape := "round" if cfg.get("round", false) else "rect"
	return {"mode": step[3], "w": float(step[4]), "d": float(step[4]), "shape": shape, "anchor": true, "step": step, "yaw0": true, "beat": beat + ":" + String(step[3]), "gap": 0.0, "dy": 0.0, "off": 0.0, "drift": 0.0}

func _pick(pool: Array, used: Array, want_hi: bool, marble: bool) -> String:
	var options: Array = []
	for name in pool:
		if marble and name in MARBLE_SKIP: continue
		if used.size() > 0 and name == used[-1]: continue
		if used.size() > 1 and name == used[-2]: continue
		if bool(BEATS[name].hi) != want_hi: continue
		options.append(name)
	if options.is_empty():
		for name in pool:
			if not (marble and name in MARBLE_SKIP) and (used.is_empty() or name != used[-1]): options.append(name)
	if options.is_empty(): options = ["stairs"]
	# Beats not yet used in this section come first, so a section reads as varied.
	var fresh: Array = options.filter(func(n: String) -> bool: return not n in used)
	if not fresh.is_empty(): options = fresh
	return options[rng.randi() % options.size()]

func plan(si: int, desc: Dictionary) -> Array:
	rng.seed = ("%d:%d:%d" % [int(cfg.id), si, GENERATOR_VERSION]).hash()
	var anchors: Array = []
	var rolls := 0
	for step in desc.steps:
		if step[3] == "roll": rolls += 1
		elif step[3] != "jump": anchors.append(step)
	base_mode = "roll" if rolls * 2 > desc.steps.size() - anchors.size() else "jump"
	var marble := base_mode == "roll"
	var t := difficulty(si)
	var c_teach := _ctx(t * 0.55, marble)
	var c_dev := _ctx(t, marble)
	var c_twist := _ctx(minf(1.0, t * 1.15 + 0.1), marble)
	var budget: int = desc.steps.size() - 1
	var pool: Array = BEATS.keys()
	var used: Array = []
	var specs: Array = []
	var last_hi := false
	var pending: Array = anchors.duplicate()
	# Teach: the section's key mode, safe and wide, shown once.
	var teach_note := "teach"
	if not pending.is_empty():
		var first: Array = pending.pop_front()
		if first[3] != "walk": specs.append(_approach(first, c_teach))
		specs.append(_anchor(first, teach_note))
		last_hi = first[3] in ANCHOR_HARD
	else:
		var low := _pick(pool, used, false, marble)
		specs.append_array(_beat_specs(low, c_teach))
		used.append(low)
	# Develop: combine fillers and the remaining anchors, alternating tension and release.
	var twist_n := 3
	var guard := 0
	while specs.size() < budget - twist_n and guard < 12:
		guard += 1
		if not pending.is_empty() and (rng.randf() < 0.5 or budget - twist_n - specs.size() <= 2 * pending.size() + 1):
			var step: Array = pending.pop_front()
			if step[3] != "walk": specs.append(_approach(step, c_dev))
			specs.append(_anchor(step, "develop"))
			last_hi = step[3] in ANCHOR_HARD
			continue
		var name := _pick(pool, used, not last_hi, marble)
		specs.append_array(_beat_specs(name, c_dev))
		used.append(name)
		last_hi = bool(BEATS[name].hi)
	while not pending.is_empty():
		var step: Array = pending.pop_front()
		if step[3] != "walk": specs.append(_approach(step, c_dev))
		specs.append(_anchor(step, "develop"))
	# Twist: the hardest combination, tighter pads. Swing sections twist into a swing chain.
	var swing_anchor: Array = []
	for step in anchors:
		if step[3] == "swing": swing_anchor = step
	if not swing_anchor.is_empty() and t >= 0.3:
		specs.append(_approach(swing_anchor, c_twist))  # a pad between the pins, so the nearest pin is always the next one
		specs.append(_anchor(swing_anchor, "twist-chain"))
		specs.back().chain = true
		used.append("swing_chain")
	else:
		var hard := _pick(pool, used, true, marble)
		specs.append_array(_beat_specs(hard, c_twist))
		used.append(hard)
	# Rest: a wide pad before the checkpoint (the next section's start pad, same footprint).
	var rest := _pad(7.0, 7.0, jump_range * float(c_dev.g) * 0.5, 0.0, 0.0, 0.0, "rect")
	rest.rest = true
	rest.yaw0 = true
	rest.beat = "rest"
	specs.append(rest)
	_log.append({"section": si, "beats": used})
	_finalize(si, specs, c_dev)
	return specs

func _anchor_dy(step: Array) -> float:
	var mode: String = step[3]
	if mode in ["cut", "tape", "swing", "thread", "duck"]: return 0.0
	if mode == "paint": return float(Rules.physics.surfaces.jelly.min_apex) * 0.7
	return jump_h * float(step[1])

## Headings: smooth wandering around the layout's base heading, plus height steering toward the layout's climb.
func _finalize(si: int, specs: Array, c: Dictionary) -> void:
	var climb: Dictionary = rules.net_climb
	var per_section: float = float(climb.get(String(cfg.get("layout", "")), climb.default))
	var target := per_section * float(si + 1)
	var wmax := float(rules.wander_max)
	for k in specs.size():
		var p: Dictionary = specs[k]
		wander = wander * float(rules.wander_relax) + float(p.drift) + rng.randf_range(-1.0, 1.0) * float(rules.wander_noise)
		if absf(float(p.drift)) < 1.5: wander = clampf(wander, -wmax, wmax)
		p.hdg = _base(si, float(k) / float(specs.size())) + wander + float(p.off)
		if p.mode in ["thread", "swing"]:  # the pin swing plane and blink bars are authored along -Z
			p.hdg = 0.0
			p.fixed = true
			wander = -_base(si, float(k) / float(specs.size()))
		if p.get("anchor", false):
			cum_y += _anchor_dy(p.step)
			continue
		var left := float(specs.size() - k)
		var dy: float = p.dy + clampf((target - cum_y) / left * 0.5, -0.7, 0.7)
		if p.get("rest", false): dy = clampf(dy, -1.5, 1.5)
		p.dy = clampf(dy, -3.2, maxf(float(c.rm), 0.5))
		cum_y += p.dy
