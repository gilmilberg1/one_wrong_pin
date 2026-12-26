class_name OriginalLoss
extends Disaster
## The three losses of board 13 exactly as they were up to 0.21.0. They stay so that
## the owner can compare, see Show.enhanced. Do not polish anything in here.

const HELMET := preload("res://art/shared/miner/helmet.png")
const ACTOR := preload("res://shaders/actor.gdshader")
const LEDGE_Y := Level13.LEDGE_Y


func _play() -> void:
	match board.state.reason:
		"crocodile":
			await _feed_the_crocodile()
		"hot_trench":
			await _step_to_the_heat()
		_:
			await _jam_the_funnel()


## Water first: the lava sets inside the funnel and the way down is blocked.
func _jam_the_funnel() -> void:
	board.pin("water").pull(860.0, 0.30)
	board._water_plug.play()
	glide(board._water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = board._plug.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	board.cue([
		[0.02, func() -> void: miner.feel(Miner.Mood.ALARM)],
		[0.10, func() -> void: croc.head_move = Vector2(2, -8)],
		[0.34, func() -> void:
			board._plug.show()
			board.knock(5.0)
			board._embers.emitting = false
			Fx.steam(board._steam, Vector2(470, 610), Vector2(150, 24), 26, 1.3, Color(0.93, 0.97, 1.0), 1.15, 1.0)
			Fx.steam(board._steam, Vector2(470, 575), Vector2(150, 8), 7, 5.0, Color(0.80, 0.88, 0.95), 0.6, 0.55)],
		[1.75, func() -> void: board._lava.hide(); miner.feel(Miner.Mood.SAD); miner.jolt(0.9)],
		[1.55, func() -> void: croc.mood = Crocodile.Mood.SMUG],
	])
	# Three deep chuckles from below.
	for i in 5:
		board.cue([[1.65 + i * 0.26, func() -> void: croc.jaw = 0.25; croc.head_move = Vector2(-2, -10)],
			[1.78 + i * 0.26, func() -> void: croc.jaw = 0.85; croc.head_move = Vector2(0, 0)]])
	glide(rock, "shader_parameter/cool", 1.0, 1.35, 0.35)
	glide(rock, "shader_parameter/glow", 0.22, 1.6, 1.1)
	board._heat(0.0, 1.4, 0.5, "funnel")
	glide(board._haze, "modulate", Color.BLACK, 1.0, 0.4)
	await wait(2.7)


## Gate first: he steps up to the edge and the crocodile is quicker. The mouth
## closes on him, only the helmet comes back.
func _feed_the_crocodile() -> void:
	board._lift_gate()
	await wait(0.2)
	miner.feel(Miner.Mood.CALM)
	await wait(0.25)
	miner.walk_to(212.0)
	await miner.arrived
	croc.mood = Crocodile.Mood.STARTLED
	croc.jaw = 0.55
	await wait(0.16)
	# The crouch before the jump tells him, and us, what comes next.
	croc.mood = Crocodile.Mood.SMUG
	glide(croc, "head_move", Vector2(22, 26), 0.20)
	miner.feel(Miner.Mood.SHOUT)
	miner.hop(1, 26.0)
	await wait(0.30)
	croc.z_index = 4
	croc.jaw = -0.42
	glide(croc, "head_move", Vector2(-112, -148), 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(croc, "head_turn", -0.05, 0.13)
	await wait(0.13)
	croc.jaw = 1.0
	await wait(0.05)
	board.knock(9.0)
	miner.hide()
	Fx.dust(front, Vector2(205, 1130), 10, 0.75)
	_toss_helmet(Vector2(200, 1010))
	await wait(0.14)
	croc.mood = Crocodile.Mood.FULL
	glide(croc, "bulge", 1.0, 0.1)
	glide(croc, "head_turn", 0.0, 0.3)
	glide(croc, "head_move", Vector2(0, 6), 0.34, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.40)
	croc.z_index = 0
	for i in 3:
		croc.jaw = 0.80
		await wait(0.11)
		croc.jaw = 1.0
		await wait(0.13)
	glide(croc, "bulge", 0.0, 0.2)
	await wait(0.18)
	croc.jaw = 0.62
	Fx.steam(front, Vector2(292, 1262), Vector2(5, 5), 4, 0.2, Color(0.72, 0.80, 0.62), 0.32, 0.5)
	await wait(0.30)
	croc.jaw = 0.95
	croc.mood = Crocodile.Mood.SMUG
	await wait(0.35)


## The helmet flies up, bounces on the ledge and rocks to a stop, lamp fading.
func _toss_helmet(from: Vector2) -> void:
	var hat := Sprite2D.new()
	hat.texture = HELMET
	hat.region_enabled = true
	hat.region_rect = Rect2(60, 8, 160, 158)
	hat.scale = Vector2.ONE * Miner.SIZE
	hat.position = from
	var look := ShaderMaterial.new()
	look.shader = ACTOR
	hat.material = look
	front.add_child(hat)
	var rest := LEDGE_Y - 24.0
	var tween: Tween = board.create_tween()
	tween.tween_property(hat, "position:y", from.y - 48.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hat, "position:y", rest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: Fx.dust(front, Vector2(hat.position.x, LEDGE_Y), 5, 0.32))
	tween.tween_property(hat, "position:y", rest - 26.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hat, "position:y", rest, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var side: Tween = board.create_tween()
	side.tween_property(hat, "position:x", 150.0, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var turn: Tween = board.create_tween()
	turn.tween_property(hat, "rotation", -TAU + 0.62, 0.98).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 4:
		turn.tween_property(hat, "rotation", -TAU + 0.48 + 0.16 * pow(-0.6, i), 0.13).set_trans(Tween.TRANS_SINE)
	for spec: Array in [[1.35, 0.1], [1.42, 1.0], [1.60, 0.0], [1.68, 0.8], [1.80, 0.1]]:
		board.cue([[spec[0], func() -> void: look.set_shader_parameter("lamp", spec[1])]])


## Gate before water: he reaches the glowing trench and a bubble bursts at him.
func _step_to_the_heat() -> void:
	board._lift_gate()
	await wait(0.2)
	miner.feel(Miner.Mood.CALM)
	await wait(0.2)
	miner.walk_to(216.0)
	await miner.arrived
	miner.feel(Miner.Mood.ALARM)
	glide(miner, "heat", 1.0, 0.35)
	await wait(0.18)
	var blob := _blob(Vector2(328, 1181))
	var grow: Tween = board.create_tween()
	grow.tween_property(blob, "scale", Vector2(1.25, 1.1), 0.34).from(Vector2(0.5, 0.05)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grow.tween_property(blob, "scale", Vector2(1.42, 0.86), 0.07)
	await wait(0.42)
	blob.queue_free()
	board.knock(6.0)
	Fx.sparks(front, Vector2(306, 1160), Vector2(22, 8), 26, 0.12, 1.0)
	Fx.steam(front, Vector2(262, 1100), Vector2(48, 38), 13, 0.12, Color(0.20, 0.17, 0.17), 1.0, 0.6)
	miner.feel(Miner.Mood.SHOUT)
	miner.hop(1, 70.0)
	miner.jolt(1.0)
	glide(miner, "soot", 1.0, 0.06)
	glide(miner, "lamp", 0.0, 0.1)
	glide(miner, "heat", 0.12, 0.5)
	var back: Tween = board.create_tween()
	back.tween_property(miner, "position:x", 158.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await wait(0.45)
	miner.feel(Miner.Mood.SOOTY)
	Fx.dust(front, Vector2(158, LEDGE_Y), 6, 0.4)
	var smoke := Fx.steam(front, miner.position + Vector2(6, -168), Vector2(16, 4), 7, 30.0, Color(0.42, 0.40, 0.40), 0.36, 0.42)
	smoke.lifetime = 1.9
	await wait(0.75)
	# One small cough.
	miner.jolt(1.3)
	Fx.steam(front, miner.position + Vector2(34, -108), Vector2(3, 3), 4, 0.1, Color(0.30, 0.28, 0.28), 0.30, 0.5)
	await wait(0.55)


## A swelling lava bubble at the trench edge.
func _blob(at: Vector2) -> Sprite2D:
	var blob := Sprite2D.new()
	blob.texture = preload("res://art/level_13/lava_bubble.png")
	# Only the dome shows, the rest is still inside the lava.
	blob.region_enabled = true
	blob.region_rect = Rect2(0, 0, 80, 48)
	blob.offset = Vector2(0, -22)
	blob.position = at
	board.get_node("Flow").add_child(blob)
	return blob
