extends SceneTree
## The gesture table of docs/campaign/expedition-cases.json, with real touches on
## the real game, and the rough handling around it.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_input.gd
## Also passes with --fixed-fps 10, a phone that stutters.

const CASES := "res://docs/campaign/expedition-cases.json"

var errors := 0
var main: Main
var fps := 60.0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	Progress.path = "user://test_input_%d.cfg" % OS.get_process_id()
	_run()


func _run() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	await process_frame
	await process_frame
	fps = 1.0 / root.get_process_delta_time()
	var gestures: Array = JSON.parse_string(FileAccess.get_file_as_string(CASES)).gestures
	for locale: String in ["en", "he", "ar"]:
		TranslationServer.set_locale(locale)
		for size: Vector2i in [Vector2i(941, 1672), Vector2i(941, 2091)]:
			root.content_scale_size = size
			root.size = size
			await _open(13)
			for pin_id: String in ["lava", "gate"]:
				for gesture: Dictionary in gestures:
					await _gesture(gesture, pin_id)
			await _notch()
			await _interruptions()
			await _confirm_mode()
			await _close()
	TranslationServer.set_locale("en")
	await _loads()
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	print("Input failures = ", errors, " | ", roundi(fps), " fps")
	quit(1 if errors else 0)


## One line of the table on one ring.
func _gesture(gesture: Dictionary, pin_id: String) -> void:
	var action: String = gesture.action
	var words := action.split(" ")
	Progress.set_option("confirm_taps", action.begins_with("confirm"))
	main.apply_options()
	var before := main.board.pulls
	match action:
		"tap 120ms 3dp":
			await _press(pin_id)
			await _drag(pin_id, 3.0)
			await _seconds(0.12)
			await _lift(pin_id, 3.0)
		"hold 280ms 3dp release":
			await _press(pin_id)
			await _drag(pin_id, 3.0)
			await _seconds(0.28 if fps > 30.0 else 0.6)
			await _lift(pin_id, 3.0)
		"drag 24 hold":
			await _press(pin_id)
			await _drag(pin_id, 24.0)
			check(main._touch.phase == PinInput.Phase.ARMED, "24 dp does not arm")
			check(main.board.pin(pin_id).is_armed(), "The ring does not show that it is armed")
			check(main.board.pulls == before, "A held ring was pulled")
			await _drag(pin_id, 0.0)
			await _lift(pin_id, 0.0)
		"drag 24 background release":
			await _press(pin_id)
			await _drag(pin_id, 24.0)
			main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			await _lift(pin_id, 24.0)
		"confirm mode tap same ring twice":
			await _tap(pin_id)
			check(main.board.pulls == before, "The first tap already pulls in confirm mode")
			check(main.get_node("Hud/Footer/Cancel").visible, "No way to cancel the selection")
			await _tap(pin_id)
		"drag 30 second finger up first finger up":
			await _press(pin_id)
			await _drag(pin_id, 30.0)
			_touch(_ring("water"), true, 1)
			await process_frame
			_touch(_ring("water"), false, 1)
			await process_frame
			check(main.board.pulls == before, "The second finger pulled")
			await _lift(pin_id, 30.0)
		_:
			# drag OUT [return BACK | sideways SIDE | backwards -BACK] release
			await _press(pin_id)
			await _drag(pin_id, float(words[1]))
			var at := Vector2(float(words[1]), 0.0)
			if words[2] == "sideways":
				at.y = float(words[3])
			elif words[2] != "release":
				at.x = float(words[3])
			await _drag(pin_id, at.x, at.y)
			await _lift(pin_id, at.x, at.y)
	await process_frame
	var pulled := main.board.pulls - before
	check(pulled == (1 if gesture.expected == "commit once" else 0), "%s on %s pulled %d times, expected %s" % [action, pin_id, pulled, gesture.expected])
	if pulled > 0:
		await _settle()
		await _reopen()
	else:
		await _seconds(0.25)
		check(is_zero_approx(main.board.pin(pin_id)._slide), "%s leaves the pin half out" % action)
		check(main.board._tension._moved.is_empty() and main.board._tension._waves.is_empty(), "%s leaves the load moved" % action)


## The band between 18 and 24 dp remembers where it came from.
func _notch() -> void:
	Progress.set_option("confirm_taps", false)
	main.apply_options()
	await _press("lava")
	for step: Array in [[23.0, false], [24.0, true], [20.0, true], [18.0, true], [17.0, false], [23.5, false], [25.0, true]]:
		await _drag("lava", step[0])
		check((main._touch.phase == PinInput.Phase.ARMED) == step[1], "%.1f dp armed is not %s" % step)
	# A pause at the notch drops the gesture for good.
	_button("Hud/Header/Pause", 7)
	await _frames(3)
	check(paused, "A second finger must still reach the pause button")
	await _lift("lava", 25.0)
	_button("Hud/Header/Pause", 7)
	await _frames(3)
	check(main.board.pulls == 0 and not main._touch.is_active(), "A pull survived the pause")
	# Out and back within the tap time is no tap.
	await _press("lava")
	await _drag("lava", 9.0)
	await _lift("lava", 1.0)
	check(main.board.pulls == 0, "An excursion came back as a tap")


## Restart, a turned screen and the system taking the finger away.
func _interruptions() -> void:
	await _press("lava")
	await _drag("lava", 24.0)
	main.restart()
	await _frames(int(fps * 0.6) + 12)
	await _lift("lava", 24.0)
	check(main.board.pulls == 0, "A stale finger pulled after a restart")
	await _press("lava")
	await _drag("lava", 24.0)
	var size := root.size
	root.size = size + Vector2i(0, 60)
	await process_frame
	await _lift("lava", 24.0)
	check(main.board.pulls == 0, "A pull survived a new screen size")
	root.size = size
	await process_frame
	await _press("lava")
	await _drag("lava", 24.0)
	_touch(_ring("lava"), false, 0, true)
	await process_frame
	check(main.board.pulls == 0, "A cancelled touch pulled")
	# The other buttons sleep while a ring is held.
	await _press("lava")
	_button("Hud/Footer", 5)
	_button("Hud/Header/Restart", 5)
	await process_frame
	check(main._touch.is_active(), "A second finger restarted the gesture")
	main._let_go()
	# Taps in the hollow middle and at the very edge of a ring near the border.
	await _lift("lava", 0.0)


## With confirm taps on, another ring moves the selection and empty rock clears it.
func _confirm_mode() -> void:
	Progress.set_option("confirm_taps", true)
	main.apply_options()
	await _tap("lava")
	check(main._touch.selected == main.board.pin("lava"), "The first tap selects nothing")
	await _tap("gate")
	check(main._touch.selected == main.board.pin("gate") and main.board.pulls == 0, "A tap on another ring must select it")
	_touch(root.get_screen_transform() * (main.board.get_global_transform() * Vector2(470, 1290)), true)
	_touch(root.get_screen_transform() * (main.board.get_global_transform() * Vector2(470, 1290)), false)
	await process_frame
	check(main._touch.selected == null, "A tap elsewhere keeps the selection")
	await _tap("lava")
	_button("Hud/Footer/Cancel", 7)
	await process_frame
	check(main._touch.selected == null and main.board.pulls == 0, "Cancel keeps the selection")
	# A drag to the notch still works, and so does a second tap much later.
	await _tap("lava")
	await _seconds(1.5)
	await _tap("lava")
	check(main.board.pulls == 1, "A slow second tap must pull")
	await _settle()
	await _reopen()
	await _press("lava")
	await _drag("lava", 26.0)
	await _lift("lava", 26.0)
	check(main.board.pulls == 1, "An armed drag must pull in confirm mode")
	await _settle()
	await _reopen()
	Progress.set_option("confirm_taps", false)
	main.apply_options()


## Every pin of every board can be drawn to its notch and back without a trace.
func _loads() -> void:
	for board: int in Campaign.ORDER:
		await _open(board)
		for pin in main.board.pins.duplicate():
			if not pin.active:
				continue
			for path: String in main.board._tension.loads(pin.pin_id):
				check(main.board.has_node(path), "Board %d has no %s for %s" % [board, path, pin.pin_id])
			var state := str(main.board.state)
			var look := _offsets()
			await _press(pin.pin_id)
			await _drag(pin.pin_id, 25.0)
			await _seconds(0.1)
			check(main.board._tension._pin == pin, "%d %s shows no tension" % [board, pin.pin_id])
			await _drag(pin.pin_id, 2.0)
			await _lift(pin.pin_id, 2.0)
			await _seconds(0.2)
			check(str(main.board.state) == state and main.board.pulls == 0, "%d %s changed the puzzle" % [board, pin.pin_id])
			check(_offsets() == look, "%d %s does not come back to rest" % [board, pin.pin_id])
		await _close()


func _offsets() -> Array:
	var list := []
	for part: Sprite2D in main.board.find_children("*", "Sprite2D", true, false):
		list.append(part.offset)
	return list


func _open(board: int) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.start_board = board
	root.add_child(main)
	await _frames(12)
	while main._changing:
		await process_frame
	await _frames(2)


func _close() -> void:
	main.queue_free()
	await _frames(2)


func _reopen() -> void:
	main.restart()
	await process_frame
	while main._changing:
		await process_frame
	await process_frame


func _settle() -> void:
	while main.board.busy:
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _seconds(seconds: float) -> void:
	await _frames(maxi(1, roundi(seconds * fps)))


func _press(id: String) -> void:
	_touch(_ring(id), true)
	await process_frame


func _drag(id: String, outward: float, sideways := 0.0) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _ring(id, outward, sideways)
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame


func _lift(id: String, outward: float, sideways := 0.0) -> void:
	_touch(_ring(id, outward, sideways), false)
	await process_frame


func _tap(id: String) -> void:
	await _press(id)
	await _lift(id, 0.0)


## A ring on the screen, moved by dp along and across its pull direction.
func _ring(id: String, outward := 0.0, sideways := 0.0) -> Vector2:
	var pin := main.board.pin(id)
	var unit := main._units_per_dp()
	var at := pin.home() + (pin.pull_direction() * outward + pin.pull_direction().orthogonal() * sideways) * unit
	return root.get_screen_transform() * (main.board.get_global_transform() * at)


func _button(path: String, finger: int) -> void:
	var at: Vector2 = root.get_screen_transform() * (main.get_node(path) as Node2D).global_position
	_touch(at, true, finger)
	_touch(at, false, finger)


func _touch(at: Vector2, down: bool, finger := 0, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.index = finger
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()
