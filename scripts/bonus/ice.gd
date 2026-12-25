extends BonusWorld
## The frozen lake breaks open behind her sled. It slides down to the cabin.

const START := Vector2(470, 632)

var _look := ShaderMaterial.new()


func build() -> void:
	r._pic("ice", Vector2(0, -BonusRoom.ABOVE), r._scene, r._shader(_look, "thaw", {"ripples": r._load("water"), "lake": r._load("ice_lake")}))
	_stand(START, 8.0)
	r._figure.threat = Vector2(0, -1)
	var sled := Ui.picture(r._load("sled"), Vector2(0, -8), S * 1.08)
	r._hero.add_child(sled)
	r._hero.move_child(sled, 1)
	_set_way([START, Vector2(470, 1222)])
	r._scene.add_child(r._ripple)


func _fits(at: float) -> bool:
	var foot := _along(at)
	return _clear(foot - Vector2(0, 130), foot, 70.0)


func move(delta: float) -> void:
	_run(delta, _free_way(_fits), 760.0 if r.phase == BonusRoom.Phase.WON else 420.0)
	r._hero.scale = Vector2.ONE * 0.86
	r._hero.position = _along(s)
	r._hero.rotation = sin(r._time * 9.0) * 0.05 * clampf(pace / 300.0, 0.0, 1.0)
	_shade()
	if r.phase == BonusRoom.Phase.LOST:
		r._hero.position.y += 14.0 * r._beaten + sin(r._time * 2.4) * 5.0
		r._hero.rotation = sin(r._time * 1.7) * 0.07 * r._beaten
		r._tint("hidden_from", float(r._figure.body.texture.get_height()) * lerpf(1.01, 0.72, r._beaten))
		r._ripple.position = r._hero.position - Vector2(0, 22)
		r._ripple.modulate.a = r._beaten
		r._ripple.show()


func show_danger() -> void:
	var front := lerpf(500.0, r._hero.position.y - 46.0, r.danger) + 190.0 * r._beaten
	if r.phase == BonusRoom.Phase.WON:
		front = minf(r._front + 4.0, 1090.0)
	r._front = front
	_look.set_shader_parameter("front", front / S)


func win() -> void:
	while s < total - 4.0:
		await r.get_tree().process_frame
	Fx.dust(r._scene, r._hero.position, 9, 0.6)


func lose() -> void:
	Fx.spray(r._scene, r._hero.position - Vector2(0, 20), Vector2(90, 14), 60, 1.0)
