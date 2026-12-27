extends SceneTree
## Plays board 13, campaign level 3, through the real scene with real input events.
## godot --headless --fixed-fps 60 --path . --script tests/check_play.gd

const Rules = preload("res://logic/expedition_rules.gd")

var errors := 0
var main: Main
var outcomes: Array = []


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	Progress.path = "user://test_play_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	main = load("res://scenes/main.tscn").instantiate()
	main.start_board = 13
	root.add_child(main)
	_run()


func _run() -> void:
	await frames(20)
	check(main.get_node("Hud/Header/Title").text == "LEVEL 3", "The crocodile is level 3 of the campaign")
	check(main.board is Level13 and main.board.level == 13, "The crocodile keeps its board ID")
	await _taps_and_locks()
	await _drags()
	await _outcomes()
	await _restart_mid_fall()
	await _pause()
	await _hints()
	await _mouse()
	await _random_fingers()
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	print("Play failures = ", errors)
	quit(1 if errors else 0)


## A tap in the hollow centre pulls once, and nothing else moves until it settles.
func _taps_and_locks() -> void:
	var board := main.board
	touch(ring("lava"), true)
	touch(ring("lava"), false)
	touch(ring("lava"), true)
	touch(ring("lava"), false)
	await frames(2)
	check(board.pulls == 1 and board.busy, "Double tap must pull once")
	touch(ring("water"), true)
	touch(ring("water"), false)
	await frames(30)
	check(board.state.open == ["lava"], "A pull during the motion must be ignored")
	await settle()
	check(board.state.status == "playing", "Lava alone keeps the game open")
	await restart()


func _drags() -> void:
	var pin := main.board.pin("lava")
	var out := pin.pull_direction()
	# Back in, then out again: cancelled for good.
	await drag(ring("lava"), [ring("lava", -out * 40.0), ring("lava", out * 90.0)])
	check(main.board.pulls == 0, "A reversed drag must cancel")
	# Sideways.
	await drag(ring("lava"), [ring("lava", out.orthogonal() * 130.0), ring("lava", out * 90.0)])
	check(main.board.pulls == 0, "A sideways drag must cancel")
	# Nothing is pulled while the finger is down. Let go past the notch, it pulls once.
	await drag(ring("lava"), [ring("lava", out * 20.0), ring("lava", out * 45.0)])
	check(main.board.pulls == 0, "A drag that never reached the notch must not pull")
	await drag(ring("lava"), [ring("lava", out * 20.0), ring("lava", out * 60.0), ring("lava", out * 90.0)], false)
	check(main.board.pulls == 0, "A held ring must wait for the finger to leave")
	touch(ring("lava", out * 90.0), false)
	await frames(2)
	check(main.board.pulls == 1 and main.board.state.open == ["lava"], "An outward drag must pull once")
	# A second finger does not start a second gesture.
	await settle()
	await restart()
	touch(ring("water"), true, 0)
	touch(ring("lava"), true, 1)
	touch(ring("lava"), false, 1)
	await frames(2)
	check(main.board.pulls == 0, "A second finger must be ignored while one holds a ring")
	touch(Vector2(5, 900), false, 0)
	await frames(2)
	await settle()
	await restart()


func _outcomes() -> void:
	for run: Array in [
		[["water"], "solid_plug_above_crocodile"], [["gate"], "crocodile"],
		[["lava", "gate"], "hot_trench"], [["lava", "water", "gate"], "won"],
	]:
		outcomes.clear()
		for id: String in run[0]:
			await tap(id)
			check(not main.get_node("Hud/Arch/Award").visible, "The award shows before the crossing")
			await settle()
		await frames(40)
		if run[1] == "won":
			check(outcomes == ["won"], "Expected a win, got %s" % [outcomes])
			var miner: Miner = main.board.get_node("%Miner")
			check(is_equal_approx(miner.position.x, Level13.TREASURE_X), "He must stand beside the chest")
			check(main.get_node("Hud/Arch/Award").visible, "The award is missing")
			check(Progress.best(13) == 3, "The best run was not saved")
		else:
			check(outcomes == [run[1]], "Expected %s, got %s" % [run[1], outcomes])
			check(main.get_node("Hud/Footer/Message/Text").text == Hud.SCENE_TEXT.get(run[1], Hud.LOSS_TEXT[run[1]]), "Wrong message")
		var before := main.board.pulls
		await tap("lava")
		check(main.board.pulls == before, "A finished board must not take pulls")
		await restart()


## Restart at many moments of every motion. The new board has to stay fresh.
func _restart_mid_fall() -> void:
	for path: Array in [["lava"], ["water"], ["gate"], ["lava", "water"], ["lava", "gate"], ["lava", "water", "gate"]]:
		for moment: int in [3, 25, 60, 110]:
			outcomes.clear()
			for i in path.size():
				await tap(path[i])
				if i < path.size() - 1:
					await settle()
			await frames(moment)
			await restart()
			await frames(12)
			var board := main.board
			check(board.state == Rules.initial(13) and not board.busy and board.pulls == 0, "Restart is not clean after %s" % [path])
			check(board.pins.size() == Rules.pins(13).size() and not board.pin("lava").pulled, "Pins did not come back")
			check(outcomes.is_empty() or path == ["lava", "water", "gate"], "An old try reported after restart")
	await frames(300)
	check(main.board.state == Rules.initial(13), "Something from an old try arrived late")
	check(not main.get_node("Hud/Footer/Message").visible, "An old message came back")
	var stage := main.get_node("Stage")
	check(stage.get_child_count() == 1, "Old boards are still around")


func _pause() -> void:
	await tap("lava")
	await frames(35)
	var croc: Node2D = main.board.get_node("%Crocodile")
	button("Hud/Header/Pause")
	await frames(3)
	check(paused, "Pause does not pause")
	var before := [main.board._clock, croc.position, main.board.get_node("%Miner")._time, main.board.get_node("%LavaDrop")._frame]
	await frames(90)
	var after := [main.board._clock, croc.position, main.board.get_node("%Miner")._time, main.board.get_node("%LavaDrop")._frame]
	check(before == after, "The board moved during a pause")
	touch(ring("water"), true)
	touch(ring("water"), false)
	await frames(3)
	button("Hud/Header/Pause")
	await frames(3)
	check(not paused, "Resume does not resume")
	await settle()
	check(main.board.state.open == ["lava"], "A pull went through during a pause")
	# Restart out of a pause.
	button("Hud/Header/Pause")
	await frames(3)
	await restart()
	check(not paused and main.board.state.open.is_empty(), "Restart from a pause failed")


func _hints() -> void:
	var pulls := 0
	while main.board.state.status == "playing":
		var id: String = main.board.plan().path[0]
		button("Hud/Footer")
		await frames(4)
		for answer: String in ["clue", "move"]:
			if main._sheet.visible:
				check(main.board.pins.all(func(pin: Pin) -> bool: return not pin.is_hinted()), "A question already shows a ring")
				button("", main._sheet._buttons[answer])
				await frames(4)
		for pin in main.board.pins:
			check(pin.is_hinted() == (pin.pin_id == id), "Hint should point at %s only" % id)
		check(main.board.pulls == pulls, "A hint must not cost a pull")
		await tap(id)
		await settle()
		pulls += 1
	await restart()


## A mouse works for testing, and copies made up by the system are ignored.
func _mouse() -> void:
	for device: int in [InputEvent.DEVICE_ID_EMULATION, 0]:
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.device = device
			event.position = ring("lava")
			Input.parse_input_event(event)
			await frames(1)
		check(main.board.pulls == (0 if device == InputEvent.DEVICE_ID_EMULATION else 1), "Mouse handling is wrong for device %d" % device)
	await settle()
	await restart()


## Many hasty taps. The board must always agree with the rules.
func _random_fingers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in 160:
		if rng.randf() < 0.06:
			await restart()
		var board := main.board
		var id: String = Rules.Old.PINS[13][rng.randi() % 3]
		var expected: Dictionary = board.state if board.busy else Rules.apply_pin(board.state, id)
		await tap(id)
		check(main.board.state == expected, "The board and the rules disagree")
		await frames(rng.randi() % 70)
	await settle()
	await restart()


func frames(count: int) -> void:
	for i in count:
		await process_frame


func settle() -> void:
	await process_frame
	while main.board.busy:
		await process_frame


func restart() -> void:
	button("Hud/Header/Restart")
	await frames(3)
	if main._sheet.visible:
		button("%Restart", main._sheet._buttons["restart"])
	await frames(12)
	for signal_name: String in ["won", "lost"]:
		main.board.connect(signal_name, func(value: Variant) -> void: outcomes.append("won" if signal_name == "won" else value))
	await frames(4)


func ring(id: String, offset := Vector2.ZERO) -> Vector2:
	return root.get_screen_transform() * (main.board.get_global_transform() * (main.board.pin(id).home() + offset))


func tap(id: String) -> void:
	touch(ring(id), true)
	await frames(2)
	touch(ring(id), false)
	await frames(1)


func button(path: String, node: Node2D = null) -> void:
	var at: Vector2 = root.get_screen_transform() * (node if node != null else main.get_node(path) as Node2D).global_position
	touch(at, true, 7)
	touch(at, false, 7)


func drag(from: Vector2, points: Array, lift := true) -> void:
	touch(from, true)
	await frames(1)
	var last := from
	for point: Vector2 in points:
		for i in 6:
			var event := InputEventScreenDrag.new()
			event.position = last.lerp(point, (i + 1) / 6.0)
			Input.parse_input_event(event)
			await frames(1)
		last = point
	if lift:
		touch(last, false)
	await frames(2)


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.index = finger
	Input.parse_input_event(event)
	Input.flush_buffered_events()
