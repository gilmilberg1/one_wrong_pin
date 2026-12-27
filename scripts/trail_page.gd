class_name TrailPage
extends Node2D
## The levels as one journey: a trail that climbs through four paintings of the owner, from
## the cistern to the daylight. The finger moves the picture, the miner stands at the level
## that the golden pin opens. The places are in TrailMap. It answers with level:n and
## trip:i like the picker of the pause screen, and with walk:i for the next place.

const DOT_STEP := 27.0
const LIT := Color(1.0, 0.88, 0.60)
const AHEAD := Color(0.60, 0.66, 0.74, 0.80)
## Heights below the safe edge, in units of the board.
const PLATE := 194.0
const ROW := 284.0
const HEADER := 336.0
## How far above the lower edge the ways to the neighbours are.
const FOOT := 84.0
const MINER_AWAY := 128.0
## The finger lets go at more than this many units a second: the picture slides on.
const SLIDE := 120.0
const SLOWING := 3.0

var picks: Array[LevelCoin] = []

var _trip: Expedition
var _seat := 0
var _view := Vector2(941, 1672)
var _above := 0.0
## Units of one pixel of the paintings.
var _k := 1.2447
## The row at the upper edge of the screen, in units.
var _at := 0.0
var _speed := 0.0
var _goal := INF
## The finger on the picture: -1 for none. It moves the picture after a few dp only.
var _finger := -1
var _from := Vector2.ZERO
var _last := 0.0
var _moving := false
var _moved := 0.0
var _calm := 0.0
var _time := 0.0
var _region := -1

var _walk := Node2D.new()
var _parts: Array[Node2D] = []
var _art: Array[Texture2D] = [null, null, null, null]
var _dots := Node2D.new()
var _curve: Curve2D
var _legs: Array[float] = []
var _dot: Texture2D
var _crocodile := Node2D.new()
var _lid: Sprite2D
var _miner: Painted
var _header := Node2D.new()
var _plate := Ui.Pill.new("", Vector2(440.0, 78.0), 40)
var _pouch: Sprite2D
var _haul := Ui.label("", 38, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 240.0)
var _fresh := Ui.Pill.new("NEW TRIP", Vector2(206.0, 66.0), 28)
var _lock := Node2D.new()
var _down := _way_pill()
var _up := _way_pill()


static func _file(i: int) -> String:
	return "res://art/trail/part_%d.png" % (i + 1)


func _ready() -> void:
	add_child(_walk)
	for i in 4:
		ResourceLoader.load_threaded_request(_file(i))
		var part := Node2D.new()
		part.name = "Part%d" % (i + 1)
		part.draw.connect(_draw_part.bind(part, i))
		_walk.add_child(part)
		_parts.append(part)
	_crocodile.add_child(Ui.picture(load("res://art/home/crocodile.png")))
	_lid = Ui.picture(load("res://art/home/lid.png"))
	_lid.centered = false
	_lid.position = HomeScreen.PLACES.lid - HomeScreen.PLACES.crocodile - _crocodile.get_child(0).texture.get_size() * 0.5
	_crocodile.add_child(_lid)
	_walk.add_child(_crocodile)
	_dot = load("res://art/trail/dot.png")
	_curve = TrailMap.way(_legs)
	_dots.draw.connect(_draw_dots)
	_walk.add_child(_dots)
	for seat in range(1, 21):
		var coin := LevelCoin.new(seat)
		var shade := Ui.picture(load("res://art/shared/glow_soft.png"), Vector2(0, 46))
		shade.scale = Vector2(190, 74) / shade.texture.get_size()
		shade.modulate = Color(0, 0, 0, 0.85)
		coin.add_child(shade)
		coin.move_child(shade, 0)
		_walk.add_child(coin)
		picks.append(coin)
	_miner = Painted.new("miner", "whistle")
	_walk.add_child(_miner)
	_header.name = "Header"
	_header.draw.connect(_draw_header)
	add_child(_header)
	_plate.position = Vector2(0, PLATE)
	_plate.name = "Plate"
	_header.add_child(_plate)
	_pouch = Ui.picture(load("res://art/expedition/pouch.png"), Vector2(-196, ROW - 6.0), 0.68)
	_header.add_child(_pouch)
	_haul.text_direction = Control.TEXT_DIRECTION_LTR
	Ui.place(_haul, Vector2(-160, ROW))
	_header.add_child(_haul)
	_fresh.name = "Trip"
	_fresh.position = Vector2(124, ROW)
	_header.add_child(_fresh)
	_lock.position = Vector2(0, ROW - 6.0)
	_lock.draw.connect(LevelsPage.draw_lock.bind(_lock))
	_header.add_child(_lock)
	_header.add_child(_down)
	_header.add_child(_up)


## What is still being read belongs to nobody else, so it is taken before it is dropped.
func _exit_tree() -> void:
	for i in 4:
		if _art[i] == null:
			ResourceLoader.load_threaded_get(_file(i))


func _way_pill() -> Ui.Pill:
	var pill := Ui.Pill.new("", Vector2(424.0, 80.0), 32)
	pill.words.position.x += 24.0
	# On a node of its own, or the plate would cover it.
	var arrow := Node2D.new()
	arrow.name = "Arrow"
	pill.add_child(arrow)
	arrow.draw.connect(func() -> void:
		var turn: float = pill.get_meta("turn", 1.0)
		var points := PackedVector2Array()
		for at: Vector2 in [Vector2(-13, -7), Vector2(0, 7), Vector2(13, -7)]:
			points.append(Vector2(-pill.size.x * 0.5 + 48.0, -1.0) + at * Vector2(1.0, turn))
		arrow.draw_polyline(points, Ui.GOLD, 6.0, true))
	return pill


## view is the size of the screen in units, above the part of it over the safe edge.
func fit(view: Vector2, above: float) -> void:
	var middle := (_at + view.y * 0.5) / _k
	_view = view
	_above = above
	_k = maxf(941.0, view.x) / TrailMap.WIDE
	for i in 4:
		_parts[i].scale = Vector2.ONE * _k
		_parts[i].position = Vector2(-TrailMap.WIDE * 0.5, TrailMap.CUTS[i + 1]) * _k
	_dots.queue_redraw()
	_header.queue_redraw()
	for coin in picks:
		coin.position = place(TrailMap.coin(coin.seat))
	_down.position.y = view.y - above - FOOT
	_up.position.y = _down.position.y
	_stand()
	_goal = INF
	_go(middle * _k - view.y * 0.5)
	_look()


func place(row: Vector2) -> Vector2:
	return (row - Vector2(TrailMap.WIDE * 0.5, 0.0)) * _k


func refresh(trip: Expedition, seat: int) -> void:
	var first := _seat != seat
	_trip = trip
	_seat = seat
	for coin in picks:
		coin.dress(trip, coin.seat == seat)
	_dots.queue_redraw()
	for part in _parts:
		part.queue_redraw()
	_region = -1
	_stand()
	if first:
		show_level(seat)
	_look()


func _stand() -> void:
	if _seat == 0:
		return
	var side: int = TrailMap.SIDES[(_seat - 1) / Expedition.ROOMS][(_seat - 1) % Expedition.ROOMS]
	_miner.position = picks[_seat - 1].position + Vector2(side * MINER_AWAY, 58.0)
	_miner.scale = Vector2(-side, 1.0)


## Bring a level into the middle of the free part of the screen, at once.
func show_level(seat: int) -> void:
	_goal = INF
	_speed = 0.0
	_go(_row_for(picks[seat - 1].position.y))
	_look()


## Glide to a place, the way the finger would.
func walk_to(region: int) -> void:
	_speed = 0.0
	var middle := (picks[region * 5].position.y + picks[region * 5 + 4].position.y) * 0.5
	_goal = clampf(_row_for(middle), 0.0, _last_row())


func _row_for(y: float) -> float:
	var top := _above + HEADER
	return y - (top + (_view.y - top - FOOT * 1.6) * 0.5)


func _last_row() -> float:
	return maxf(0.0, TrailMap.TALL * _k - _view.y)


func _go(row: float) -> void:
	_at = clampf(row, 0.0, _last_row())


## --- The finger --------------------------------------------------------------------

## True when the touch only stopped a sliding picture and must not press anything.
func grab(at: Vector2, finger: int) -> bool:
	if _finger != -1:
		return true
	var slides := absf(_speed) > SLIDE or _goal != INF
	_finger = finger
	_from = at
	_last = at.y
	_moving = false
	_moved = 0.0
	_calm = 0.0
	_speed = 0.0
	_goal = INF
	# The buttons that stand still answer at once.
	return slides and at.y > HEADER - 10.0 and not (_down.holds(at, 40.0) or _up.holds(at, 40.0))


## True from the moment on in which the touch is a move and no tap any more.
func drag(at: Vector2, finger: int, slack: float) -> bool:
	if finger != _finger:
		return false
	if not _moving:
		if absf(at.y - _from.y) < slack:
			return false
		_moving = true
		_last = _from.y + signf(at.y - _from.y) * slack
	var step := _last - at.y
	_last = at.y
	_moved += step
	# Past the end it follows less and less.
	if _at + step < 0.0 or _at + step > _last_row():
		step *= 0.35
	_at += step
	_look()
	return true


func release(finger: int) -> void:
	if finger != _finger and finger != -1:
		return
	_finger = -1
	_moving = false
	if absf(_speed) < SLIDE or _calm > 0.08:
		_speed = 0.0


func _process(delta: float) -> void:
	_time += delta
	delta = minf(delta, 0.1)
	if _finger != -1:
		# A finger that rests before it lets go does not throw.
		_calm = 0.0 if _moved != 0.0 else _calm + delta
		if _moving and _moved != 0.0:
			_speed = lerpf(_speed, _moved / delta, 1.0 - exp(-delta * 28.0))
		_moved = 0.0
	else:
		var before := _at
		var over := _at - clampf(_at, 0.0, _last_row())
		if over != 0.0:
			_speed = 0.0
			_at -= over * (1.0 - exp(-delta * 12.0))
			if absf(over) < 0.6:
				_go(_at)
		elif _goal != INF:
			_at = lerpf(_at, _goal, 1.0 - exp(-delta * 5.5))
			if absf(_at - _goal) < 0.6:
				_at = _goal
				_goal = INF
		elif _speed != 0.0:
			_at += _speed * (1.0 - exp(-SLOWING * delta)) / SLOWING
			_speed *= exp(-SLOWING * delta)
			if absf(_speed) < 12.0:
				_speed = 0.0
			if _at < 0.0 or _at > _last_row():
				_go(_at)
				_speed = 0.0
		if _at != before:
			_look()
	for i in 4:
		if _art[i] == null and ResourceLoader.load_threaded_get_status(_file(i)) == ResourceLoader.THREAD_LOAD_LOADED:
			_take(i)
	var calm := 0.25 if Fx.calm else 1.0
	_crocodile.position = place(TrailMap.CROCODILE) + Vector2(0.0, sin(_time * 1.45) * 2.6 * calm)
	_lid.visible = fmod(_time + 1.2, 4.3) < 0.13
	if _seat > 0:
		picks[_seat - 1].breathe(_time)


## --- The picture --------------------------------------------------------------------

## Everything that depends on where the picture stands.
func _look() -> void:
	_walk.position.y = -_above - _at
	for i in 4:
		var seen: bool = TrailMap.CUTS[i] * _k > _at - 20.0 and TrailMap.CUTS[i + 1] * _k < _at + _view.y + 20.0
		_parts[i].visible = seen
		if seen and _art[i] == null and _seat > 0:
			_take(i)
	for coin in picks:
		# It goes before it would lie under the words of the heading or the ways below.
		var shown := _shown(coin.position.y - _at - _above)
		coin.visible = shown > 0.0
		coin.fade(shown)
	if _seat > 0:
		_miner.visible = picks[_seat - 1].visible
		_miner.modulate.a = picks[_seat - 1].modulate.a
	var region := TrailMap.region_of((_at + _above + HEADER + (_view.y - _above - HEADER) * 0.45) / _k)
	if region != _region and _trip != null:
		_name(region)


## How clearly a coin shows at a height below the safe edge, from 0 to 1.
func _shown(y: float) -> float:
	var foot := _down.position.y
	return smoothstep(HEADER - 40.0, HEADER + 40.0, y) * (1.0 - smoothstep(foot - 80.0, foot, y))


func _take(i: int) -> void:
	_art[i] = ResourceLoader.load_threaded_get(_file(i))
	_parts[i].queue_redraw()


## The header tells about the place in view.
func _name(region: int) -> void:
	_region = region
	var open := _is_open(region)
	_plate.words.text = Expedition.TRIP_NAMES[region]
	_plate.lit = (_seat - 1) / Expedition.ROOMS == region
	_plate.words.label_settings = Ui._look(40, Ui.GOLD if _plate.lit else (Ui.CREAM if open else Ui.DIM))
	_haul.text = "%d / %d" % [_trip.data.hauls[region], _trip.haul_goal(region)]
	_haul.visible = open
	_pouch.visible = open
	_fresh.visible = open
	_lock.visible = not open
	_down.visible = region > 0
	_up.visible = region < 3
	_down.position.x = -224.0 if _up.visible else 0.0
	_up.position.x = 224.0 if _down.visible else 0.0
	for pill: Ui.Pill in [_down, _up]:
		var to := region + (1 if pill == _up else -1)
		if pill.visible:
			pill.words.text = Expedition.TRIP_NAMES[to]
			pill.set_meta("to", to)
			pill.set_meta("turn", -1.0 if pill == _up else 1.0)
			pill.get_node("Arrow").queue_redraw()


func _is_open(trip: int) -> bool:
	return Progress.is_open(trip * Expedition.ROOMS + 1)


func _tint(region: int) -> Color:
	return Color.WHITE if _is_open(region) else Color(0.66, 0.70, 0.78)


## One painting. A place that is still locked lies in a dimmer light, and the light
## changes in the dark of the rock between two places.
func _draw_part(part: Node2D, i: int) -> void:
	if _art[i] == null:
		return
	var tall: float = TrailMap.CUTS[i] - TrailMap.CUTS[i + 1]
	var full := _art[i].get_size()
	# The picture holds a few rows of its neighbours.
	var first := TrailMap.LAP if i < 3 else 0.0
	var own := _tint(i)
	var rows := [0.0, 170.0, tall - 170.0, tall]
	var tints := [own.lerp(_tint(mini(i + 1, 3)), 0.5), own, own, own.lerp(_tint(maxi(i - 1, 0)), 0.5)]
	rows[0] -= first
	rows[3] += TrailMap.LAP if i > 0 else 0.0
	for n in 3:
		var points := PackedVector2Array([Vector2(0, rows[n]), Vector2(full.x, rows[n]), Vector2(full.x, rows[n + 1]), Vector2(0, rows[n + 1])])
		var where := PackedVector2Array()
		for point in points:
			where.append((point + Vector2(0, first)) / full)
		part.draw_polygon(points, PackedColorArray([tints[n], tints[n], tints[n + 1], tints[n + 1]]), where, _art[i])


func _draw_dots() -> void:
	var size := _dot.get_size() * 0.5
	var leg := 0
	var full := _curve.get_baked_length()
	var step := DOT_STEP
	var at := step * 0.5
	while at < full:
		while leg < _legs.size() and at > _legs[leg]:
			leg += 1
		var spot := place(_curve.sample_baked(at, true))
		var near := INF
		for n: int in [leg - 1, leg]:
			if n >= 0 and n < picks.size():
				near = minf(near, spot.distance_to(picks[n].position))
		if near > 70.0:
			var open := leg < 20 and Progress.is_open(leg + 1) and Progress.is_open(maxi(leg, 1))
			_dots.draw_texture_rect(_dot, Rect2(spot - size * 0.5, size), false, LIT if open else AHEAD)
		at += step


func _draw_header() -> void:
	var half := _view.x * 0.5 + 2.0
	var dark := Color(0.010, 0.024, 0.048)
	_shade(half, -_above - 2.0, 230.0, Color(dark, 0.94), Color(dark, 0.80))
	_shade(half, 230.0, HEADER + 74.0, Color(dark, 0.80), Color(dark, 0.0))
	var low := _view.y - _above
	_shade(half, low - 250.0, low + 2.0, Color(dark, 0.0), Color(dark, 0.90))


func _shade(half: float, from: float, to: float, a: Color, b: Color) -> void:
	_header.draw_polygon(PackedVector2Array([Vector2(-half, from), Vector2(half, from), Vector2(half, to), Vector2(-half, to)]), PackedColorArray([a, a, b, b]))


## --- Touch --------------------------------------------------------------------------

func button_at(at: Vector2, reach: float) -> String:
	for pill: Ui.Pill in [_down, _up]:
		if pill.holds(at, reach):
			return "walk:%d" % pill.get_meta("to")
	if _fresh.holds(at, reach):
		return "trip:%d" % _region
	# Nothing can be pressed through the header.
	if at.y < HEADER - 10.0:
		return ""
	var best := ""
	var near := maxf(66.0, reach)
	for coin in picks:
		var away := (at - _walk.position).distance_to(coin.position)
		if away < near and _shown(coin.position.y - _at - _above) > 0.4:
			near = away
			best = "level:%d" % coin.seat if Progress.is_open(coin.seat) else ""
	return best


func target(button: String) -> Node2D:
	var i := int(button.get_slice(":", 1))
	match button.get_slice(":", 0):
		"walk":
			return _up if _up.visible and _up.get_meta("to") == i else _down
		"trip":
			return _fresh
	return picks[i - 1]


func rest_size(position_shown: int) -> float:
	return LevelCoin.rest_size(position_shown == _seat)
