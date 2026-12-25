extends BonusWorld
## A giant wave comes in from the side. She runs up the stairs to the lighthouse.

const WAVE := Vector2(520.0, 986.0)
## From the left end of the wave to its hollow face, where it would catch her.
const FACE := 330.0

var _look := ShaderMaterial.new()
var _wave: Sprite2D
var _spent := 0.0


func build() -> void:
	_stand(Vector2(232, 1284), 14.0)
	r._figure.threat = Vector2(-1, 0)
	_set_way([Vector2(232, 1284), Vector2(292, 1232), Vector2(702, 636), Vector2(708, 600)])
	_wave = Sprite2D.new()
	_wave.texture = r._load("wave")
	_wave.centered = false
	_wave.scale = Vector2.ONE * S
	# The picture goes on to the left as far as the screen can see.
	_wave.region_enabled = true
	_wave.region_rect = Rect2(-900, 0, WAVE.x + 900.0, WAVE.y)
	_wave.offset = Vector2(-900, 0)
	_wave.material = r._shader(_look, "wave")
	r._scene.add_child(_wave)
	r._smoke = Fx.steam(r._scene, Vector2.ZERO, Vector2(90, 20), 7, 100000.0, Color(0.95, 0.99, 1.0), 0.7, 0.4)


func reset() -> void:
	super()
	_spent = 0.0


func _fits(at: float) -> bool:
	var foot := _along(at)
	return _clear(foot - Vector2(0, 30), foot - Vector2(0, 150), 54.0)


func move(delta: float) -> void:
	_run(delta, _free_way(_fits), 640.0 if r.phase == BonusRoom.Phase.WON else 380.0)
	var going := clampf(pace / 200.0, 0.0, 1.0)
	r._hero.position = _along(s) - Vector2(0, absf(sin(s * 0.055)) * 14.0 * going)
	r._hero.scale = Vector2.ONE * lerpf(1.0, 0.74, s / total)
	if r.phase == BonusRoom.Phase.WON:
		_spent = minf(_spent + delta * 0.8, 1.0)
	_shade()


func show_danger() -> void:
	var here := r._hero.position
	var goal := here.x - FACE
	var x := lerpf(-560.0, goal, pow(r.danger, 0.85)) + 330.0 * r._beaten
	if r.phase == BonusRoom.Phase.WON:
		x = r._front + 130.0 * sin(_spent * PI * 0.5)
	else:
		r._front = x
	var high := minf(here.y - 1284.0, 0.0) * 0.72 * smoothstep(0.0, 0.5, r.danger)
	var y := 1580.0 - WAVE.y * S + high + sin(r._time * 1.9) * 9.0 + 620.0 * _spent * _spent + 90.0 * r._beaten
	_wave.position = Vector2(x, y)
	_look.set_shader_parameter("fade", 1.0 - smoothstep(0.55, 1.0, _spent))
	r._smoke.position = Vector2(x + 300.0, y + 250.0)
	r._smoke.emitting = r.danger > 0.1 and _spent < 0.2


func win() -> void:
	while s < total - 4.0:
		await r.get_tree().process_frame
	Fx.spray(r._scene, Vector2(330, 1400), Vector2(200, 12), 70, 1.5)


func lose() -> void:
	Fx.spray(r._scene, r._hero.position - Vector2(20, 60), Vector2(110, 60), 80, 1.3)
