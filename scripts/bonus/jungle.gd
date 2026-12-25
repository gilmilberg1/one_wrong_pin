extends BonusWorld
## The river pulls her raft to the waterfall. A log has to fall in and hold it.

const START := Vector2(800, 1186)
const LAST := 496.0
const LOG := Vector2(225, 452)
const WATER := 1182.0

var _look := ShaderMaterial.new()
var _log: Sprite2D
var _afloat := false


func build() -> void:
	_field(Vector2(-900, 1144), Vector2(1800 + 941, 80), _look, "current")
	_log = Ui.picture(r._load("log"), LOG, S)
	r._scene.add_child(_log)
	_stand(START, 26.0)
	r._figure.threat = Vector2(-1, 0)
	var raft := Ui.picture(r._load("raft"), Vector2(0, 8), S * 1.15)
	r._hero.add_child(raft)
	r._hero.move_child(raft, 0)
	_set_way([LOG, Vector2(LOG.x, WATER)])


func reset() -> void:
	super()
	_afloat = false


func _fits(at: float) -> bool:
	var middle := _along(at)
	return _clear(middle - Vector2(102, 0), middle + Vector2(102, 0), 40.0)


func move(delta: float) -> void:
	if not _afloat and _drop(delta, _free_way(_fits)):
		if s >= total:
			_afloat = true
			r._jolt = 0.8
			Fx.spray(r._scene, _along(s), Vector2(150, 10), 80, 1.4)
		else:
			r._jolt = maxf(r._jolt, 0.35)
			Fx.dust(r._scene, _along(s) + Vector2(0, 40), 6, 0.4)
	_log.position = _along(s) + Vector2(0, sin(r._time * 2.2) * 4.0 if _afloat else 0.0)
	var x := lerpf(START.x, LAST, r.danger)
	if r.phase == BonusRoom.Phase.WON:
		x = move_toward(r._hero.position.x, LAST + 6.0, delta * 420.0)
	var y := START.y + sin(r._time * 2.6) * 5.0
	var lean := sin(r._time * 2.1) * 0.03 + sin(r._time * 7.0) * 0.03 * r._panic()
	if r.phase == BonusRoom.Phase.LOST:
		# Along the river, then over the edge.
		var t := r._beaten
		x = lerpf(LAST, 60.0, minf(t * 1.6, 1.0))
		y += 900.0 * pow(maxf(t - 0.55, 0.0) / 0.45, 2.0)
		lean = -0.7 * smoothstep(0.5, 0.9, t)
	r._hero.scale = Vector2.ONE * 0.8
	r._hero.position = Vector2(x, y)
	r._hero.rotation = lean
	r._hero.get_node("Shade").hide()


func show_danger() -> void:
	_look.set_shader_parameter("rush", 0.35 + 0.65 * r.danger if r.phase != BonusRoom.Phase.WON else 0.3)


func win() -> void:
	while not _afloat or absf(r._hero.position.x - LAST - 6.0) > 3.0:
		await r.get_tree().process_frame
	r._jolt = 0.4
	await r._pause_for(0.3)


func lose() -> void:
	await r._pause_for(0.62)
	Fx.spray(r._scene, Vector2(80, 1400), Vector2(90, 20), 80, 1.4)
