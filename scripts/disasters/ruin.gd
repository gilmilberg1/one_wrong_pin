class_name Ruin
extends Node2D
## The masonry of board 13 as single stones that come down one after the other. Every
## stone is a function of one time value, so a pause holds them all and a skip runs
## them to the end. Nothing lands on anybody.

const PULL := 2300.0
## Board height of the heap that is left.
const HEAP := 1470.0

## Seconds from the first stone to the last one at rest.
var lasts := 0.0
var _stones: Array[Dictionary] = []
## Stones that lie in front of the crocodile and the stump.
var _near := Node2D.new()


## Cut everything out of the painted wall. Hidden until begin.
func build(wall: Sprite2D, front: Node2D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 13
	front.add_child(_near)
	front.move_child(_near, 0)
	_piece(wall, RuinMap.STUMP, self)
	var all: Array = RuinMap.STONES + [RuinMap.KEYSTONE, RuinMap.PILLAR_LEFT, RuinMap.PILLAR_RIGHT]
	for i in all.size():
		var outline: Array = all[i]
		var stone := _piece(wall, outline, self)
		var at: Vector2 = stone.position
		var key: bool = outline == RuinMap.KEYSTONE
		# From the arch down and outwards, the ledges beside him last.
		var late := 0.0 if key else 0.42 + 0.62 * clampf((at.y - 170.0) / 1000.0, 0.0, 1.0) + absf(at.x - 470.0) / 470.0 * 0.22 + dice.randf_range(-0.07, 0.07)
		if at.y > 1160.0:
			late = 1.26 + dice.randf_range(0.0, 0.22)
		_stones.append({"node": stone, "from": at, "late": late, "drift": (at.x - 470.0) * 0.10 + dice.randf_range(-46.0, 46.0),
			"solid": i in RuinMap.SOLID,
			# Slivers hardly turn, so that no two of them can lie across each other.
			"turn": dice.randf_range(-1.5, 1.5) if i in RuinMap.SOLID else dice.randf_range(-0.2, 0.2), "to": INF, "lean": 0.0})
	# Some stay where they fell, the largest ones, spread over the width.
	var pile := _stones.filter(func(stone: Dictionary) -> bool: return stone.solid)
	pile.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.from.y > b.from.y)
	var slots := mini(pile.size(), 26)
	for i in slots:
		var stone: Dictionary = pile[i]
		stone.to = HEAP + 34.0 * (i % 3) + dice.randf_range(-12.0, 12.0)
		stone.x = lerpf(20.0, 921.0, (fmod(i * 0.618, 1.0))) + dice.randf_range(-14.0, 14.0)
		stone.lean = dice.randf_range(-0.5, 0.5)
		stone.node.reparent(_near, false)
	for stone in _stones:
		lasts = maxf(lasts, stone.late + _fall(stone) + 0.1)
	visible = false
	_near.visible = false


func _piece(wall: Sprite2D, outline: Array, to: Node) -> Polygon2D:
	var points := PackedVector2Array()
	var middle := Vector2.ZERO
	for i in range(0, outline.size(), 2):
		points.append(Vector2(outline[i], outline[i + 1]))
		middle += points[-1]
	middle /= points.size()
	var piece := Polygon2D.new()
	piece.texture = wall.texture
	piece.material = wall.material
	var uv := PackedVector2Array()
	var shape := PackedVector2Array()
	for p in points:
		uv.append(p - wall.position)
		shape.append(p - middle)
	piece.polygon = shape
	piece.uv = uv
	piece.position = middle
	to.add_child(piece)
	return piece


func _fall(stone: Dictionary) -> float:
	return sqrt(2.0 * maxf(minf(stone.to, 2100.0) - stone.from.y, 1.0) / PULL)


func begin(wall: Sprite2D) -> void:
	wall.hide()
	show()
	_near.show()


## Where every stone is after so many seconds.
func at_time(t: float) -> void:
	for stone in _stones:
		var node: Polygon2D = stone.node
		var since: float = t - stone.late
		if since <= 0.0:
			# It shivers before it lets go.
			var fear := clampf(1.0 + since * 3.0, 0.0, 1.0)
			node.position = stone.from + Vector2(sin(t * 83.0 + stone.from.y), cos(t * 71.0 + stone.from.x)) * 3.2 * fear
			continue
		var whole := _fall(stone)
		var share := minf(since / whole, 1.0)
		var y: float = stone.from.y + 0.5 * PULL * minf(since, whole) * minf(since, whole)
		if stone.to == INF:
			node.position = Vector2(stone.from.x + stone.drift * share, y)
			node.rotation = stone.turn * share
			node.visible = share < 1.0
			continue
		var bounce := 0.0
		if since > whole:
			var after := (since - whole) / 0.22
			bounce = 22.0 * sin(clampf(after, 0.0, 1.0) * PI)
		node.position = Vector2(lerpf(stone.from.x, stone.x, share), y - bounce)
		node.rotation = lerpf(0.0, stone.lean, share)
