class_name Level120
extends StageBoard
## The Last Crossing. The press first, then a pen for the beast and a stone
## bridge, in any order. The scout goes ahead for the key. Only when it is safe
## may the partner step on the plate that shuts the chute.

const ROAD := 1200.0
const TOP := 464.0
const PEN := Vector2(368.0, 1190.0)
const FISH_FLOOR := 1178.0
const DOOR_FALL := 380.0
const GAP := 580.0
const TROUGH := 1270.0
const MIDDLE := 781.0
const PARTNER_SEAT := 737.0
const SCOUT_SEAT := 824.0
const LAKE := 1440.0

var _car := ROAD
var _riders: Array[Miner] = []

@onready var _scout: Miner = %Miner
@onready var _partner: Explorer = %Explorer
@onready var _partner_glow: Sprite2D = %ExplorerGlow
@onready var _partner_shadow: Sprite2D = %ExplorerShadow
@onready var _crusher: Crusher = %Crusher
@onready var _beast: Beast = %Beast
@onready var _door: Sprite2D = %Door
@onready var _catch: Node2D = %Catch
@onready var _fish: Sprite2D = %Fish
@onready var _trough: Pool = %Trough
@onready var _winch: Node2D = %Winch
@onready var _chute: Sprite2D = %Chute


func _ready() -> void:
	super()
	for id: String in ["LavaTank", "WaterTank", "Plug"]:
		var item: CanvasItem = get_node("%" + id)
		item.material = item.material.duplicate()
	%ChannelGlow.modulate = Color(0.50, 0.17, 0.04)
	_stand(_scout, ROAD)
	_stand(_partner, ROAD)


func _process(delta: float) -> void:
	super(delta)
	var flicker := 0.94 + 0.06 * sin(_clock * 5.1 + 2.0) * sin(_clock * 3.7)
	_accompany(_partner, _partner_glow, _partner_shadow, _partner.lamp * flicker if _partner.visible else 0.0)
	_winch.position.y = _car
	_reel(%ChainLeft, 356.0)
	_reel(%ChainRight, 356.0)
	for wheel: Sprite2D in [%WinchTurn0, %WinchTurn1]:
		wheel.rotation = _car / 13.0
	for who in _riders:
		who.position.y = _car + (who.position.x - MIDDLE) * sin(_winch.rotation)
		_stand(who, who.position.y)


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if next.reason == "spikes_came_down":
		await _spike_them(pin_id)
		return
	match pin_id:
		"stop":
			pin("stop").pull(420.0, 0.26)
			_startle_both()
			await _crusher.jam(self)
			await _relax()
		"bait":
			await _feed_the_beast()
		"cage":
			await _drop_the_door(next.status == "lost")
		"lava":
			await _pour_the_lava()
		"water" when next.status == "lost":
			await _plug_the_furnace()
		"water":
			await _cool_the_gap()
		"scout" when next.reason == "scout_met_the_beast":
			await _meet_the_beast("bait" in previous.open)
		"scout" when next.status == "lost":
			await _stop_at_the_gap("lava" in previous.open)
		"scout":
			await _send_the_scout()
		"key" when next.status == "lost":
			await _lose_the_key()
		"key":
			await _catch_the_key()
		"partner" when next.reason == "partner_cannot_lead":
			await _bump_into_him()
		"partner" when next.status == "lost":
			await _send_the_partner()
			await _miss_the_key()
		"partner":
			await _send_the_partner()
			await _relax()
		"winch" when next.status == "lost":
			await _tip_the_winch()
		"winch":
			await _into_the_dawn()
		"bridge":
			await _drop_the_support()
		"spill":
			await _flood_the_winch()


func _startle_both() -> void:
	_startle()
	_startle(0.05, _partner)


func _both(mood: Miner.Mood) -> void:
	_scout.feel(mood)
	_partner.feel(mood)


func _relax() -> void:
	await wait(0.35)
	_both(Miner.Mood.RELIEF)
	await wait(0.4)
	_both(Miner.Mood.CALM)


func _all_sad(seconds := 1.0) -> void:
	_partner.feel(Miner.Mood.SAD)
	await _give_up(seconds)


func _spike_them(id: String) -> void:
	pin(id).pull(420.0, 0.26)
	_both(Miner.Mood.SHOUT)
	cue([[0.36, func() -> void:
		for who: Miner in [_scout, _partner]:
			who.wear_helmet(false)
		_toss_helmet(_scout.position + Vector2(10, -110), 246.0, 40.0)
		_toss_helmet(_partner.position + Vector2(-6, -110), 120.0, 50.0, _partner)]])
	await _crusher.slam(self, 206.0)
	_scout.hide()
	_partner.hide()
	Fx.dust(_front, Vector2(146, ROAD), 18, 0.8)
	Fx.sparks(_front, Vector2(146, ROAD - 6.0), Vector2(66, 3), 24, 0.08, 0.8)
	await wait(1.0)
	pin("stop").beckon()
	await wait(0.9)


## The fish drops through the shaft into the pen, and he goes after it.
func _feed_the_beast() -> void:
	pin("bait").pull(480.0, 0.26)
	_startle_both()
	glide(%Line, "modulate:a", 0.0, 0.2, 0.10)
	_throw(_catch, Vector2(414.0, FISH_FLOOR), 0.52, 0.0, 0.0, 0.12)
	create_tween().tween_property(_fish, "rotation", 0.12, 0.46).set_delay(0.14)
	glide(_fish, "scale", Vector2.ONE * 0.46, 0.4, 0.14)
	await wait(0.66)
	_catch.reparent(%Stage, false)
	knock(4.0)
	Fx.spray(_front, _catch.position + Vector2(0, 10), Vector2(24, 2), 12, 0.4)
	_beast.startle()
	create_tween().tween_property(_fish, "rotation", -0.3, 0.12)
	create_tween().tween_property(_fish, "rotation", 0.06, 0.16).set_delay(0.12)
	await wait(0.45)
	_beast.croc.mood = Crocodile.Mood.HUNGRY
	_beast.croc.jaw = -0.12
	_beast.turn_to(1.0)
	await wait(0.16)
	await _beast.go_to(self, PEN + Vector2(-26, 0), 0.285, 0.5)
	_beast.reparent(%Stage, false)
	await _beast.chew(self)
	_both(Miner.Mood.RELIEF)
	await wait(0.4)
	_both(Miner.Mood.CALM)


func _rattle() -> void:
	for step: Array in [[3.0, 0.04, 0.0], [-2.4, 0.06, 0.04], [1.4, 0.06, 0.10], [0.0, 0.08, 0.16]]:
		create_tween().tween_property(_door, "position:x", 274.0 + step[0], step[1]).set_delay(step[2])


func _drop_the_door(empty: bool) -> void:
	pin("cage").pull(540.0, 0.26)
	_startle_both()
	create_tween().tween_property(_door, "position:y", _door.position.y + DOOR_FALL, 0.40).set_delay(0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.52)
	knock(9.0)
	Fx.dust(_front, Vector2(359, ROAD - 4.0), 14, 0.5)
	Fx.sparks(_front, Vector2(359, ROAD - 8.0), Vector2(80, 3), 14, 0.08, 0.6)
	_rattle()
	_beast.startle()
	await wait(0.35)
	if empty:
		_beast.turn_to(1.0)
		await wait(0.45)
		_beast.croc.mood = Crocodile.Mood.SMUG
		_beast.croc.head_move = Vector2.ZERO
		await wait(0.35)
		_beast.turn_to(-1.0)
		_both(Miner.Mood.SHOUT)
		await wait(0.5)
		pin("bait").beckon()
		await _all_sad()
		return
	_catch.hide()
	_beast.turn_to(-1.0)
	glide(_beast, "position:x", PEN.x + 6.0, 0.2)
	await wait(0.26)
	_beast.croc.mood = Crocodile.Mood.HUNGRY
	await _beast.snap_at(self)
	_rattle()
	_beast.croc.head_move = Vector2.ZERO
	_beast.croc.jaw = 0.0
	await _relax()


func _drain_tank(id: String, seconds: float) -> void:
	create_tween().tween_property((get_node("%" + id) as CanvasItem).material, "shader_parameter/level", 0.0, seconds).set_delay(0.08)


## Out of the furnace into the gap, where the trap holds it.
func _pour_the_lava() -> void:
	pin("lava").pull(420.0, 0.26)
	_startle_both()
	var fall: Stream = %LavaFall
	fall.reach(TROUGH - fall.position.y)
	fall.pour(1.3, 0.42)
	_drain_tank("LavaTank", 1.3)
	_trough.move(1212.0, 1.1, 0.45)
	glide(%ChannelGlow, "position:y", 1210.0, 0.7, 0.2)
	await wait(0.45)
	knock(4.0)
	for i in 4:
		cue([[i * 0.2, func() -> void: Fx.sparks(_front, Vector2(GAP, 1214), Vector2(30, 4), 12, 0.1, 0.7)]])
	await wait(1.35)
	await _relax()


## Through the empty furnace and down on the lava. It hardens at road height.
func _cool_the_gap() -> void:
	pin("water").pull(420.0, 0.26)
	_startle_both()
	var fall: Stream = %WaterFall
	fall.reach(1214.0 - fall.position.y)
	fall.pour(1.3, 0.46)
	_drain_tank("WaterTank", 1.3)
	await wait(0.48)
	knock(4.0)
	Fx.steam(_steam, Vector2(GAP, 1200), Vector2(50, 8), 20, 1.3, Color.WHITE, 0.95, 1.1)
	Fx.steam(_steam, Vector2(GAP, 1206), Vector2(56, 6), 8, 2.2, Color(0.80, 0.88, 0.95), 0.6, 0.7)
	_harden(%Crust)
	glide(%ChannelGlow, "modulate", Color(0.05, 0.015, 0.005), 1.3, 0.4)
	_trough.drain(0.4, 1.4)
	await wait(1.5)
	await _relax()


func _harden(crust: Sprite2D) -> void:
	var rock: ShaderMaterial = crust.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	crust.show()
	glide(rock, "shader_parameter/cool", 1.0, 1.2, 0.1)
	glide(rock, "shader_parameter/glow", 0.28, 1.4, 0.9)
	create_tween().tween_property(rock, "shader_parameter/glow", 0.05, 5.0).set_delay(2.4)


## Water first. The furnace turns to stone where it stands.
func _plug_the_furnace() -> void:
	pin("water").pull(420.0, 0.26)
	_startle_both()
	var fall: Stream = %WaterFall
	fall.reach(536.0 - fall.position.y)
	fall.pour(1.1, 0.14)
	_drain_tank("WaterTank", 1.1)
	await wait(0.18)
	knock(4.0)
	Fx.steam(_front, Vector2(587, 530), Vector2(56, 8), 22, 1.2, Color.WHITE, 0.9, 0.9)
	_harden(%Plug)
	glide(%ChannelGlow, "modulate", Color.BLACK, 1.4, 0.3)
	await wait(1.7)
	_both(Miner.Mood.SHOUT)
	create_tween().tween_property(pin("lava"), "rotation", pin("lava").rotation + 0.01, 0.05)
	create_tween().tween_property(pin("lava"), "rotation", pin("lava").rotation, 0.08).set_delay(0.05)
	await wait(0.5)
	await _all_sad()


## Along the road, past the bars. He gets a scare and nothing more.
func _walk_past(who: Miner, to: float) -> void:
	who.walk_to(to)
	var tried := false
	while who.is_walking():
		await wait(0.08)
		if who.position.x > 296.0 and not tried and pin("cage").pulled:
			tried = true
			who.feel(Miner.Mood.ALARM)
			_beast.snap_at(self)
			_rattle()
		if tried and who.position.x > 440.0:
			who.feel(Miner.Mood.CALM)
	_beast.croc.head_move = Vector2.ZERO


func _send_the_scout() -> void:
	await _set_off("scout")
	await _walk_past(_scout, SCOUT_SEAT)
	_scout.jolt(0.8)
	knock(2.0)
	Fx.sparks(_front, Vector2(SCOUT_SEAT, ROAD), Vector2(24, 2), 8, 0.05, 0.4)
	_riders.append(_scout)
	await _relax()


func _meet_the_beast(fed: bool) -> void:
	await _set_off("scout")
	if fed:
		_scout.walk_to(236.0)
		await wait(0.3)
		_beast.startle()
		await wait(0.2)
		_beast.turn_to(-1.0)
		await wait(0.18)
		_scout.feel(Miner.Mood.ALARM)
		_beast.reparent(%Road, false)
		await _beast.go_to(self, Vector2(366, 1212), 0.35, 0.3)
	else:
		await _walk(_scout, 226.0)
	if _scout.is_walking():
		await _scout.arrived
	_startle(0.1, _partner)
	await _beast.gobble(self, _scout, $Heroes, 214.0)
	pin("cage" if fed else "bait").beckon()
	_partner.feel(Miner.Mood.SAD)
	await wait(0.8)


func _stop_at_the_gap(hot: bool) -> void:
	await _set_off("scout")
	await _walk_past(_scout, 500.0)
	if hot:
		_throw(_scout, Vector2(552, ROAD + 8.0), 0.26, 26.0)
		await wait(0.27)
		await _scorch(Vector2(552, ROAD + 6.0), Vector2(466, ROAD))
		pin("water").beckon()
	else:
		_scout.feel(Miner.Mood.ALARM)
		glide(_scout, "rotation", 0.16, 0.24)
		await wait(0.3)
		_scout.feel(Miner.Mood.SHOUT)
		_throw(_scout, Vector2(574, TROUGH), 0.34, 16.0, 0.0)
		await wait(0.34)
		glide(_scout, "rotation", 0.0, 0.1)
		knock(6.0)
		Fx.dust(_front, Vector2(574, TROUGH), 8, 0.5)
		_open_the_trap()
		_scout.wear_helmet(false)
		_toss_helmet(_scout.position + Vector2(-4, -100), 476.0, 60.0)
		_throw(_scout, Vector2(574, LAKE + 170.0), 0.5, 0.0, 0.3, 0.1)
		cue([[0.40, _splash.bind(Vector2(574, LAKE), 1.6)], [0.42, _scout.hide]])
		await wait(1.3)
		pin("lava").beckon()
	await _all_sad(0.8)


func _open_the_trap() -> void:
	glide(%Trap, "rotation", 1.1, 0.3, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(%Trap, "position:y", 1300.0, 0.3)


func _catch_the_key() -> void:
	pin("key").pull(300.0, 0.26)
	_startle_both()
	# Into the funnel, out below, and straight into his pack.
	_throw(_key, Vector2(820, 770), 0.24, 0.0, 0.8, 0.14)
	glide(_key, "scale", Vector2.ONE * 0.26, 0.2, 0.18)
	cue([[0.40, func() -> void: knock(2.0); Fx.sparks(_front, Vector2(820, 756), Vector2(16, 3), 8, 0.05, 0.4)]])
	await wait(0.46)
	_throw(_key, _scout.position + KEY_HAND + Vector2(-26, -20), 0.34, 0.0, 1.4)
	glide(_key, "scale", Vector2.ONE * 0.38, 0.2)
	await wait(0.36)
	_scout.hop(1, 24.0)
	_take_key(_scout)
	_scout.feel(Miner.Mood.HAPPY)
	await wait(0.6)
	_scout.feel(Miner.Mood.CALM)


## Nobody on the plate. The key rings on it and is gone.
func _lose_the_key() -> void:
	pin("key").pull(300.0, 0.26)
	_startle_both()
	_key_glow.hide()
	_throw(_key, Vector2(820, ROAD - 12.0), 0.62, 0.0, 3.0, 0.14)
	glide(_key, "scale", Vector2.ONE * 0.38, 0.4, 0.14)
	await wait(0.78)
	Fx.sparks(_front, Vector2(820, ROAD), Vector2(10, 2), 12, 0.05, 0.6)
	_throw(_key, Vector2(690, LAKE), 0.7, 70.0, -6.0)
	glide(_key, "modulate:a", 0.0, 0.1, 0.6)
	await wait(0.7)
	_splash(Vector2(690, LAKE), 0.8)
	_both(Miner.Mood.SHOUT)
	await wait(0.4)
	pin("scout").beckon()
	await _all_sad()


## She takes the other plate, and its weight folds the chute away.
func _send_the_partner() -> void:
	await _set_off("partner", _partner)
	await _walk_past(_partner, PARTNER_SEAT)
	_partner.jolt(0.8)
	_riders.append(_partner)
	glide(%Step, "position:y", -11.0, 0.12)
	glide(%Step, "region_rect", Rect2(26, 0, 144, 30), 0.12)
	knock(2.0)
	await wait(0.12)
	create_tween().tween_property(_chute, "rotation", 1.52, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.sparks(_front, Vector2(862, 756), Vector2(5, 5), 10, 0.05, 0.5)
	await wait(0.5)


func _miss_the_key() -> void:
	_scout.feel(Miner.Mood.ALARM)
	_scout.look_back(false)
	create_tween().tween_property(pin("key"), "rotation", pin("key").rotation + 0.012, 0.05)
	create_tween().tween_property(pin("key"), "rotation", pin("key").rotation, 0.10).set_delay(0.05)
	await wait(0.5)
	_partner.feel(Miner.Mood.SHOUT)
	await wait(0.5)
	await _all_sad()


## The scout's gate is shut and he fills the bay. She runs into his pack.
func _bump_into_him() -> void:
	await _set_off("partner", _partner)
	await _walk(_partner, 136.0)
	_partner.feel(Miner.Mood.ALARM)
	_partner.jolt(1.2)
	_scout.jolt(1.4)
	_scout.feel(Miner.Mood.ALARM)
	_scout.look_back(true)
	Fx.dust(_front, Vector2(166, ROAD), 5, 0.35)
	await wait(0.6)
	_scout.look_back(false)
	pin("scout").beckon()
	await _all_sad()


## Weight on one side only, or none at all.
func _tip_the_winch() -> void:
	pin("winch").pull(300.0, 0.24)
	_startle_both()
	await wait(0.2)
	var scout_up := _scout in _riders
	glide(self, "_car", ROAD - 170.0, 0.7, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	glide(_winch, "rotation", 0.30 if scout_up else -0.22, 0.6, 0.15)
	await wait(0.75)
	knock(8.0)
	Fx.sparks(_front, Vector2(703, 380), Vector2(8, 10), 20, 0.08, 0.8)
	glide(%ChainLeft, "modulate:a", 0.0, 0.15)
	_both(Miner.Mood.SHOUT)
	if scout_up:
		_riders.erase(_scout)
		_ways.erase(_scout)
		_scout.wear_helmet(false)
		_toss_helmet(_scout.position + Vector2(0, -110), 660.0, 80.0)
		_throw(_scout, Vector2(668, ROAD), 0.55, 40.0, 0.0)
	await wait(0.56)
	glide(self, "_car", ROAD + 6.0, 0.35, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.36)
	knock(9.0)
	_scout.jolt(1.6 if scout_up else 0.4)
	Fx.dust(_front, Vector2(MIDDLE, ROAD), 14, 0.7)
	await wait(0.6)
	pin("partner" if scout_up else "scout").beckon()
	await _all_sad()


## Up through the shaft. The cave goes dark behind them, and two lamps rise into
## the morning.
func _into_the_dawn() -> void:
	pin("winch").pull(300.0, 0.24)
	_both(Miner.Mood.CALM)
	await wait(0.25)
	for light: Sprite2D in _lanterns.get_children():
		glide(light, "modulate", Color(0.10, 0.05, 0.02), 2.6, 0.5)
	for node: CanvasItem in [$Scenery, $Lair, $Gap, $Road, _crusher]:
		glide(node, "modulate", Color(0.50, 0.52, 0.66), 2.6, 0.5)
	create_tween().tween_property(%Dawn, "modulate", Color(0.95, 0.58, 0.28), 2.8).set_delay(0.3)
	create_tween().tween_property(%Dawn, "scale", Vector2.ONE * 5.2, 2.8).set_delay(0.3)
	create_tween().tween_property(self, "_car", TOP, 2.7).set_trans(Tween.TRANS_SINE)
	await wait(2.75)
	knock(3.0)
	for who in _riders:
		who.jolt(0.8)
	ledge_y = TOP
	_both(Miner.Mood.RELIEF)
	await wait(0.6)
	await _unlock_for(_scout)
	var pair: Array[Miner] = [_scout, _partner]
	await _celebrate(pair)


func _unlock_for(who: Miner) -> void:
	who.look_back(true)
	await _unlock_chest()
	who.look_back(false)


## The prop under the gap is out. Nothing that lies there stays.
func _drop_the_support() -> void:
	pin("bridge").pull(240.0, 0.22)
	_startle_both()
	await wait(0.16)
	_open_the_trap()
	knock(5.0)
	if %Crust.visible:
		glide(%Crust, "position:y", 1420.0, 0.42, 0.04, Tween.TRANS_QUAD, Tween.EASE_IN)
		glide(%Crust, "rotation", 0.12, 0.4)
		glide(%Crust, "modulate:a", 0.0, 0.1, 0.36)
	elif not _trough.is_empty():
		_trough.drain(0.4)
		glide(%ChannelGlow, "modulate", Color.BLACK, 0.8)
		var fall: Stream = %LavaFall
		fall.position.y = 1262.0
		fall.reach(178.0)
		fall.pour(0.5, 0.2)
		Fx.steam(_front, Vector2(GAP, LAKE), Vector2(50, 6), 18, 0.7, Color.WHITE, 0.9, 1.0)
	if _scout in _riders:
		_scout.look_back(true)
	await wait(0.42)
	_splash(Vector2(GAP, LAKE), 1.7)
	_both(Miner.Mood.SHOUT)
	await wait(0.7)
	await _all_sad()


## The red pipe points at the winch, and the lake stands behind it.
func _flood_the_winch() -> void:
	pin("spill").pull(300.0, 0.24)
	_startle_both()
	await wait(0.16)
	var jet: Stream = %Jet
	jet.reach(118.0)
	jet.pour(1.6, 0.16)
	knock(8.0)
	for i in 8:
		cue([[0.1 + i * 0.18, func() -> void: Fx.spray(_front, Vector2(MIDDLE, 1120), Vector2(46, 6), 22, 0.8)]])
	glide(self, "_car", ROAD - 90.0, 0.25, 0.05, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(_winch, "rotation", -0.34, 0.3, 0.05)
	glide(%ChainRight, "modulate:a", 0.0, 0.15, 0.2)
	if not _riders.is_empty():
		await wait(0.24)
		for who in _riders.duplicate():
			_riders.erase(who)
			_ways.erase(who)
			who.feel(Miner.Mood.SHOUT)
			_throw(who, Vector2(668.0 if who == _scout else 470.0, ROAD), 0.6, 90.0, 0.0)
	await wait(1.6)
	glide(self, "_car", ROAD + 8.0, 0.3, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.32)
	knock(7.0)
	Fx.spray(_front, Vector2(MIDDLE, ROAD), Vector2(70, 4), 30, 0.6)
	_both(Miner.Mood.SHOUT)
	await wait(0.5)
	await _all_sad()
