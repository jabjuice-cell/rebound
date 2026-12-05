class_name MarbleRollingAudio
extends Node3D
## Independent surface loops crossfade from actual floor contact and tangential speed.
var players: Dictionary = {}
var gains: Dictionary = {}
var surface := "wood"
var contact_speed := 0.0

func _ready() -> void:
	var sources := {"wood":preload("res://audio/sfx/marble-roll-wood.wav"),
		"tape":preload("res://audio/sfx/marble-roll-tape.wav"),
		"felt":preload("res://audio/sfx/marble-roll-felt.wav")}
	for kind in sources:
		var player := AudioStreamPlayer3D.new()
		var stream := sources[kind].duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		player.stream = stream
		player.unit_size = 10
		player.max_distance = 38
		player.volume_db = -80
		add_child(player)
		players[kind] = player
		gains[kind] = 0.0

func reset() -> void:
	contact_speed = 0
	surface = "wood"
	for kind in players:
		players[kind].stop()
		players[kind].volume_db = -80
		gains[kind] = 0.0

func step(marble: ReelKart, dt: float) -> void:
	var c := Rules.kart
	contact_speed = marble.velocity.slide(marble.get_floor_normal()).length() if marble.is_on_floor() else 0.0
	if is_instance_valid(marble.supporting_body):
		var floor_body: Node = marble.supporting_body
		surface = "felt" if floor_body.is_in_group("felt") else ("tape" if floor_body.is_in_group("marble_rolling_tape") else "wood")
	var speed_factor := clampf((contact_speed-float(c.rolling_sound_min_speed))/(float(c.rolling_sound_full_speed)-float(c.rolling_sound_min_speed)),0,1)
	var level := pow(speed_factor,0.7)*db_to_linear(float(c.rolling_sound_max_db))
	var response := float(c.rolling_sound_response) if contact_speed>float(c.rolling_sound_min_speed) else float(c.rolling_sound_air_fade)
	for kind in players:
		var gain := 1.0
		if kind=="tape":
			gain = float(c.rolling_sound_tape_gain)
		elif kind=="felt":
			gain = float(c.rolling_sound_felt_gain)
		var target := level*gain if kind==surface else 0.0
		gains[kind] = lerpf(float(gains[kind]),target,1-exp(-response*dt))
		var player: AudioStreamPlayer3D = players[kind]
		player.pitch_scale = lerpf(float(c.rolling_sound_pitch_low),float(c.rolling_sound_pitch_high),speed_factor)
		player.volume_db = linear_to_db(maxf(0.0001,float(gains[kind])))
		if float(gains[kind])>0.0002:
			if not player.playing:
				player.play()
		elif player.playing:
			player.stop()
