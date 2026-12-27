class_name Glimpse
extends Node2D
## A look ahead while a pin is held: the room goes dark, the thing the pin holds
## gets a bright rim, dots run along the way it will take, and a pale copy waits
## where it comes to rest. Letting go puts everything back.
##
## It shows the next physical step and nothing beyond it: where something falls,
## rolls or flows, never whether that is good or bad. What a pin shows is told by
## one script per board in scripts/glimpse/, from the state of the board alone.
## Nothing here touches a node of the board, so no motion can fight with it.

const PATH := "res://scripts/glimpse/board_%d.gd"
## The gold of the pins and the blue of the tanks, nothing that is not in the room.
const LIGHT := Color(1.0, 0.76, 0.34)
const WATER := Color(0.36, 0.78, 1.0)
const DARK := 0.60
const GAP := 27.0
## A touch that is already a pull is over before this, so a quick tap never flashes.
const DELAY := 0.10
const IN := 0.16
const OUT := 0.12
const MOST := 24

## How dark it is, 0 to 1. Main dims the rocks in front of the board with it.
var dark := 0.0

var _board: Board
var _teller: RefCounted
var _pin: Pin
var _age := 0.0
var _flow := 0.0
var _shade := ColorRect.new()
var _look := ShaderMaterial.new()
var _marks := Marks.new()
var _groups: Array[CanvasGroup] = []
## Copies that stay on the thing they copy: [copy, original].
var _bound: Array = []
var _ends := PackedVector4Array()
var _radii := PackedFloat32Array()


func setup(board: Board) -> void:
	_board = board
	name = "Glimpse"
	if ResourceLoader.exists(PATH % board.level):
		_teller = (load(PATH % board.level) as GDScript).new()
	_look.shader = preload("res://shaders/glimpse_dark.gdshader")
	_shade.material = _look
	_shade.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.position = Vector2(-700, -900)
	_shade.size = Vector2(2341, 3500)
	# The shader counts in board units, so the rect itself starts at its corner.
	add_child(_shade)
	add_child(_marks)
	hide()


## True when this board can show what its pins do.
func tells() -> bool:
	return _teller != null


func is_shown() -> bool:
	return _pin != null


func show_pin(pin: Pin) -> void:
	if _teller == null or pin == _pin:
		return
	_clear()
	_pin = pin
	_age = 0.0
	var rod := pin.rod_span()
	light(pin.home(), rod[1], pin.ring_radius + 12.0)
	_teller.tell(self, _board, pin.pin_id)
	_look.set_shader_parameter("count", _radii.size())
	var ends: Array = Array(_ends)
	var radii: Array = Array(_radii)
	while ends.size() < MOST:
		ends.append(Vector4.ZERO)
		radii.append(0.0)
	_look.set_shader_parameter("ends", ends)
	_look.set_shader_parameter("radii", radii)


func relax() -> void:
	_pin = null


## Gone at once: the pull itself starts now and shows the real thing.
func drop() -> void:
	_pin = null
	dark = 0.0
	_apply()


func _process(delta: float) -> void:
	if _pin == null and dark == 0.0:
		return
	_age += delta
	_flow += delta
	if _pin != null:
		if _age > DELAY:
			dark = move_toward(dark, 1.0, delta / IN)
	else:
		dark = move_toward(dark, 0.0, delta / OUT)
	for pair: Array in _bound:
		if is_instance_valid(pair[1]):
			pair[0].transform = _board.global_transform.affine_inverse() * (pair[1] as Node2D).global_transform
	_apply()


func _apply() -> void:
	visible = dark > 0.0
	_look.set_shader_parameter("amount", DARK * dark)
	_marks.modulate.a = dark
	_marks.flow = 0.35 if Fx.calm else fposmod(_flow * 1.5, 1.0)
	_marks.queue_redraw()
	for group in _groups:
		(group.material as ShaderMaterial).set_shader_parameter("show", dark * (1.0 if Fx.calm else 0.86 + 0.14 * sin(_flow * 5.0)))
	if dark == 0.0 and _pin == null:
		_clear()


func _clear() -> void:
	for group in _groups:
		group.queue_free()
	_groups.clear()
	_bound.clear()
	_marks.ways.clear()
	_ends.clear()
	_radii.clear()


## --- What a teller can say ------------------------------------------------------

## Keep a strip between two points out of the dark.
func light(a: Vector2, b: Vector2, radius: float) -> void:
	if _radii.size() < MOST:
		_ends.append(Vector4(a.x, a.y, b.x, b.y) + Vector4(700, 900, 700, 900))
		_radii.append(radius)


## Where a node of the board is, in board units.
func place(node: Node2D) -> Transform2D:
	return _board.global_transform.affine_inverse() * node.global_transform


## This is what the pin holds: a bright rim around it.
func rim(nodes: Array) -> void:
	var group := _group(0.0, LIGHT)
	for node: Node2D in nodes:
		var copy := _copy(node)
		copy.transform = place(node)
		group.add_child(copy)
		_bound.append([copy, node])


## A pale copy of something, at a transform on the board.
func ghost(node: Node2D, at: Transform2D, tint := LIGHT) -> Node2D:
	var copy := _copy(node)
	copy.transform = at
	_group(0.62, tint).add_child(copy)
	return copy


## A pale figure standing at a place.
func figure(like: Miner, at: Vector2) -> void:
	var who: Miner = (like.get_script() as GDScript).new()
	who.size = like.size
	who.position = at
	who.mood = Miner.Mood.CALM
	_group(0.62, LIGHT).add_child(who)
	light(at + Vector2(0, -40), at + Vector2(0, -120), 62.0)


## The way something takes: dots that run along it, with a tip at the end.
func way(points: PackedVector2Array, tint := LIGHT, wide := 40.0) -> void:
	_marks.ways.append([points, tint])
	for i in range(1, points.size()):
		light(points[i - 1], points[i], wide)


## A rope, chain or rod that passes the pull on: it is lit as if the lamp shone on it.
func bright(nodes: Array, along: PackedVector2Array) -> void:
	var group := _group(1.0, LIGHT)
	var look: ShaderMaterial = group.material
	look.set_shader_parameter("wash", 0.10)
	look.set_shader_parameter("gain", 1.45)
	for node: Node2D in nodes:
		var copy := _copy(node)
		copy.transform = place(node)
		group.add_child(copy)
		_bound.append([copy, node])
	for i in range(1, along.size()):
		light(along[i - 1], along[i], 14.0)


func _group(body: float, tint: Color) -> CanvasGroup:
	var group := CanvasGroup.new()
	group.fit_margin = 22.0
	group.clear_margin = 22.0
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/glimpse_ghost.gdshader")
	look.set_shader_parameter("body", body)
	look.set_shader_parameter("tint", tint)
	look.set_shader_parameter("show", 0.0)
	group.material = look
	add_child(group)
	move_child(group, _marks.get_index())
	_groups.append(group)
	return group


## Pictures only: no scripts, no signals, no names that the board looks for.
static func _copy(node: Node2D) -> Node2D:
	var copy: Node2D = node.duplicate(0)
	for part: Node in [copy] + copy.find_children("*", "", true, false):
		part.unique_name_in_owner = false
	copy.modulate = Color(1, 1, 1, 1)
	copy.show()
	return copy


## The beads and tips, above everything else. They are pictures made of the same
## gold and water as the room.
class Marks:
	extends Node2D

	const BEADS := {false: preload("res://art/glimpse/bead.png"), true: preload("res://art/glimpse/drop.png")}
	const TIPS := {false: preload("res://art/glimpse/bead_tip.png"), true: preload("res://art/glimpse/drop_tip.png")}

	## Each [points, colour].
	var ways: Array = []
	var flow := 0.0

	func _draw() -> void:
		for item: Array in ways:
			var points: PackedVector2Array = item[0]
			var wet: bool = item[1] == Glimpse.WATER
			var total := 0.0
			for i in range(1, points.size()):
				total += points[i - 1].distance_to(points[i])
			var tip := _at(points, total)
			var back := _at(points, maxf(total - 22.0, 0.0))
			var s := flow * Glimpse.GAP
			while s < total - 26.0:
				# They come out of the thing and fade in on their way.
				draw_texture(BEADS[wet], _at(points, s) - Vector2(10, 10), Color(1, 1, 1, clampf(s / 14.0, 0.0, 1.0)))
				s += Glimpse.GAP
			draw_set_transform(tip, (tip - back).angle() - PI * 0.5)
			draw_texture(TIPS[wet], Vector2(-24, -40))
			draw_set_transform(Vector2.ZERO)

	static func _at(points: PackedVector2Array, s: float) -> Vector2:
		for i in range(1, points.size()):
			var part := points[i - 1].distance_to(points[i])
			if s <= part and part > 0.0:
				return points[i - 1].lerp(points[i], s / part)
			s -= part
		return points[points.size() - 1]
