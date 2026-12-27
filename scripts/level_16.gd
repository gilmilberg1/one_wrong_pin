class_name Level16
extends StageBoard
## The Mixing Vault. Water and lava stand in the necks until the inner shutter
## opens. The overflow pipe leaves the neck higher up, so it only runs while the
## way to the bowl is shut. Both in one closed bowl become the slab he walks on.

const NECK := 588.0
const NECK_FLOOR := 643.0
const BOWL := 881.0
const LIFT := 1326.0
const LAKE := 1440.0
const SLAB_BOWL := 800.0
const SLAB_DOWN := 1249.0
## Middle of the shaft.
const MIDDLE := 470.0
## The boss of a leaf in its picture.
const HINGE := Vector2(10, 10)
const LEAF_OPEN := 1.42

var _slab_down := false

@onready var _slab: Sprite2D = %Slab
@onready var _lift: Sprite2D = %Lift
@onready var _bowl_glow: Sprite2D = %BowlGlow


func _ready() -> void:
	super()
	for id: String in ["WaterTank", "LavaTank", "Slab", "Cover"]:
		var item: CanvasItem = get_node("%" + id)
		item.material = item.material.duplicate()
	_bowl_glow.modulate = Color.BLACK
	# The leaves turn on their bosses at the walls.
	for leaf: Sprite2D in [%LeafLeft, %LeafRight]:
		leaf.offset = -HINGE
		leaf.position += HINGE * leaf.scale


func _process(delta: float) -> void:
	super(delta)
	# Before the first win nothing leads out of the necks but the way to the mould,
	# and the seat of the slab stands on stone.
	for part: Node2D in [$Over/PipeLeft, $Over/PipeRight]:
		part.visible = not extras.asleep
	%Pillar.visible = extras.asleep
	if not %LavaBowl.is_empty():
		_bowl_glow.modulate = Color(0.62, 0.22, 0.05) * (0.9 + 0.1 * sin(_clock * 3.1))


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	var kind := "lava" if pin_id.begins_with("lava") else "water"
	match pin_id:
		"water", "lava":
			await _open_the_tank(kind, next)
		"water_in", "lava_in":
			pin(pin_id).pull(460.0, 0.26)
			_startle()
			if kind in previous.open:
				await wait(0.10)
				await _run_into_the_bowl(kind, next, true)
			else:
				await _calm_down()
		"water_out", "lava_out":
			pin(pin_id).pull(360.0, 0.24)
			_startle()
			if next.status == "lost":
				await wait(0.10)
				await _overflow(kind)
			else:
				await _calm_down()
		"basin":
			await _open_the_bowl(next)
		"drain":
			await _drop_the_lift()
		"chest":
			_lift_gate(0.28, "chest")
			_startle()
			await _calm_down()
		"hero" when next.status == "won":
			await _cross()
		"hero" when next.reason == "gap":
			await _step_into_the_shaft()
		"hero":
			await _reach_a_closed_gate()


func _node(kind: String, part: String) -> Node:
	return get_node("%" + kind.capitalize() + part)


## Board x of a point on the water's side, for either side.
func _x(kind: String, x: float) -> float:
	return x if kind == "water" else 941.0 - x


func _calm_down() -> void:
	await wait(0.55)
	_miner.feel(Miner.Mood.CALM)


func _tank(kind: String, level: float, seconds: float) -> void:
	create_tween().tween_property(_node(kind, "Tank").material, "shader_parameter/level", level, seconds).set_trans(Tween.TRANS_SINE)


## The floor of a tank goes. What follows depends on the shutters below.
func _open_the_tank(kind: String, next: Dictionary) -> void:
	pin(kind).pull(520.0, 0.28)
	_startle()
	await wait(0.10)
	if kind + "_in" in next.open:
		await _run_into_the_bowl(kind, next, false)
		return
	# Nothing below is open to the bowl, so it stands in the neck.
	var fall: Stream = _node(kind, "Fall")
	fall.reach(NECK_FLOOR - fall.position.y)
	fall.pour(0.75, 0.14)
	_tank(kind, 0.76, 0.9)
	(_node(kind, "Neck") as Pool).move(500.0, 0.75, 0.14)
	await wait(0.5)
	if next.status == "lost":
		await _overflow(kind)
		return
	_puff(kind, Vector2(_x(kind, 340.0), 520.0), 0.5)
	await wait(0.45)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


## Spray or sparks, whichever fits.
func _puff(kind: String, at: Vector2, size := 1.0) -> void:
	if kind == "water":
		Fx.spray(_front, at, Vector2(20, 3) * size, int(18 * size), 0.55)
	else:
		Fx.sparks(_front, at, Vector2(20, 3) * size, int(16 * size), 0.1, 0.6)


## Down the neck, over the slope and into the bowl. It meets whatever is there.
func _run_into_the_bowl(kind: String, next: Dictionary, from_neck: bool) -> void:
	var seconds := 1.15
	var fall: Stream = _node(kind, "Fall")
	fall.reach(724.0 - fall.position.y)
	fall.pour(seconds, 0.14)
	_tank(kind, 0.0, seconds)
	if from_neck:
		(_node(kind, "Neck") as Pool).drain(0.55)
	var spills: bool = next.reason == "unmixed_spill"
	var drop: Stream = _node(kind, "Drop")
	drop.reach((BOWL if not spills else LIFT) - drop.position.y)
	cue([
		[0.12, (_node(kind, "Slide") as Stream).pour.bind(seconds, 0.07)],
		[0.18, drop.pour.bind(seconds, 0.12 if not spills else 0.3)],
		[0.30, func() -> void: _puff(kind, Vector2(_x(kind, 372.0), BOWL - 8.0) if not spills else Vector2(_x(kind, 372.0), LIFT))],
	])
	if spills:
		await wait(0.5)
		await _wasted(kind)
		return
	var other := "lava" if kind == "water" else "water"
	var mixes: bool = other in next.open and other + "_in" in next.open
	(_node(kind, "Bowl") as Pool).move(BOWL - (50.0 if kind == "water" else 46.0), 0.9, 0.28)
	if mixes:
		await wait(0.42)
		await _mix()
	else:
		await wait(1.25)
		_miner.feel(Miner.Mood.RELIEF)
		await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


## Steam, a crust, and then one heavy slab lies in the bowl.
func _mix() -> void:
	knock(5.0)
	Fx.steam(_steam, Vector2(MIDDLE, 840), Vector2(96, 12), 26, 1.4, Color.WHITE, 1.15, 1.2)
	Fx.steam(_steam, Vector2(MIDDLE, 846), Vector2(100, 8), 9, 2.2, Color(0.80, 0.88, 0.95), 0.7, 0.7)
	var rock: ShaderMaterial = _slab.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	_slab.show()
	glide(rock, "shader_parameter/cool", 1.0, 1.1, 0.1)
	glide(rock, "shader_parameter/glow", 0.30, 1.3, 0.9)
	create_tween().tween_property(rock, "shader_parameter/glow", 0.05, 5.0).set_delay(2.4)
	%WaterBowl.drain(0.8, 0.5)
	%LavaBowl.drain(0.6, 1.0)
	create_tween().tween_property(_bowl_glow, "modulate", Color(0.05, 0.015, 0.0), 1.2).set_delay(1.55)
	await wait(1.75)
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.5)
	await wait(0.5)


## The neck is full, the pipe fills, and its mouth is open. Water lands on him,
## lava lands on the chest.
func _overflow(kind: String) -> void:
	var out: Stream = _node(kind, "Out")
	var target := Vector2(out.position.x, 1112.0 if kind == "water" else 1180.0)
	out.reach(target.y - out.position.y)
	out.pour(1.5, 0.24)
	_tank(kind, 0.0, 1.5)
	(_node(kind, "Neck") as Pool).drain(1.3, 0.2)
	await wait(0.24)
	knock(5.0)
	for i in 6:
		cue([[i * 0.2, _puff.bind(kind, target, 1.0)]])
	_miner.feel(Miner.Mood.SHOUT)
	if kind == "water":
		_miner.jolt(1.4)
		Fx.steam(_front, Vector2(166, LIFT - 80.0), Vector2(56, 4), 7, 1.0, Color(0.42, 0.72, 0.90, 0.5), 0.5, 0.3)
		glide(_miner, "modulate", Color(0.62, 0.78, 0.92), 0.4)
		cue([[0.7, func() -> void: _miner.lamp = 0.0]])
	else:
		var crust: ShaderMaterial = %Cover.material
		crust.set_shader_parameter("cool", 0.0)
		crust.set_shader_parameter("glow", 1.0)
		cue([[0.25, %Cover.show]])
		glide(crust, "shader_parameter/cool", 1.0, 1.0, 0.25)
		glide(crust, "shader_parameter/glow", 0.35, 1.4, 1.0)
		glide(self, "_rays_gain", 0.0, 0.6)
		Fx.steam(_front, target, Vector2(40, 8), 10, 1.4, Color(0.30, 0.26, 0.25), 0.7, 0.8)
	await wait(1.7)
	pin(kind + "_in").beckon()
	await _give_up(1.0)


func _open_the_bowl(next: Dictionary) -> void:
	pin("basin").pull(420.0, 0.28)
	_startle()
	glide(%LeafLeft, "rotation", LEAF_OPEN, 0.34, 0.10, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(%LeafRight, "rotation", -LEAF_OPEN, 0.34, 0.10, Tween.TRANS_BACK, Tween.EASE_OUT)
	if next.status == "lost":
		var kind := "water" if "water" in next.open and "water_in" in next.open else "lava"
		await wait(0.12)
		(_node(kind, "Bowl") as Pool).drain(0.6)
		(_node(kind, "Spill") as Stream).pour(0.8, 0.32)
		await wait(0.34)
		_puff(kind, Vector2(MIDDLE, LIFT), 2.4)
		await _wasted(kind)
	elif _slab.visible:
		await _drop_the_slab()
	else:
		await _calm_down()


## One of the two alone runs over the lift and is gone.
func _wasted(kind: String) -> void:
	knock(4.0)
	if kind == "water":
		_splash(Vector2(MIDDLE, LAKE), 1.6)
	else:
		Fx.steam(_front, Vector2(MIDDLE, LAKE - 20.0), Vector2(90, 6), 22, 1.0, Color.WHITE, 1.0, 1.0)
		glide(_lift, "modulate", Color(1.7, 0.75, 0.42), 0.2)
		glide(_lift, "modulate", Color.WHITE, 2.0, 0.6)
		create_tween().tween_property(_bowl_glow, "modulate", Color.BLACK, 0.8).set_delay(0.7)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(1.1)
	var other := "lava" if kind == "water" else "water"
	pin(other + "_in" if not pin(other + "_in").pulled else other).beckon()
	await _give_up(1.0)


func _drop_the_slab() -> void:
	create_tween().tween_property(_slab, "position:y", SLAB_DOWN, 0.52).set_delay(0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.62)
	_slab_down = true
	knock(10.0)
	Fx.dust(_front, Vector2(380, LIFT - 60.0), 9, 0.6)
	Fx.dust(_front, Vector2(560, LIFT - 60.0), 9, 0.6)
	Fx.sparks(_front, Vector2(MIDDLE, LIFT), Vector2(100, 3), 14, 0.06, 0.6)
	for part: Node2D in [_slab, _lift]:
		var home := part.position.y
		create_tween().tween_property(part, "position:y", home + 8.0, 0.06)
		create_tween().tween_property(part, "position:y", home, 0.30).set_delay(0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The cracks show that it will not last.
	glide(_slab.material, "shader_parameter/glow", 0.45, 0.2)
	create_tween().tween_property(_slab.material, "shader_parameter/glow", 0.16, 1.6).set_delay(0.4)
	await wait(0.5)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


func _drop_the_lift() -> void:
	pin("drain").pull(420.0, 0.26)
	_startle()
	await wait(0.14)
	glide(_lift, "position:y", _lift.position.y + 210.0, 0.45, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_lift, "modulate:a", 0.0, 0.12, 0.33)
	if _slab_down:
		glide(_slab, "position:y", _slab.position.y + 280.0, 0.55, 0.04, Tween.TRANS_QUAD, Tween.EASE_IN)
		glide(_slab, "modulate:a", 0.0, 0.10, 0.42)
	await wait(0.30)
	_splash(Vector2(MIDDLE, LAKE), 1.8)
	await wait(0.2)
	_splash(Vector2(MIDDLE - 40.0, LAKE), 1.2)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.7)
	await _give_up(1.0)


## Bits break off under his boots, so nobody expects it to hold twice.
func _crumble(at: float) -> void:
	Fx.dust(_front, Vector2(at, LIFT - 4.0), 5, 0.4)
	glide(_slab.material, "shader_parameter/glow", 0.6, 0.15)
	create_tween().tween_property(_slab, "position:y", _slab.position.y + 2.0, 0.05)


func _cross() -> void:
	await _set_off("hero")
	_miner.walk_to(treasure_x)
	var last := 0.0
	while _miner.is_walking():
		await wait(0.05)
		if _miner.position.x > last + 60.0 and _miner.position.x > 370.0 and _miner.position.x < 600.0:
			last = _miner.position.x
			_crumble(last - 40.0)
	_break_the_slab()
	await _find_treasure()


## It held once. Behind him it falls to rubble on the lift.
func _break_the_slab() -> void:
	knock(5.0)
	Fx.dust(_front, Vector2(MIDDLE, LIFT - 40.0), 16, 0.8)
	glide(_slab, "position:y", _slab.position.y + 26.0, 0.16, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_slab, "modulate:a", 0.0, 0.10, 0.08)
	for i in 6:
		var bit := Sprite2D.new()
		bit.texture = load("res://art/level_15/boulder_%d.png" % (i % 3 + 1))
		bit.scale = Vector2.ONE * (0.24 + 0.05 * (i % 3))
		bit.material = _lift.material
		bit.position = Vector2(376.0 + i * 38.0, 1286.0)
		$Shaft.add_child(bit)
		_throw(bit, Vector2(384.0 + i * 35.0, LIFT - 8.0 - 5.0 * (i % 2)), 0.30 + 0.03 * i, 6.0 * (i % 3), 1.4 - 0.6 * i)
	_slab_down = false


func _reach_a_closed_gate() -> void:
	await _set_off("hero")
	await _walk(_miner, 622.0)
	_miner.feel(Miner.Mood.ALARM)
	for i in 2:
		_miner.jolt(0.7)
		create_tween().tween_property(pin("chest"), "rotation", pin("chest").rotation + 0.012, 0.04)
		create_tween().tween_property(pin("chest"), "rotation", pin("chest").rotation, 0.08).set_delay(0.04)
		await wait(0.24)
	_break_the_slab()
	_miner.look_back(true)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.9)
	_miner.look_back(false)
	pin("chest").beckon()
	await _give_up(1.1)


## There is no floor yet. He lands on the empty lift, which tips him off.
func _step_into_the_shaft() -> void:
	await _set_off("hero")
	await _walk(_miner, 344.0)
	_miner.feel(Miner.Mood.ALARM)
	glide(_miner, "rotation", 0.16, 0.24)
	await wait(0.32)
	_miner.feel(Miner.Mood.SHOUT)
	_miner_shadow.modulate.a = 0.0
	if _slab_down:
		_slab_down = false
	_throw(_miner, Vector2(424.0, LIFT), 0.36, 16.0, 0.0)
	await wait(0.36)
	knock(6.0)
	_miner.jolt(1.4)
	Fx.dust(_front, Vector2(424, LIFT), 7, 0.45)
	var pivot := Vector2(119.0, 20.0)
	_lift.offset = -pivot
	_lift.position += pivot
	create_tween().tween_property(_lift, "rotation", -0.62, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.22)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(6, -130), 304.0, 40.0)
	_throw(_miner, Vector2(396.0, LAKE + 150.0), 0.42, 0.0, -0.5)
	cue([[0.26, _splash.bind(Vector2(396, LAKE), 1.6)], [0.40, _miner.hide]])
	await wait(0.5)
	create_tween().tween_property(_lift, "rotation", 0.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await wait(1.0)
	if not pin("basin").pulled:
		pin("basin").beckon()
	await wait(0.5)
