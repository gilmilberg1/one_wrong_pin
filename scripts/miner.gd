class_name Miner
extends Node2D
## The bearded miner as a layered puppet. The node sits between his boots.
## Moods change the target pose, and every frame the body eases toward it, so
## moods can follow each other in any order without a visible cut.

signal arrived

enum Mood { SCARED, ALARM, RELIEF, CALM, HAPPY, SAD, SOOTY, SHOUT }

const ACTOR := preload("res://shaders/actor.gdshader")
## Board size of one painted pixel on the crocodile board.
const SIZE := 0.478
## Pose of each mood: crouch and lean of the body, head turn, arms from 0 at the
## chest to 1 overhead, brows, lids, gaze, mouth and how much he trembles.
const POSES := {
	Mood.SCARED: {"drop": 0.0, "lean": 0.0, "head": 0.0, "arms": 0.0, "brow": 0.0, "lid": 0.0, "gaze": Vector2(4, -5), "mouth": "fear", "shake": 0.55, "under": 0.0, "bend": 0.0},
	Mood.ALARM: {"drop": 9.0, "lean": -0.07, "head": -0.05, "arms": 0.16, "brow": -4.0, "lid": -0.1, "gaze": Vector2(5, -5), "mouth": "fear", "shake": 1.6, "under": 0.0, "bend": 0.0},
	Mood.RELIEF: {"drop": 4.0, "lean": 0.03, "head": 0.10, "arms": 0.0, "brow": 1.0, "lid": 0.55, "gaze": Vector2(3, 1), "mouth": "oh", "shake": 0.0, "under": 0.0, "bend": -0.3},
	Mood.CALM: {"drop": -9.0, "lean": 0.03, "head": 0.06, "arms": 0.0, "brow": -1.0, "lid": 0.05, "gaze": Vector2(5, 0), "mouth": "grin", "shake": 0.0, "under": 0.2, "bend": 0.4},
	Mood.HAPPY: {"drop": -14.0, "lean": 0.0, "head": -0.06, "arms": 1.0, "brow": -5.0, "lid": 1.0, "gaze": Vector2(3, -2), "mouth": "grin", "shake": 0.0, "under": 0.0, "bend": 1.5},
	Mood.SAD: {"drop": 16.0, "lean": 0.07, "head": 0.20, "arms": -0.12, "brow": 1.0, "lid": 0.5, "gaze": Vector2(1, 4), "mouth": "sad", "shake": 0.0, "under": 0.0, "bend": -0.5},
	Mood.SOOTY: {"drop": 6.0, "lean": -0.03, "head": 0.0, "arms": -0.10, "brow": -4.0, "lid": 0.0, "gaze": Vector2(0, 0), "mouth": "oh", "shake": 0.25, "under": 0.0, "bend": 0.0},
	Mood.SHOUT: {"drop": -4.0, "lean": -0.13, "head": -0.12, "arms": 0.75, "brow": -6.0, "lid": -0.1, "gaze": Vector2(5, 3), "mouth": "fear", "shake": 2.4, "under": 0.0, "bend": 0.0},
}

## Board size of one painted pixel. Boards with fewer parts show him larger.
@export var size := SIZE
## How fast he walks, in board units per second.
@export var pace := 178.0

## Where the painted parts join, in texture pixels. Someone else with the same
## skeleton brings other pictures and other numbers. See explorer.gd.
var folder := "res://art/shared/miner/"
## Texture point that sits on the ground at the node position.
var feet := Vector2(158.0, 368.0)
var hips := Vector2(150.0, 280.0)
var neck := Vector2(148.0, 178.0)
var shoulder_l := Vector2(98.0, 190.0)
var elbow_l := Vector2(86.0, 240.0)
var shoulder_r := Vector2(246.0, 184.0)
## Where the raised far arm starts.
var raised_at := Vector2(226.0, 192.0)
var boot_l := Vector2(98.0, 330.0)
var boot_r := Vector2(212.0, 328.0)
var stride := 41.0
## How much closer the boots stand while he walks.
var gait := 26.0
## The trousers bend between these rows, and part into two legs between these columns.
var knee_rows := Vector2(276.0, 322.0)
var leg_columns := Vector2(140.0, 172.0)
var eye_l_at := Vector2(160.0, 111.0)
var eye_r_at := Vector2(188.6, 100.4)
var eye_r_turn := 0.35
var eye_l_radius := Vector2(10.6, 10.4)
var eye_r_radius := Vector2(6.6, 6.0)
var eye_l_look := {"pupil_radius": 4.7}
var eye_r_look := {"pupil_radius": 3.2, "outline": 1.0}
var lid_color := Color(0.86, 0.50, 0.36)
var mouths_at := Vector2(166.0, 124.0)
var sweat_at := Vector2(140.0, 122.0)
## The helmet inside its picture, for when it flies off.
var helmet_rect := Rect2(60, 8, 160, 158)
## The lamp above the boots.
var lamp_at := Vector2(172.0, 42.0)

var mood := Mood.SCARED
## 0 is a dark lamp, 1 is lit.
var lamp := 1.0
## Orange light of nearby lava, 0 to 1.
var heat := 0.0
var soot := 0.0
## Soot on the boots alone, 0 to 1.
var boot_soot := 0.0
## 1 looks the way he faces, -1 looks back over his shoulder.
var look := 1.0
## 1 faces right, -1 faces left.
var facing := 1.0
## Board point his eyes follow while a ring is held, or INF.
var attention := Vector2.INF

var _now := {}
var _time := 0.0
var _walk := 0.0
var _phase := 0.0
var _goal := INF
var _blink_in := 1.6
var _blink := 0.0
var _hop_velocity := 0.0
var _hop := 0.0
var _squash := 0.0
var _squash_speed := 0.0
var _pack_angle := 0.0
var _pack_speed := 0.0
var _last_y := 0.0
var _hops_left := 0
var _sweat := -1.0
var _glance := Vector2.ZERO
var _materials: Array[ShaderMaterial] = []

## Painted parts, loaded once and kept between tries.
static var _art := {}
## Finishes of the vault: leather trim on the backpack, a steel helmet.
static var trimmed := false
static var steel := false
## The blue lantern of the fox family hangs on the pack once the cub is home.
static var keepsake := false

var _figure := Node2D.new()
var _body := Node2D.new()
var _pack := Node2D.new()
var _head := Node2D.new()
var _arm_l := Node2D.new()
var _fore_l := Node2D.new()
var _arm_r := Node2D.new()
## The far arm raised overhead: the near arm mirrored, because the far one is
## painted foreshortened and cannot open.
var _raised_r := Node2D.new()
var _raised_fore := Node2D.new()
var _brow_l: Sprite2D
var _brow_r: Sprite2D
var _drop: Sprite2D
var _helmet: Sprite2D
var _pack_art: Sprite2D
var _lantern: Sprite2D
var _legs := SkinnedSprite.new()
var _eye_l := CartoonEye.new()
var _eye_r := CartoonEye.new()
var _mouths := {}


func _ready() -> void:
	scale = Vector2.ONE * size
	add_child(_figure)
	_figure.add_child(_pack)
	_legs.build(_paint("legs"), 13, 18, feet, _leg_weight)
	_figure.add_child(_legs)
	_figure.add_child(_body)
	_pack_art = _part(_pack, "pack", hips)
	_raised_r.position = raised_at - hips
	_raised_r.scale = Vector2(-0.94, 0.94)
	_body.add_child(_raised_r)
	_raised_fore.position = elbow_l - shoulder_l
	_raised_r.add_child(_raised_fore)
	_part(_raised_fore, "forearm_l", elbow_l)
	_part(_raised_r, "sleeve_l", shoulder_l)
	_part(_body, "torso", hips)
	_head.position = neck - hips
	_body.add_child(_head)
	_part(_head, "head", neck)
	for mouth: String in ["fear", "grin", "sad", "oh"]:
		var sprite := _part(_head, "mouth_" + mouth, neck)
		if mouth != "fear":
			sprite.position += mouths_at
		sprite.visible = mouth == "fear"
		_mouths[mouth] = sprite
	_eye_l.setup(eye_l_radius, eye_l_look)
	_eye_l.position = eye_l_at - neck
	_head.add_child(_eye_l)
	_eye_r.setup(eye_r_radius, eye_r_look)
	_eye_r.position = eye_r_at - neck
	_eye_r.rotation = eye_r_turn
	_head.add_child(_eye_r)
	_brow_l = _part(_head, "brow_l", neck)
	_brow_r = _part(_head, "brow_r", neck)
	_drop = Sprite2D.new()
	_drop.texture = _paint("sweat")
	_drop.scale = Vector2.ONE * 0.9
	_head.add_child(_drop)
	_helmet = _part(_head, "helmet", neck)
	_arm_r.position = shoulder_r - hips
	_body.add_child(_arm_r)
	_part(_arm_r, "arm_r", shoulder_r)
	_arm_l.position = shoulder_l - hips
	_body.add_child(_arm_l)
	_fore_l.position = elbow_l - shoulder_l
	_arm_l.add_child(_fore_l)
	_part(_fore_l, "forearm_l", elbow_l)
	_part(_arm_l, "sleeve_l", shoulder_l)
	show_keepsake(keepsake)
	_now = POSES[mood].duplicate()
	feel(mood)
	_apply()


## Switch mood. The body eases into the new pose by itself.
func feel(next: Mood) -> void:
	mood = next
	for mouth: String in _mouths:
		_mouths[mouth].visible = mouth == POSES[next].mouth


## Walk along the ledge to a board x. Emits arrived when he stops there.
func walk_to(x: float) -> void:
	_goal = x


## Turn the head back over the shoulder, or ahead again.
func look_back(on: bool) -> void:
	create_tween().tween_property(self, "look", -1.0 if on else 1.0, 0.12).set_trans(Tween.TRANS_SINE)


## Turn around on the spot.
func turn(to_right: bool) -> void:
	create_tween().tween_property(self, "facing", 1.0 if to_right else -1.0, 0.13).set_trans(Tween.TRANS_SINE)


## Take the helmet off or put it on. The lamp goes with it.
func wear_helmet(on: bool) -> void:
	_helmet.visible = on
	lamp = 1.0 if on else 0.0


## Stop on the spot.
func halt() -> void:
	_goal = INF


## Jump once or several times in place. height is in painted pixels.
func hop(times := 1, height := 46.0) -> void:
	_hops_left = times - 1
	_hop_velocity = -sqrt(2.0 * 1500.0 * height)


## A quick squash, used for a flinch or a landing.
func jolt(strength := 1.0) -> void:
	_squash_speed += 5.0 * strength


func is_walking() -> bool:
	return _goal != INF


## Board position of the helmet lamp.
func lamp_position() -> Vector2:
	return _head.global_transform * (lamp_at - neck)


func helmet_art() -> Texture2D:
	return _paint("helmet")


## Put the finishes on or off without waiting for the next room.
func dress() -> void:
	_pack_art.texture = _paint("pack")
	show_keepsake(keepsake)
	_helmet.texture = _paint("helmet")


## Hang the family's lantern on the pack, or take it off.
func show_keepsake(on: bool) -> void:
	if _lantern == null and on:
		_lantern = Sprite2D.new()
		_lantern.texture = load("res://art/fox/lantern_blue.png")
		_lantern.scale = Vector2.ONE * 0.62
		_lantern.position = Vector2(30.0, 262.0) - hips
		_lantern.offset = Vector2(0.0, 44.0)
		_pack.add_child(_lantern)
	if _lantern != null:
		_lantern.visible = on


func _paint(art: String) -> Texture2D:
	var path := folder + art + ".png"
	if art == "pack" and trimmed or art == "helmet" and steel:
		path = "res://art/expedition/%s_%s.png" % [folder.get_base_dir().get_file(), art]
	if not _art.has(path):
		_art[path] = load(path)
	return _art[path]


func _part(parent: Node2D, art: String, pivot: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _paint(art)
	sprite.centered = false
	sprite.position = -pivot
	var look := ShaderMaterial.new()
	look.shader = ACTOR
	sprite.material = look
	_materials.append(look)
	parent.add_child(sprite)
	return sprite


## Weights of the trousers and boots: left boot, right boot, hips.
func _leg_weight(p: Vector2) -> Color:
	var low := smoothstep(knee_rows.x, knee_rows.y, p.y)
	var side := smoothstep(leg_columns.x, leg_columns.y, p.x)
	return Color(low * (1.0 - side), low * side, 1.0 - low, 0.0)


func _process(delta: float) -> void:
	_time += delta
	_step_walk(delta)
	_step_hop(delta)
	_step_blink(delta)
	var target: Dictionary = POSES[mood]
	var ease_in := 1.0 - exp(-delta * 13.0)
	for key: String in target:
		if key != "mouth":
			_now[key] = lerp(_now[key], target[key], ease_in)
	# Springs: body squash and the pack that swings late.
	var spring := Spring.step(Vector2(_squash, _squash_speed), 420.0, 19.0, delta)
	_squash = spring.x
	_squash_speed = spring.y
	var lift := (_body.position.y - _last_y) / maxf(delta, 0.001)
	_last_y = _body.position.y
	spring = Spring.step(Vector2(_pack_angle, _pack_speed), 190.0, 11.0, delta, -clampf(lift, -400.0, 400.0) * 0.045)
	_pack_angle = clampf(spring.x, -0.16, 0.16)
	_pack_speed = spring.y
	_apply()


func _step_walk(delta: float) -> void:
	var moving := _goal != INF
	if moving:
		var step := pace * delta
		position.x = move_toward(position.x, _goal, step)
		_phase += step / size / stride * 0.5 * PI
		if is_equal_approx(position.x, _goal):
			_goal = INF
			arrived.emit()
	_walk = move_toward(_walk, 1.0 if _goal != INF else 0.0, delta * 7.0)


func _step_hop(delta: float) -> void:
	if _hop_velocity == 0.0 and _hop == 0.0:
		return
	_hop_velocity += 1500.0 * delta
	_hop += _hop_velocity * delta
	if _hop >= 0.0:
		_hop = 0.0
		var landed := _hop_velocity
		_hop_velocity = 0.0
		_squash_speed += landed * 0.012
		if _hops_left > 0:
			_hops_left -= 1
			_hop_velocity = -landed * 0.94


func _step_blink(delta: float) -> void:
	_blink_in -= delta
	if _blink_in < 0.0:
		_blink_in = 1.3 + fmod(_time * 7.31, 2.4)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta * 7.5)


func _apply() -> void:
	var shake: float = _now.shake
	var tremble := Vector2(sin(_time * 53.0), cos(_time * 47.0) * 0.5) * shake
	var breath := sin(_time * 3.1)
	var swing := sin(_phase)
	var bob := absf(cos(_phase))
	# Boots: half a cycle on the ground moving back, half a cycle swinging ahead.
	var left := _foot(_phase)
	var right := _foot(_phase + PI)
	var narrow := gait * _walk
	var air := minf(0.0, _hop)
	_legs.pose(0, boot_l - feet, left.z * _walk, Vector2(narrow + left.x * _walk, left.y * _walk))
	_legs.pose(1, boot_r - feet, right.z * _walk, Vector2(-narrow + right.x * _walk, right.y * _walk))
	var drop: float = _now.drop + breath * 1.3 - _walk * (5.0 + bob * 7.0) + _squash * 34.0
	var body_at := hips - feet + Vector2(0.0, drop) + tremble
	_body.position = body_at
	_body.rotation = _now.lean + _walk * (0.05 + swing * 0.035)
	_legs.pose(2, hips - feet, _body.rotation * 0.5, Vector2(0.0, drop) + tremble)
	_pack.position = body_at + Vector2(-_walk * 1.5, absf(_pack_angle) * 9.0)
	_pack.rotation = _body.rotation + _pack_angle
	_figure.position.y = air
	_figure.scale = Vector2((1.0 + _squash * 0.16) * _flat(facing), 1.0 - _squash * 0.16)
	_head.rotation = _now.head - _walk * swing * 0.03 + breath * 0.008 + _squash * 0.10
	_head.position = neck - hips + Vector2(tremble.x * 0.7 + 6.0 * (1.0 - look), breath * 0.8 + _squash * 7.0)
	_head.scale = Vector2(_flat(look), 1.0)
	# Arms: fists at the chest, or thrown up with the forearm pointing at the sky.
	var arms: float = _now.arms
	var up := maxf(arms, 0.0)
	var wave := sin(_time * 17.0) * 0.10 * smoothstep(0.6, 1.0, up)
	_arm_l.rotation = up * 1.32 - minf(arms, 0.0) * 1.2 + _walk * swing * 0.16 + wave
	_fore_l.rotation = -up * 2.75 - minf(arms, 0.0) * 3.4 - _walk * swing * 0.10 + shake * 0.012 * sin(_time * 41.0)
	_arm_r.rotation = -up * 1.2 + minf(arms, 0.0) * 1.6 - _walk * swing * 0.20
	_arm_r.visible = up < 0.3
	_raised_r.visible = not _arm_r.visible
	_raised_r.rotation = -up * 1.32 + wave
	_raised_fore.rotation = -up * 2.75
	_face()
	for look in _materials:
		look.set_shader_parameter("light", Vector3(0.62, 0.20, 0.04) * heat)
		look.set_shader_parameter("soot", soot)
		look.set_shader_parameter("lamp", lamp)
	_legs.skin.set_shader_parameter("light", Vector3(0.62, 0.20, 0.04) * heat)
	_legs.skin.set_shader_parameter("soot", maxf(soot, boot_soot))


## A cut-out turning around never gets thinner than a sliver.
static func _flat(side: float) -> float:
	return (1.0 if side >= 0.0 else -1.0) * maxf(absf(side), 0.42)


## Foot path for one leg: x offset, lift and toe angle.
func _foot(phase: float) -> Vector3:
	var t := fposmod(phase, TAU) / PI
	if t < 1.0:
		return Vector3(lerpf(stride, -stride, t), 0.0, 0.0)
	t -= 1.0
	var eased := t * t * (3.0 - 2.0 * t)
	return Vector3(lerpf(-stride, stride, eased), -sin(t * PI) * 21.0, sin(t * TAU) * 0.30)


func _face() -> void:
	var lid := maxf(_now.lid, _blink)
	var gaze: Vector2 = _now.gaze
	if attention != Vector2.INF:
		var way := (attention - position - Vector2(0.0, -190.0 * size)).normalized()
		_glance = _glance.lerp(Vector2(way.x * facing * look, way.y) * 6.0 - gaze, 0.25)
	else:
		_glance = _glance.lerp(Vector2.ZERO, 0.25)
	gaze += _glance
	gaze += Vector2(sin(_time * 0.9) * 0.6, cos(_time * 1.3) * 0.4)
	for eye: CartoonEye in [_eye_l, _eye_r]:
		var small := eye == _eye_r
		eye.put("pupil", gaze * (0.58 if small else 1.0))
		eye.put("lid", clampf(lid, 0.0, 1.0))
		eye.put("bend", _now.bend)
		eye.put("under", _now.under)
		eye.swell(1.0 + soot * 0.22)
		eye.put("lid_color", lid_color.lerp(Color(0.24, 0.21, 0.20), soot))
	var brow: float = _now.brow
	_brow_l.position = -neck + Vector2(0.0, brow * 0.7)
	_brow_r.position = -neck + Vector2(0.0, brow * 0.35)
	# One drop of sweat slides down the temple while he is afraid.
	var afraid := smoothstep(0.3, 0.6, _now.shake) * (1.0 - soot)
	var slide := fposmod(_time * 0.42, 1.0)
	_drop.position = sweat_at + Vector2(slide * 3.0, slide * slide * 26.0) - neck
	_drop.modulate.a = afraid * smoothstep(0.0, 0.15, slide) * (1.0 - smoothstep(0.8, 1.0, slide))
	_drop.scale = Vector2(0.8, 0.8 + slide * 0.25)
