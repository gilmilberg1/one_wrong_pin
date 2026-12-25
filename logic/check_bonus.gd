extends SceneTree
## Proves the eight bonus rooms: every one can be won, only free pins move, no two
## rooms hold the same jam, and everything stays apart and large enough to touch.
## What blocks is measured here a second time, by walking, not by formula.
## godot --headless --path . --script logic/check_bonus.gd

const Rules := preload("res://logic/bonus_rules.gd")
## A phone board is 360 dp wide.
const DP := 941.0 / 360.0
const SEATS := [3, 5, 8, 10, 13, 15, 18, 20]

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	var seen := {}
	check(Rules.rooms().size() == 8, "There are not eight bonus rooms")
	for id in range(1, 9):
		var room := Rules.room(id)
		check(room.id == id and room.after == SEATS[id - 1] and Rules.after(SEATS[id - 1]) == id, "Room %d has the wrong place" % id)
		var graph := _jam(id, room.pins)
		_solve(id, room, graph)
		_space(id, room.pins)
		var shape := _shape(graph, room)
		check(not seen.has(shape), "Rooms %d and %d hold the same jam" % [id, seen.get(shape, 0)])
		seen[shape] = id
	check(Rules.after(1) == 0 and Rules.after(4) == 0, "A bonus room comes where none belongs")
	print("Bonus rule failures = ", errors)
	quit(1 if errors else 0)


## Walk every ring off the board in half steps and compare with the formula.
func _jam(id: int, pins: Dictionary) -> Dictionary:
	var graph := {}
	for pin: String in pins:
		graph[pin] = []
		var from := Rules.ring_of(pins[pin])
		var way := (from - Rules.tip_of(pins[pin])).normalized()
		for other: String in pins:
			if other == pin:
				continue
			var a := Rules.ring_of(pins[other])
			var b := Rules.tip_of(pins[other])
			var hit := -1.0
			var s := 0.0
			while s < 2400.0:
				var at := from + way * s
				if at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)) < Rules.RING + Rules.ROD - Rules.SLACK or at.distance_to(a) < Rules.RING * 2.0 - Rules.SLACK:
					hit = s
					break
				s += 0.5
			var said := Rules.meets(pins[pin], pins[other])
			check((hit < 0.0) == (said < 0.0) and absf(hit - said) < 1.6, "Room %d: %s meets %s at %.1f, the rules say %.1f" % [id, pin, other, hit, said])
			if hit >= 0.0:
				graph[pin].append(other)
	return graph


## Every order that the jam allows, from every position it can reach.
func _solve(id: int, room: Dictionary, graph: Dictionary) -> void:
	var names: Array = room.pins.keys()
	var todo := [[]]
	var known := {}
	var orders := 0
	while not todo.is_empty():
		var out: Array = todo.pop_back()
		var key := ",".join(names.filter(func(pin: String) -> bool: return pin in out))
		if known.has(key):
			continue
		known[key] = true
		var free: Array = names.filter(func(pin: String) -> bool:
			return pin not in out and graph[pin].all(func(other: String) -> bool: return other in out))
		for pin: String in names:
			if pin not in out:
				check(Rules.blocker(id, out, pin).is_empty() == (pin in free), "Room %d: %s after %s is judged wrong" % [id, pin, out])
		if Rules.is_won(id, out):
			orders += 1
			continue
		check(not free.is_empty(), "Room %d can jam for good after %s" % [id, out])
		var clue := Rules.hint(id, out)
		check(clue in free and clue in Rules.needed(id, out), "Room %d has no good hint after %s" % [id, out])
		for pin: String in free:
			todo.append(out + [pin])
	# Only following the hints takes as many pulls as there are needed pins.
	var way: Array = []
	var par := Rules.needed(id, []).size()
	while not Rules.is_won(id, way) and way.size() < 20:
		way.append(Rules.hint(id, way))
	check(way.size() == par, "Room %d takes %d pulls, not %d" % [id, way.size(), par])
	var shut: int = names.filter(func(pin: String) -> bool: return not graph[pin].is_empty()).size()
	check(shut >= names.size() - 3, "Room %d is hardly jammed" % id)
	print("Room %d  %-7s  pins %d  needed %d  free at first %d  positions %d  way %s" % [id, room.world, names.size(), par, names.size() - shut, known.size(), " ".join(way)])


func _space(id: int, pins: Dictionary) -> void:
	var names: Array = pins.keys()
	for i in names.size():
		var a: Array = pins[names[i]]
		for corner: Vector2 in [Rules.ring_of(a), Rules.tip_of(a)]:
			check(Rect2(30, 290, 881, 965).has_point(corner), "Room %d: %s leaves the picture" % [id, names[i]])
		for part: Array in Rules.room(id).get("long", []):
			check(not _crosses(a, part), "Room %d: %s lies across a long part of the scenery" % [id, names[i]])
		for j in i:
			var b: Array = pins[names[j]]
			var apart := Rules.ring_of(a).distance_to(Rules.ring_of(b))
			check(apart >= 48.0 * DP, "Room %d: rings %s and %s are %.1f dp apart" % [id, names[i], names[j], apart / DP])
			check(Geometry2D.segment_intersects_segment(Rules.ring_of(a), Rules.tip_of(a), Rules.ring_of(b), Rules.tip_of(b)) == null, "Room %d: %s and %s cross" % [id, names[i], names[j]])


## A pin that sticks out on both sides of a bridge, a rope or a post reads as a
## cross. It may end there or run along it.
func _crosses(pin: Array, part: Array) -> bool:
	var ring := Rules.ring_of(pin)
	var tip := Rules.tip_of(pin)
	var out := (ring - tip).normalized()
	var from := Vector2(part[0], part[1])
	var to := Vector2(part[2], part[3])
	var side := (to - from).normalized().orthogonal()
	var a := (tip - out * 8.0 - from).dot(side)
	var b := (ring + out * Rules.RING - from).dot(side)
	if a * b >= 0.0 or minf(absf(a), absf(b)) <= part[4] - 14.0 or absf(out.dot(side)) <= sin(deg_to_rad(25.0)):
		return false
	var at := (tip.lerp(ring, a / (a - b)) - from).dot((to - from).normalized())
	return at > -25.0 and at < from.distance_to(to) + 25.0


## The jam without names, so that two rooms can be compared: the smallest text
## over a refinement of who blocks whom.
func _shape(graph: Dictionary, room: Dictionary) -> String:
	var mark := {}
	for pin: String in graph:
		mark[pin] = "h" if pin in room.holds else "f"
	for step in 5:
		var next := {}
		for pin: String in graph:
			var down: Array = graph[pin].map(func(other: String) -> String: return mark[other])
			var up: Array = graph.keys().filter(func(other: String) -> bool: return pin in graph[other]).map(func(other: String) -> String: return mark[other])
			down.sort()
			up.sort()
			next[pin] = ("%s<%s>%s" % [mark[pin], down, up]).sha1_text()
		mark = next
	var all: Array = mark.values()
	all.sort()
	return "".join(all)
