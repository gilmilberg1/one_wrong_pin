extends SceneTree
## The look ahead of a held pin, and the pins that wait for the first win.
## Every ghost and every figure is a promise: the thing itself has to pass that place
## when the pin is really pulled, in every position a player can reach.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_glimpse.gd
## Boards after -- check only those, and the word looks leaves the pulls out.

const Rules := preload("res://logic/expedition_rules.gd")

## What has to be pulled before the first extra pin of a room is there.
const BEFORE := {14: ["stop", "key"], 120: ["stop", "bait", "cage", "lava", "water", "scout"]}
var errors := 0
var looks := 0
var pulls := 0
var truth := true
## How far from the promised place a thing may pass, in board units.
const NEAR := 40.0
var main: Main


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	HomeScreen.offered = false
	Progress.path = "user://test_glimpse_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	_run()


func _run() -> void:
	await process_frame
	var some: Array = []
	for token in OS.get_cmdline_user_args():
		if token == "looks":
			truth = false
		else:
			some.append(int(token))
	for id: int in Campaign.ORDER if some.is_empty() else some:
		if id in Extras.LATER:
			_forget()
			await _first_time(id)
			if Rules.EXTRA.has(id):
				await _old_try(id)
			_forget()
			Progress.record(id, 9, false)
		await _every_look(id)
	_forget()
	print("Looks = ", looks, " | Pulls = ", pulls, " | Glimpse failures = ", errors)
	quit(1 if errors else 0)


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)


func _open(id: int) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.start_board = id
	root.add_child(main)
	await _frames(12)


func _close() -> void:
	main.free()
	await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## Nobody who has not won it sees more than the rescue, and hints know that.
func _first_time(id: int) -> void:
	await _open(id)
	for pin in main.board.pins:
		check(pin.pin_id not in Rules.EXTRA.get(id, []), "%d shows %s too early" % [id, pin.pin_id])
		check(not pin.silver, "%s is not an extra" % pin.pin_id)
	for trap_id: String in Extras.TRAPS.get(id, []):
		var trap := main.board.pin(trap_id)
		check(not trap.active and not trap.visible, "%d shows its trap before the first win" % id)
	var way: Array = main.board.plan().path
	check(not way.is_empty(), "%d has no plan" % id)
	check(main._left(main.board.plan()) == "", "%d speaks of something that is not in view" % id)
	for pin_id: String in way:
		check(main.board.pin(pin_id) != null, "%d has a hint for a hidden pin" % id)
		await main.board.pull(pin_id)
	check(main.board.state.status == "won", "%d cannot be won with the pins in view" % id)
	check(main.trip.stars(id) == 3, "%d gave %d stars" % [id, main.trip.stars(id)])
	await _frames(20)
	await _close()
	# The same save again: now they are there, and silver.
	await _open(id)
	for pin_id: String in Rules.EXTRA.get(id, []):
		check(main.board.pin(pin_id) != null and main.board.pin(pin_id).silver, "%d keeps %s back after a win" % [id, pin_id])
	for trap_id: String in Extras.TRAPS.get(id, []):
		var trap := main.board.pin(trap_id)
		check(trap.active and trap.visible and trap.silver, "%d keeps its trap back after a win" % id)
	await _close()


## A try saved in the middle with a silver pin pulled, before the room was ever won.
func _old_try(id: int) -> void:
	_forget()
	var trip := Expedition.new()
	trip.open()
	trip.jump(Campaign.position_of(id))
	var extra: String = Rules.EXTRA[id].filter(func(pin: String) -> bool: return pin != "tray")[0]
	for pin_id: String in BEFORE.get(id, []) + [extra]:
		trip.pull(trip.state(), pin_id)
	check(trip.stars(id) == 0, "The old try is not fresh")
	Progress.set_current(Campaign.position_of(id))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(12)
	var left := 600
	while main._changing and left > 0:
		left -= 1
		await process_frame
	check(main.board.level == id, "The old try opened board %d" % main.board.level)
	check(main.board.pin(extra) != null and main.board.pin(extra).pulled and extra in main.board.state.open, "%d lost the pull of an older build" % id)
	await _close()


## Hold every pin in every position that can be reached and still be played.
func _every_look(id: int) -> void:
	var queue: Array = [[]]
	var seen := {}
	_kept.clear()
	while not queue.is_empty():
		var way: Array = queue.pop_front()
		var s := Rules.replay(id, "none", way)
		if s.status != "playing" or seen.has(Rules.key(s)):
			continue
		seen[Rules.key(s)] = true
		for pin_id: String in Rules.pins(id):
			if Rules.available(s, pin_id):
				queue.append(way + [pin_id])
		await _look_at(id, way)


func _stand(id: int, way: Array) -> Board:
	var board: Board = (load(Campaign.SCENES[id]) as PackedScene).instantiate()
	root.add_child(board)
	Engine.time_scale = 6.0
	for pin_id: String in way:
		await board.pull(pin_id)
	Engine.time_scale = 1.0
	return board


## Promises that were kept before, so that the same pull is not played twice.
var _kept := {}


## Pull it, and see whether everything that was promised comes by.
func _hold_to_it(id: int, way: Array, pin_id: String, claims: Array) -> void:
	pulls += 1
	var board := await _stand(id, way)
	var things := []
	for claim: Array in claims:
		things.append([_child(board, claim[0]), claim[1], claim[2], INF])
	Engine.time_scale = 1.6
	board.pull(pin_id)
	while board.busy:
		for item: Array in things:
			if is_instance_valid(item[0]) and (item[0] as Node2D).is_inside_tree():
				var at: Vector2 = board.global_transform.affine_inverse() * (item[0] as Node2D).global_transform * (item[1] as Vector2)
				item[3] = minf(item[3], at.distance_to(item[2]))
		await process_frame
	Engine.time_scale = 1.0
	for i in things.size():
		check(things[i][3] < NEAR, "%d: %s after %s promises %s at %s, it stays %.0f away" % [id, pin_id, way, claims[i][3], claims[i][2], things[i][3]])
	board.free()
	await process_frame


## Names that the engine makes up differ between two boards, places in the tree do not.
func _way_to(board: Board, node: Node) -> Array:
	var way := []
	while node != board:
		way.push_front(node.get_index())
		node = node.get_parent()
	return way


func _child(board: Board, way: Array) -> Node:
	var node: Node = board
	for index: int in way:
		node = node.get_child(index)
	return node


func _look_at(id: int, way: Array) -> void:
	var board := await _stand(id, way)
	var promises := {}
	for pin in board.pins:
		if pin.pulled or not pin.active:
			continue
		looks += 1
		var before := _picture(board)
		var state := board.state.duplicate(true)
		board.preview(pin, 0.0)
		await _frames(24)
		check(board.sight.visible and board.sight.dark == 1.0, "%s after %s shows nothing" % [pin.pin_id, way])
		check(not board.sight._marks.ways.is_empty(), "%s after %s has no way" % [pin.pin_id, way])
		for item: Array in board.sight._marks.ways:
			for at: Vector2 in item[0]:
				check(at.is_finite() and Rect2(0, 300, 941, 1200).has_point(at), "%s after %s leads out of the picture" % [pin.pin_id, way])
		var claims := []
		var name := pin.pin_id + str(Rules.apply_pin(board.state, pin.pin_id).status)
		for claim: Array in board.sight.claims:
			claims.append([_way_to(board, claim[0]), claim[1], claim[2], str(board.get_path_to(claim[0]))])
			name += "|%s %s" % [claims[-1][0], (claim[2] as Vector2).snapped(Vector2(8, 8))]
		if not _kept.has(name):
			_kept[name] = true
			promises[pin.pin_id] = claims
		board.relax()
		await _frames(16)
		check(not board.sight.visible and board.sight._groups.is_empty(), "%s after %s stays in view" % [pin.pin_id, way])
		# Dust that was still in the air may go meanwhile, nothing new may come.
		var fresh := _picture(board).filter(func(path: String) -> bool: return path not in before)
		check(board.state == state and fresh.is_empty(), "%s after %s changed the board: %s" % [pin.pin_id, way, fresh])
	board.free()
	await process_frame
	if truth:
		for pin_id: String in promises:
			await _hold_to_it(id, way, pin_id, promises[pin_id])


## Every node of the board and who holds it, without the look ahead itself.
func _picture(board: Board) -> Array:
	var names := []
	for node in board.find_children("*", "", true, false):
		if node is not CPUParticles2D and not board.sight.is_ancestor_of(node):
			names.append(str(board.get_path_to(node)))
	return names
