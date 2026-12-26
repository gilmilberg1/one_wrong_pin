class_name ToothyBridge
extends Disaster
## The gate first. The crocodile lies down as a bridge and whistles, the miner
## tests it and is delighted, and lunch is served. But the miner tastes awful, will
## not be swallowed, and pushes the mouth open from inside. One cough later the
## crocodile has a new helmet, and that he likes.

const EDGE := 214.0
const SNOUT := Vector2(352.0, 1160.0)


func _play() -> void:
	# Lunch walks in. He shuts his mouth, lies flat and looks at the ceiling.
	board._lift_gate()
	croc.mood = Crocodile.Mood.STARTLED
	croc.jaw = -0.12
	sound("gate")
	await wait(0.22)
	miner.feel(Miner.Mood.CALM)
	glide(miner, "tall", 1.0, 0.3)
	croc.mood = Crocodile.Mood.SMUG
	croc.bored = 1.0
	croc.lid = 0.35
	croc.gaze = Vector2(-1, -6)
	croc.jaw = 1.0
	sound("clap_shut", -8.0)
	glide(croc, "head_move", Vector2(-14, -84), 0.42, 0.10, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(croc, "head_turn", 0.05, 0.42, 0.10)
	miner.walk_to(EDGE)
	_whistle()
	await wait(0.46)
	croc.z_index = 1
	# A bridge? He puts one boot on it, then both.
	miner.stare = Vector2(4, 7)
	miner.nod = 0.0
	glide(miner, "nod", 0.18, 0.12)
	await wait(0.16)
	sound("hm")
	await wait(0.26)
	miner.stare = Vector2.INF
	glide(miner, "nod", 0.0, 0.12)
	miner.pace = 260.0
	miner.walk_to(SNOUT.x)
	await wait(0.28)
	_squash_snout(10.0)
	await wait(0.26)
	miner.feel(Miner.Mood.HAPPY)
	miner.gape = 1.15
	look(1.40, Vector2(385, 1090), 0.5)
	for i in 2:
		miner.hop(1, 24.0)
		sound("hop", -4.0, 1.0 + i * 0.12)
		await wait(0.33)
		_squash_snout(16.0)
		sound("squish", -3.0, 1.0 + i * 0.1)
	# The eye rolls up to him. Then his smile goes out, tooth by tooth.
	Sound.music(false, 0.05)
	croc.lid = 0.12
	croc.gaze = Vector2(-6, -5)
	croc.eye = 1.18
	sound("eye_roll")
	await wait(0.30)
	miner.feel(Miner.Mood.CALM)
	miner.lids = 0.0
	miner.stare = Vector2(2, 9)
	miner.eyes = 1.15
	await wait(0.24)
	miner.says = "oh"
	miner.gape = 1.0
	miner.stare = Vector2.ZERO
	glide(miner, "eyes", 1.55, 0.10)
	glide(miner, "pupils", 0.55, 0.10)
	look(2.05, Vector2(385, 1075), 0.12, Tween.TRANS_EXPO)
	sound("gulp")
	await wait(0.56)
	# Up like a peanut, and down the hatch.
	look(1.18, Vector2(420, 1130), 0.22)
	glide(croc, "head_move", Vector2(-10, -52), 0.10)
	await wait(0.10)
	miner.feel(Miner.Mood.SHOUT)
	miner.says = ""
	miner.gape = 1.9
	miner.sprint = 3.4
	glide(croc, "head_move", Vector2(-20, -128), 0.10, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	sound("yell", -2.0)
	sound("whoosh_up", -4.0)
	board._miner_shadow.hide()
	throw(miner, Vector2(376, 1250), 0.66, 170.0, 0.0)
	await wait(0.16)
	croc.z_index = 4
	croc.jaw = -0.50
	croc.gaze = Vector2(-4, -7)
	glide(croc, "head_move", Vector2(-26, -40), 0.20, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.32)
	hand_over(miner, croc.mouth)
	await wait(0.15)
	await _snap()
	await _regret()
	await _spit_out()


## A few innocent notes.
func _whistle() -> void:
	sound("whistle", -5.0, 1.0, 0.25)
	for i in 3:
		board.cue([[0.35 + i * 0.30, func() -> void: puff(croc.position + Vector2(-206 + 28 - 10, 700 - 128 - 70), Vector2(2, 2), 1, 0.05, Color(0.85, 0.93, 1.0), 0.20, 0.5)]])


func _squash_snout(deep: float) -> void:
	var rest := -84.0
	var tween: Tween = board.create_tween()
	tween.tween_property(croc, "head_move:y", rest + deep, 0.07).set_trans(Tween.TRANS_SINE)
	tween.tween_property(croc, "head_move:y", rest, 0.30).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _snap() -> void:
	croc.jaw = 1.0
	croc.mood = Crocodile.Mood.FULL
	croc.gaze = Vector2.INF
	croc.lid = -1.0
	croc.eye = 1.0
	await wait(0.06)
	miner.hide()
	miner.sprint = 0.0
	miner.spin = 0.0
	miner.legless = true
	sound("chomp")
	hit(70, 10.0)
	shout("SNAP!", Vector2(430, 1040), 1.0, -0.09, 0.32)
	puff(Vector2(330, 1230), Vector2(40, 10), 8, 0.08, Color(0.75, 0.72, 0.66), 0.5)
	glide(croc, "head_move", Vector2(0, 4), 0.26, 0.05, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.30)


## Two bites, and the gourmet has questions.
func _regret() -> void:
	look(1.75, Vector2(430, 1235), 0.45)
	for i in 2:
		croc.jaw = 0.78
		sound("chew", -2.0, 1.0 - i * 0.08)
		await wait(0.13)
		croc.jaw = 1.0
		glide(croc, "bulge", 1.0, 0.06)
		await wait(0.13)
		glide(croc, "bulge", 0.0, 0.08)
	sound("clink", -6.0)
	croc.mood = Crocodile.Mood.SMUG
	croc.lid = 0.0
	croc.gaze = Vector2.ZERO
	glide(croc, "eye", 1.55, 0.09)
	glide(croc, "pupil", 0.55, 0.09)
	glide(croc, "lit", 0.9, 0.08, 0.12)
	sound("lamp_click", -4.0, 1.0, 0.12)
	await wait(0.52)
	# The mouth opens by itself. Somebody is standing in it.
	miner.scale = Vector2.ONE * 0.44
	miner.position = Vector2(-22, 34)
	miner.rotation = 0.0
	miner.show()
	miner.feel(Miner.Mood.HAPPY)
	miner.mood = Miner.Mood.HAPPY
	miner.lids = 0.0
	miner.stare = Vector2(1, 0)
	miner.says = "grin"
	miner.gape = 1.0
	miner.eyes = 1.25
	miner.pupils = 0.7
	miner.tall = 1.0
	glide(croc, "jaw", -0.60, 0.42, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(croc, "lit", 0.0, 0.4)
	glide(croc, "gaze", Vector2(-6, 4), 0.2, 0.35)
	sound("creak", -3.0)
	look(2.3, Vector2(395, 1225), 0.45)
	await wait(0.44)
	sound("hello", -1.0)
	await wait(0.60)
	# His arms give in, he pushes back.
	miner.says = "fear"
	glide(croc, "jaw", -0.10, 0.26)
	sound("strain", -3.0)
	await wait(0.28)
	glide(croc, "jaw", -0.62, 0.12, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.14)


func _spit_out() -> void:
	croc.gaze = Vector2(0, -4)
	glide(croc, "queasy", 1.0, 0.45)
	glide(croc, "puffed", 1.0, 0.50, 0.0, Tween.TRANS_BACK)
	glide(croc, "jaw", 0.28, 0.42)
	look(1.12, Vector2(430, 1100), 0.45)
	sound("strain", -3.0, 0.8)
	miner.stare = Vector2(0, 8)
	await wait(0.48)
	croc.jaw = -0.62
	glide(croc, "puffed", 0.0, 0.10)
	glide(croc, "queasy", 0.0, 0.6, 0.3)
	glide(croc, "head_move", Vector2(26, 10), 0.08)
	sound("ptoo", 3.0, 0.8)
	sound("sneeze", -3.0, 0.9)
	board.knock(12.0)
	shout("PTOOO!", Vector2(440, 1010), 1.25, 0.08, 0.62)
	puff(Vector2(330, 1240), Vector2(20, 26), 16, 0.18, Color(0.86, 0.95, 0.98), 0.80, 1.3)
	drops(Vector2(330, 1240), Vector2(20, 14), 26, 1.0)
	hand_over(miner, board.get_node("Heroes"))
	miner.scale = Vector2.ONE * miner.size
	miner.rotation = 0.0
	miner.legless = false
	miner.wear_helmet(false)
	miner.feel(Miner.Mood.SHOUT)
	miner.says = ""
	miner.gape = 2.0
	miner.sprint = 3.0
	miner.spin = -0.6
	throw(miner, Vector2(142, Level13.LEDGE_Y), 0.62, 150.0, -0.905)
	# The helmet takes the high road.
	var hat := Sprite2D.new()
	hat.texture = croc.helmet.texture
	hat.region_enabled = true
	hat.region_rect = croc.helmet.region_rect
	hat.scale = Vector2.ONE * 0.5
	hat.position = Vector2(330, 1190)
	hat.material = croc.helmet.material
	croc.shine(false)
	front.add_child(hat)
	throw(hat, Vector2(470, 1232), 1.14, 470.0, 3.0)
	await wait(0.62)
	miner.sprint = 0.0
	miner.spin = 0.0
	miner.jolt(2.4)
	miner.tall = 0.0
	miner.feel(Miner.Mood.SOOTY)
	miner.lids = 0.0
	miner.eyes = 1.3
	miner.pupils = 0.6
	miner.gape = 1.0
	miner.stare = Vector2.ZERO
	sound("land", -2.0)
	drops(Vector2(142, 1150), Vector2(40, 6), 14, 0.6)
	_drip()
	glide(croc, "jaw", 1.0, 0.16)
	glide(croc, "head_move", Vector2(0, 0), 0.3)
	croc.lid = 0.55
	croc.eye = 1.0
	croc.pupil = 1.0
	croc.gaze = Vector2(-4, 5)
	sound("lips", -5.0)
	look(1.62, Vector2(330, 1160), 0.6)
	await wait(0.52)
	hat.queue_free()
	croc.wear(true)
	sound("bonk", -3.0, 1.35)
	glide(croc, "head_move", Vector2(0, 16), 0.06)
	glide(croc, "head_move", Vector2(0, 0), 0.4, 0.07, Tween.TRANS_ELASTIC, Tween.EASE_OUT)
	croc.lid = 0.0
	croc.gaze = Vector2(0, -7)
	await wait(0.28)
	croc.shine(true)
	sound("lamp_click")
	sound("ding", -4.0, 1.0, 0.05)
	await wait(0.26)
	# He likes it.
	punchline()
	croc.lid = 0.5
	croc.gaze = Vector2(-2, 0)
	glide(croc, "head_move", Vector2(-8, -26), 0.35, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(croc, "head_turn", 0.08, 0.35)
	miner.lids = 0.5
	miner.stare = Vector2(8, 4)
	miner.says = "sad"
	sound("proud", -2.0)
	await wait(0.62)
	miner.stare = Vector2.ZERO
	await wait(0.42)
	look(1.0, Vector2(330, 1160), 0.35)
	await wait(0.22)


## He is wet all over.
func _drip() -> void:
	var p := Fx.spray(miner, Vector2(0, -230), Vector2(80, 40), 5, 0.01)
	p.local_coords = true
	p.one_shot = false
	p.explosiveness = 0.0
	p.lifetime = 0.7
	p.scale_amount_min *= 1.6
	p.scale_amount_max *= 1.6
	p.emitting = true
	var tween: Tween = board.create_tween()
	tween.tween_interval(3.0)
	tween.tween_callback(p.queue_free)
