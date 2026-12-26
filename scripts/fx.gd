class_name Fx
extends RefCounted
## Small particle bursts. Counts stay low so a modest phone keeps its frame rate.

const STEAM := preload("res://art/shared/steam.png")
const EMBER := preload("res://art/shared/ember.png")
const COIN := preload("res://art/shared/coin.png")
const SOFT := preload("res://art/shared/glow_soft.png")

## Calm motion: no bursts and no shaking. The movements themselves stay.
static var calm := false

## Kept for the whole game. A material that is thrown away takes its compiled
## shader along, and the next burst would stall the phone while it compiles again.
static var _strips := {}
static var _glow: CanvasItemMaterial


## Show one of each effect, so its shader is compiled before it is needed.
static func warm_up(parent: Node, at: Vector2) -> void:
	steam(parent, at, Vector2.ONE, 4, 0.1)
	sparks(parent, at, Vector2.ONE, 4, 0.1)
	coins(parent, at, 4)
	spray(parent, at, Vector2.ONE, 4)


## Rolling steam or smoke. extents is the half size of the area it rises from.
static func steam(parent: Node, at: Vector2, extents: Vector2, count: int, seconds: float, tint := Color.WHITE, size := 1.0, rise := 1.0) -> CPUParticles2D:
	var p := _base(parent, at, count, seconds)
	p.texture = STEAM
	if count >= 18:
		Sound.some("hiss", -4.0, 1.0, 500)
	p.material = _strip(4, false)
	p.lifetime = 1.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2(0.0, -1.0)
	p.spread = 24.0
	p.gravity = Vector2(0.0, -40.0 * rise)
	p.initial_velocity_min = 60.0 * rise
	p.initial_velocity_max = 190.0 * rise
	p.damping_min = 50.0
	p.damping_max = 110.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -38.0
	p.angular_velocity_max = 38.0
	p.anim_offset_max = 1.0
	p.scale_amount_min = 0.75 * size
	p.scale_amount_max = 1.45 * size
	p.scale_amount_curve = _curve([[0.0, 0.30], [0.25, 0.75], [1.0, 1.25]])
	p.color_ramp = _ramp([[0.0, Color(tint, 0.0)], [0.12, Color(tint, 0.78)], [0.5, Color(tint, 0.48)], [1.0, Color(tint, 0.0)]])
	return p


## Sparks thrown up by hot material.
static func sparks(parent: Node, at: Vector2, extents: Vector2, count: int, seconds: float, speed := 1.0) -> CPUParticles2D:
	var p := _base(parent, at, count, seconds)
	p.texture = EMBER
	p.material = _add()
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2(0.0, -1.0)
	p.spread = 52.0
	p.gravity = Vector2(0.0, 620.0)
	p.initial_velocity_min = 160.0 * speed
	p.initial_velocity_max = 460.0 * speed
	p.particle_flag_align_y = false
	p.angle_min = -40.0
	p.angle_max = 40.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.25
	p.color_ramp = _ramp([[0.0, Color.WHITE], [0.6, Color(1.0, 0.8, 0.6, 1.0)], [1.0, Color(1.0, 0.4, 0.2, 0.0)]])
	return p


## Drops thrown up where something heavy goes under.
static func spray(parent: Node, at: Vector2, extents: Vector2, count: int, speed := 1.0) -> CPUParticles2D:
	var p := sparks(parent, at, extents, count, 0.06, speed)
	p.texture = SOFT
	p.lifetime = 0.8
	p.spread = 34.0
	p.gravity = Vector2(0.0, 1250.0)
	p.initial_velocity_min = 220.0 * speed
	p.initial_velocity_max = 620.0 * speed
	var small := 13.0 / SOFT.get_width()
	p.scale_amount_min = 0.45 * small
	p.scale_amount_max = 1.5 * small
	p.color_ramp = _ramp([[0.0, Color(0.85, 0.97, 1.0)], [0.7, Color(0.55, 0.85, 1.0)], [1.0, Color(0.3, 0.6, 0.9, 0.0)]])
	return p


## Spinning coins that burst out of the chest.
static func coins(parent: Node, at: Vector2, count: int) -> CPUParticles2D:
	var p := _base(parent, at, count, 0.12)
	p.texture = COIN
	Sound.some("coins", 0.0, 1.0, 800)
	p.material = _strip(8, true)
	p.lifetime = 1.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(46.0, 6.0)
	p.direction = Vector2(-0.18, -1.0)
	p.spread = 26.0
	p.gravity = Vector2(0.0, 1050.0)
	p.initial_velocity_min = 420.0
	p.initial_velocity_max = 760.0
	p.anim_speed_min = 1.6
	p.anim_speed_max = 3.4
	p.anim_offset_max = 1.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 0.95
	p.color_ramp = _ramp([[0.0, Color.WHITE], [0.85, Color.WHITE], [1.0, Color(1, 1, 1, 0)]])
	return p


## Dust from a landing or a sliding stone.
static func dust(parent: Node, at: Vector2, count := 7, size := 0.45) -> CPUParticles2D:
	var p := steam(parent, at, Vector2(26.0, 3.0), count, 0.08, Color(0.62, 0.56, 0.50), size, 0.35)
	p.lifetime = 0.75
	p.spread = 85.0
	return p


static func _base(parent: Node, at: Vector2, count: int, seconds: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = count
	p.one_shot = false
	p.explosiveness = 0.0
	p.visible = not calm
	parent.add_child(p)
	if seconds < 0.3:
		p.one_shot = true
		p.explosiveness = 0.9
		p.finished.connect(p.queue_free)
	else:
		var tween := p.create_tween()
		tween.tween_interval(seconds)
		tween.tween_callback(func() -> void: p.emitting = false)
		tween.tween_interval(3.0)
		tween.tween_callback(p.queue_free)
	p.emitting = true
	return p


static func _strip(count: int, loop: bool) -> CanvasItemMaterial:
	var key := count * 2 + int(loop)
	if not _strips.has(key):
		var m := CanvasItemMaterial.new()
		m.particles_animation = true
		m.particles_anim_h_frames = count
		m.particles_anim_v_frames = 1
		m.particles_anim_loop = loop
		_strips[key] = m
	return _strips[key]


static func _add() -> CanvasItemMaterial:
	if _glow == null:
		_glow = CanvasItemMaterial.new()
		_glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _glow


static func _curve(points: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 2.0
	for q: Array in points:
		c.add_point(Vector2(q[0], q[1]))
	return c


static func _ramp(points: Array) -> Gradient:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for q: Array in points:
		offsets.append(q[0])
		colors.append(q[1])
	g.offsets = offsets
	g.colors = colors
	return g
