class_name Babble
extends RefCounted
## Gibberish voices: a line of text becomes a run of short pitched blips (no recorded dialogue).
## Seeded by the line text, so the same line always sounds the same. Profiles live in data/rules/voices.json,
## bark lines in data/rules/barks.json.

const RATE := 22050
const MAX_BLIPS := 16

static var _voices: Dictionary = {}
static var _barks: Dictionary = {}
static var _cache: Dictionary = {}


static func _load(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


## The line for an event: picked by a counter so it is deterministic (cycles through the list).
static func line(character: String, event: String, counter: int) -> String:
	if _barks.is_empty():
		_barks = _load("res://data/rules/barks.json")
	var lines: Array = _barks.get(character, _barks.get("knit", {})).get(event, [])
	if lines.is_empty():
		return ""
	return lines[counter % lines.size()]


## 16-bit mono PCM of the line in the character's voice. Same (character, text) -> identical bytes.
static func pcm(character: String, text: String) -> PackedByteArray:
	if _voices.is_empty():
		_voices = _load("res://data/rules/voices.json")
	var v: Dictionary = _voices.get(character, _voices.get("knit", {}))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(character + "|" + text)
	var base: float = v.get("base_hz", 330.0)
	var rng_st: float = v.get("range", 5.0)
	var blip: float = v.get("blip", 0.06)
	var gap: float = v.get("gap", 0.03)
	var wave: String = v.get("wave", "sine")
	var bounce: float = v.get("bounce", 0.0)
	var vib: float = v.get("vibrato", 0.0)
	var vol: float = v.get("volume", 0.5)
	var n := clampi(int(ceil(text.length() / 2.5)), 2, MAX_BLIPS)
	var out := PackedByteArray()
	var st := 0.0
	var phase := 0.0
	var n_blip := int(blip * RATE)
	var n_gap := int(gap * RATE)
	for i in n:
		st = clampf(st + rng.randf_range(-rng_st * 0.6, rng_st * 0.6), -rng_st, rng_st)
		var f0 := base * pow(2.0, (st + (bounce if i % 2 == 0 else 0.0)) / 12.0)
		var len_k := rng.randf_range(0.7, 1.3)
		var nb := int(n_blip * len_k)
		var slide := pow(2.0, (bounce * 0.5) / 12.0)
		for s in nb:
			var t := float(s) / nb
			var env := minf(t * 12.0, 1.0) * (1.0 - t) 
			var f := f0 * lerpf(1.0, slide, t) * (1.0 + vib * sin(t * 40.0))
			phase += TAU * f / RATE
			var x := sin(phase)
			if wave == "tri":
				x = asin(sin(phase)) * 2.0 / PI
			elif wave == "square":
				x = signf(sin(phase)) * 0.6
			else:
				x += 0.25 * sin(phase * 2.0)
			var q := clampi(int(x * env * vol * 32000.0), -32768, 32767)
			out.resize(out.size() + 2)
			out.encode_s16(out.size() - 2, q)
		out.resize(out.size() + n_gap * 2)
	return out


static func stream(character: String, text: String) -> AudioStreamWAV:
	var key := character + "|" + text
	if _cache.has(key):
		return _cache[key]
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = pcm(character, text)
	_cache[key] = w
	return w
