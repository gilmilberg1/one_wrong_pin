class_name Ruin
extends Node2D
## Room 13 in a few large parts that come down one after the other. Every part is cut
## out of the painted walls, falls as one piece and goes under in the lake, so that the
## eye can follow it. What to drop, and when, is up to collapse.gd.
##
## The painted back wall has the outline of a cross. It never stands there alone: its
## upper half belongs to the tower, and the wall of the den goes down before the tower does.

## Surface of the painted lake in board units. The front half of the painting hides what
## is below it, see main.gd.
const LAKE := 1441.0

## The same walls, broken where they part. tools/art/level_13/painted.py makes them.
const STONE := preload("res://art/cave_13/masonry_ruin.png")

const KEYSTONE := [418, 178, 524, 178, 510, 268, 498, 296, 440, 296, 430, 268]
const TOWER := [
	[470, 300, 438, 292, 426, 180, 88, 180, 88, 760, 0, 820, 0, 862, 285, 862, 306, 926, 470, 930],
	[470, 300, 500, 292, 516, 180, 846, 180, 846, 760, 941, 820, 941, 862, 655, 862, 634, 924, 470, 930],
]
## The feet of the funnel break off first. On a tower that lies on its side they would
## stand across it.
const FEET := [[306, 926, 316, 980, 316, 1135, 470, 1135, 470, 930], [634, 924, 616, 980, 616, 1135, 470, 1135, 470, 930]]
const TOWER_BACK := [55, 270, 880, 270, 880, 924, 790, 933, 720, 923, 610, 934, 520, 924, 420, 935, 330, 925, 240, 934, 150, 924, 55, 931]
## What the back wall has behind the column on the right. It goes with the column's ledge.
const HALL_RIGHT := [720, 880, 885, 880, 885, 1184, 720, 1184]
const DEN_BACK := [262, 1180, 656, 1180, 656, 1440, 262, 1440]
const COLUMN_RIGHT := [812, 862, 935, 862, 935, 1170, 848, 1170, 848, 1130, 812, 980]
const COLUMN_LEFT := [0, 862, 108, 862, 108, 980, 82, 1130, 82, 1170, 0, 1170]
const LEDGE_RIGHT := [600, 1150, 848, 1150, 848, 1170, 941, 1170, 941, 1446, 600, 1446]
## Down the middle of the crack in the left ledge. Its lit corner is the last pillar.
const CRACK := [96, 1140, 95, 1176, 94, 1207, 84, 1214, 83, 1276, 128, 1290, 133, 1340, 128, 1376, 150, 1396, 147, 1450]

var tower: Node2D
var keystone: Node2D
var feet: Array[Node2D] = []
var column: Node2D
var vault: Node2D
var hall: Node2D
var hall_right: Node2D
var den: Node2D
var den_back: Node2D
var outer: Node2D
var pillar: Node2D

var _back := Node2D.new()
var _deck := Node2D.new()
var _wall: Sprite2D
var _stone: Sprite2D


## Cut everything, out of sight. The board still shows the whole walls.
func build(board: Node2D) -> void:
	_stone = board._stone
	_wall = board._wall
	board.get_node("Scenery").add_child(_back)
	board.get_node("Masonry").add_child(_deck)
	hall_right = _part(_back, Vector2(800, 1184))
	_cut(hall_right, _wall.texture, HALL_RIGHT)
	hall = _part(_back, Vector2(467, 1184))
	_picture(hall, preload("res://art/cave_13/hall.png"), Vector2(50, 862))
	hall.modulate = Color(0.30, 0.27, 0.27)
	den_back = _part(_back, Vector2(456, 1180))
	_cut(den_back, _wall.texture, DEN_BACK)
	den = _part(_back, Vector2.ZERO)
	_picture(den, preload("res://art/cave_13/slab.png"), Vector2(256, 1343))
	tower = _part(_deck, Vector2(604, 1130))
	_cut(tower, _wall.texture, TOWER_BACK)
	keystone = _part(tower, Vector2(470, 236))
	_cut(keystone, STONE, KEYSTONE)
	for half: Array in TOWER:
		_cut(tower, STONE, half)
	for foot: Array in FEET:
		var part := _part(tower, Vector2(350 if feet.is_empty() else 590, 960))
		_cut(part, STONE, foot)
		feet.append(part)
	vault = _part(_deck, Vector2(780, 1160))
	_cut(vault, STONE, LEDGE_RIGHT)
	column = _part(vault, Vector2(852, 1164))
	_cut(column, STONE, COLUMN_RIGHT)
	outer = _part(_deck, Vector2(40, 1170))
	var other := CRACK.duplicate()
	other.append_array([0, 1450, 0, 1140])
	_cut(outer, STONE, other)
	_cut(outer, STONE, COLUMN_LEFT)
	pillar = _part(_deck, Vector2(180, 1160))
	_cut(pillar, STONE, CRACK + [330, 1450, 330, 1140])
	_show(false)


## From here on the parts stand for the walls.
func begin() -> void:
	_stone.hide()
	_wall.hide()
	_show(true)


## Give something of the board to a part, so that it goes along.
func take(what: Node, to: Node2D) -> void:
	what.reparent(to, true)


## Let something of the tower fall by itself, behind the crocodile.
func let_go(what: Node) -> void:
	what.reparent(_back, true)


func _show(on: bool) -> void:
	_back.visible = on
	_deck.visible = on


func _part(parent: Node2D, pivot: Vector2) -> Node2D:
	var part := Node2D.new()
	part.set_meta("pivot", pivot)
	part.position = pivot - parent.get_meta("pivot", Vector2.ZERO)
	parent.add_child(part)
	return part


func _picture(part: Node2D, art: Texture2D, at: Vector2) -> void:
	var item := Sprite2D.new()
	item.texture = art
	item.centered = false
	item.position = at - part.get_meta("pivot")
	part.add_child(item)


func _cut(part: Node2D, art: Texture2D, outline: Array) -> void:
	var walls := art == STONE
	var from: Sprite2D = _stone if walls else _wall
	var pivot: Vector2 = part.get_meta("pivot")
	var uv := PackedVector2Array()
	var shape := PackedVector2Array()
	for i in range(0, outline.size(), 2):
		var p := Vector2(outline[i], outline[i + 1])
		uv.append(p - from.position)
		shape.append(p - pivot)
	var piece := Polygon2D.new()
	piece.texture = art
	piece.material = from.material
	piece.polygon = shape
	piece.uv = uv
	part.add_child(piece)
