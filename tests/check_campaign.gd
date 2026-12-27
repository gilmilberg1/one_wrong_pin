extends SceneTree
## Plays the campaign through the real scenes with real touches.
## godot --headless --fixed-fps 60 --path . --script tests/check_campaign.gd
## Runs everything. Add "-- progress" for saves and navigation alone, or
## "-- board:102" for one board, so parts can run side by side. "-- every:113"
## plays every order of pulls that the rules of that board allow. "-- each:16"
## plays every pull from every position instead, for a board with too many orders.
## "each:16:2:4" is the second of four parts of it.

const Rules = preload("res://logic/expedition_rules.gd")
const ACCEPTANCE := "res://docs/campaign/acceptance.json"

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
	# The bonus rooms on the way have a suite of their own, check_bonus_play.gd.
	BonusRoom.offered = false
	_run()


func _run() -> void:
	var parts := OS.get_cmdline_user_args()
	Progress.path = "user://test_campaign_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	if parts.is_empty() or "progress" in parts:
		await _fresh_player()
		await _earlier_player()
		await _returning_player()
		await _picker()
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(ACCEPTANCE)).levels:
		var id := int(record.board_id)
		if Campaign.SCENES.has(id) and (parts.is_empty() or "board:%d" % id in parts):
			await _board(record)
	for part in parts:
		if part.begins_with("every:"):
			await _every(int(part.get_slice(":", 1)))
		elif part.begins_with("each:"):
			await _each(int(part.get_slice(":", 1)), maxi(int(part.get_slice(":", 2)), 1) if part.get_slice_count(":") > 2 else 1, int(part.get_slice(":", 3)) if part.get_slice_count(":") > 3 else 1)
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
		for pin: String in Rules.Old.shortest(main.board.state):
			await tap(pin)
			await settle()
		await frames(45)
		check(Progress.best(id) == Rules.Old.shortest(Rules.initial(id)).size(), "The best run of %d was not saved" % id)
		check(main.get_node("Hud/Arch/Award").visible, "The award is missing on %d" % id)
		if position == 1:
			# Replay from the top button is practice on the same board, and leads back.
			var gold: int = main.trip.data.run.pouch
			button("Hud/Header/Restart")
			await frames(20)
			check(main.board.level == id and main.board.pulls == 0 and main.trip.mode() == "practice", "Replay left the board")
			await tap("gate")
			await settle()
			await frames(45)
			button("Hud/Footer")
			await opened()
			check(main.trip.mode() == "scored" and main.trip.data.run.pouch == gold and main.get_node("Hud/Arch/Award").visible, "Practice changed the trip")
		if position < last:
			check(Progress.current() == position + 1, "A restart of the app would not open %d" % (position + 1))
			button("Hud/Footer")
			await opened()
	check(last == Campaign.ORDER.size() and last == 20, "The campaign has %d playable positions" % last)
	check(main.get_node("Hud/Footer/Closing").visible, "The end of the campaign says nothing")
	# The top button still replays the last board, the round one leads to the last screen.
	button("Hud/Header/Restart")
	await frames(25)
	check(main.board.level == Campaign.board_at(last) and main.board.state.status == "playing", "The last board does not replay")
	_listen()
	for pin: String in Rules.Old.shortest(main.board.state):
		await tap(pin)
		await settle()
	await frames(45)
	button("Hud/Footer")
	await opened()
	button("Hud/Footer")
	button("Hud/Footer")
	await frames(80)
	check(main._finale != null, "There is no completion view")
	check(not main.board.is_visible_in_tree() and not main.get_node("Hud").visible, "The board shows behind the completion view")
	check(main.find_children("Finale*", "CanvasLayer", false, false).size() == 1, "The completion view opened twice")
	var total := 0
	for i in 20:
		var best := Progress.best(Campaign.board_at(i + 1))
		total += best
		check(main.get_node("Finale/Scene/Level%d/Best" % (i + 1)).text.begins_with("%d PULL" % best), "Coin %d shows another result" % (i + 1))
	check(main.get_node("Finale/Scene/Total").text.contains(" %d PULLS" % total), "The total is wrong")
	# A coin leads back to its level, with its result kept.
	button("Finale/Scene/Level7")
	await opened()
	check(main._finale == null and title() == "LEVEL 7" and main.board.level == 17, "A coin of the completion view leads to %s" % title())
	check(main.board.is_visible_in_tree() and main.get_node("Hud").visible, "The board stays hidden after the completion view")
	await tap(Rules.Old.shortest(main.board.state)[0])
	check(main.board.pulls == 1, "The board takes no pulls after the completion view")
	await settle()
	# The app comes back to the last place. From there to the view and round again.
	button("Hud/Header/Pause")
	await frames(3)
	button("Hud/Curtain/Paused/Pick20")
	await opened()
	check(title() == "LEVEL 20", "The picker does not lead to the last board")
	await stop()
	await start()
	check(title() == "LEVEL 20" and main.board.state.status == "playing", "The app did not come back to the last place")
	for pin: String in Rules.Old.shortest(main.board.state):
		await tap(pin)
		await settle()
	await frames(45)
	button("Hud/Footer")
	await opened()
	check(main.trip.mode() == "scored" and main.board.state.status == "won", "The finished trip did not come back")
	button("Hud/Footer")
	await frames(80)
	button("Finale/Again")
	await opened()
	check(main._finale == null and title() == "LEVEL 1" and Progress.current() == 1, "A new round does not start at level 1")
	check(Progress.reached() == 20 and Progress.best(120) == 9, "A new round lost results")
	for position in range(1, 21):
		check(Progress.is_open(position), "Level %d is closed after the campaign" % position)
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


## Saves as earlier builds of the campaign left them, at their last board.
func _returning_player() -> void:
	for last: int in [5, 9, 15]:
		forget()
		var old := ConfigFile.new()
		for position in range(1, last + 1):
			var id := Campaign.board_at(position)
			old.set_value("best_pulls", str(id), Rules.Old.shortest(Rules.initial(id)).size() + 1)
		old.set_value("campaign", "reached", last + 1)
		old.set_value("campaign", "current", last)
		old.save(Progress.path)
		await start()
		check(title() == "LEVEL %d" % last, "A save from level %d opens at %s" % [last, title()])
		check(Progress.is_open(last + 1) and not Progress.is_open(last + 2), "A save from level %d opens the wrong boards" % last)
		button("Hud/Header/Pause")
		await frames(3)
		button("Hud/Curtain/Paused/Pick%d" % (last + 1))
		await frames(3)
		answer("go")
		await opened()
		check(title() == "LEVEL %d" % (last + 1) and main.board.level == Campaign.board_at(last + 1), "The next board of an old save does not open")
		for pin: String in Rules.Old.shortest(main.board.state):
			await tap(pin)
			await settle()
		await frames(45)
		for position in range(1, last + 1):
			var id := Campaign.board_at(position)
			check(Progress.best(id) == Rules.Old.shortest(Rules.initial(id)).size() + 1, "Board %d lost its old result" % id)
		check(Progress.current() == last + 2, "The save does not move on from %d" % (last + 1))
		await stop()
	# A damaged or nonsense save starts the game instead of stopping it.
	for text: String in ["not a save", "[campaign]\ncurrent=99\nreached=-4\n"]:
		var file := FileAccess.open(Progress.path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		for name: String in [Expedition.file(), Expedition.file() + ".old"]:
			file = FileAccess.open(name, FileAccess.WRITE)
			file.store_string(text)
			file.close()
		await start()
		check(main.board != null and main.board.state.status == "playing", "A damaged save stops the game")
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
	await frames(3)
	answer("try")
	await opened()
	check(not paused and title() == "LEVEL 2" and main.trip.mode() == "practice", "An open board cannot be picked")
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
			for pin: String in Rules.Old.PINS[id]:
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


## Every pull from every position, each at least once, in runs that share their way.
func _each(id: int, part: int, parts: int) -> void:
	forget()
	Progress.set_current(Campaign.position_of(id))
	await start()
	var ways := {}
	var left := {}
	var queue := [[Rules.initial(id), []]]
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		var key := str(entry[0].open, entry[0].get("teeth", 0))
		if entry[0].status != "playing" or ways.has(key):
			continue
		ways[key] = entry
		for pin: String in Rules.Old.PINS[id]:
			if pin not in entry[0].open:
				left[key + " " + pin] = true
				queue.append([Rules.apply_pin(entry[0], pin), entry[1] + [pin]])
	var pulls := left.size()
	var runs := []
	while not left.is_empty():
		var first: String = left.keys()[left.size() - 1]
		var state: Dictionary = ways[first.left(first.rfind(" "))][0]
		var path: Array = (ways[str(state.open, state.get("teeth", 0))][1] as Array).duplicate()
		var pin := first.right(-first.rfind(" ") - 1)
		var on_the_way := Rules.initial(id)
		for step: String in path:
			left.erase(str(on_the_way.open, on_the_way.get("teeth", 0)) + " " + step)
			on_the_way = Rules.apply_pin(on_the_way, step)
		while pin != "":
			left.erase(str(state.open, state.get("teeth", 0)) + " " + pin)
			path.append(pin)
			state = Rules.apply_pin(state, pin)
			pin = ""
			if state.status == "playing":
				for other: String in Rules.Old.PINS[id]:
					if left.has(str(state.open, state.get("teeth", 0)) + " " + other) and (pin == "" or Rules.apply_pin(state, other).status == "playing"):
						pin = other
		runs.append([path, state])
	var played := 0
	for i in runs.size():
		if i % parts != part - 1:
			continue
		played += 1
		outcomes.clear()
		var path: Array = runs[i][0]
		var state: Dictionary = runs[i][1]
		for pin: String in path:
			await tap(pin)
			await settle()
		await frames(20)
		check(main.board.state == state, "%d %s ended as %s" % [id, path, main.board.state])
		check(outcomes.size() == int(state.status != "playing"), "%d %s reported %s" % [id, path, outcomes])
		if state.status == "lost" and not outcomes.is_empty():
			check(Hud.LOSS_TEXT.has(outcomes[0]), "No words for " + str(outcomes[0]))
		check(_steady(main.board), "%d %s throws a body out of the picture" % [id, path])
		await restart()
	print("Board ", id, " | positions ", ways.size(), " | pulls ", pulls, " | runs ", played, " of ", runs.size())
	await stop()


func _double_tap(id: int) -> void:
	var first: String = Rules.Old.shortest(Rules.initial(id))[0]
	for i in 2:
		touch(ring(first), true)
		touch(ring(first), false)
	await frames(2)
	check(main.board.pulls == 1, "A double tap on %d pulls %d times" % [id, main.board.pulls])
	await settle()
	await restart()


func _hints(id: int) -> void:
	# A fresh trip, so that every hint has its price.
	await stop()
	forget()
	Progress.set_current(Campaign.position_of(id))
	await start()
	var best: Dictionary = main.board.plan().state
	while main.board.state.status == "playing":
		var want: String = main.board.plan().path[0]
		var pulls := main.board.pulls
		button("Hud/Footer")
		await frames(4)
		for step: String in ["clue", "move"]:
			if main._sheet.visible:
				check(main.board.pins.all(func(pin: Pin) -> bool: return not pin.is_hinted()), "A question on %d already shows a ring" % id)
				answer(step)
				await frames(4)
		for pin in main.board.pins:
			check(pin.is_hinted() == (pin.pin_id == want), "Hint on %d should point at %s only" % [id, want])
		check(main.board.pulls == pulls, "A hint costs a pull")
		await tap(want)
		await settle()
	await frames(20)
	check(main.trip.stars(id) == Rules.stars(best, true, id in [101, 102]), "Following the hints on %d earns %d stars" % [id, main.trip.stars(id)])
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
				check(not pin.pulled and pin.visible == Rules.available(main.board.state, pin.pin_id), "%s did not come back" % pin.pin_id)
	outcomes.clear()
	await frames(260)
	check(outcomes.is_empty() and main.board.state == Rules.initial(id), "Something from an old try arrived late on %d" % id)
	check(main.get_node("Stage").get_child_count() == 1, "Old boards are still around")


## Compare everything that has a place before and after a long pause.
func _pause(id: int) -> void:
	await tap(Rules.Old.shortest(Rules.initial(id))[0])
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
		var pins: Array = Rules.Old.PINS[id]
		var pin: String = pins[rng.randi() % pins.size()]
		var moving: bool = main.board.busy
		var before: Dictionary = main.board.state
		await tap(pin)
		var ok: bool = main.board.state == (before if moving else Rules.apply_pin(before, pin))
		# Where a spent ring was, the ring next to it may answer.
		if (moving or pin in before.open) and not ok:
			ok = Rules.pins(id).any(func(near: String) -> bool: return main.board.state == Rules.apply_pin(before, near))
		check(ok, "Board %d and the rules disagree" % id)
		await frames(rng.randi() % 60)
	await settle()
	await restart()


func forget() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)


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
	await frames(3)
	if main._sheet.visible:
		answer("restart")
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


## Press a button of the open question.
func answer(id: String) -> void:
	button("", main._sheet._buttons[id])


func button(path: String, node: Node2D = null) -> void:
	var at: Vector2 = root.get_screen_transform() * (node if node != null else main.get_node(path) as Node2D).global_position
	touch(at, true, 7)
	touch(at, false, 7)


func touch(at: Vector2, down: bool, finger := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.index = finger
	Input.parse_input_event(event)
	Input.flush_buffered_events()
