class_name Crocodile
extends Node2D
## The crocodile: a skinned body with the mouth lining, a rigid upper head and
## a separate eye. The node sits on the ground under its chest.

enum Mood { HUNGRY, STARTLED, FULL, SMUG }

const LOWER := preload("res://art/level_13/crocodile_lower.png")
const UPPER := preload("res://art/level_13/crocodile_upper.png")
## Texture point on the ground at the node position.
const GROUND := Vector2(200.0, 226.0)
const HINGE := Vector2(204.0, 116.0)
const NECK := Vector2(300.0, 168.0)
const PAW_NEAR := Vector2(322.0, 160.0)
const PAW_FAR := Vector2(110.0, 196.0)
const EYE := Vector2(197.0, 71.5)
## Turn of the upper head that brings the teeth together.
const SHUT := -0.67

var mood := Mood.HUNGRY
## 0 wide open as painted, 1 shut, below 0 opens wider.
var jaw := 0.0
var head_move := Vector2.ZERO
var head_turn := 0.0
## Scramble of the paws while it runs, 0 to 1.
var scramble := 0.0
var bulge := 0.0
var heat := 0.0
var shadow := 0.0

var _time := 0.0
var _jaw_now := 0.0
var _wide := 0.0
var _blink := 0.0
var _blink_in := 2.2
var _snap_in := 2.8
var _snap := 0.0
var _gaze := Vector2(-5.0, 0.0)
var _lower := SkinnedSprite.new()
var _upper := SkinnedSprite.new()
var _eye := CartoonEye.new()
var _drool: Line2D
var _drool_t := 0.0


func _ready() -> void:
	_lower.build(LOWER, 36, 20, GROUND, _lower_weight)
	add_child(_lower)
	_drool = Line2D.new()
	_drool.width = 2.8
	_drool.antialiased = true
	_drool.default_color = Color(0.86, 0.95, 1.0, 0.55)
	_drool.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_drool.end_cap_mode = Line2D.LINE_CAP_ROUND
	_drool.width_curve = _drop_curve()
	add_child(_drool)
	_upper.build(UPPER, 30, 16, GROUND, _upper_weight)
	add_child(_upper)
	_eye.setup(Vector2(15.6, 10.6), {
		"iris_radius": 6.0, "pupil_radius": 3.3, "outline": 1.6, "lid_color": Color(0.27, 0.35, 0.10),
		"line_color": Color(0.05, 0.07, 0.03),
	})
	add_child(_eye)


## Upper head turns as one piece, its back fades into the neck.
func _upper_weight(p: Vector2) -> Color:
	var turn := 1.0 - smoothstep(176.0, 258.0, p.x)
	return Color(turn, _head_part(p), 0.0, 0.0)


## The mouth lining follows both jaws: 0 along the lower gum, 1 at the palate.
func _lower_weight(p: Vector2) -> Color:
	var turn := 0.0
	if p.x < HINGE.x and p.y < 172.0:
		var from := HINGE - p
		var angle := atan2(from.y, from.x)
		turn = clampf(inverse_lerp(-0.16, 0.42, angle), 0.0, 1.0)
		turn *= 1.0 - smoothstep(172.0, 204.0, p.x)
	var near := smoothstep(176.0, 214.0, p.y) * smoothstep(246.0, 262.0, p.x) * (1.0 - smoothstep(330.0, 356.0, p.x))
	var far := smoothstep(188.0, 200.0, p.y) * (1.0 - smoothstep(76.0, 112.0, p.x))
	return Color(turn, _head_part(p) * (1.0 - near) * (1.0 - 0.12 * far), near, far)


## How much a point belongs to the head and neck that can lunge forward.
func _head_part(p: Vector2) -> float:
	var belly := smoothstep(186.0, 226.0, p.y) * smoothstep(96.0, 190.0, p.x)
	return (1.0 - smoothstep(214.0, 345.0, p.x)) * (1.0 - 0.55 * belly)


func _process(delta: float) -> void:
	_time += delta
	_blink_in -= delta
	if _blink_in < 0.0:
		_blink_in = 2.0 + fmod(_time * 5.7, 2.6)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta * 6.0)
	# While it waits it snaps its jaws now and then.
	if mood == Mood.HUNGRY:
		_snap_in -= delta
		if _snap_in < 0.0:
			_snap_in = 3.4 + fmod(_time * 3.3, 2.0)
			_snap = 1.0
	_snap = move_toward(_snap, 0.0, delta * 2.4)
	var bite := sin(minf(_snap * 1.0, 1.0) * PI)
	bite = bite * bite * 0.62
	_jaw_now = lerpf(_jaw_now, jaw, 1.0 - exp(-delta * 34.0))
	_wide = lerpf(_wide, 1.0 if mood == Mood.STARTLED else 0.0, 1.0 - exp(-delta * 18.0))
	_pose(maxf(bite, _jaw_now) if mood == Mood.HUNGRY and jaw >= 0.0 else _jaw_now)


func _pose(closed: float) -> void:
	var breath := sin(_time * 2.2)
	var turn := closed * SHUT + (sin(_time * 1.7) * 0.022 if mood == Mood.HUNGRY else 0.0)
	var nod := head_turn + breath * 0.006
	var move := head_move + Vector2(0.0, breath * 1.4)
	var run := _time * 34.0
	for part: SkinnedSprite in [_lower, _upper]:
		part.pose(0, HINGE - GROUND, turn, Vector2(closed * 5.0, closed * 4.0))
		part.pose(1, NECK - GROUND, nod, move)
		part.skin.set_shader_parameter("light", Vector3(0.75, 0.24, 0.04) * heat)
		part.skin.set_shader_parameter("tint", Color(1.0 - shadow, 1.0 - shadow, 1.0 - shadow * 0.9))
	_lower.pose(2, PAW_NEAR - GROUND, sin(run) * 0.42 * scramble, Vector2(cos(run) * 13.0, minf(0.0, sin(run)) * 15.0) * scramble)
	_lower.pose(3, PAW_FAR - GROUND, sin(run + 2.4) * 0.34 * scramble, Vector2(cos(run + 2.4) * 13.0, minf(0.0, sin(run + 2.4)) * 13.0) * scramble)
	scale = Vector2(1.0 + bulge * 0.05, 1.0 + breath * 0.006 + bulge * 0.03)
	_place_eye(turn, nod, move)
	_place_drool(closed, turn, nod, move)


## The same bend the vertex shader applies, for things pinned to the upper head.
func _carry(p: Vector2, weight: Color, turn: float, nod: float, move: Vector2, closed: float) -> Vector2:
	var hinge := HINGE - GROUND
	var q := hinge + (p - GROUND - hinge).rotated(turn * weight.r) + Vector2(closed * 5.0, closed * 4.0) * weight.r
	var neck := NECK - GROUND
	return neck + (q - neck).rotated(nod * weight.g) + move * weight.g


func _place_eye(turn: float, nod: float, move: Vector2) -> void:
	var weight := _upper_weight(EYE)
	_eye.position = _carry(EYE, weight, turn, nod, move, turn / SHUT)
	_eye.rotation = turn * weight.r + nod * weight.g
	var lid := 0.10
	var slope := 0.0
	var bend := 0.0
	var gaze := Vector2(-5.5 + sin(_time * 0.7) * 1.2, 0.0)
	match mood:
		Mood.HUNGRY:
			slope = 0.30
			lid = 0.46
		Mood.STARTLED:
			gaze = Vector2(-2.0, -4.0)
			lid = 0.0
		Mood.FULL:
			lid = 1.0
			bend = 1.2
		Mood.SMUG:
			lid = 0.62
			slope = 0.12
			gaze = Vector2(-7.0, -1.0)
	_gaze = _gaze.lerp(gaze, 0.25)
	_eye.put("pupil", _gaze)
	_eye.put("lid", clampf(maxf(lid, _blink), 0.0, 1.0) if mood != Mood.STARTLED else 0.0)
	_eye.put("lid_slope", -slope)
	_eye.put("bend", bend)
	_eye.put("pupil_radius", lerpf(3.3, 2.4, _wide))
	_eye.put("iris_radius", lerpf(6.0, 4.6, _wide))
	_eye.put("shade", 1.0 - shadow)
	_eye.swell(1.0 + _wide * 0.34)


func _place_drool(closed: float, turn: float, nod: float, move: Vector2) -> void:
	_drool.visible = mood == Mood.HUNGRY and closed < 0.35
	if not _drool.visible:
		return
	_drool_t = fposmod(_time * 0.36, 1.0)
	var from := _carry(Vector2(54.0, 57.0), Color(1.0, 1.0, 0.0), turn, nod, move, closed)
	var reach := 24.0 + 66.0 * smoothstep(0.0, 0.8, _drool_t)
	var fade := 1.0 - smoothstep(0.82, 1.0, _drool_t)
	_drool.points = PackedVector2Array([from, from + Vector2(sin(_time * 2.0) * 1.5, reach * 0.5), from + Vector2(sin(_time * 2.0 - 0.6) * 3.0, reach)])
	_drool.modulate.a = fade * (1.0 - closed)


static func _drop_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.6, 0.45))
	curve.add_point(Vector2(0.92, 1.35))
	curve.add_point(Vector2(1.0, 1.0))
	curve.max_value = 2.0
	return curve
