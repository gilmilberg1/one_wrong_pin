class_name Clown
extends Miner
## The miner when things go wrong in a funny way. Same painted parts, wider range:
## eyes that pop, a mouth that screams, arms that spread, legs that run on air, a
## body that spins and gets squashed. Every extra is a plain number that rests at
## its neutral value, so a board can glide it like any other property.

## Size of the eyeballs and of the pupils.
var eyes := 1.0
var pupils := 1.0
## Size of the open mouth.
var gape := 1.0
## Mouth shown instead of the one of the mood: fear, grin, sad, oh, or empty.
var says := ""
## Eyelids and gaze that overrule the mood while they are set.
var lids := -1.0
var stare := Vector2.INF
## Arms stretched out to both sides, 0 to 1.
var spread := 0.0
## Boots apart, 0 to 1.
var straddle := 0.0
## Legs that run without getting anywhere, in steps per second.
var sprint := 0.0
## Stands up straight, 0 to 1.
var tall := 0.0
## The boot in front held up, 0 to 1, as if to look at its sole.
var lift := 0.0
## Fire light and smoke on that boot, 0 to 1.
var hot_boot := 0.0
## One hand at the strap of the helmet, 0 to 1.
var strap := 0.0
## The whole figure turned around its belt.
var spin := 0.0
## The whole figure squeezed or stretched from the ground.
var press := Vector2.ONE
## Extra turn of the head.
var nod := 0.0
## Extra lean of the body.
var bow := 0.0
## The seat of his trousers is on fire, 0 to about 1.4.
var burn := 0.0:
	set(value):
		burn = value
		if _fire != null:
			_fire.visible = value > 0.02
			_fire.material.set_shader_parameter("power", 0.45 + value * 0.65)
## No breath, no trembling, no waving of the fists: stuck.
var still := false
## Eyes that look in two directions.
var cross := 0.0
## Only seen from the belt up.
var legless := false:
	set(value):
		legless = value
		_legs.visible = not value


## His hair, once the helmet is gone. It stands on end.
var _hair: Sprite2D
var _fire: Sprite2D
var _glow_boot: Sprite2D


func _ready() -> void:
	super()
	_hair = Sprite2D.new()
	_hair.texture = preload("res://art/clown/hair.png")
	_hair.position = Vector2(154.0, 66.0) - neck
	_hair.rotation = -0.30
	_hair.scale = Vector2(1.08, 0.86)
	var look := ShaderMaterial.new()
	look.shader = ACTOR
	_hair.material = look
	_materials.append(look)
	_head.add_child(_hair)
	_head.move_child(_hair, 0)
	_hair.hide()
	_glow_boot = Sprite2D.new()
	_glow_boot.texture = preload("res://art/shared/glow_soft.png")
	_glow_boot.material = Fx._add()
	_figure.add_child(_glow_boot)
	_glow_boot.hide()
	_fire = Sprite2D.new()
	var blank := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	blank.fill(Color.WHITE)
	_fire.texture = ImageTexture.create_from_image(blank)
	_fire.material = ShaderMaterial.new()
	_fire.material.shader = preload("res://shaders/seat_fire.gdshader")
	_fire.scale = Vector2(170.0, 230.0) / _fire.texture.get_size()
	# Behind his seat, which is painted on the left.
	_fire.position = Vector2(74.0, 226.0) - feet
	_fire.rotation = -0.30
	_figure.add_child(_fire)
	_fire.hide()


## Stop the legs at once, in the middle of a step.
func freeze_legs() -> void:
	sprint = 0.0
	_walk = 0.0
	_phase = 0.0


func wear_helmet(on: bool) -> void:
	super(on)
	_hair.visible = not on


func _process(delta: float) -> void:
	if still:
		_time -= delta
	if sprint > 0.0:
		_phase += delta * sprint * TAU * 0.5
	super(delta)


func _step_walk(delta: float) -> void:
	super(delta)
	if sprint > 0.0:
		_walk = 1.0


func _apply() -> void:
	super()
	var up := tall * 34.0
	_body.position.y -= up
	_pack.position.y -= up
	_body.rotation += bow
	_pack.rotation += bow
	var hip: Vector2 = _body.position
	_legs.pose(2, hips - feet, _body.rotation * 0.5, hip - (hips - feet))
	if straddle > 0.0 and _walk == 0.0:
		_legs.pose(0, boot_l - feet, straddle * 0.7, Vector2(-46.0, -14.0) * straddle)
		_legs.pose(1, boot_r - feet, -straddle * 0.7, Vector2(46.0, -14.0) * straddle)
	if lift > 0.0:
		_legs.pose(1, boot_r - feet, -0.55 * lift, Vector2(20.0, -58.0) * lift)
	_head.rotation += nod
	if strap > 0.0:
		_raised_r.visible = strap > 0.35
		_arm_r.visible = not _raised_r.visible
		_raised_r.rotation = lerpf(_raised_r.rotation, -1.05, strap)
		_raised_fore.rotation = lerpf(_raised_fore.rotation, -2.62 + 0.10 * sin(_time * 24.0), strap)
	if spread > 0.0:
		_arm_l.rotation = lerpf(_arm_l.rotation, 1.75, spread)
		_fore_l.rotation = lerpf(_fore_l.rotation, -4.3, spread)
		_arm_r.visible = false
		_raised_r.visible = true
		_raised_r.rotation = -lerpf(1.32, 1.75, spread)
		_raised_fore.rotation = lerpf(-2.75, -4.3, spread)
	_glow_boot.visible = hot_boot > 0.01
	if _glow_boot.visible:
		var beat := hot_boot * (0.85 + 0.15 * sin(_time * 21.0))
		_glow_boot.position = boot_r - feet + Vector2(22.0, 22.0) + Vector2(20.0, -58.0) * lift
		_glow_boot.scale = Vector2(0.42, 0.26) * (0.8 + 0.4 * beat)
		_glow_boot.modulate = Color(1.0, 0.36, 0.06) * beat
	# Around the belt, so that a somersault stays in one place.
	var belt := hips - feet
	_figure.scale *= press
	var turned := belt - belt.rotated(spin)
	_figure.rotation = spin
	_figure.position = Vector2(turned.x, _figure.position.y + turned.y)


func _face() -> void:
	super()
	var name_shown: String = says if says != "" else POSES[mood].mouth
	for mouth: String in _mouths:
		var sprite: Sprite2D = _mouths[mouth]
		sprite.visible = mouth == name_shown
		if sprite.visible:
			var middle := Vector2(196.0, 146.0) if mouth == "fear" else mouths_at + Vector2(32.0, 24.0)
			var base := Vector2.ZERO if mouth == "fear" else mouths_at
			var size_now := Vector2(lerpf(1.0, gape, 0.55), gape)
			sprite.scale = size_now
			sprite.position = -neck + middle + (base - middle) * size_now
	for eye: CartoonEye in [_eye_l, _eye_r]:
		var small := eye == _eye_r
		if eyes != 1.0:
			eye.swell(eyes * (1.0 + soot * 0.22))
		var look: Dictionary = eye_r_look if small else eye_l_look
		eye.put("pupil_radius", look.pupil_radius * pupils)
		if stare != Vector2.INF:
			eye.put("pupil", (stare + Vector2(-cross if small else cross, 0.0)) * (0.62 if small else 1.0))
		if lids >= 0.0:
			eye.put("lid", clampf(maxf(lids, _blink), 0.0, 1.0))
