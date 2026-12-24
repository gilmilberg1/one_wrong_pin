class_name StageBoard
extends CaveBoard
## What boards 16 and 110 to 120 share: lanterns that flicker, ways that climb and
## fall, a key that somebody can carry, and a chest that it opens.

const KEY_HAND := Vector2(26.0, -58.0)

## Way under the boots of each walker as points from left to right. Whoever has
## one keeps his feet on it while he walks.
var _ways := {}
var _has_key := false

@onready var _lanterns: Node2D = get_node_or_null("Light/Lanterns")
@onready var _key: Sprite2D = get_node_or_null("%Key")
@onready var _key_glow: Sprite2D = get_node_or_null("%KeyGlow")
@onready var _shut: Sprite2D = get_node_or_null("%ChestShut")
@onready var _open: Sprite2D = %Chest


func _ready() -> void:
	super()
	if _shut != null:
		_rays_gain = 0.0
	# Shared scene materials must not leak from one try into the next.
	for id: String in ["Lava", "Crust", "Water"]:
		var item: CanvasItem = get_node_or_null("%" + id)
		if item != null:
			item.material = item.material.duplicate()


func _process(delta: float) -> void:
	super(delta)
	if _lanterns != null:
		for i in _lanterns.get_child_count():
			var t := _clock * (5.3 + i) + i * 2.1
			(_lanterns.get_child(i) as Sprite2D).self_modulate = Color.WHITE * (0.90 + 0.07 * sin(t) * sin(t * 0.37 + i) + 0.04 * sin(t * 2.3))
	for who: Miner in _ways:
		if who.is_walking():
			who.position.y = _height(_ways[who], who.position.x)
	if _key_glow != null and _key.visible:
		_key_glow.position = _key.position - _key_glow.texture.get_size() * _key_glow.scale * 0.5
		_key_glow.modulate = Color(0.46, 0.30, 0.10) * (0.85 + 0.15 * sin(_clock * 3.0))


## The shadow stays under whoever stands on something, at any height.
func _accompany(who: Miner, glow: Sprite2D, shadow: Sprite2D, lamp: float) -> void:
	super(who, glow, shadow, lamp)
	if _ways.has(who):
		shadow.position.y = who.position.y - 10.0 * who.size / Miner.SIZE


## A floor of one height for someone to walk on.
func _stand(who: Miner, y: float) -> void:
	_ways[who] = PackedVector2Array([Vector2(-200, y), Vector2(1141, y)])


## A chain that runs up from something that moves ends at its wheel.
func _reel(rope: Sprite2D, top: float) -> void:
	var from := (rope.get_parent() as Node2D).position.y + rope.position.y
	rope.region_rect.size.y = maxf((from - top) / absf(rope.scale.y), 0.0)


static func _height(way: PackedVector2Array, x: float) -> float:
	for i in range(1, way.size()):
		if x <= way[i].x:
			return lerpf(way[i - 1].y, way[i].y, clampf(inverse_lerp(way[i - 1].x, way[i].x, x), 0.0, 1.0))
	return way[way.size() - 1].y


## He leaves his spot with a hop once the gate is up.
func _set_off(id := "gate", who := _miner) -> void:
	_lift_gate(0.28, id)
	await wait(0.18)
	who.feel(Miner.Mood.CALM)
	who.hop(1, 30.0)
	await wait(0.42)


## The key is his and swings at his chest from now on.
func _take_key(who := _miner) -> void:
	_has_key = true
	_key.reparent(who)
	_key.position = KEY_HAND / who.scale
	_key.rotation = 0.5
	_key_glow.hide()
	Fx.sparks(_front, who.position + KEY_HAND, Vector2(10, 10), 9, 0.08, 0.5)


## The key finds the blue lock and the lid springs up.
func _unlock_chest() -> void:
	_key.reparent(_front)
	_has_key = false
	var lock := _shut.position + Vector2(105.0, 140.0) * _shut.scale
	glide(_key, "rotation", -0.35, 0.34)
	glide(_key, "position", lock + Vector2(3, -18), 0.36)
	glide(_key, "scale", Vector2.ONE * 0.34, 0.36)
	await wait(0.38)
	glide(_key, "rotation", 0.75, 0.20, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	Fx.sparks(_front, lock, Vector2(5, 5), 9, 0.08, 0.5)
	await wait(0.24)
	_key.hide()
	_shut.hide()
	_open.show()
	var feet := _open.position + Vector2(0.0, 221.0 * _open.scale.y)
	var full := _open.scale
	create_tween().tween_method(func(t: float) -> void:
		_open.scale = full * Vector2(1.0 + (1.0 - t) * 0.05, t)
		_open.position.y = feet.y - 221.0 * _open.scale.y, 0.80, 1.0, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.dust(_front, coins_at, 6, 0.4)
	glide(self, "_rays_gain", 1.0, 0.25)
	await wait(0.1)


## A locked chest gives nothing but a rattle.
func _rattle_chest() -> void:
	for i in 3:
		create_tween().tween_property(_shut, "rotation", 0.028 if i % 2 else -0.022, 0.05)
		_miner.jolt(0.35)
		await wait(0.10)
	create_tween().tween_property(_shut, "rotation", 0.0, 0.06)


## The end of a try: he hangs his head and there is time to see why.
func _give_up(seconds := 0.75, who := _miner) -> void:
	who.feel(Miner.Mood.SAD)
	who.jolt(0.8)
	await wait(seconds)


## A hot channel in the floor turns to stone under water. It uses the nodes
## Lava, Crust, Embers and ChannelGlow, as in level 2.
func _cool_the_channel(at: Vector2, seconds := 1.4) -> void:
	var rock: ShaderMaterial = %Crust.material
	rock.set_shader_parameter("cool", 0.0)
	rock.set_shader_parameter("glow", 1.0)
	%Crust.show()
	%Embers.emitting = false
	knock(4.0)
	Fx.steam(_steam, at + Vector2(0, -8), Vector2(62, 8), 22, 1.3, Color.WHITE, 1.0, 1.1)
	Fx.steam(_steam, at, Vector2(70, 6), 8, 2.2, Color(0.80, 0.88, 0.95), 0.65, 0.7)
	glide(rock, "shader_parameter/cool", 1.0, seconds, 0.1)
	glide(rock, "shader_parameter/glow", 0.28, 1.4, 0.9)
	create_tween().tween_property(rock, "shader_parameter/glow", 0.04, 5.0).set_delay(2.4)
	glide(%ChannelGlow, "modulate", Color(0.05, 0.015, 0.005), 1.3, 0.3)
	cue([[seconds + 0.2, %Lava.hide]])


## One step on the glow, and he is back in the air with smoking soles.
func _scorch(at: Vector2, back_to: Vector2, who := _miner) -> void:
	knock(4.0)
	Fx.sparks(_front, at, Vector2(24, 5), 22, 0.12, 0.8)
	Fx.steam(_front, at, Vector2(28, 5), 9, 0.12, Color(0.24, 0.20, 0.19), 0.6, 0.7)
	who.feel(Miner.Mood.SHOUT)
	who.boot_soot = 1.0
	glide(who, "heat", 0.9, 0.08)
	var smoke := Fx.steam(_front, Vector2.ZERO, Vector2(22, 4), 12, 30.0, Color(0.46, 0.43, 0.42), 0.36, 0.45)
	smoke.lifetime = 1.3
	smoke.reparent(who, false)
	smoke.scale = Vector2.ONE / who.size
	smoke.position = Vector2(0, -14)
	_throw(who, back_to, 0.52, 110.0)
	await wait(0.52)
	glide(who, "heat", 0.25, 0.4)
	Fx.dust(_front, back_to, 7, 0.42)
	who.hop(4, 24.0)
	await wait(1.1)
	who.feel(Miner.Mood.SAD)
	who.jolt(0.8)
	await wait(0.5)


## Two at the treasure: a look at each other, then the coins.
func _celebrate(pair: Array[Miner]) -> void:
	for who in pair:
		who.feel(Miner.Mood.CALM)
	await wait(0.45)
	Fx.coins(_front, coins_at, 26)
	glide(self, "_rays_gain", 1.9, 0.25)
	create_tween().tween_property(self, "_rays_gain", 1.25, 1.2).set_delay(0.5)
	for i in pair.size():
		pair[i].feel(Miner.Mood.HAPPY)
		cue([[i * 0.13, pair[i].hop.bind(3, 56.0)]])
	await wait(0.7)


## Walk and wait for the arrival, also when he is already there.
func _walk(who: Miner, x: float) -> void:
	if is_equal_approx(who.position.x, x):
		return
	who.walk_to(x)
	await who.arrived


func _startle(delay := 0.05, who := _miner) -> void:
	cue([[delay, func() -> void: who.feel(Miner.Mood.ALARM); who.jolt(0.4)]])
