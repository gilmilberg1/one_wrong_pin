class_name Ruin
extends Node2D
## Room 13 in a few large parts that come down one after the other. Every part is cut
## out of the painted walls, falls as one piece and goes under in the lake, so that the
## eye can follow it. What to drop, and when, is up to collapse.gd.
##
## The painted back wall has the outline of a cross. It never stands there alone: its
## upper half belongs to the tower, and the wall of the den goes down before the tower does.

## Nothing shows below this height of the board. It is the surface of the lake.
const LAKE := 1500.0

const KEYSTONE := [418, 178, 524, 178, 510, 268, 498, 296, 440, 296, 430, 268]
const TOWER := [
	[470, 300, 438, 292, 426, 180, 88, 180, 88, 760, 0, 820, 0, 862, 285, 862, 322, 980, 322, 1135, 470, 1135],
	[470, 300, 500, 292, 516, 180, 846, 180, 846, 760, 941, 820, 941, 862, 655, 862, 610, 980, 610, 1135, 470, 1135],
]
const TOWER_BACK := [55, 270, 880, 270, 880, 862, 55, 862]
const HALL_BACK := [55, 862, 880, 862, 880, 1180, 55, 1180]
const DEN_BACK := [262, 1180, 656, 1180, 656, 1432, 262, 1432]
const COLUMN_RIGHT := [812, 862, 935, 862, 935, 1170, 848, 1170, 848, 1130, 812, 980]
const COLUMN_LEFT := [0, 862, 108, 862, 108, 980, 82, 1130, 82, 1170, 0, 1170]
const LEDGE_RIGHT := [600, 1150, 848, 1150, 848, 1170, 941, 1170, 941, 1446, 600, 1446]
const LEDGE_LEFT := [
	[0, 1170, 86, 1170, 82, 1240, 94, 1262, 84, 1340, 99, 1366, 92, 1446, 0, 1446],
	[240, 1150, 330, 1150, 330, 1446, 222, 1446, 214, 1352, 236, 1330, 229, 1262, 238, 1236],
]
const PILLAR := [86, 1150, 240, 1150, 238, 1236, 229, 1262, 236, 1330, 214, 1352, 222, 1446, 92, 1446, 99, 1366, 84, 1340, 94, 1262, 82, 1240]
const PILLAR_FOOT := [92, 1340, 224, 1340, 222, 1440, 92, 1440]

var tower: Node2D
var keystone: Node2D
var column: Node2D
var vault: Node2D
var hall: Node2D
var den: Node2D
var den_back: Node2D
var outer: Node2D
var corner: Node2D
var pillar: Node2D

var _back: Node2D
var _deck: Node2D
var _stone: Sprite2D
var _wall: Sprite2D


## Cut everything, out of sight. The board still shows the whole walls.
func build(board: Node2D) -> void:
	_stone = board._stone
	_wall = board._wall
	_back = _shore(board.get_node("Scenery"))
	_deck = _shore(board.get_node("Masonry"))
	hall = _part(_back, Vector2(470, 1180), _wall, [HALL_BACK])
	den_back = _part(_back, Vector2(456, 1180), _wall, [DEN_BACK])
	den = Node2D.new()
	_back.add_child(den)
	tower = _part(_deck, Vector2(604, 1130), _wall, [TOWER_BACK])
	keystone = _part(tower, Vector2(470, 236), _stone, [KEYSTONE])
	for half: Array in TOWER:
		_cut(tower, _stone, half)
	vault = _part(_deck, Vector2(780, 1160), _stone, [LEDGE_RIGHT])
	column = _part(vault, Vector2(852, 1164), _stone, [COLUMN_RIGHT])
	outer = _part(_deck, Vector2(40, 1170), _stone, [LEDGE_LEFT[0], COLUMN_LEFT])
	corner = _part(_deck, Vector2(280, 1160), _stone, [LEDGE_LEFT[1]])
	pillar = _part(_deck, Vector2(160, 1160), _stone, [PILLAR])
	# It stands in the lake, so there is more of it below.
	_cut(pillar, _stone, PILLAR_FOOT, Vector2(0, 84))
	pillar.move_child(pillar.get_child(-1), 0)
	_show(false)


## From here on the parts stand for the walls.
func begin() -> void:
	_stone.hide()
	_wall.hide()
	_show(true)


## Give something of the board to a part, so that it goes along.
func take(what: Node, to: Node2D) -> void:
	what.reparent(to, true)


## Under a node of this, in board units: everything that belongs behind the shore line.
func _shore(parent: Node) -> Node2D:
	var frame := Control.new()
	frame.layout_direction = Control.LAYOUT_DIRECTION_LTR
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(-900, -900)
	frame.size = Vector2(2800, LAKE + 900.0)
	parent.add_child(frame)
	var inside := Node2D.new()
	inside.position = -frame.position
	frame.add_child(inside)
	return inside


func water_line() -> Node2D:
	return _deck


func _show(on: bool) -> void:
	_back.visible = on
	_deck.visible = on


func _part(parent: Node2D, pivot: Vector2, from: Sprite2D, outlines: Array) -> Node2D:
	var part := Node2D.new()
	part.set_meta("pivot", pivot)
	part.position = pivot - parent.get_meta("pivot", Vector2.ZERO)
	parent.add_child(part)
	for outline: Array in outlines:
		_cut(part, from, outline)
	return part


func _cut(part: Node2D, from: Sprite2D, outline: Array, shift := Vector2.ZERO) -> void:
	var pivot: Vector2 = part.get_meta("pivot")
	var uv := PackedVector2Array()
	var shape := PackedVector2Array()
	for i in range(0, outline.size(), 2):
		var p := Vector2(outline[i], outline[i + 1])
		uv.append(p - from.position)
		shape.append(p - pivot + shift)
	var piece := Polygon2D.new()
	piece.texture = from.texture
	piece.material = from.material
	piece.polygon = shape
	piece.uv = uv
	part.add_child(piece)
