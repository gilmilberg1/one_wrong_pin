class_name Tension
extends Node2D
## What a half-pulled pin does to the thing it holds: a liquid ripples, a hanging
## weight tugs at its chain, dust trickles from the stone. Pure decoration. It
## never reads whether a pull is safe, and everything is back at rest within
## 150 ms after the finger lets go.

const BACK := 0.14
## Things each pin holds, as node paths of its board. Pins that are not listed,
## all the lifting gates among them, only shed dust.
const LOADS := {
	102: {"water": ["Fluids/Water"]},
	13: {"water": ["Fluids/Water"], "lava": ["Fluids/Lava"]},
	15: {"rocks": ["Drop/Inside/Boulder1", "Drop/Inside/Boulder2", "Drop/Inside/Boulder3"]},
	14: {"stop": ["Machine/Stone"], "key": ["Treasure/Key"]},
	106: {"brake": ["Masonry/Catch", "Masonry/Chain"], "ore": ["Track/Ore"], "axle": ["Drop/Inside/Beam/Planks"]},
	17: {"water": ["Fluids/Water"], "lava": ["Fluids/Lava"]},
	108: {"raft": ["Drop/Inside/Raft"], "anchor": ["Masonry/Anchor", "Masonry/Chain"], "water": ["Light/Tank"], "drain": ["Masonry/ShutterLeft", "Masonry/ShutterRight"]},
	109: {"bait": ["Scenery/Den/Catch/Fish", "Scenery/Bell"], "cage": ["Scenery/Den/Door"]},
	110: {"water": ["Pipes/Water"], "rocks": ["Rock"], "cart": ["Cart"], "switch": ["Track/Chain"], "shield": ["Pipes/Shield"], "bridge": ["Track/Plank/Boards"]},
	111: {"dock": ["Shaft/Weight", "Shaft/WeightChain"], "key": ["Treasure/Key"], "latch": ["Lift/Collar"], "floor": ["Lift/LeafLeft", "Lift/LeafRight"]},
	112: {"sand": ["Machine/Sand"], "catch": ["Machine/Pawl"], "axle": ["Machine/Scale/Beam"], "bell": ["Scenery/Bell"]},
	113: {"key": ["Clock/Key"], "guard": ["Clock/Canopy"], "fuse": ["Clock/Anvil"], "trolley": ["Treasure/Bed"], "vent": ["Clock/Vent"]},
	114: {"bucket": ["Track/Hanger/Load/Bucket"], "water": ["Pipes/Water"], "tip": ["Track/Weight"], "drain": ["Pipes/Water"], "hook": ["Track/PulleyRight"]},
	115: {"bait": ["Catch/Fish", "Scenery/Bell"], "cage": ["Lair/Door"], "cart": ["Cart"], "rocks": ["Rock"], "bridge": ["Bridge/Plank0", "Bridge/Plank1", "Bridge/Plank2"]},
	16: {"water": ["Pipes/WaterTank"], "lava": ["Pipes/LavaTank"], "drain": ["Shaft/Lift"], "basin": ["Shaft/Lift"]},
	117: {"water": ["Scenery/Tank"], "raft": ["Drop/DropInside/Raft", "Cable/HangLeft", "Cable/HangRight"], "anchor": ["Masonry/Anchor", "Masonry/Chain"], "return": ["Cable/BagRight"], "dock": ["Cable/BagLeft"], "drain": ["Masonry/ShutterLeft", "Masonry/ShutterRight"]},
	118: {"key": ["Treasure/Key"], "rocks": ["Rock"], "bell": ["Links/Winch"], "cart": ["Cart"], "catch": ["Links/Hook"], "floor": ["Trap/Plank0", "Trap/Plank1", "Trap/Plank2"]},
	119: {"flood": ["Scenery/Tank"], "stop": ["Crusher/Stone"], "fuse": ["Clock/Anvil"], "raft": ["Drop/DropInside/Raft"], "chain": ["Masonry/Anchor", "Masonry/Chain"], "key": ["Treasure/Key"], "lift": ["Lift/Collar"], "drain": ["Masonry/ShutterLeft", "Masonry/ShutterRight"]},
	120: {"bait": ["Catch/Fish"], "cage": ["Scenery/Door"], "stop": ["Crusher/Stone"], "lava": ["Gap/LavaTank"], "water": ["Gap/WaterTank"], "key": ["Treasure/Key"], "winch": ["Winch/Collar"], "bridge": ["Gap/Trap"], "spill": ["Gap/Pipe"]},
}

var _board: Board
var _pin: Pin
var _amount := 0.0
var _back: Tween
## Pictures that give a little: [sprite, offset at rest, one board unit down].
var _moved: Array = []
## Liquids that ripple: [material, swell at rest].
var _waves: Array = []
var _motes: CPUParticles2D
var _drops: CPUParticles2D


func setup(board: Board) -> void:
	_board = board
	_motes = _emitter(Fx.STEAM, Fx._strip(4, false), 0.10, Color(0.70, 0.64, 0.58))
	_drops = _emitter(Fx.SOFT, Fx._add(), 0.09, Color(0.45, 0.80, 1.0))


## The nodes a pin holds on this board.
func loads(pin_id: String) -> Array:
	return LOADS.get(_board.level, {}).get(pin_id, []) + _board.extra_loads(pin_id)


func show_load(pin: Pin, amount: float) -> void:
	if pin != _pin:
		drop()
		_pin = pin
		_gather(pin.pin_id)
		_seat(pin)
	if _back != null:
		_back.kill()
		_back = null
	_amount = amount
	var wet := not _waves.is_empty()
	_motes.emitting = amount > 0.3 and not wet and not Fx.calm
	_drops.emitting = amount > 0.3 and wet and not Fx.calm
	for who in _board.find_children("*", "Miner", true, false):
		(who as Miner).attention = pin.home() if pin.home().x > 0.0 else Vector2.INF


## Let go: everything eases back.
func relax() -> void:
	if _pin == null or _back != null:
		return
	_quiet()
	_back = create_tween()
	_back.tween_property(self, "_amount", 0.0, BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_back.tween_callback(drop)


## Exactly as before, at once.
func drop() -> void:
	if _back != null:
		_back.kill()
		_back = null
	for item: Array in _moved:
		if is_instance_valid(item[0]):
			item[0].offset = item[1]
	for item: Array in _waves:
		(item[0] as ShaderMaterial).set_shader_parameter("swell", item[1])
	_moved.clear()
	_waves.clear()
	_pin = null
	_amount = 0.0
	if _motes != null:
		_quiet()


func _process(_delta: float) -> void:
	if _pin == null:
		return
	var shiver := 0.0 if Fx.calm else sin(_board._clock * 43.0) * 0.9 * _amount * _amount
	for item: Array in _moved:
		if is_instance_valid(item[0]):
			item[0].offset = item[1] + item[2] * (3.2 * _amount + shiver)
	for item: Array in _waves:
		(item[0] as ShaderMaterial).set_shader_parameter("swell", item[1] + 5.0 * _amount)


func _quiet() -> void:
	_motes.emitting = false
	_drops.emitting = false
	for who in _board.find_children("*", "Miner", true, false):
		(who as Miner).attention = Vector2.INF


func _gather(pin_id: String) -> void:
	for path: String in loads(pin_id):
		var node := _board.get_node_or_null(path)
		if node == null:
			continue
		var look := (node as CanvasItem).material as ShaderMaterial
		var swell: Variant = look.get_shader_parameter("swell") if look != null and look.shader.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == "swell") else null
		if look != null and swell == null and look.shader.resource_path.get_file() in ["tank.gdshader", "painted_fluid.gdshader", "pool.gdshader"]:
			swell = 2.4 if look.shader.resource_path.get_file() != "painted_fluid.gdshader" else 3.0
		if swell != null:
			_waves.append([look, float(swell)])
			continue
		for part: Node in [node] + node.find_children("*", "Sprite2D", true, false):
			if part is Sprite2D:
				var basis: Transform2D = _board.global_transform.affine_inverse() * (part as Sprite2D).global_transform
				_moved.append([part, part.offset, basis.affine_inverse().basis_xform(Vector2.DOWN)])


## Dust and drops leave the rod between its collar and its tip.
func _seat(pin: Pin) -> void:
	var reach := pin.rod_span()
	for p: CPUParticles2D in [_motes, _drops]:
		p.position = (reach[0] + reach[1]) * 0.5
		p.emission_rect_extents = (reach[1] - reach[0]).abs() * 0.5 + Vector2(1.0, 1.0)


func _emitter(texture: Texture2D, look: Material, size: float, tint: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = texture
	p.material = look
	p.amount = 9
	p.lifetime = 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2.DOWN
	p.spread = 14.0
	p.gravity = Vector2(0.0, 300.0)
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 40.0
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size * 1.4
	p.color_ramp = Fx._ramp([[0.0, Color(tint, 0.0)], [0.15, Color(tint, 0.85)], [1.0, Color(tint, 0.0)]])
	p.emitting = false
	add_child(p)
	return p
