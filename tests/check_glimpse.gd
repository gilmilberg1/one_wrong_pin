extends SceneTree
## The look ahead of a held pin, and the pins that wait for the first win.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_glimpse.gd

const Rules := preload("res://logic/expedition_rules.gd")

var errors := 0
var looks := 0
var main: Main


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	HomeScreen.offered = false
	Progress.path = "user://test_glimpse_%d.cfg" % OS.get_process_id()
	_run()


func _run() -> void:
	for id: int in Extras.LATER:
		_forget()
		await _first_time(id)
		await _old_try(id)
		_forget()
		Progress.record(id, 9, false)
		await _every_look(id)
	_forget()
	print("Looks = ", looks, " | Glimpse failures = ", errors)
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
		check(pin.pin_id not in Rules.EXTRA[id], "%d shows %s too early" % [id, pin.pin_id])
		check(not pin.silver, "%s is not an extra" % pin.pin_id)
	var way: Array = main.board.plan().path
	check(not way.is_empty(), "%d has no plan" % id)
	check(main._left(main.board.plan()) == "", "%d speaks of something that is not in view" % id)
	for pin_id: String in way:
		check(main.board.pin(pin_id) != null, "%d has a hint for a hidden pin" % id)
		await main.board.pull(pin_id)
	check(main.board.state.status == "won", "%d cannot be won with the pins in view" % id)
	check(main.trip.stars(id) == 1, "%d gave %d stars" % [id, main.trip.stars(id)])
	await _frames(20)
	await _close()
	# The same save again: now they are there, and silver.
	await _open(id)
	for pin_id: String in Rules.EXTRA[id]:
		check(main.board.pin(pin_id) != null and main.board.pin(pin_id).silver, "%d keeps %s back after a win" % [id, pin_id])
	await _close()


## A try that an older build saved in the middle, with an extra pin pulled.
func _old_try(id: int) -> void:
	_forget()
	var trip := Expedition.new()
	trip.open()
	trip.jump(Campaign.position_of(id))
	var extra: String = Rules.EXTRA[id][0]
	trip.pull(trip.state(), extra)
	check(trip.stars(id) == 0, "The old try is not fresh")
	main = load("res://scenes/main.tscn").instantiate()
	Progress.set_current(Campaign.position_of(id))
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


func _look_at(id: int, way: Array) -> void:
	var board: Board = (load(Campaign.SCENES[id]) as PackedScene).instantiate()
	root.add_child(board)
	Engine.time_scale = 6.0
	for pin_id: String in way:
		await board.pull(pin_id)
	Engine.time_scale = 1.0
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
		board.relax()
		await _frames(16)
		check(not board.sight.visible and board.sight._groups.is_empty(), "%s after %s stays in view" % [pin.pin_id, way])
		# Dust that was still in the air may go meanwhile, nothing new may come.
		var fresh := _picture(board).filter(func(path: String) -> bool: return path not in before)
		check(board.state == state and fresh.is_empty(), "%s after %s changed the board" % [pin.pin_id, way])
	board.free()
	await process_frame


## Every node of the board and who holds it, without the look ahead itself.
func _picture(board: Board) -> Array:
	var names := []
	for node in board.find_children("*", "", true, false):
		if not board.sight.is_ancestor_of(node):
			names.append(str(board.get_path_to(node)))
	return names
