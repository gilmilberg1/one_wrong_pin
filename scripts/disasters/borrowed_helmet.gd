class_name BorrowedHelmet
extends Disaster
## The gate first, in the owner's words: snap, two blinking eyes in the dark, and the
## helmet lands crooked on the crocodile, who looks at the player. The miner peeks
## over a ledge, unharmed.

var _eyes: Array[CartoonEye] = []
var _dark: Sprite2D
var _ledge: Control


func rehearse(on: Board) -> void:
	super(on)
	_make_eyes()


func _play() -> void:
	board._lift_gate()
	sound("gate")
	await wait(0.16)
	miner.feel(Miner.Mood.CALM)
	miner.pace = 220.0
	miner.walk_to(212.0)
	croc.mood = Crocodile.Mood.STARTLED
	croc.jaw = 0.55
	await miner.arrived
	# A double take: down, up, down again.
	croc.mood = Crocodile.Mood.SMUG
	glide(croc, "head_move", Vector2(22, 26), 0.16)
	miner.stare = Vector2(5, 8)
	miner.lids = 0.0
	await wait(0.12)
	miner.feel(Miner.Mood.SHOUT)
	miner.gape = 1.7
	glide(miner, "eyes", 1.6, 0.06)
	glide(miner, "pupils", 0.5, 0.06)
	miner.hop(1, 30.0)
	sound("yell", -4.0, 1.1)
	look(1.35, Vector2(270, 1150), 0.12)
	await wait(0.14)
	# The jaws take their time, for once.
	board.slow(0.30, 0.42)
	croc.z_index = 4
	croc.jaw = -0.50
	glide(croc, "head_move", Vector2(-112, -148), 0.11, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(croc, "head_turn", -0.05, 0.11)
	await wait(0.12)
	croc.jaw = 1.0
	sound("chomp")
	await wait(0.04)
	hit(80, 11.0)
	shout("SNAP!", Vector2(350, 975), 0.95, -0.09, 0.22)
	miner.hide()
	board._miner_shadow.hide()
	puff(Vector2(205, 1130), Vector2(26, 3), 9, 0.08, Color(0.62, 0.56, 0.50), 0.7)
	await wait(0.10)
	glide(croc, "head_turn", 0.0, 0.2)
	glide(croc, "head_move", Vector2(0, 0), 0.24, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await _two_eyes()
	await _helmet()


## Hold on the dark between his teeth. Something in there blinks.
func _two_eyes() -> void:
	_make_eyes()
	croc.lid = 1.0
	croc.bored = 1.0
	look(2.1, Vector2(400, 1262), 0.20, Tween.TRANS_EXPO)
	Sound.music(false, 0.05)
	glide(croc, "jaw", 0.42, 0.16, 0.10)
	await wait(0.34)
	for eye in _eyes:
		eye.show()
	await wait(0.34)
	sound("blink")
	_blink(1.0)
	await wait(0.09)
	_blink(0.0)
	await wait(0.12)
	sound("blink", 0.0, 1.15)
	_blink(1.0)
	await wait(0.09)
	_blink(0.0)
	croc.lid = 0.0
	croc.gaze = Vector2(-6, 6)
	croc.eye = 1.25
	await wait(0.26)


func _blink(lid: float) -> void:
	for eye in _eyes:
		eye.put("lid", lid)


func _make_eyes() -> void:
	_dark = Sprite2D.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.gradient.colors = PackedColorArray([Color(0.05, 0.01, 0.01, 0.96), Color(0.05, 0.01, 0.01, 0.9), Color(0.05, 0.01, 0.01, 0.0)])
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	fade.width = 64
	fade.height = 64
	_dark.texture = fade
	_dark.position = Vector2(6, -34)
	_dark.scale = Vector2(2.3, 1.25)
	croc.mouth.add_child(_dark)
	for x: float in [-16.0, 15.0]:
		var eye := CartoonEye.new()
		eye.setup(Vector2(12.0, 12.5), {"pupil_radius": 4.4, "outline": 1.4, "lid_color": Color(0.05, 0.02, 0.02)})
		eye.put("pupil", Vector2(0, 0))
		eye.put("lid", 0.0)
		eye.position = Vector2(x, -36.0)
		eye.hide()
		croc.mouth.add_child(eye)
		_eyes.append(eye)


## Ptoo. The helmet comes down on somebody who finds that it suits him.
func _helmet() -> void:
	for eye in _eyes:
		eye.queue_free()
	_eyes.clear()
	_dark.queue_free()
	croc.jaw = -0.35
	croc.gaze = Vector2(0, -6)
	glide(croc, "head_move", Vector2(14, 6), 0.06)
	sound("ptoo", 0.0)
	drops(Vector2(330, 1262), Vector2(14, 10), 14, 0.7)
	var hat := Sprite2D.new()
	hat.texture = croc.helmet.texture
	hat.region_enabled = true
	hat.region_rect = croc.helmet.region_rect
	hat.scale = Vector2.ONE * 0.5
	hat.position = Vector2(322, 1230)
	hat.material = croc.helmet.material
	croc.shine(false)
	front.add_child(hat)
	throw(hat, Vector2(472, 1236), 0.62, 180.0, 2.0)
	look(1.5, Vector2(330, 1170), 0.4)
	# He himself went the other way. Behind the ledge something moves.
	_hide_behind_the_ledge()
	await wait(0.16)
	glide(croc, "jaw", 1.0, 0.10)
	glide(croc, "head_move", Vector2.ZERO, 0.2)
	await wait(0.45)
	hat.queue_free()
	croc.wear(true)
	sound("bonk", -4.0, 1.4)
	glide(croc, "head_move", Vector2(0, 15), 0.05)
	glide(croc, "head_move", Vector2.ZERO, 0.34, 0.06, Tween.TRANS_ELASTIC, Tween.EASE_OUT)
	await wait(0.20)
	croc.shine(true)
	sound("lamp_click")
	# Straight at the player.
	croc.eye = 1.0
	croc.lid = 0.45
	croc.gaze = Vector2(1, 0)
	punchline()
	glide(miner, "position:y", Level13.LEDGE_Y + 58.0, 0.20, 0.10, Tween.TRANS_BACK, Tween.EASE_OUT)
	sound("proud", -3.0, 1.0, 0.12)
	await wait(0.56)
	miner.stare = Vector2.ZERO
	await wait(0.30)
	look(1.0, Vector2(330, 1170), 0.22)
	await wait(0.10)


func _hide_behind_the_ledge() -> void:
	_ledge = Control.new()
	_ledge.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_ledge.clip_contents = true
	_ledge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ledge.position = Vector2(-100, 0)
	_ledge.size = Vector2(500, Level13.LEDGE_Y + 2.0)
	front.add_child(_ledge)
	miner.reparent(_ledge, false)
	miner.scale = Vector2.ONE * miner.size
	miner.position = Vector2(100 + 150, Level13.LEDGE_Y + 210.0)
	miner.wear_helmet(false)
	miner.feel(Miner.Mood.SAD)
	miner.tall = 0.0
	miner.gape = 1.0
	miner.lids = 0.0
	miner.eyes = 1.35
	miner.pupils = 0.8
	miner.stare = Vector2(8, 4)
	miner.show()
