class_name Fox
extends Node2D
## The small fox from the raft, and the larger ones of its family. A puppet of
## painted parts like the miner. The node sits on the ground between its paws.
## It is never hurt: when a way closes it turns round and trots home.

enum Pose { SIT, STAND, RIDE }

const ART := "res://art/fox/"
## Board size of one painted pixel. A cub is about as high as the miner's knee.
const CUB := 0.43
const ADULT := 0.66
## Where the paws stand in the pictures, measured from the picture of the body.
const SIT_FEET := Vector2(74.0, 161.0)
const STAND_FEET := Vector2(98.0, 142.0)
const HEAD_NECK := Vector2(46.0, 100.0)
const TAIL_ROOT := Vector2(166.0, 34.0)
const LEG_HIP := Vector2(24.0, 14.0)
const LEGS := [[142.0, 0.0, 0.72], [52.0, PI, 0.72], [130.0, PI, 1.0], [40.0, 0.0, 1.0]]

@export var size := CUB:
	set(value):
		size = value
		scale = Vector2.ONE * size

## 1 faces right, -1 faces left.
var facing := 1.0
var pose := Pose.SIT
## 0 is calm, 1 wags for joy.
var joy := 0.0
## 0 is calm, 1 trembles with flat ears down.
var fear := 0.0
## Turn of the head, positive looks down.
var nod := 0.0
## Board point the eyes and nose turn to, or INF.
var attention := Vector2.INF

var _time := 0.0
var _walk := 0.0
var _phase := 0.0
var _last := Vector2.ZERO
var _blink_in := 1.1
var _bend := 0.0
var _figure := Node2D.new()
var _tail := Node2D.new()
var _head := Node2D.new()
var _sit: Sprite2D
var _torso: Sprite2D
var _lid: Sprite2D
var _legs: Array[Node2D] = []

static var _look: ShaderMaterial


func _init(times := CUB) -> void:
	size = times


func _ready() -> void:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://shaders/smooth_art.gdshader")
	add_child(_figure)
	_figure.add_child(_tail)
	_part(_tail, "tail", TAIL_ROOT)
	for i in LEGS.size():
		var leg := Node2D.new()
		_part(leg, "leg", LEG_HIP).modulate = Color.WHITE * Color(LEGS[i][2], LEGS[i][2], LEGS[i][2])
		_legs.append(leg)
		if i < 2:
			_figure.add_child(leg)
	_torso = _part(_figure, "torso", Vector2.ZERO)
	_sit = _part(_figure, "sit", SIT_FEET)
	for i in [2, 3]:
		_figure.add_child(_legs[i])
	_figure.add_child(_head)
	_part(_head, "head", HEAD_NECK)
	_lid = _part(_head, "lid", HEAD_NECK - Vector2(70.0, 60.0))
	_last = position
	take(pose)


## Sit down, stand up, or look out of the backpack.
func take(next: Pose) -> void:
	pose = next
	_sit.visible = pose == Pose.SIT
	_torso.visible = pose == Pose.STAND
	_tail.visible = pose != Pose.RIDE
	for leg in _legs:
		leg.visible = pose == Pose.STAND


## Trot to a point. It ends sitting when settle is true.
func trot(to: Vector2, seconds: float, settle := true) -> void:
	take(Pose.STAND)
	if absf(to.x - position.x) > 1.0:
		facing = signf(to.x - position.x)
	var tween := create_tween()
	tween.tween_property(self, "position", to, seconds)
	if settle:
		tween.tween_callback(take.bind(Pose.SIT))
	await tween.finished


## Jump along an arc.
func leap(to: Vector2, seconds := 0.42, height := 34.0, settle := true) -> void:
	take(Pose.STAND)
	if absf(to.x - position.x) > 1.0:
		facing = signf(to.x - position.x)
	var from := position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		position = from.lerp(to, t) - Vector2(0.0, CaveBoard._arc(t, height, to.y - from.y))
		_bend = sin(t * PI) * 0.6, 0.0, 1.0, seconds)
	await tween.finished
	_bend = 0.0
	if settle:
		take(Pose.SIT)


func _process(delta: float) -> void:
	_time += delta
	_blink_in -= delta
	if _blink_in < -0.12:
		_blink_in = 1.4 + fmod(_time * 5.7, 2.6)
	_lid.visible = _blink_in < 0.0
	var speed := position.distance_to(_last) / maxf(delta, 0.001) / size
	_last = position
	_walk = lerpf(_walk, clampf(speed / 260.0, 0.0, 1.0) if pose == Pose.STAND else 0.0, 1.0 - exp(-delta * 14.0))
	_phase += minf(speed, 900.0) * delta / 26.0
	_figure.scale = Vector2(facing, 1.0)
	_figure.position = Vector2(sin(_time * 47.0) * 1.2 * fear, 0.0)
	var breath := sin(_time * 2.6)
	var bob := absf(sin(_phase)) * 5.0 * _walk
	var wag := sin(_time * lerpf(1.6, 13.0, joy)) * lerpf(0.10, 0.34, joy)
	var neck := Vector2.ZERO
	match pose:
		Pose.SIT:
			_tail.position = Vector2(30.0, 136.0) - SIT_FEET
			_tail.rotation = 0.10 + wag * 0.7
			neck = Vector2(88.0, 42.0) - SIT_FEET + Vector2(0.0, breath * 0.8)
		Pose.STAND:
			_torso.position = -STAND_FEET + Vector2(0.0, 6.0 - bob)
			_torso.rotation = 0.0
			_tail.position = Vector2(24.0, 50.0) - STAND_FEET + Vector2(0.0, 6.0 - bob)
			_tail.rotation = 0.16 + wag + 0.12 * sin(_phase) * _walk
			neck = Vector2(156.0, 36.0) - STAND_FEET + Vector2(0.0, 6.0 - bob + breath * 0.6)
			for i in _legs.size():
				var step := sin(_phase + LEGS[i][1]) * 0.62 * _walk
				if _bend > 0.0:
					step = (1.0 if LEGS[i][0] > 100.0 else -1.0) * 0.9 * _bend
				_legs[i].position = Vector2(LEGS[i][0], 78.0) - STAND_FEET
				_legs[i].rotation = -step
		Pose.RIDE:
			neck = Vector2(0.0, breath * 1.2)
	_head.position = neck
	var tilt := nod + fear * 0.16 + breath * 0.02 + joy * 0.05 * sin(_time * 6.0)
	if attention != Vector2.INF:
		var way := to_local(attention) - neck
		tilt = clampf(atan2(way.y, absf(way.x)), -0.6, 0.6)
	_head.rotation = lerp_angle(_head.rotation, tilt, 1.0 - exp(-delta * 9.0))


func _part(parent: Node2D, art: String, pivot: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + art + ".png")
	sprite.centered = false
	sprite.position = -pivot
	sprite.material = _look
	parent.add_child(sprite)
	return sprite
