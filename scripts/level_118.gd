class_name Level118
extends StageBoard
## Choose Your Crew. Two explorers share a lift that hangs on a locked wheel. One of
## them has to open the bars before the chest from outside, by key on the left or by
## weight on the right. Then the pin "bell" sets the wheel free. The lift comes down,
## and it stops for the helper on the way.

const TOP := 512.0
const PERCH := 760.0
const TRACK := 980.0
const LANE := 1326.0
const MINER_SEAT := 440.0
const EXPLORER_SEAT := 540.0
const CART_FROM := 668.0
const CART_STOP := 790.0
## How far the two buttons stand out: hers for a person, the other for a weight.
const STEP := 17.0
const PLATE := 14.0
## How high the rock lies in the straw of the cart.
const IN_STRAW := 94.0
const DOOR_SHUT := 1177.0
const DOOR_LIFT := 128.0
## Reach of the wheel over the lift, and the stone in the arch above it.
const WHEEL := 44.0
const KEYSTONE: PackedVector2Array = [Vector2(452, 172), Vector2(528, 172), Vector2(527, 184), Vector2(518, 192), Vector2(511, 233), Vector2(509, 254), Vector2(470, 254), Vector2(469, 233), Vector2(462, 192), Vector2(453, 184)]

## Height of the lift's floor, and who rides on it.
var _car := TOP
var _riders: Array[Miner] = []
var _open_door := 0.0
var _plate_down := 0.0
var _step_down := 0.0
## The chains between the wheel and its pulleys.
var _wound: Array[Cord] = []

@onready var _explorer: Explorer = %Explorer
@onready var _explorer_glow: Sprite2D = %ExplorerGlow
@onready var _explorer_shadow: Sprite2D = %ExplorerShadow
@onready var _lift: Node2D = %Lift
@onready var _door: Sprite2D = %Door
@onready var _cart: Node2D = %Cart
@onready var _rock: Sprite2D = %Rock
@onready var _hook: Sprite2D = %Hook
@onready var _plate: Sprite2D = %Plate
@onready var _winch: Sprite2D = %Winch
@onready var _leash: Line2D = %Leash
@onready var _key_line: Line2D = %KeyLine
@onready var _plate_line: Line2D = %PlateLine
@onready var _planks: Array[Sprite2D] = [%Plank0, %Plank1, %Plank2]


func _ready() -> void:
	super()
	_riders.assign([_miner, _explorer])
	_explorer.facing = -1.0
	for who in _riders:
		_stand(who, TOP)
	_hang_the_winch()
	_leash.add_child(Edge.new(2.0))
	_key_line.antialiased = true
	_key_line.add_child(Edge.new())


## The chains go from the toothed wheel over two pulleys down to the lift. The pin
## that locks the wheel runs through the keystone, not over it.
func _hang_the_winch() -> void:
	for i in 2:
		var side := i * 2 - 1
		var chain := Cord.new(true, 0.7)
		_winch.get_parent().add_child(chain)
		_winch.get_parent().move_child(chain, _winch.get_index())
		chain.ends(_winch.position + Vector2(side * 100, 62), _winch.position + Vector2(side * 30, 12))
		_wound.append(chain)
	var stone := Polygon2D.new()
	stone.texture = preload("res://art/level_118/hall.png")
	stone.polygon = KEYSTONE
	stone.uv = Transform2D(0.0, Vector2(0, -170)) * KEYSTONE
	_front.add_child(stone)


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 5.1 + 2.0) * sin(_clock * 3.7)
	_accompany(_explorer, _explorer_glow, _explorer_shadow, _explorer.lamp * flicker if _explorer.visible else 0.0)
	_lift.position.y = _car
	_reel(%ChainLeft, 384.0)
	_reel(%ChainRight, 384.0)
	for who in _riders:
		who.position.y = _car
		_stand(who, _car)
	for wheel: Sprite2D in [%LiftTurn0, %LiftTurn1]:
		wheel.rotation = _car / 15.0
	_door.position.y = DOOR_SHUT - DOOR_LIFT * _open_door
	# What sinks into the floor is cut off there. The cart climbs onto its button.
	_plate.position.y = TRACK - 32.0 + _plate_down
	_plate.region_rect.size.y = 47.0 - _plate_down / 0.8
	%Pedal.position.y = PERCH - 34.0 + _step_down
	%Pedal.region_rect.size.y = 55.0 - _step_down / 0.72
	_cart.position.y = TRACK + (_plate_down - PLATE) * smoothstep(CART_FROM + 30.0, CART_FROM + 80.0, _cart.position.x)
	_winch.rotation = (_car - TOP) / WHEEL
	for chain in _wound:
		chain.region_rect.position.y = -(_car - TOP) / 0.7
	# From her button to the tail of the cart: slack until somebody stands on it.
	var from := Vector2(664, 790)
	var to := _cart.position + Vector2(-46, -52)
	var sag := Vector2(-16, 46) * (1.0 - _step_down / STEP)
	var hang := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		hang.append(from.lerp(to, t) + sag * 4.0 * t * (1.0 - t))
	_leash.points = hang
	_key_line.points = PackedVector2Array([Vector2(104, 742), Vector2(104, 1186)])
	_plate_line.points = PackedVector2Array([Vector2(799, TRACK + _plate_down), Vector2(799, 1342), Vector2(790, 1351), Vector2(222, 1351), Vector2(213, 1342), Vector2(213, 1184), Vector2(206, 1175), Vector2(152, 1175), Vector2(144, 1186)])
	for i in 4:
		(get_node("%Turn" + str(i)) as Sprite2D).rotation = (_open_door if i < 2 else -_open_door) * 9.0


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"north", "south":
			if next.status == "lost":
				await _leave_it_empty(pin_id, "bell" in previous.open)
			elif pin_id == "north":
				await _jump_to_the_perch()
			else:
				await _jump_to_the_pedal()
		"key" when next.status == "lost":
			await _jam_the_lift()
		"key":
			await _open_with_the_key()
		"catch":
			await _set_the_hook()
		"cart" when next.status == "lost":
			await _crash_the_cart("catch" in previous.open)
		"cart":
			await _roll_the_cart()
		"rocks" when next.status == "lost":
			await _smash_the_plate()
		"rocks":
			await _load_the_cart()
		"bell" when next.status == "lost":
			await _leave_too_early()
		"bell":
			await _fetch_everyone()
		"exit" when next.status == "lost":
			await _open_an_empty_lane()
		"exit":
			await _walk_home()
		"floor":
			await _drop_the_floor()


func _both(mood: Miner.Mood) -> void:
	_miner.feel(mood)
	_explorer.feel(mood)


func _all_sad(seconds := 1.0) -> void:
	_explorer.feel(Miner.Mood.SAD)
	await _give_up(seconds)


## Out of the booth, over the sill and down to a ledge.
func _jump_out(who: Miner, sill: float, to: Vector2) -> void:
	_riders.erase(who)
	who.turn(to.x > who.position.x)
	who.feel(Miner.Mood.CALM)
	await _walk(who, sill)
	_ways.erase(who)
	_throw(who, to, 0.62, 34.0)
	await wait(0.62)
	_stand(who, to.y)
	who.jolt(1.6)
	knock(4.0)
	Fx.dust(_front, to, 8, 0.5)
	await wait(0.35)


func _jump_to_the_perch() -> void:
	_lift_gate(0.26, "north")
	await wait(0.2)
	await _jump_out(_miner, 340.0, Vector2(218.0, PERCH))
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


func _jump_to_the_pedal() -> void:
	_lift_gate(0.26, "south")
	await wait(0.2)
	await _jump_out(_explorer, 640.0, Vector2(682.0, PERCH - STEP))
	# Her weight brings the brake down on the rail.
	glide(self, "_step_down", STEP, 0.16)
	glide(_explorer, "position:y", PERCH, 0.16)
	await wait(0.35)
	_explorer.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_explorer.feel(Miner.Mood.CALM)


## The rope that does the work lights up while it pulls.
func _raise_the_door(rope: Line2D) -> void:
	glide(rope, "default_color", Color(2.2, 1.6, 0.8), 0.2)
	glide(self, "_open_door", 1.0, 1.0, 0.05)
	for i in 4:
		cue([[0.1 + i * 0.22, func() -> void: Fx.dust(_steam, Vector2(118, LANE), 3, 0.3)]])
	await wait(1.05)
	knock(4.0)
	glide(rope, "default_color", Color(1.25, 1.0, 0.72), 0.6)


func _open_with_the_key() -> void:
	pin("key").pull(480.0, 0.26)
	_startle()
	_throw(_key, _miner.position + KEY_HAND + Vector2(-20, -30), 0.46, 0.0, 2.2, 0.14)
	glide(_key, "scale", Vector2.ONE * 0.42, 0.3, 0.3)
	await wait(0.60)
	_miner.hop(1, 24.0)
	_take_key()
	await _use_the_key()


## He has it. Over to the box by the wall, and the door goes up.
func _use_the_key() -> void:
	_miner.feel(Miner.Mood.HAPPY)
	await wait(0.45)
	_miner.feel(Miner.Mood.CALM)
	await _walk(_miner, 164.0)
	_key.reparent(_front)
	_has_key = false
	glide(_key, "rotation", -0.4, 0.26)
	glide(_key, "position", Vector2(104, 726), 0.28)
	glide(_key, "scale", Vector2.ONE * 0.36, 0.28)
	await wait(0.32)
	glide(_key, "rotation", 1.0, 0.2, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	Fx.sparks(_front, Vector2(104, 726), Vector2(6, 6), 12, 0.08, 0.6)
	await _raise_the_door(_key_line)
	_key.hide()
	_miner.turn(true)
	await _walk(_miner, 262.0)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


func _set_the_hook() -> void:
	pin("catch").pull(260.0, 0.22)
	_startle()
	await wait(0.14)
	_throw(_hook, Vector2(852, TRACK - 30.0), 0.26, 0.0)
	await wait(0.26)
	knock(5.0)
	Fx.dust(_front, Vector2(856, TRACK), 8, 0.5)
	await wait(0.4)
	_both(Miner.Mood.CALM)


func _move_cart(to: float, seconds: float, easing := Tween.EASE_IN_OUT) -> void:
	var from := _cart.position.x
	create_tween().tween_method(func(t: float) -> void:
		_cart.position.x = lerpf(from, to, t)
		for wheel: Sprite2D in [%WheelBack, %WheelFront]:
			wheel.rotation = (_cart.position.x - CART_FROM) / 13.5, 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(easing)


func _roll_the_cart() -> void:
	pin("cart").pull(260.0, 0.22)
	_startle(0.05, _explorer)
	await wait(0.14)
	_move_cart(CART_STOP, 1.1)
	for i in 5:
		cue([[0.1 + i * 0.18, func() -> void: Fx.sparks(_steam, Vector2(_cart.position.x - 30.0, TRACK - 3.0), Vector2(6, 2), 5, 0.05, 0.4)]])
	await wait(1.1)
	knock(3.0)
	create_tween().tween_property(_hook, "rotation", 0.08, 0.06)
	create_tween().tween_property(_hook, "rotation", 0.0, 0.14).set_delay(0.06)
	await wait(0.4)
	_explorer.feel(Miner.Mood.CALM)


func _load_the_cart() -> void:
	pin("rocks").pull(420.0, 0.26)
	_startle(0.05, _explorer)
	_throw(_rock, Vector2(CART_STOP, TRACK - IN_STRAW - PLATE), 0.44, 0.0, 1.1, 0.14)
	await wait(0.58)
	_rock.reparent(%Load)
	knock(8.0)
	Fx.dust(_front, Vector2(CART_STOP, TRACK - 108.0), 9, 0.55)
	glide(self, "_plate_down", PLATE, 0.12)
	await wait(0.16)
	await _raise_the_door(_plate_line)
	_explorer.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_explorer.feel(Miner.Mood.CALM)


## The pin is out and the wheel is free.
func _free_the_wheel() -> void:
	pin("bell").pull(420.0, 0.26)
	_startle()
	_startle(0.05, _explorer)
	Fx.sparks(_front, Vector2(490, 268), Vector2(12, 6), 14, 0.06, 0.6)
	knock(3.0)
	await wait(0.45)


func _ride_to(y: float, seconds: float) -> void:
	for i in int(seconds / 0.16):
		cue([[i * 0.16, func() -> void: Fx.sparks(_steam, Vector2(490, 270), Vector2(16, 4), 2, 0.05, 0.3)]])
	glide(self, "_car", y, seconds)
	await wait(seconds)
	knock(3.0)
	for who in _riders:
		who.jolt(0.8)


func _fetch_everyone() -> void:
	await _free_the_wheel()
	await _ride_to(PERCH, 0.9)
	var helper: Miner = _miner if _explorer in _riders else _explorer
	helper.turn(helper == _miner)
	await _walk(helper, MINER_SEAT if helper == _miner else EXPLORER_SEAT)
	helper.turn(helper == _miner)
	_riders.append(helper)
	await wait(0.2)
	await _ride_to(LANE, 1.3)
	Fx.dust(_front, Vector2(490, LANE), 9, 0.5)
	_both(Miner.Mood.RELIEF)
	await wait(0.4)
	_both(Miner.Mood.CALM)


func _walk_home() -> void:
	_riders.clear()
	for who: Miner in [_miner, _explorer]:
		_stand(who, LANE)
		who.turn(false)
	_lift_gate(0.28, "exit")
	await wait(0.25)
	_miner.walk_to(treasure_x)
	cue([[0.25, _explorer.walk_to.bind(treasure_x + 82.0)]])
	await wait(0.4)
	while _miner.is_walking() or _explorer.is_walking():
		await wait(0.05)
	var pair: Array[Miner] = [_miner, _explorer]
	await _celebrate(pair)


## Whatever held the door lets go.
func _slam_the_door() -> void:
	if _open_door < 0.5:
		return
	glide(self, "_open_door", 0.0, 0.26, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.26)
	knock(9.0)
	Fx.dust(_front, Vector2(118, LANE), 12, 0.6)


## Two gates open and nobody left on the lift that was held by their weight.
func _leave_it_empty(id: String, is_down: bool) -> void:
	_lift_gate(0.26, id)
	if is_down:
		_startle()
		_startle(0.05, _explorer)
		await wait(0.3)
		for rope: Sprite2D in [%ChainLeft, %ChainRight] + _wound:
			glide(rope, "modulate:a", 0.0, 0.25)
		Fx.sparks(_front, Vector2(490, 384), Vector2(90, 4), 20, 0.08, 0.7)
		knock(6.0)
		await _slam_the_door()
		await wait(0.6)
		await _all_sad()
		return
	await wait(0.2)
	if id == "north":
		await _jump_out(_miner, 340.0, Vector2(218.0, PERCH))
	else:
		await _jump_out(_explorer, 640.0, Vector2(682.0, PERCH))
	glide(self, "_car", TOP - 74.0, 0.4, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	await wait(0.42)
	Fx.sparks(_front, Vector2(490, 392), Vector2(96, 4), 26, 0.1, 0.8)
	knock(6.0)
	_both(Miner.Mood.SHOUT)
	for rope: Sprite2D in [%ChainLeft, %ChainRight] + _wound:
		glide(rope, "modulate:a", 0.0, 0.12)
	glide(self, "_car", LANE, 0.62, 0.06, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.68)
	knock(12.0)
	Fx.dust(_front, Vector2(490, LANE), 18, 0.8)
	glide(_lift, "rotation", 0.06, 0.08)
	await wait(0.6)
	await _all_sad()


## Nobody on the perch. The key jumps on and falls beside the lift.
func _jam_the_lift() -> void:
	pin("key").pull(480.0, 0.26)
	_startle()
	_startle(0.05, _explorer)
	glide(_key, "scale", Vector2.ONE * 0.5, 0.4, 0.2)
	_throw(_key, Vector2(222, PERCH - 16.0), 0.44, 0.0, 2.0, 0.14)
	await wait(0.58)
	Fx.sparks(_front, Vector2(222, PERCH), Vector2(8, 2), 8, 0.05, 0.5)
	_key_glow.hide()
	_throw(_key, Vector2(318, PERCH - 16.0), 0.34, 44.0, 3.0)
	await wait(0.34)
	_throw(_key, Vector2(394, LANE - 14.0), 0.62, 20.0, 5.0)
	await wait(0.62)
	knock(3.0)
	Fx.sparks(_front, Vector2(394, LANE - 6.0), Vector2(8, 4), 12, 0.05, 0.6)
	await wait(0.4)
	pin("north" if not pin("north").pulled else "bell").beckon()
	await _all_sad()


## The rail is steep and nothing brakes. The hook alone is not enough.
func _crash_the_cart(hooked: bool) -> void:
	pin("cart").pull(260.0, 0.22)
	_startle()
	_startle(0.05, _explorer)
	await wait(0.14)
	_move_cart(832.0, 0.42, Tween.EASE_IN)
	await wait(0.40)
	knock(12.0)
	if hooked:
		_hook.reparent(_front)
		_throw(_hook, Vector2(700, TRACK - 6.0), 0.6, 120.0, -9.0)
	Fx.sparks(_front, Vector2(872, TRACK - 40.0), Vector2(6, 24), 30, 0.08, 1.0)
	Fx.dust(_front, Vector2(860, TRACK - 20.0), 14, 0.7)
	create_tween().tween_property(_cart, "rotation", -0.5, 0.10)
	create_tween().tween_property(_cart, "rotation", 0.10, 0.22).set_delay(0.10)
	_move_cart(806.0, 0.3, Tween.EASE_OUT)
	glide(_plate, "rotation", 0.12, 0.12)
	glide(_plate_line, "modulate:a", 0.0, 0.25)
	_slam_the_door()
	await wait(0.7)
	_both(Miner.Mood.SHOUT)
	await wait(0.4)
	pin("south" if not pin("south").pulled and not pin("north").pulled else "catch").beckon()
	await _all_sad()


func _smash_the_plate() -> void:
	pin("rocks").pull(420.0, 0.26)
	_startle()
	_startle(0.05, _explorer)
	_throw(_rock, Vector2(CART_STOP, TRACK - 34.0 - PLATE), 0.48, 0.0, 1.0, 0.14)
	await wait(0.62)
	knock(11.0)
	Fx.dust(_front, Vector2(CART_STOP, TRACK - 6.0), 16, 0.75)
	glide(_plate, "rotation", -0.22, 0.08)
	glide(self, "_plate_down", PLATE, 0.08)
	glide(_plate_line, "modulate:a", 0.0, 0.2)
	_throw(_rock, Vector2(842, TRACK - 34.0), 0.4, 26.0, 1.6)
	_slam_the_door()
	await wait(0.7)
	pin("cart").beckon()
	await _all_sad()


## The lift does not wait for a door that is still shut.
func _leave_too_early() -> void:
	await _free_the_wheel()
	await _ride_to(LANE, 1.9)
	await wait(0.2)
	_both(Miner.Mood.ALARM)
	for i in 2:
		create_tween().tween_property(_door, "position:x", _door.position.x + 3.0, 0.04)
		create_tween().tween_property(_door, "position:x", _door.position.x, 0.08).set_delay(0.04)
		Fx.dust(_front, Vector2(118, LANE), 3, 0.3)
		await wait(0.25)
	if not pin("north").pulled and not pin("south").pulled:
		pin("north").beckon()
		pin("south").beckon()
	elif pin("north").pulled:
		pin("key").beckon()
	await _all_sad()


func _open_an_empty_lane() -> void:
	_lift_gate(0.28, "exit")
	_startle()
	_startle(0.05, _explorer)
	await wait(0.7)
	Fx.dust(_front, Vector2(410, LANE), 5, 0.35)
	pin("bell").beckon()
	await wait(0.5)
	await _all_sad()


## The planks carried the end of every way.
func _drop_the_floor() -> void:
	pin("floor").pull(200.0, 0.22)
	_startle()
	_startle(0.05, _explorer)
	await wait(0.2)
	for i in 3:
		_throw(_planks[i], Vector2(470.0 + i * 20.0, 1520.0), 0.55, 4.0, [0.9, -0.5, -1.2][i], i * 0.03)
	if _car > PERCH + 10.0:
		_both(Miner.Mood.SHOUT)
		glide(self, "_car", 1560.0, 0.55, 0.05, Tween.TRANS_QUAD, Tween.EASE_IN)
		for node: CanvasItem in [_lift, _miner, _explorer]:
			glide(node, "modulate:a", 0.0, 0.14, 0.38)
	await wait(0.45)
	knock(7.0)
	_splash(Vector2(490, 1440), 1.8)
	await wait(0.4)
	Fx.dust(_front, Vector2(490, 1360), 10, 0.5)
	if _car < PERCH + 10.0:
		_both(Miner.Mood.SHOUT)
	await wait(0.6)
	await _all_sad()
