extends BonusWorld
## The rope bridge burns from one end. She runs to the other.

const FROM := Vector2(116, 682)
const TO := Vector2(713, 1099)
const SAG := 35.0
const FIRE := Vector2(170, 230)
const FIRST := 0.14
const LAST := 0.96

var _look := ShaderMaterial.new()
var _flame_look := ShaderMaterial.new()
var _flames: Sprite2D


func _on_bridge(t: float) -> Vector2:
	return FROM.lerp(TO, t) + Vector2(0, SAG * sin(PI * t))


func build() -> void:
	r._pic("bridge", Vector2(0, -BonusRoom.ABOVE), r._scene, r._shader(_look, "burn", {"from": FROM / S, "to": TO / S, "sag": SAG / S}))
	var points := []
	for i in 13:
		points.append(_on_bridge(lerpf(FIRST, LAST, i / 12.0)))
	points.append(Vector2(752, 1104))
	_set_way(points)
	# The fire stays behind her, so that her face can be seen.
	_flames = _field(Vector2.ZERO, FIRE, _flame_look, "flames")
	_stand(points[0], 10.0)
	r._figure.threat = Vector2(-1, 0)
	r._embers = r._rising(Fx.EMBER, 14, Vector2(40, 14))
	r._smoke = r._rising(Fx.STEAM, 5, Vector2(30, 10))


func _fits(at: float) -> bool:
	var foot := _along(at)
	return _clear(foot - Vector2(0, 26), foot - Vector2(0, 130), 34.0)


func move(delta: float) -> void:
	_run(delta, _free_way(_fits), 640.0 if r.phase == BonusRoom.Phase.WON else 380.0)
	r._hero.scale = Vector2.ONE * 0.86
	r._hero.position = _along(s) - Vector2(0, absf(sin(s * 0.055)) * 14.0 * clampf(pace / 200.0, 0.0, 1.0)) + Vector2(0, sin(r._time * 8.0) * 3.0 * r._panic())
	_shade()


func show_danger() -> void:
	var here := lerpf(FIRST, 1.0, s / total)
	var front := lerpf(-0.02, here - 0.05, r.danger) + 0.05 * r._beaten
	if r.phase == BonusRoom.Phase.WON:
		front = minf(r._front, here - 0.05)
	r._front = front
	_look.set_shader_parameter("front", front)
	var at := _on_bridge(front)
	_flames.position = at - Vector2(FIRE.x * 0.55, FIRE.y - 34.0)
	_flame_look.set_shader_parameter("power", 0.55 + 0.45 * r.danger)
	r._embers.position = at
	r._smoke.position = at - Vector2(0, 90)
	r._tint("heat", 0.7 * smoothstep(0.4, 1.0, r.danger) * float(r.phase != BonusRoom.Phase.WON))
	r._tint("soot", r._beaten)


func win() -> void:
	while s < total - 4.0:
		await r.get_tree().process_frame
	await r._pause_for(0.3)


func lose() -> void:
	Fx.steam(r._scene, r._hero.position - Vector2(0, 70), Vector2(70, 40), 12, 1.6, Color(0.30, 0.25, 0.25), 1.2, 1.1)
