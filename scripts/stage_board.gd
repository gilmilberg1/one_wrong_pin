class_name StageBoard
extends CaveBoard
## What boards 110 to 115 share: lanterns that flicker, ways that climb and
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


static func _height(way: PackedVector2Array, x: float) -> float:
	for i in range(1, way.size()):
		if x <= way[i].x:
			return lerpf(way[i - 1].y, way[i].y, clampf(inverse_lerp(way[i - 1].x, way[i].x, x), 0.0, 1.0))
	return way[way.size() - 1].y


## He leaves his spot with a hop once the gate is up.
func _set_off() -> void:
	_lift_gate()
	await wait(0.18)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 30.0)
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


func _startle(delay := 0.05, who := _miner) -> void:
	cue([[delay, func() -> void: who.feel(Miner.Mood.ALARM); who.jolt(0.4)]])
