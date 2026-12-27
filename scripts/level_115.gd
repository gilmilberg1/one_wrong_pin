class_name Level115
extends GuardedBoard
## The Bell and the Beast. Two dangers on one road and two jobs that never
## touch: fish and bars for the crocodile, cart and rock for the giant.

const PEN := Vector2(318.0, 1140.0)
const ROAD_SIZE := 0.40
const PEN_SIZE := 0.355
const DOOR_FALL := 212.0
const CELLAR := 1322.0
const FISH_FLOOR := 1128.0
## Where the rock comes down on the bridge.
const HOLE := Vector2(498.0, 1112.0)
const CART_BACK := 1143.0

## Where the crocodile looks: -1 left as painted, 1 right.
var _side := -1.0
var _size := ROAD_SIZE
var _ringing := 0.0
var _turning: Tween

@onready var _stage: Node2D = %Stage
@onready var _road: Node2D = %Road
@onready var _beast: Node2D = %Beast
@onready var _croc: Crocodile = %Crocodile
@onready var _tail: Sprite2D = %Tail
@onready var _door: Sprite2D = %Door
@onready var _bell: Sprite2D = %Bell
@onready var _catch: Node2D = %Catch
@onready var _fish: Sprite2D = %Fish
@onready var _planks: Array[Sprite2D] = [%Plank0, %Plank1, %Plank2]


func _process(delta: float) -> void:
	super(delta)
	_beast.scale = Vector2(-_side, 1.0) * _size
	_tail.rotation = 0.03 * sin(_clock * 1.9) + 0.10 * _croc.scramble * sin(_clock * 21.0)
	var dark := 1.0 - _croc.shadow
	_tail.modulate = Color(dark, dark, dark)
	_bell.rotation = 0.34 * _ringing * sin(_clock * 11.0)


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"bait":
			await _ring_for_dinner()
		"cage":
			await _drop_the_door()
			if next.status == "lost":
				await _shut_out()
			else:
				await _locked_in()
		"cart":
			await _roll_the_cart()
		"rocks" when next.status == "lost":
			await _smash_the_road()
		"rocks":
			await _rock_into_the_cart()
		"bridge":
			await _drop_the_road()
		"gate" when next.reason == "beast_on_the_road":
			await _meet_on_the_road()
		"gate" when next.reason == "beast_off_his_fish":
			await _spoil_the_dinner()
		"gate" when next.reason == "second_guard":
			await _meet_the_giant()
		"gate":
			await _walk_the_road()
	if pin_id in ["bait", "cage"] and next.status == "playing":
		_miner.feel(Miner.Mood.CALM)


func _turn_to(side: float, seconds := 0.16) -> void:
	if side == _side:
		return
	if _turning:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_property(self, "_side", side, seconds).set_trans(Tween.TRANS_SINE)


## The rod slips out from under the line and tugs the rope of the bell.
func _ring_for_dinner() -> void:
	pin("bait").pull(300.0, 0.26)
	_startle()
	_release_the_fish()
	cue([[0.20, func() -> void:
		_croc.mood = Crocodile.Mood.STARTLED
		_croc.jaw = 0.7
		_croc.head_move = Vector2(4, -16)]])
	await wait(0.72)
	_croc.mood = Crocodile.Mood.HUNGRY
	_croc.jaw = -0.12
	_turn_to(1.0)
	await wait(0.16)
	await _go_to(PEN + Vector2(-16, 0), PEN_SIZE, 0.50)
	_beast.reparent(_stage, false)
	_croc.jaw = -0.25
	glide(_croc, "head_move", Vector2(-26, 14), 0.14)
	await wait(0.16)
	for i in 3:
		_croc.jaw = 0.55
		_flip_the_fish(4.0, 0.15 if i % 2 else -0.15)
		await wait(0.17)
		_croc.jaw = 0.10
		await wait(0.13)
	_croc.jaw = 0.55
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)


func _release_the_fish() -> void:
	_ringing = 1.0
	create_tween().tween_property(self, "_ringing", 0.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in 3:
		cue([[0.10 + i * 0.29, func() -> void: Fx.sparks(_front, Vector2(334, 470), Vector2(40, 6), 5 - i, 0.05, 0.35)]])
	create_tween().tween_property(%BellRope, "rotation", 0.10, 0.16).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(%BellRope, "rotation", 0.0, 1.6).set_delay(0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	glide(%Line, "modulate:a", 0.0, 0.2, 0.10)
	create_tween().tween_property(_catch, "position", Vector2(394.0, FISH_FLOOR), 0.38).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_fish, "rotation", 0.12, 0.34).set_delay(0.14)
	glide(_fish, "scale", Vector2.ONE * 0.52, 0.34, 0.14)
	cue([[0.50, func() -> void:
		# It lies in the pen now, behind the arch and the bars.
		_catch.reparent(_stage, false)
		knock(4.0)
		Fx.spray(_front, _catch.position + Vector2(0, 12), Vector2(26, 2), 12, 0.4)]])
	for hop: Array in [[0.50, 26.0, -0.5], [0.80, 14.0, 0.35], [1.05, 7.0, -0.2]]:
		cue([[hop[0], func() -> void: _flip_the_fish(hop[1], hop[2])]])


func _flip_the_fish(height: float, angle: float) -> void:
	var tween := create_tween()
	tween.tween_property(_catch, "position:y", FISH_FLOOR - height, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_catch, "position:y", FISH_FLOOR, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_fish, "rotation", angle, 0.11)
	create_tween().tween_property(_fish, "rotation", 0.05, 0.13).set_delay(0.11)


func _go_to(place: Vector2, size: float, seconds: float, shade := 0.0) -> void:
	glide(_croc, "scramble", 1.0, 0.06)
	glide(_croc, "head_move", Vector2(-10, 4), 0.15)
	glide(_beast, "position", place, seconds)
	glide(self, "_size", size, seconds)
	glide(_croc, "shadow", shade, seconds)
	Fx.dust(_steam, _beast.position + Vector2(-60.0 * _side, 0), 6, 0.4)
	await wait(seconds)
	glide(_croc, "scramble", 0.0, 0.10)


## The cart comes to stand on the cracked planks, a little to the back, so that a
## man can walk past it.
func _roll_the_cart() -> void:
	glide(_cart, "position:y", CART_BACK, 0.4, 0.55)
	await super()


## Pain first, then his legs. He turns to the open door, runs out into the night and
## round the corner.
func _hide_the_giant() -> void:
	_giant.feel(Giant.Mood.STARTLED)
	_giant.jolt(0.8)
	Fx.sparks(_front, _giant.position + Vector2(8, -186), Vector2(46, 10), 16, 0.12, 0.7)
	_giant.running = true
	glide(_giant, "facing", -1.0, 0.07, 0.34)
	glide(_giant, "hurry", 1.0, 0.1, 0.30)
	glide(_giant, "position", alcove_at, 0.45, 0.36, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	glide(_giant, "size", alcove_size, 0.45, 0.36, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	glide(_giant, "duck", 0.2, 0.3, 0.30)
	cue([[0.81, func() -> void: _giant.reparent(%DoorwayInside, false)]])
	glide(_giant, "position:x", alcove_at.x + 190.0, 0.55, 0.82, Tween.TRANS_QUAD, Tween.EASE_IN)
	for i in 6:
		cue([[0.36 + i * 0.13, func() -> void: Fx.dust(_steam, Vector2(clampf(_giant.position.x, 560.0, 690.0) - 16.0, 1148.0), 5, 0.42)]])
	cue([[1.42, _giant.hide]])


func _drop_the_door() -> void:
	pin("cage").pull(420.0, 0.26)
	_startle()
	create_tween().tween_property(_door, "position:y", _door.position.y + DOOR_FALL, 0.32).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.44)
	knock(9.0)
	Fx.dust(_front, Vector2(331, 1146), 14, 0.5)
	Fx.sparks(_front, Vector2(331, 1140), Vector2(90, 3), 14, 0.08, 0.6)
	_rattle()


func _rattle() -> void:
	for step: Array in [[3.0, 0.04, 0.0], [-2.4, 0.06, 0.04], [1.4, 0.06, 0.10], [0.0, 0.08, 0.16]]:
		create_tween().tween_property(_door, "position:x", 217.0 + step[0], step[1]).set_delay(step[2])


func _locked_in() -> void:
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.jaw = 0.5
	_croc.head_move = Vector2(0, -14)
	_catch.hide()
	await wait(0.34)
	_turn_to(-1.0)
	glide(_beast, "position:x", PEN.x + 8.0, 0.2)
	await wait(0.26)
	_croc.mood = Crocodile.Mood.HUNGRY
	await _snap_at_the_bars()
	_miner.feel(Miner.Mood.RELIEF)
	_miner.jolt(0.6)
	_croc.head_move = Vector2.ZERO
	_croc.jaw = 0.0
	await wait(0.5)


func _snap_at_the_bars() -> void:
	_croc.jaw = -0.25
	glide(_croc, "head_move", Vector2(-10, -4), 0.10)
	await wait(0.12)
	_croc.jaw = 0.95
	glide(_croc, "head_move", Vector2(-24, 2), 0.06)
	await wait(0.07)
	knock(3.0)
	_rattle()
	await wait(0.16)


## A shut pen with nobody in it, and he still lies on the road.
func _shut_out() -> void:
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.jaw = 0.6
	_croc.head_move = Vector2(0, -16)
	await wait(0.40)
	_turn_to(1.0)
	await wait(0.45)
	_croc.mood = Crocodile.Mood.SMUG
	_croc.head_move = Vector2.ZERO
	await wait(0.40)
	_turn_to(-1.0)
	await wait(0.3)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.jolt(0.8)
	await wait(0.4)
	pin("bait").beckon()
	await _give_up(1.0)


func _meet_on_the_road() -> void:
	await _set_off()
	_miner.walk_to(172.0)
	await _miner.arrived
	await _gobble()
	pin("bait").beckon()
	await wait(0.7)


## Footsteps beat fish. The open pen holds nobody.
func _spoil_the_dinner() -> void:
	await _set_off()
	_miner.walk_to(214.0)
	await wait(0.40)
	_croc.mood = Crocodile.Mood.STARTLED
	_croc.head_move = Vector2(0, -16)
	_croc.jaw = 0.4
	await wait(0.22)
	_turn_to(-1.0)
	await wait(0.2)
	_miner.feel(Miner.Mood.ALARM)
	_beast.reparent(_road, false)
	_croc.jaw = -0.2
	await _go_to(Vector2(352.0, 1162.0), ROAD_SIZE, 0.32)
	if _miner.is_walking():
		await _miner.arrived
	await _gobble()
	pin("cage").beckon()
	await wait(0.7)


## The mouth closes on him, and only the helmet comes back.
func _gobble() -> void:
	var from := _beast.position
	_croc.mood = Crocodile.Mood.SMUG
	_croc.jaw = 0.55
	glide(_beast, "position:x", from.x + 14.0, 0.20)
	glide(_croc, "head_move", Vector2(10, 18), 0.20)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(1, 26.0)
	await wait(0.30)
	_beast.reparent($Heroes, false)
	_croc.jaw = -0.45
	glide(_beast, "position:x", _miner.position.x + 56.0, 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(_croc, "head_move", Vector2(-30, -26), 0.13, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await wait(0.13)
	_croc.jaw = 1.0
	await wait(0.05)
	knock(9.0)
	_miner.hide()
	Fx.dust(_front, _miner.position + Vector2(8, -40), 10, 0.6)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(-6, -110), 110.0, 60.0)
	await wait(0.14)
	_croc.mood = Crocodile.Mood.FULL
	glide(_croc, "bulge", 1.0, 0.1)
	glide(_beast, "position:x", from.x, 0.36, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	glide(_croc, "head_move", Vector2(0, 6), 0.34, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.40)
	for i in 3:
		_croc.jaw = 0.80
		await wait(0.11)
		_croc.jaw = 1.0
		await wait(0.13)
	glide(_croc, "bulge", 0.0, 0.2)
	await wait(0.18)
	_croc.jaw = 0.62
	Fx.steam(_front, _beast.position + Vector2(-60, -46), Vector2(5, 5), 4, 0.2, Color(0.72, 0.80, 0.62), 0.28, 0.5)
	await wait(0.30)
	_croc.jaw = 0.95
	_croc.mood = Crocodile.Mood.SMUG


## Past the bars he only gets a scare.
func _pass_the_pen(to: float) -> void:
	await _set_off()
	_miner.walk_to(to)
	var tried := false
	while _miner.is_walking():
		await wait(0.1)
		if _miner.position.x > 262.0 and not tried:
			tried = true
			_miner.feel(Miner.Mood.ALARM)
			_snap_at_the_bars()
		if _miner.position.x > 420.0 and _side < 0.0:
			_turn_to(1.0)
			_miner.feel(Miner.Mood.CALM)


func _walk_the_road() -> void:
	await _pass_the_pen(treasure_x)
	_croc.mood = Crocodile.Mood.SMUG
	glide(_bell, "modulate", Color(0.16, 0.19, 0.27), 0.7, 0.9)
	await _find_treasure()


func _meet_the_giant() -> void:
	await _pass_the_pen(452.0 if _cart_ready else 520.0)
	await _roar_at_him(Vector2(404.0, 1150.0))
	pin("rocks").beckon()
	if not pin("cart").pulled:
		pin("cart").beckon()
	await wait(0.6)


## Off his skull and straight through the wooden part of the road.
func _smash_the_road() -> void:
	await _knock_his_head()
	_throw(_rock, HOLE, bounce.x, bounce.y, -4.0)
	await wait(bounce.x)
	knock(9.0)
	Fx.dust(_front, Vector2(498, 1150), 14, 0.7)
	pin("bridge").pull(200.0, 0.2)
	_break_the_planks(26.0)
	_throw(_rock, Vector2(498, CELLAR - 46.0), 0.36, 0.0, -1.5)
	await wait(0.38)
	knock(6.0)
	Fx.dust(_front, Vector2(498, CELLAR), 10, 0.5)
	_miner.feel(Miner.Mood.SHOUT)
	_giant.duck = 0.0
	_giant.feel(Giant.Mood.GRUMPY)
	await wait(0.6)
	pin("cart").beckon()
	await _give_up(1.0)


func _break_the_planks(jump: float) -> void:
	for i in 3:
		_throw(_planks[i], Vector2(476.0 + i * 22.0, CELLAR - 12.0 - (i % 2) * 10.0), 0.42 + i * 0.04, jump, [0.9, -0.5, -1.2][i], i * 0.03)


## The prop is out, and the road has a hole that nobody can jump.
func _drop_the_road() -> void:
	pin("bridge").pull(200.0, 0.22)
	_startle(0.02)
	await wait(0.2)
	_break_the_planks(4.0)
	await wait(0.46)
	knock(6.0)
	Fx.dust(_front, Vector2(498, CELLAR), 10, 0.5)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.6)
	await _give_up(1.0)
