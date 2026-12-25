extends BonusWorld
## Boiling water rises under a lift. The boulder at the other end of the rope has
## to fall, and pulls him up.

const LIFT := Vector2(153, 1172)
const STONE := Vector2(670, 536)
const THICK := 84.0
const PULLEY := 434.0

var _look := ShaderMaterial.new()
var _stone: Sprite2D
var _ropes := Ropes.new()


func build() -> void:
	_set_way([STONE, Vector2(670, 1052)])
	r._scene.add_child(_ropes)
	_stone = Ui.picture(r._load("boulder"), STONE, S)
	r._scene.add_child(_stone)
	r._scene.add_child(r._hero)
	r._vehicle("balloon_shell", Vector2(378, 1112))
	_only_basket(r._body, 376.0)
	r._sit("miner_basket", Vector2(48, 80), [Vector3(48, 47, 11), Vector3(65, 42, 9), Vector3(65, 62, 15)], 7.0)
	r._near_side("balloon_shell", 392.0)
	r._origin = LIFT
	_field(Vector2(-900, 560), Vector2(2741, 2300), _look, "boil", {"ripples": r._load("spring")})
	r._smoke = r._rising(Fx.STEAM, 9, Vector2(330, 14))
	r._smoke.modulate = Color(1.7, 1.75, 1.8)


## The balloon itself stays away, only its basket is used.
func _only_basket(item: Sprite2D, from: float) -> void:
	item.region_enabled = true
	item.region_rect = Rect2(0, from, item.texture.get_width(), item.texture.get_height() - from)
	item.offset.y = from


func _fits(at: float) -> bool:
	var middle := _along(at)
	return _clear(middle, middle + Vector2(0, 1), THICK)


func move(delta: float) -> void:
	if _drop(delta, _free_way(_fits)):
		r._jolt = maxf(r._jolt, 0.35)
		Fx.dust(r._scene, _along(s) + Vector2(0, THICK), 6, 0.4)
	if r.phase == BonusRoom.Phase.WON:
		pace = minf(pace, 620.0)
	_stone.position = _along(s)
	_stone.rotation = sin(r._time * 1.4) * 0.03
	r._hero.scale = Vector2.ONE * 0.8
	r._hero.position = LIFT - Vector2(sin(r._time * 1.2) * 4.0, s)
	r._hero.rotation = sin(r._time * 1.3) * 0.012 + sin(r._time * 5.2) * 0.02 * r._panic()
	_ropes.lift = r._hero.position
	_ropes.stone = _stone.position - Vector2(0, 72)
	_ropes.queue_redraw()


func show_danger() -> void:
	var goal := r._hero.position.y - 34.0
	var level := lerpf(1240.0, goal, pow(r.danger, 1.1)) - 46.0 * r._beaten
	if r.phase == BonusRoom.Phase.WON:
		level = maxf(r._front, level)
	r._front = level
	_look.set_shader_parameter("level", level)
	_look.set_shader_parameter("grown", r.danger)
	r._smoke.position = Vector2(470, level + 24.0)
	r._tint("heat", 0.5 * smoothstep(0.55, 1.0, r.danger) * float(r.phase != BonusRoom.Phase.WON))


func win() -> void:
	while s < total - 1.0:
		await r.get_tree().process_frame
	await r._pause_for(0.35)


func lose() -> void:
	Fx.steam(r._scene, r._hero.position - Vector2(0, 40), Vector2(120, 30), 18, 1.6, Color(0.96, 0.98, 1.0), 1.5, 1.1)


## The rope over the two wheels.
class Ropes:
	extends Node2D

	var lift := LIFT
	var stone := STONE

	func _draw() -> void:
		var ring := lift - Vector2(0, 206)
		for part: Array in [[Vector2(lift.x, PULLEY), ring], [ring, lift + Vector2(-63, -116)], [ring, lift + Vector2(63, -116)], [Vector2(STONE.x, PULLEY), stone]]:
			draw_line(part[0], part[1], Color(0.28, 0.16, 0.07), 10.0, true)
			draw_line(part[0], part[1], Color(0.80, 0.60, 0.35), 6.0, true)
