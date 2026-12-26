class_name LastDrop
extends Disaster
## Water first, in the owner's words: the steam clears around a jammed stone cork, the
## miner taps it, and one final drop lands on his nose.

func _play() -> void:
	board.pin("water").pull(860.0, 0.30)
	board._water_plug.play()
	glide(board._water, "modulate:a", 0.0, 0.14)
	var rock: ShaderMaterial = board._plug.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	sound("water_pour")
	sound("hiss", 0.0, 1.0, 0.30)
	sound("stone_set", 0.0, 1.0, 0.72)
	board.cue([
		[0.02, func() -> void: miner.feel(Miner.Mood.ALARM)],
		[0.10, func() -> void: croc.head_move = Vector2(2, -8)],
		[0.34, func() -> void:
			board._plug.show()
			hit(60, 6.0)
			board._embers.emitting = false
			puff(Vector2(470, 610), Vector2(150, 24), 26, 0.9, Color(0.93, 0.97, 1.0), 1.15, 1.0, board._steam)],
		[1.20, func() -> void: board._lava.hide()],
	])
	glide(rock, "shader_parameter/cool", 1.0, 1.0, 0.30)
	glide(rock, "shader_parameter/glow", 0.18, 1.2, 0.8)
	board._heat(0.0, 1.1, 0.4, "funnel")
	glide(board._haze, "modulate", Color.BLACK, 0.8, 0.3)
	await wait(1.10)
	# He looks up at it. Is it stuck?
	Sound.music(false, 0.10)
	croc.mood = Crocodile.Mood.SMUG
	croc.bored = 1.0
	croc.lid = 0.2
	croc.gaze = Vector2(-1, -6)
	miner.feel(Miner.Mood.CALM)
	miner.says = "oh"
	miner.gape = 0.9
	miner.lids = 0.0
	miner.stare = Vector2(4, -8)
	glide(miner, "tall", 1.0, 0.16)
	look(1.7, Vector2(270, 990), 0.34)
	await wait(0.26)
	# On tiptoe, with one fist, against the stone under the cork.
	glide(miner, "press", Vector2(0.92, 1.24), 0.14, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	miner.strap = 1.0
	await wait(0.16)
	for i in 3:
		glide(miner, "spin", 0.07, 0.04)
		glide(miner, "spin", 0.0, 0.07, 0.05)
		sound("tok", 0.0, 1.0 + 0.04 * i, 0.04)
		board.cue([[0.04, func() -> void: puff(Vector2(196, 934), Vector2(8, 2), 2, 0.05, Color(0.62, 0.58, 0.54), 0.24, -0.3)]])
		await wait(0.15)
	glide(miner, "press", Vector2.ONE, 0.12)
	glide(miner, "strap", 0.0, 0.12)
	glide(miner, "nod", 0.16, 0.12)
	await wait(0.24)
	# One drop has been waiting for this.
	var drop := Ui.picture(preload("res://art/shared/miner/sweat.png"), Vector2(181, 950), 0.4)
	drop.modulate = Color(0.75, 1.1, 1.3)
	front.add_child(drop)
	glide(drop, "scale", Vector2.ONE * 1.35, 0.20)
	await wait(0.22)
	glide(drop, "position:y", 1030.0, 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.13)
	drop.queue_free()
	drops(Vector2(181, 1032), Vector2(4, 2), 9, 0.42)
	sound("plip")
	punchline()
	miner.jolt(0.8)
	miner.nod = 0.0
	miner.lids = 1.0
	miner.says = "sad"
	await wait(0.13)
	# Cross-eyed at his own nose, and then at us.
	miner.lids = 0.0
	miner.stare = Vector2(3, 4)
	miner.cross = 3.6
	await wait(0.34)
	miner.cross = 0.0
	miner.lids = 0.42
	miner.stare = Vector2.ZERO
	glide(croc, "jaw", 0.7, 0.1)
	sound("croc_laugh", -5.0)
	for i in 3:
		board.cue([[i * 0.24, func() -> void: croc.jaw = 0.35], [i * 0.24 + 0.12, func() -> void: croc.jaw = 0.9]])
	await wait(0.50)
	look(1.0, Vector2(270, 990), 0.22)
	await wait(0.12)
