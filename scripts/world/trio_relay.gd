extends BoardBase
## Short role-switching lab. -- --board 3, or F2 > Trio Relay.
const YARN := Color("edc65b")
const CORD := Color("ed82aa")
const GLASS := Color("71b9df")
const REST := Color("72c6b4")
var hooks: Array[Node3D] = []
var panes: Array[StaticBody3D] = []
var pending := -1
var best_chain := 0

func _ready() -> void:
	setup_world()
	player.set_character("knit")
	player.movement_only = true
	kill_y = -12
	_build()
	var opponent := BashOpponent.new()
	opponent.position = Vector3(1.5,2.55,-1)
	add_child(opponent)
	b.label(Vector3(1.5,4,-1),"YEO-YO X: BASH PRACTICE")
	enter_section(0,true)
	_respawn()
	rig.snap_to_target()

func _pad(y: float, a: float, z: float, width: float, colour: Color, x := 0.0) -> void:
	b.plat(x,y,a,z,width,colour)

func _checkpoint(title: String, hint: String, at: Vector3, size: Vector2, role: String) -> void:
	_section(title,hint,at,size,at + Vector3(0,0.85,0))
	sections.back()["center"] = at
	sections.back()["size"] = size
	sections.back()["role"] = role

func _hook(at: Vector3) -> void:
	var socket := TraversalAnchor.new()
	socket.kind = TraversalAnchor.Kind.YOYO_HOOK
	socket.show_socket = false
	add_child(socket)
	socket.position = at
	hooks.append(socket)
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.44
	mesh.outer_radius = 0.63
	ring.mesh = mesh
	ring.rotation.x = PI * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = CORD
	mat.emission_enabled = true
	mat.emission = CORD * 0.35
	mat.metallic = 0.3
	ring.material_override = mat
	socket.add_child(ring)
	b.label(at + Vector3(0,0.8,0), "RT")

func _build() -> void:
	_pad(2,4,-14,6,YARN)
	_checkpoint("1 / THREAD START", "KNIT: Hold RT, then FORWARD through the eye. Release forward to stop; release RT beyond it to ravel.\nLB/RB cycles Knit, Yeo-Yo and Taw. Gold = Knit, pink = Yeo-Yo, blue = Taw. Camera is always yours.",Vector3(0,2,1),Vector2(6,5),"knit")
	# A real 0.5 m aperture: needle fits, walking capsule does not.
	b.box(Vector3(-1.7,3.2,-5),Vector3(2.9,2.4,0.5),YARN)
	b.box(Vector3(1.7,3.2,-5),Vector3(2.9,2.4,0.5),YARN)
	b.box(Vector3(0,2.3,-5),Vector3(0.5,0.6,0.5),YARN)
	b.box(Vector3(0,3.75,-5),Vector3(0.5,1.3,0.5),YARN)
	_checkpoint("2 / KNIT > YEO-YO > TAW", "RB to YEO-YO. RT catches pink, RT again transfers. A swing-jumps off.\nIn the air, RB to TAW, then freshly press/hold RT, aim ahead and release through the glass. Try to keep the chain airborne.",Vector3(0,2,-11),Vector2(6,4),"yeoyo")
	_hook(Vector3(-2,10,-18))
	_hook(Vector3(3,11,-28))
	_pad(3.5,-31,-43,8,GLASS)
	panes.append(b.glass(-4,4,3.5,8,-35,-35.25))
	_checkpoint("3 / TAW > KNIT", "RB from TAW to KNIT. Jump from the gold edge; hold RT and aim at the gold wall.\nRelease to Needlecast (8 m limit), then reconstruct at the wall. Walk around its RIGHT side to the checkpoint.",Vector3(0,3.5,-40),Vector2(8,4),"knit")
	_pad(4.5,-47.5,-55,14,YARN)
	b.box(Vector3(0,6.0,-49.5),Vector3(4,3,0.4),YARN)
	b.label(Vector3(0,8.3,-49.5),"NEEDLECAST HERE")
	_checkpoint("4 / THE FULL PHRASE", "RB to YEO-YO. RT catches pink; steer sideways and transfer to the second hook. A jumps off.\nRB to TAW in the air; RT aim/release through blue glass. Time A on landing for the final rebound. Backspace retries this phrase.",Vector3(4,4.5,-52),Vector2(6,4),"yeoyo")
	_hook(Vector3(-2,11,-61))
	_hook(Vector3(4,12,-73))
	_pad(3,-77,-90,9,GLASS)
	panes.append(b.glass(-4.5,4.5,3,8,-81,-81.25))
	b.finish(Vector3(0,3,-87),self)
	b.label(Vector3(0,7,-87),"TRIO RELAY")
	# Low side rails on checkpoint pads stop accidental sideways walk-offs.
	for z in [-11.0,-40.0]:
		for side in [-1.0,1.0]: b.box(Vector3(side*3.7,2 if z == -11 else 3.5,z),Vector3(0.15,0.15,3),REST)

func enter_section(i: int, force := false) -> void:
	if force: _begin_section(i)
	elif i > current: pending = i

func _physics_process(delta: float) -> void:
	best_chain = maxi(best_chain,player.combo_n)
	if pending > current and player.is_on_floor() and player.velocity.y <= 0:
		var at: Vector3 = sections[pending].center
		var size: Vector2 = sections[pending].size
		var feet := player.position - Vector3.UP * player._half_height()
		if absf(feet.y-at.y) < 0.3 and absf(feet.x-at.x) < size.x/2 and absf(feet.z-at.z) < size.y/2:
			_begin_section(pending)
			pending = -1
			hud.flash("CHECKPOINT",REST)
	super(delta)

func _refresh_hud() -> void:
	hud.set_status("TRIO RELAY\nCheckpoint %d / 4   Deaths %d\nAir chain %d   Best %d\nLB / RB: switch character" % [current+1,player.deaths,player.combo_n,best_chain])
	hud.set_checkers("",false)

func _respawn() -> void:
	finished = false
	pending = -1
	_begin_section(current)
	player.set_character(sections[current].role)
	super()

func finish() -> void:
	if finished: return
	finished = true
	hud.set_section("TRIO RELAY COMPLETE", "Best air chain %d. Try carrying more momentum through the next run.\nBackspace retries the final phrase. F2 selects another level." % best_chain)
	hud.flash("THREE THREADS, ONE FLOW",YARN)
