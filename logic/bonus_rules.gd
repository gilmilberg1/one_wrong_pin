extends RefCounted
## The bonus rooms, without any drawing: which pin blocks which, what is still
## needed, and what a win is worth. The layouts lie in logic/bonus.json and come
## from tools/bonus/jams.py. A state is the list of pins that are out, in order.
##
## The rule: a ring slides out along its own rod until it has left the board. Any
## other pin that is still in and reaches into that strip blocks it. A blocked
## pull changes nothing but the clock.

const FILE := "res://logic/bonus.json"
## Painted ring radius and half a rod, in board units, and the slack of a contact.
const RING := 31.0
const ROD := 9.0
const SLACK := 2.0
## Longer than any way off the board.
const FAR := 2600.0

static var _rooms: Array = []


static func rooms() -> Array:
	if _rooms.is_empty():
		_rooms = JSON.parse_string(FileAccess.get_file_as_string(FILE)).rooms
		for item: Dictionary in _rooms:
			for key: String in ["id", "after", "seconds"]:
				item[key] = int(item[key])
	return _rooms


static func room(id: int) -> Dictionary:
	return rooms()[id - 1]


## The bonus room that follows a place in the campaign, or 0.
static func after(seat: int) -> int:
	for item: Dictionary in rooms():
		if item.after == seat:
			return item.id
	return 0


static func ring_of(pin: Array) -> Vector2:
	return Vector2(pin[0], pin[1])


static func tip_of(pin: Array) -> Vector2:
	return Vector2(pin[2], pin[3])


## How far one pin slides before it meets another, or -1 when it passes.
static func meets(moving: Array, other: Array) -> float:
	var from := ring_of(moving)
	var way := (from - tip_of(moving)).normalized()
	var a := ring_of(other)
	var b := tip_of(other)
	var reach := RING + ROD - SLACK
	var best := FAR
	best = minf(best, _circle(from, way, a, RING * 2.0 - SLACK))
	best = minf(best, _circle(from, way, a, reach))
	best = minf(best, _circle(from, way, b, reach))
	# The two long sides of the rod.
	var along := (b - a).normalized()
	var side := along.orthogonal()
	var across := way.dot(side)
	if absf(across) > 0.000001:
		for edge: float in [-reach, reach]:
			var t := (edge - (from - a).dot(side)) / across
			var at := (from + way * t - a).dot(along)
			if t >= 0.0 and at >= 0.0 and at <= a.distance_to(b):
				best = minf(best, t)
	return best if best < FAR else -1.0


## Where a ray enters a circle, FAR when it never does.
static func _circle(from: Vector2, way: Vector2, centre: Vector2, radius: float) -> float:
	var to := centre - from
	var along := to.dot(way)
	var off := to.length_squared() - along * along
	if off >= radius * radius:
		return FAR
	var t := along - sqrt(radius * radius - off)
	if t >= 0.0:
		return t
	return 0.0 if to.length() < radius else FAR


## The first pin in the way of another: {"by": ID, "at": distance}, empty when free.
static func blocker(id: int, out: Array, pin: String) -> Dictionary:
	var pins: Dictionary = room(id).pins
	var found := {}
	for other: String in pins:
		if other == pin or other in out:
			continue
		var at := meets(pins[pin], pins[other])
		if at >= 0.0 and (found.is_empty() or at < found.at):
			found = {"by": other, "at": at}
	return found


## Every pin that still has to go: those that hold the hero, and what blocks them.
static func needed(id: int, out: Array) -> Array:
	var pins: Dictionary = room(id).pins
	var todo: Array = room(id).holds.filter(func(pin: String) -> bool: return pin not in out)
	var found: Array = []
	while not todo.is_empty():
		var pin: String = todo.pop_back()
		if pin in found:
			continue
		found.append(pin)
		for other: String in pins:
			if other != pin and other not in out and meets(pins[pin], pins[other]) >= 0.0:
				todo.append(other)
	return found


static func is_won(id: int, out: Array) -> bool:
	return room(id).holds.all(func(pin: String) -> bool: return pin in out)


## A good next pull, or an empty string.
static func hint(id: int, out: Array) -> String:
	for pin: String in room(id).pins:
		if pin in needed(id, out) and blocker(id, out, pin).is_empty():
			return pin
	return ""


## Gold for a win with this share of the time left.
static func prize(balance: Balance, left: float) -> Dictionary:
	var speed := roundi(balance.bonus_speed * clampf(left, 0.0, 1.0))
	return {"win": balance.bonus_win, "speed": speed, "gold": balance.bonus_win + speed}
