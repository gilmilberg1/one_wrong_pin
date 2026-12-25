class_name BonusWorld
extends RefCounted
## What is special about one of the later bonus scenes: what moves, what brings the
## danger, how a win and a loss look. BonusRoom keeps the pins, the clock and the
## frame, and calls these. Lengths are board units.

const S := BonusRoom.S

## The room that shows this world.
var r: BonusRoom
## Distance gone along the way, and how fast.
var s := 0.0
var pace := 0.0
## Way of whoever moves when pins go out.
var way := PackedVector2Array()
var total := 0.0


func build() -> void:
	pass


func reset() -> void:
	s = 0.0
	pace = 0.0


func move(_delta: float) -> void:
	pass


func show_danger() -> void:
	pass


## Waits until the hero is safe.
func win() -> void:
	await r._pause_for(1.0)


func lose() -> void:
	pass


## --- Helpers -----------------------------------------------------------------

func _set_way(points: Array) -> void:
	way = PackedVector2Array(points)
	total = 0.0
	for i in way.size() - 1:
		total += way[i].distance_to(way[i + 1])


func _along(at: float) -> Vector2:
	for i in way.size() - 1:
		var part := way[i].distance_to(way[i + 1])
		if at <= part or i == way.size() - 2:
			return way[i].lerp(way[i + 1], clampf(at / part, 0.0, 1.0))
		at -= part
	return way[-1]


## Is there room for a body, a thick line from a to b?
func _clear(a: Vector2, b: Vector2, thick: float) -> bool:
	for pin: BonusPin in r.pins:
		if pin.pulled:
			continue
		var near := Geometry2D.get_closest_points_between_segments(a, b, pin.home(), pin.tip())
		if near[0].distance_to(near[1]) < thick + BonusRoom.Rules.ROD:
			return false
		if Geometry2D.get_closest_point_to_segment(pin.home(), a, b).distance_to(pin.home()) < thick + BonusRoom.Rules.RING:
			return false
	return true


## How far the way is free. fits says whether the body fits at a distance.
func _free_way(fits: Callable) -> float:
	if r.phase == BonusRoom.Phase.WON:
		return total
	var at := s
	while at < total and fits.call(at + 6.0):
		at += 6.0
	return minf(at, total)


## Go on towards goal like somebody who runs: quick, and to a stop.
func _run(delta: float, goal: float, top: float) -> void:
	if r.phase == BonusRoom.Phase.WAITING or r.phase == BonusRoom.Phase.LOST:
		return
	pace = move_toward(pace, clampf((goal - s) * 6.0, 0.0, top), delta * 1500.0)
	s = minf(s + pace * delta, goal)


## Fall towards goal and bounce a little. Returns true at the moment of a hard stop.
func _drop(delta: float, goal: float) -> bool:
	if r.phase == BonusRoom.Phase.WAITING:
		return false
	pace += 1700.0 * delta
	s += pace * delta
	if s < goal:
		return false
	var hard := pace > 260.0
	s = goal
	pace = -pace * 0.16 if hard else 0.0
	return hard


## The explorer on her feet. at is where she stands.
func _stand(at: Vector2, free: float) -> void:
	var under := Ui.picture(Fx.SOFT, Vector2(-4, -6))
	under.scale = Vector2(150.0, 46.0) / Fx.SOFT.get_size()
	under.modulate = Color(0.16, 0.10, 0.08, 0.55)
	under.name = "Shade"
	r._scene.add_child(r._hero)
	r._hero.add_child(under)
	r._pivot = r._place("scout") + Vector2(50, 180)
	r._origin = at
	r._hero.position = at
	r._sit("scout", Vector2(50, 180), [Vector3(65, 44, 12), Vector3(79, 43, 10), Vector3(74, 60, 12)], free, "scout")
	r._body = r._figure.body


func _shade() -> void:
	r._hero.get_node("Shade").position.x = r._figure.aside() - 4.0


## A plain field for a shader that draws everything itself. at and size in units.
func _field(at: Vector2, size: Vector2, look: ShaderMaterial, file: String, values := {}) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = BonusRoom._white()
	item.centered = false
	item.position = at
	item.scale = size / 4.0
	item.material = r._shader(look, file, values)
	look.set_shader_parameter("size", size)
	look.set_shader_parameter("corner", at)
	r._scene.add_child(item)
	return item
