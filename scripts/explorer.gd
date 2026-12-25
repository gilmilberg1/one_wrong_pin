class_name Explorer
extends Miner
## The second explorer: the same skeleton as the miner with her own paintings, a
## braid that swings late and lashes over the eyes.

var _braid := Node2D.new()
var _braid_angle := 0.0
var _braid_speed := 0.0
var _last_x := 0.0
var _lashes: Sprite2D


func _init() -> void:
	folder = "res://art/shared/explorer/"
	feet = Vector2(162.0, 392.0)
	hips = Vector2(164.0, 282.0)
	neck = Vector2(178.0, 188.0)
	shoulder_l = Vector2(126.0, 208.0)
	elbow_l = Vector2(104.0, 256.0)
	shoulder_r = Vector2(220.0, 208.0)
	raised_at = Vector2(210.0, 208.0)
	boot_l = Vector2(112.0, 364.0)
	boot_r = Vector2(196.0, 364.0)
	stride = 36.0
	gait = 12.0
	knee_rows = Vector2(292.0, 344.0)
	leg_columns = Vector2(142.0, 174.0)
	eye_l_at = Vector2(177.6, 127.0)
	eye_r_at = Vector2(209.6, 126.6)
	eye_r_turn = 0.0
	eye_l_radius = Vector2(13.0, 10.6)
	eye_r_radius = Vector2(9.4, 10.6)
	eye_l_look = {"pupil_radius": 4.4, "iris_radius": 7.4, "iris": Color(0.30, 0.42, 0.50), "outline": 0.9, "line_color": Color(0.20, 0.07, 0.05)}
	eye_r_look = {"pupil_radius": 4.0, "iris_radius": 6.6, "iris": Color(0.30, 0.42, 0.50), "outline": 0.9, "line_color": Color(0.20, 0.07, 0.05)}
	lid_color = Color(0.93, 0.62, 0.50)
	mouths_at = Vector2(176.0, 144.0)
	sweat_at = Vector2(160.0, 142.0)
	helmet_rect = Rect2(84, 24, 160, 154)
	lamp_at = Vector2(200.0, 54.0)


func _ready() -> void:
	super()
	_lashes = _part(_head, "lashes", neck)
	_head.move_child(_lashes, _eye_r.get_index() + 1)
	_braid.position = Vector2(128.0, 166.0) - neck
	_head.add_child(_braid)
	_part(_braid, "braid", Vector2(128.0, 166.0))
	_head.move_child(_braid, _helmet.get_index())
	var scarf := _part(_body, "scarf", hips)
	_body.move_child(scarf, _head.get_index() + 1)


func _process(delta: float) -> void:
	super(delta)
	var along := (global_position.x - _last_x) / maxf(delta, 0.001)
	_last_x = global_position.x
	var braid := Spring.step(Vector2(_braid_angle, _braid_speed), 90.0, 6.5, delta, clampf(along, -300.0, 300.0) * 0.02 * _flat(facing) + _squash_speed * 4.0)
	_braid_angle = clampf(braid.x, -0.5, 0.5)
	_braid_speed = braid.y
	_braid.rotation = _braid_angle - _head.rotation * 0.6 + sin(_time * 2.1) * 0.015
	_lashes.visible = maxf(_now.lid, _blink) < 0.45


func _paint(art: String) -> Texture2D:
	# One drop of sweat is like another.
	if art == "sweat":
		folder = "res://art/shared/miner/"
		var drop := super(art)
		folder = "res://art/shared/explorer/"
		return drop
	return super(art)


## The lantern is the miner's.
func show_keepsake(_on: bool) -> void:
	pass
