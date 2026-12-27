class_name Giant
extends Node2D
## The giant on the bridge: a skinned body on two stamping feet, a loose head
## with jaw, brows and eyes. The node sits on the ground between his feet.

enum Mood { GRUMPY, STARTLED, HIDING, ROAR, SMUG }

const ART := "res://art/level_15/giant_"
const ACTOR := preload("res://shaders/actor.gdshader")
## Points of the painted parts, in texture pixels.
const GROUND := Vector2(200.0, 487.0)
const NECK := Vector2(218.0, 178.0)
const HIP_L := Vector2(110.0, 365.0)
const HIP_R := Vector2(284.0, 365.0)
const WAIST := Vector2(200.0, 350.0)
const EYE_L := Vector2(212.0, 95.0)
const EYE_R := Vector2(281.0, 96.0)
const LID := Color(0.47, 0.40, 0.49)

## Brows down, lid, gaze, jaw and tremble of each mood.
const POSES := {
	Mood.GRUMPY: {"brow": 0.0, "lid": 0.50, "gaze": Vector2(-5.0, 1.0), "jaw": 0.0, "shake": 0.0, "wide": 0.0},
	Mood.STARTLED: {"brow": -13.0, "lid": 0.0, "gaze": Vector2(0.0, -4.0), "jaw": 0.85, "shake": 1.5, "wide": 1.0},
	Mood.HIDING: {"brow": -9.0, "lid": 0.12, "gaze": Vector2(-3.0, 2.0), "jaw": 0.15, "shake": 0.9, "wide": 0.5},
	Mood.ROAR: {"brow": 5.0, "lid": 0.18, "gaze": Vector2(-7.0, 3.0), "jaw": 1.35, "shake": 2.6, "wide": 0.2},
	Mood.SMUG: {"brow": -3.0, "lid": 0.58, "gaze": Vector2(-6.0, 3.0), "jaw": 0.0, "shake": 0.0, "wide": 0.0},
}

var mood := Mood.GRUMPY
## Head pushed down between the shoulders, 0 to 1.
var duck := 0.0
## Head thrust forward, in painted pixels.
var lunge := Vector2.ZERO
## Stamping feet while he hurries, 0 to 1.
var hurry := 0.0
## Darkness of the place he stands in, 0 to 1. His eyes keep shining.
var shadow := 0.0

## Eyes that overrule the mood while this is set.
var stare := Vector2.INF

var _now := {}
var _time := 0.0
var _blink := 0.0
var _blink_in := 3.0
var _squash := 0.0
var _squash_speed := 0.0
var _body := SkinnedSprite.new()
var _head := Node2D.new()
var _run: Sprite2D
var _jaw: Sprite2D
var _brow_l: Sprite2D
var _brow_r: Sprite2D
var _eye_l := CartoonEye.new()
var _eye_r := CartoonEye.new()
var _flat_parts: Array[Sprite2D] = []


func _ready() -> void:
	_body.build(load(ART + "body.png"), 13, 17, GROUND, _weight)
	add_child(_body)
	add_child(_head)
	_part("head")
	_eye_l.setup(Vector2(14.5, 10.5), {"iris_radius": 6.4, "pupil_radius": 3.0, "outline": 1.8, "iris": Color(0.95, 0.72, 0.20), "lid_color": LID, "line_color": Color(0.13, 0.08, 0.14)})
	_eye_l.position = EYE_L - NECK
	_head.add_child(_eye_l)
	_eye_r.setup(Vector2(5.2, 8.0), {"iris_radius": 4.4, "pupil_radius": 2.2, "outline": 1.5, "iris": Color(0.95, 0.72, 0.20), "lid_color": LID, "line_color": Color(0.13, 0.08, 0.14)})
	_eye_r.position = EYE_R - NECK
	_head.add_child(_eye_r)
	_jaw = _part("jaw")
	_brow_l = _part("brow_l")
	_brow_r = _part("brow_r")
	_now = POSES[mood].duplicate()
	_apply()


func feel(next: Mood) -> void:
	mood = next


## A hit from above or a landing.
func jolt(strength: float) -> void:
	_squash_speed += 7.0 * strength


func _part(art: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + art + ".png")
	sprite.centered = false
	sprite.position = -NECK
	var look := ShaderMaterial.new()
	look.shader = ACTOR
	sprite.material = look
	_head.add_child(sprite)
	_flat_parts.append(sprite)
	return sprite


## Left foot, right foot, everything above the belt.
func _weight(p: Vector2) -> Color:
	var low := smoothstep(372.0, 425.0, p.y)
	var side := smoothstep(176.0, 212.0, p.x)
	return Color(low * (1.0 - side), low * side, 1.0 - smoothstep(300.0, 390.0, p.y), 0.0)


func _process(delta: float) -> void:
	_time += delta
	_blink_in -= delta
	if _blink_in < 0.0:
		_blink_in = 2.4 + fmod(_time * 6.1, 2.8)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta * 5.0)
	var target: Dictionary = POSES[mood]
	var ease_in := 1.0 - exp(-delta * 17.0)
	for key: String in target:
		_now[key] = lerp(_now[key], target[key], ease_in)
	var spring := Spring.step(Vector2(_squash, _squash_speed), 330.0, 15.0, delta)
	_squash = spring.x
	_squash_speed = spring.y
	_apply()


func _apply() -> void:
	var breath := sin(_time * 1.9)
	var shake := Vector2(sin(_time * 51.0), cos(_time * 43.0) * 0.6) * float(_now.shake)
	var step := _time * 21.0
	var bob := absf(sin(step)) * 9.0 * hurry
	var press := duck * 26.0 + _squash * 60.0
	var tint := Color(1.0 - shadow * 0.86, 1.0 - shadow * 0.84, 1.0 - shadow * 0.78)
	_body.pose(0, HIP_L - GROUND, sin(step) * 0.10 * hurry, Vector2(0.0, minf(0.0, sin(step)) * 24.0 * hurry))
	_body.pose(1, HIP_R - GROUND, sin(step + PI) * 0.10 * hurry, Vector2(0.0, minf(0.0, sin(step + PI)) * 24.0 * hurry))
	_body.pose(2, WAIST - GROUND, sin(step * 0.5) * 0.035 * hurry + lunge.x * 0.0006, Vector2(lunge.x * 0.12, press * 0.45 - breath * 2.2 - bob) + shake)
	_body.skin.set_shader_parameter("tint", tint)
	_head.position = NECK - GROUND + Vector2(0.0, press - breath * 3.2 - bob) + lunge + shake * 1.5
	_head.rotation = lunge.x * 0.0022 + sin(_time * 0.8) * 0.010 + sin(step * 0.5) * 0.03 * hurry
	for part in _flat_parts:
		part.modulate = tint
	_jaw.position = -NECK + Vector2(0.0, float(_now.jaw) * 17.0)
	_brow_l.position = -NECK + Vector2(0.0, float(_now.brow))
	_brow_r.position = -NECK + Vector2(0.0, float(_now.brow) * 0.8)
	var gaze: Vector2 = _now.gaze + Vector2(sin(_time * 0.6) * 1.2, 0.0)
	for eye: CartoonEye in [_eye_l, _eye_r]:
		var small := eye == _eye_r
		eye.put("pupil", (gaze if stare == Vector2.INF else stare) * (0.45 if small else 1.0))
		eye.put("lid", clampf(maxf(_now.lid, _blink), 0.0, 1.0))
		eye.put("lid_slope", 0.16 * (1.0 - float(_now.wide)))
		eye.put("lid_color", Color(LID * tint, 1.0))
		eye.put("shade", 1.0 - shadow * 0.25)
		eye.swell(1.0 + float(_now.wide) * (0.12 if small else 0.32))
	if _run != null:
		_run.position.y = -bob
		_run.rotation = sin(step * 0.5) * 0.06 * hurry
		_run.modulate = tint
	scale = Vector2((1.0 + _squash * 0.10) * facing, 1.0 - _squash * 0.12) * size


## 1 looks the way he was painted, -1 the other way.
var facing := 1.0
## Away from here. With a painting of him at a run in art/level_15/giant_run.png, feet
## in the middle of its lowest row and as tall as the others, looking the way he was
## painted, that picture takes the place of the body with the folded arms.
var running := false:
	set(on):
		running = on
		if on and _run == null and ResourceLoader.exists(ART + "run.png"):
			_run = Sprite2D.new()
			_run.texture = load(ART + "run.png")
			_run.centered = false
			_run.offset = Vector2(-0.5, -1.0) * _run.texture.get_size()
			add_child(_run)
		if _run != null:
			_run.visible = on
			_body.visible = not on
			_head.visible = not on

## Size on the board. 1 is as painted, smaller stands further back.
var size := 1.0
