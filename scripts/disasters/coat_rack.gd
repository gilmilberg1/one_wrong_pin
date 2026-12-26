class_name CoatRack
extends Disaster
## Board 14, the last tooth. The spike only gets his pack, but he has not noticed and
## keeps running. Then the press takes him home, and his helmet hangs beside him.

## Where the points of the spikes stand while the press is at 0, and their rows.
const TIP := 280.0
const PEG := 1008.0


func _play() -> void:
	if board.pin("gate").pulled:
		sound("gate")
	miner.feel(Miner.Mood.ALARM)
	miner.look_back(true)
	board._shudder = 2.0
	board._push(Level14.TOOTH, 0.16, 0.12)
	sound("clang", -4.0, 1.0, 0.24)
	board.cue([[0.28, func() -> void: board.knock(3.0); board._shudder = 2.0; Fx.sparks(front, Vector2(150, 960), Vector2(12, 12), 6, 0.06, 0.5)]])
	await wait(0.44)
	# He knows that sound.
	miner.look_back(false)
	miner.lids = 0.0
	miner.stare = Vector2.ZERO
	glide(miner, "eyes", 1.55, 0.08)
	glide(miner, "pupils", 0.5, 0.08)
	miner.says = "oh"
	sound("blink", 0.0, 0.8)
	look(1.4, Vector2(410, 1120), 0.24)
	await wait(0.30)
	miner.stare = Vector2.INF
	miner.lids = -1.0
	miner.eyes = 1.2
	miner.says = ""
	miner.feel(Miner.Mood.SHOUT)
	miner.sprint = 9.0
	sound("yell", -2.0)
	sound("paws", -4.0)
	board._push(Level14.REACH, 0.34, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)
	glide(miner, "position", miner.position + Vector2(14, -58), 0.24, 0.06, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await wait(0.31)
	hit(80, 9.0)
	sound("bonk", -2.0, 0.8)
	board._shudder = 4.0
	Fx.dust(front, miner.position + Vector2(-40, -40), 7, 0.4)
	_hang_the_helmet()
	var hook: Vector2 = miner.position - Vector2(board._travel, 0.0)
	board.create_tween().tween_method(func(t: float) -> void:
		var swing := 0.30 * exp(-t * 1.6) * sin(t * 6.4) + 0.08
		var pack: Vector2 = hook + Vector2(board._travel - 34.0, -58.0)
		miner.rotation = -swing
		miner.position = pack + Vector2(34.0, 58.0).rotated(-swing), 0.0, 6.0, 6.0)
	# The legs have not heard yet.
	await wait(0.50)
	miner.feel(Miner.Mood.ALARM)
	miner.lids = 0.0
	miner.stare = Vector2(3, 10)
	glide(miner, "sprint", 4.0, 0.3)
	Sound.music(false, 0.05)
	await wait(0.34)
	miner.freeze_legs()
	miner.stare = Vector2(-9, -2)
	sound("blink")
	await wait(0.30)
	# And home, at the pace of a very old lift.
	board._push(Level14.REACH - 96.0, 1.25, 0.0, Tween.TRANS_LINEAR)
	sound("creak", -2.0, 0.9)
	miner.says = "sad"
	miner.feel(Miner.Mood.SAD)
	miner.eyes = 1.0
	miner.pupils = 1.0
	miner.lids = 0.45
	miner.stare = Vector2.ZERO
	punchline()
	await wait(0.34)
	sound("ding", -4.0)
	await wait(0.62)
	look(1.0, Vector2(410, 1120), 0.24)
	await wait(0.14)


## It flies off, thinks about it, and lands on the next spike like on a peg.
func _hang_the_helmet() -> void:
	miner.wear_helmet(false)
	var hat := Sprite2D.new()
	hat.texture = Diner.HELMET
	hat.region_enabled = true
	hat.region_rect = Rect2(60, 8, 160, 158)
	hat.scale = Vector2.ONE * 0.5
	hat.material = ShaderMaterial.new()
	hat.material.shader = preload("res://shaders/actor.gdshader")
	board._press.add_child(hat)
	hat.position = board._press.to_local(front.to_global(miner.position + Vector2(6, -150)))
	hat.z_index = 3
	throw(hat, board._press.to_local(front.to_global(Vector2(TIP + board._travel - 26.0, PEG + 24.0))), 0.62, 150.0, -1.0)
	board.cue([[0.62, func() -> void:
		sound("clink", -2.0)
		glide(hat, "rotation", hat.rotation + 0.30, 0.09)
		glide(hat, "rotation", hat.rotation - 0.12, 0.5, 0.09, Tween.TRANS_ELASTIC, Tween.EASE_OUT)]])
