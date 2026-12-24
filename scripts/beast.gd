class_name Beast
extends Node2D
## The crocodile as something that lies on a road, follows a fish into a pen and
## comes out again for boots. The node stands on the ground under its chest.

## -1 looks left as painted, 1 looks right.
var side := -1.0
var size := 0.35
var _turning: Tween
var _time := 0.0

@onready var croc: Crocodile = %Crocodile
@onready var _tail: Sprite2D = %Tail


func _process(delta: float) -> void:
	_time += delta
	scale = Vector2(-side, 1.0) * size
	_tail.rotation = 0.03 * sin(_time * 1.9) + 0.10 * croc.scramble * sin(_time * 21.0)
	var dark := 1.0 - croc.shadow
	_tail.modulate = Color(dark, dark, dark)


func turn_to(to: float, seconds := 0.16) -> void:
	if to == side:
		return
	if _turning:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(self, "side", to, seconds).set_trans(Tween.TRANS_SINE)


func go_to(board: StageBoard, place: Vector2, to_size: float, seconds: float, shade := 0.0) -> void:
	board.glide(croc, "scramble", 1.0, 0.06)
	board.glide(croc, "head_move", Vector2(-10, 4), 0.15)
	board.glide(self, "position", place, seconds)
	board.glide(self, "size", to_size, seconds)
	board.glide(croc, "shadow", shade, seconds)
	Fx.dust(board._steam, position + Vector2(-60.0 * side, 0), 6, 0.4)
	await board.wait(seconds)
	board.glide(croc, "scramble", 0.0, 0.10)


func startle() -> void:
	croc.mood = Crocodile.Mood.STARTLED
	croc.jaw = 0.55
	croc.head_move = Vector2(0, -15)


func chew(board: StageBoard, bites := 3) -> void:
	for i in bites:
		croc.jaw = 0.55
		await board.wait(0.16)
		croc.jaw = 0.10
		await board.wait(0.13)
	croc.jaw = 0.55


func snap_at(board: StageBoard) -> void:
	croc.jaw = -0.25
	board.glide(croc, "head_move", Vector2(-10, -4), 0.10)
	await board.wait(0.12)
	croc.jaw = 0.95
	board.glide(croc, "head_move", Vector2(-24, 2), 0.06)
	await board.wait(0.07)
	board.knock(3.0)
	await board.wait(0.16)


## The mouth closes on somebody, and only the helmet comes back.
func gobble(board: StageBoard, who: Miner, heroes: Node, helmet_to: float) -> void:
	var from := position
	croc.mood = Crocodile.Mood.SMUG
	croc.jaw = 0.55
	board.glide(self, "position:x", from.x + 14.0, 0.20)
	board.glide(croc, "head_move", Vector2(10, 18), 0.20)
	who.feel(Miner.Mood.SHOUT)
	who.hop(1, 26.0)
	await board.wait(0.30)
	reparent(heroes, false)
	croc.jaw = -0.45
	board.glide(self, "position:x", who.position.x + 50.0, 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	board.glide(croc, "head_move", Vector2(-30, -26), 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await board.wait(0.13)
	croc.jaw = 1.0
	await board.wait(0.05)
	board.knock(9.0)
	who.hide()
	Fx.dust(board._front, who.position + Vector2(8, -40), 10, 0.6)
	who.wear_helmet(false)
	board._toss_helmet(who.position + Vector2(-6, -100), helmet_to, 60.0, who)
	await board.wait(0.14)
	croc.mood = Crocodile.Mood.FULL
	board.glide(croc, "bulge", 1.0, 0.1)
	board.glide(self, "position:x", from.x, 0.36, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	board.glide(croc, "head_move", Vector2(0, 6), 0.34, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await board.wait(0.40)
	for i in 3:
		croc.jaw = 0.80
		await board.wait(0.11)
		croc.jaw = 1.0
		await board.wait(0.13)
	board.glide(croc, "bulge", 0.0, 0.2)
	await board.wait(0.35)
	croc.jaw = 0.95
	croc.mood = Crocodile.Mood.SMUG
