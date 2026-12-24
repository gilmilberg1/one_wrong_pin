extends SceneTree
## Plays the campaign through the real scenes with real touches.
## godot --headless --fixed-fps 60 --path . --script tests/check_campaign.gd
## Runs everything. Add "-- progress" for saves and navigation alone, or
## "-- board:102" for one board, so parts can run side by side. "-- every:113"
## plays every order of pulls that the rules of that board allow.

const Rules = preload("res://logic/rescue_rules.gd")
const ACCEPTANCE := "res://docs/campaign/acceptance.json"

var errors := 0
var main: Main
var outcomes: Array = []


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	_run()


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	Progress.path = "user://test_campaign_%d.cfg" % OS.get_process_id()
	if parts.is_empty() or "progress" in parts:
		await _fresh_player()
		await _earlier_player()
		await _picker()
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(ACCEPTANCE)).levels:
		var id := int(record.board_id)
		if Campaign.SCENES.has(id) and (parts.is_empty() or "board:%d" % id in parts):
			await _board(record)
	for part in parts:
		if part.begins_with("every:"):
			await _every(int(part.get_slice(":", 1)))
	forget()
	print("Campaign failures = ", errors, " | ", " ".join(parts))
	quit(1 if errors else 0)


## First start: 1, then every next board by the round button, up to the last one.
func _fresh_player() -> void:
	forget()
	await start()
	var last := Campaign.last_playable()
	for position in range(1, last + 1):
		var id := Campaign.board_at(position)
		check(main.board.level == id, "Position %d opened board %d" % [position, main.board.level])
		check(title() == "LEVEL %d" % position, "Position %d is titled %s" % [position, title()])
		check(Progress.best(id) == 0, "Board %d has a result before it was played" % id)
		for pin: String in Rules.shortest(main.board.state):
			await tap(pin)
			await settle()
		await frames(45)
		check(Progress.best(id) == Rules.shortest(Rules.initial(id)).size(), "The best run of %d was not saved" % id)
		check(main.get_node("Hud/Arch/Award").visible, "The award is missing on %d" % id)
		if position == 1:
			# Replay from the top button stays on the same board.
			button("Hud/Header/Restart")
			await frames(20)
			check(main.board.level == id and main.board.pulls == 0, "Replay left the board")
			await tap("gate")
			await settle()
			await frames(45)
		if position < last:
			check(Progress.current() == position + 1, "A restart of the app would not open %d" % (position + 1))
			button("Hud/Footer")
			await opened()
	check(main.get_node("Hud/Footer/Closing").visible == (Campaign.next(last) == 0), "The end of the campaign says nothing")
	# The round button replays the last board.
	button("Hud/Footer")
	await frames(25)
	check(main.board.level == Campaign.board_at(last) and main.board.state.status == "playing", "The last board does not replay")
	await stop()
	await start()
	check(title() == "LEVEL %d" % last, "The app did not come back to the last place")
	await stop()


## Someone who beat the crocodile before the campaign existed.
func _earlier_player() -> void:
	forget()
	var old := ConfigFile.new()
	old.set_value("best_pulls", "13", 3)
	old.save(Progress.path)
	await start()
	check(title() == "LEVEL 1", "The two lessons were skipped")
	check(Progress.best(13) == 3, "The crocodile's result was lost")
	check(Progress.best(113) == 0 and Progress.best(101) == 0, "The old result moved to another board")
	check(Progress.is_open(3) and not Progress.is_open(2), "Wrong boards are open to pick")
	await tap("gate")
	await settle()
	await frames(45)
	check(Progress.best(13) == 3 and Progress.best(101) == 1, "Results got mixed")
	await stop()


## The coins on the pause screen.
func _picker() -> void:
	forget()
	await start()
	button("Hud/Header/Pause")
	await frames(3)
	button("Hud/Curtain/Paused/Pick2")
	await frames(30)
	check(paused and title() == "LEVEL 1", "A locked board was opened")
	button("Hud/Header/Pause")
	await frames(3)
	Progress.record(101, 1)
	button("Hud/Header/Pause")
	await frames(3)
	button("Hud/Curtain/Paused/Pick2")
	await opened()
	check(not paused and title() == "LEVEL 2", "An open board cannot be picked")
	await stop()


## Every example run of one board, then the rough handling.
func _board(record: Dictionary) -> void:
	var id := int(record.board_id)
	forget()
	Progress.set_current(int(record.level))
	await start()
	check(main.board.level == id, "Board %d did not open" % id)
	for path: Array in record.wins + record.losses:
		var won: bool = path in record.wins
		outcomes.clear()
		for pin: String in path:
			check(main.board.state.status == "playing", "%d ended early in %s" % [id, path])
			await tap(pin)
			await settle()
		await frames(20)
		check(outcomes.size() == 1 and (outcomes[0] is int) == won, "%d %s ended as %s" % [id, path, outcomes])
		if not won and not outcomes.is_empty():
			check(Hud.LOSS_TEXT.has(outcomes[0]), "No words for the loss " + str(outcomes[0]))
			check(main.get_node("Hud/Footer/Message").visible, "The cause of the loss is not named")
			check(Progress.best(id) == 0 or path in record.losses, "A loss was saved")
		var before := main.board.pulls
		await tap(record.pins[0])
		check(main.board.pulls == before, "A finished board takes pulls")
		await restart()
	await _double_tap(id)
	await _hints(id)
	await _restart_mid_motion(id, record.wins + record.losses)
	await _pause(id)
	await _random_fingers(id)
	await stop()


## Long frames must not make a spring run away. Use it with --fixed-fps 6.
func _steady(board: Board) -> bool:
	for who in board.find_children("*", "Miner", true, false):
		if not who.is_visible_in_tree():
			continue
		for part: Node2D in who.find_children("*", "Node2D", true, false) + [who]:
			var at := part.global_transform
			if not at.is_finite() or absf(at.origin.x) > 5000.0 or absf(at.origin.y) > 5000.0:
				return false
	return true


## All runs from the first pull to the end, whatever their order.
func _every(id: int) -> void:
	forget()
	Progress.set_current(Campaign.position_of(id))
	await start()
	var open := [[Rules.initial(id), []]]
	var runs := 0
	while not open.is_empty():
		var entry: Array = open.pop_back()
		var state: Dictionary = entry[0]
		var path: Array = entry[1]
		if state.status == "playing":
			for pin: String in Rules.PINS[id]:
				if pin not in state.open:
					open.append([Rules.apply_pin(state, pin), path + [pin]])
			continue
		runs += 1
		outcomes.clear()
		for pin: String in path:
			await tap(pin)
			await settle()
		await frames(20)
		check(outcomes.size() == 1 and main.board.state == state, "%d %s ended as %s" % [id, path, outcomes])
		check((state.status == "won") == (outcomes[0] is int) and (outcomes[0] is int or Hud.LOSS_TEXT.has(outcomes[0])), "%d %s has the wrong ending" % [id, path])
		check(_steady(main.board), "%d %s throws a body out of the picture" % [id, path])
		await restart()
	print("Board ", id, " | runs ", runs)
	await stop()


func _double_tap(id: int) -> void:
	var first: String = Rules.shortest(Rules.initial(id))[0]
	for i in 2:
		touch(ring(first), true)
		touch(ring(first), false)
	await frames(2)
	check(main.board.pulls == 1, "A double tap on %d pulls %d times" % [id, main.board.pulls])
	await settle()
	await restart()


func _hints(id: int) -> void:
	while main.board.state.status == "playing":
		var want: String = Rules.shortest(main.board.state)[0]
		var pulls := main.board.pulls
		button("Hud/Footer")
		await frames(4)
		for pin in main.board.pins:
			check(pin.is_hinted() == (pin.pin_id == want), "Hint on %d should point at %s only" % [id, want])
		check(main.board.pulls == pulls, "A hint costs a pull")
		await tap(want)
		await settle()
	await restart()


func _restart_mid_motion(id: int, paths: Array) -> void:
	for path: Array in paths:
		for moment: int in [4, 40, 95]:
			for i in path.size():
				await tap(path[i])
				if i < path.size() - 1:
					await settle()
			await frames(moment)
			await restart()
			await frames(10)
			check(main.board.state == Rules.initial(id) and main.board.pulls == 0 and not main.board.busy, "Restart of %d is not clean after %s" % [id, path])
			for pin in main.board.pins:
				check(not pin.pulled and pin.visible, "%s did not come back" % pin.pin_id)
	outcomes.clear()
	await frames(260)
	check(outcomes.is_empty() and main.board.state == Rules.initial(id), "Something from an old try arrived late on %d" % id)
	check(main.get_node("Stage").get_child_count() == 1, "Old boards are still around")


## Compare everything that has a place before and after a long pause.
func _pause(id: int) -> void:
	await tap(Rules.shortest(Rules.initial(id))[0])
	await frames(30)
	button("Hud/Header/Pause")
	await frames(3)
	check(paused, "Pause does not pause")
	var before := _snapshot()
	await frames(80)
	check(before == _snapshot(), "Board %d moved during a pause" % id)
	button("Hud/Header/Pause")
	await frames(3)
	check(not paused, "Resume does not resume")
	await settle()
	await restart()


func _snapshot() -> Array:
	var list: Array = [main.board._clock]
	for node: Node in main.board.find_children("*", "Node2D", true, false):
		list.append((node as Node2D).global_transform)
	return list


func _random_fingers(id: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	for i in 70:
		if main.board.state.status != "playing" and not main.board.busy or rng.randf() < 0.05:
			await restart()
		var pins: Array = Rules.PINS[id]
		var pin: String = pins[rng.randi() % pins.size()]
		var expected: Dictionary = main.board.state if main.board.busy else Rules.apply_pin(main.board.state, pin)
		await tap(pin)
		check(main.board.state == expected, "Board %d and the rules disagree" % id)
		await frames(rng.randi() % 60)
	await settle()
	await restart()


func forget() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))


func start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await opened()


func stop() -> void:
	paused = false
	main.queue_free()
	await frames(3)


## Wait until the shade is gone and listen to the new board.
func opened() -> void:
	await process_frame
	await frames(12)
	while main._changing:
		await process_frame
	_listen()
	await frames(4)


func _listen() -> void:
	outcomes.clear()
	for signal_name: String in ["won", "lost"]:
		main.board.connect(signal_name, func(value: Variant) -> void: outcomes.append(value))


func restart() -> void:
	button("Hud/Header/Restart")
	await frames(12)
	_listen()
	await frames(4)


func title() -> String:
	return main.get_node("Hud/Header/Title").text


func frames(count: int) -> void:
	for i in count:
		await process_frame


func settle() -> void:
	await process_frame
	while main.board.busy:
		await process_frame


func ring(id: String) -> Vector2:
	return root.get_screen_transform() * (main.board.get_global_transform() * main.board.pin(id).home())


func tap(id: String) -> void:
	touch(ring(id), true)
	await frames(2)
	touch(ring(id), false)
	await frames(1)


func button(path: String) -> void:
	var at: Vector2 = root.get_screen_transform() * (main.get_node(path) as Node2D).global_position
	touch(at, true, 7)
	touch(at, false, 7)


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.index = finger
	Input.parse_input_event(event)
	Input.flush_buffered_events()
