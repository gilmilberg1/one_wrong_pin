extends SceneTree
## The session on the real screens with real touches: what a restart costs and
## asks, hints and their prices, a phone that dies at any moment, a vault that is
## paid once, practice and the fox rescue beside a trip, and a full storage.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_exp_session.gd

const Rules := preload("res://logic/expedition_rules.gd")

var errors := 0
var main: Main


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	# The bonus rooms on the way have a suite of their own, check_bonus_play.gd.
	BonusRoom.offered = false
	Progress.path = "user://test_session_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	_run()


func _run() -> void:
	await _restarts()
	await _hints()
	await _deaths()
	await _checkpoint()
	await _beside()
	await _storage()
	await _picker_costs()
	await _finishes()
	await _mural()
	_forget()
	print("Session failures = ", errors)
	quit(1 if errors else 0)


func _restarts() -> void:
	await begin(3, 25)
	button("Hud/Header/Restart")
	await frames(30)
	check(not main._sheet.visible and gold() == 25 and run().failures == 0, "A restart before the first move is not free")
	await pull("lava")
	button("Hud/Header/Restart")
	await frames(4)
	check(main._sheet.visible and gold() == 25, "A restart does not ask, or charges before it asks")
	check("LOSE 8" in main._sheet._buttons.restart.words.text, "The question names another price")
	touch_ring("water")
	await frames(30)
	check(main.board.state.open == ["lava"], "A ring was pulled through the question")
	check(not main._sheet.visible, "A tap beside the question does not close it")
	check(gold() == 25, "Cancel costs gold")
	button("Hud/Header/Restart")
	await frames(4)
	answer("restart")
	answer_again("restart")
	await frames(40)
	check(gold() == 17 and run().failures == 1 and main.board.pulls == 0, "Giving up costs %d" % (25 - gold()))
	await pull("water")
	check(gold() == 5 and run().failures == 2, "The second mistake costs %d" % (17 - gold()))
	check("12" in main._hud._debit.text and "5 LEFT" in main._hud._debit.text, "The loss says " + main._hud._debit.text)
	for i in 3:
		button("Hud/Footer")
	await frames(40)
	check(gold() == 5 and run().failures == 2 and main.board.state.status == "playing", "Retry after a loss is not free")
	await pull("gate")
	check(gold() == 0 and "5" in main._hud._debit.text, "The pouch fell below zero")
	await stop()


func _hints() -> void:
	await begin(3, 6)
	button("Hud/Footer")
	await frames(4)
	check(main._sheet.visible and gold() == 6, "The bulb charges before it asks")
	answer("no")
	await frames(4)
	check(gold() == 6 and run().hint == 0, "Cancel buys a clue")
	button("Hud/Footer")
	await frames(4)
	answer("clue")
	await frames(4)
	check(gold() == 3 and run().hint == 1 and main._sheet.visible, "The clue costs %d" % (6 - gold()))
	answer("no")
	await frames(4)
	button("Hud/Footer")
	await frames(4)
	check(gold() == 3, "Reading a clue again costs gold")
	check("· 3" in main._sheet._buttons.move.words.text, "The price is not what the pouch still holds")
	answer("move")
	await frames(6)
	check(gold() == 0 and run().hint == 2 and main.board.pins.any(func(pin: Pin) -> bool: return pin.is_hinted()), "The move is not shown")
	button("Hud/Footer")
	await frames(6)
	check(gold() == 0 and not main._sheet.visible, "A second look is not free")
	# No rescue left: the cause and a way out, and no charge.
	await stop()
	await begin(13, 30)
	for pin: String in ["key", "fuse"]:
		await pull(pin)
	if main.board.state.status == "playing" and main.board.plan().goal == "none":
		button("Hud/Footer")
		await frames(4)
		check(main._sheet.visible and main._sheet._buttons.has("restart") and gold() == 30, "A dead end charges for nothing")
	else:
		check(false, "This position still has a rescue")
	await stop()
	# The lessons pulse by themselves.
	await begin(2, 25)
	var seen := false
	for i in 330:
		await process_frame
		seen = seen or main.board.pin("water").is_hinted()
	check(seen and run().hint == 0, "The lesson does not invite")
	await stop()


## Kill the app after every single pull and in the middle of the motion.
func _deaths() -> void:
	for entry: Array in [[8, ["raft", "anchor", "water", "gate"], 20], [8, ["water"], 0], [16, ["water", "water_in", "lava", "lava_in", "basin", "chest", "hero"], 0]]:
		await begin(entry[0], 40)
		for pin: String in entry[1]:
			touch_ring(pin)
			await frames(8)
			var state: Dictionary = main.board.state.duplicate(true)
			var had := gold()
			var failures: int = run().failures
			await relaunch()
			check(main.board.state == state, "%s came back as %s" % [state.open, main.board.state.open])
			check(gold() == had and run().failures == failures, "A dead phone cost %d" % (had - gold()))
			check(main.board.pulls == state.open.size() and not main.board.busy, "The board is not settled after a restart of the app")
			check(is_equal_approx(Engine.time_scale, 1.0) and not Fx.calm, "The game stays fast")
		var won: bool = main.board.state.status == "won"
		check(main.get_node("Hud/Arch/Award").visible == won, "The settled result is not shown")
		if not won and main.board.state.status == "lost":
			check(main.get_node("Hud/Footer/Message").visible, "The settled loss is not shown")
		await stop()


func _checkpoint() -> void:
	await begin(5, 90)
	for pin: String in ["stop", "key", "gate"]:
		await pull(pin)
	check(main.trip.vault() == 105 and run().banked and gold() == 105, "The vault holds %d" % main.trip.vault())
	check(main._hud._lines.any(func(line: Node2D) -> bool: return "VAULT +105" in (line.get_child(0) as Label).text), "The bank is not named")
	for i in 3:
		await relaunch()
	check(main.trip.vault() == 105 and Progress.current() == 6, "The bank paid twice")
	button("Hud/Header/Restart")
	await frames(40)
	check(main.trip.mode() == "practice", "A paid room is played again for gold")
	for pin: String in ["stop", "key", "gate"]:
		await pull(pin)
	check(main.trip.vault() == 105 and not main._hud.purse._amount.visible, "Practice pays")
	button("Hud/Footer")
	await opened()
	button("Hud/Footer")
	button("Hud/Footer")
	await opened()
	check(main.position_in_campaign == 6 and gold() == 25 and run().trip == 1, "The next trip opens at %d with %d" % [main.position_in_campaign, gold()])
	await stop()


## Practice keeps the open room as it was left, and the fox can be fetched.
func _beside() -> void:
	await begin(9, 33)
	await pull("bait")
	button("Hud/Header/Pause")
	await frames(4)
	button("Hud/Curtain/Paused/Pick3")
	await opened()
	check(main.trip.mode() == "practice" and main.board.level == 13, "Practice does not open")
	await pull("water")
	check(main._hud._debit.text == "" and run().pouch == 33, "Practice charges")
	await relaunch()
	check(main.trip.mode() == "practice" and main.board.state.status == "lost", "Practice is forgotten")
	button("Hud/Header/Pause")
	await frames(4)
	button("Hud/Curtain/Paused/Back")
	await opened()
	check(main.board.level == 109 and main.board.state.open == ["bait"] and gold() == 33, "The trip did not wait")
	for pin: String in ["cage", "gate"]:
		await pull(pin)
	check(main._hud._fox.visible, "Nobody offers to bring the fox")
	button("Hud/Footer/Fox")
	await frames(4)
	answer("yes")
	await opened()
	check(main.trip.mode() == "rescue" and main.board.level == 108 and main.board.state.fox == "available", "The fox rescue does not start at 8")
	button("Hud/Header/Pause")
	await frames(4)
	button("Hud/Curtain/Paused/Back")
	await opened()
	check(main.board.level == 109 and main.board.state.status == "won" and gold() == 48, "The finished room did not wait")
	await stop()


func _storage() -> void:
	await begin(3, 25)
	SaveStore.broken = true
	touch_ring("water")
	await frames(20)
	check(main.board.state.open.is_empty() and gold() == 25 and main._sheet.visible, "A pull that was not saved counts")
	answer("again")
	await frames(6)
	check(main._sheet.visible, "A full storage is ignored")
	SaveStore.broken = false
	answer("again")
	await frames(6)
	check(not main._sheet.visible, "The storage works again and nobody noticed")
	await pull("water")
	check(gold() == 17, "The pull after a full storage costs %d" % (25 - gold()))
	await stop()


func _picker_costs() -> void:
	await begin(8, 44)
	Progress.record(119, 9)
	await pull("raft")
	button("Hud/Header/Pause")
	await frames(4)
	button("Hud/Curtain/Paused/Trip1")
	await frames(4)
	check(main._sheet.visible and gold() == 44, "A new trip does not ask")
	answer("no")
	await frames(4)
	check(main.board.state.open == ["raft"] and gold() == 44, "Cancel starts a trip")
	button("Hud/Curtain/Paused/Trip1")
	await frames(4)
	answer("yes")
	await opened()
	check(main.position_in_campaign == 1 and gold() == 25 and not paused, "The new trip does not start")
	await stop()


func _finishes() -> void:
	await begin(6, 25)
	main.trip.data.hauls = [150, 150, 0, 0]
	main.trip.save_again()
	button("Hud/Header/Pause")
	await frames(4)
	check(main.trip.wears("pack") and not main.trip.wears("moonstone"), "The vault unlocks the wrong things")
	button("Hud/Curtain/Paused/Finish_moonstone")
	button("Hud/Curtain/Paused/Finish_pack")
	await frames(4)
	check(not main.trip.wears("pack") and not Miner.trimmed and not main.trip.wears("moonstone"), "A finish cannot be put away")
	button("Hud/Curtain/Paused/Finish_pack")
	await frames(4)
	check(Miner.trimmed, "A finish cannot be worn")
	await stop()


# --- helpers

## One window of the last arch for every hidden diamond, and the way out after four.
func _mural() -> void:
	# The last time the view closes in the middle of the way out.
	for turn: Array in [[0, 200], [3, 700], [4, 1100], [4, 260]]:
		var found: int = turn[0]
		await begin(1, 25)
		main.trip.data.finds = {}
		for id: int in Expedition.FINDS.slice(0, found):
			main.trip.data.finds[str(id)] = true
		main.show_finale()
		await frames(60)
		var view: Finale = main._finale
		check(view.panes.size() == 4, "The mural has no four windows")
		for i in 4:
			check(view.panes[i].visible == (i < found), "Window %d of %d is wrong" % [i, found])
		await frames(turn[1])
		check(view.get_node("%Scout").visible == (turn[1] < 1000), "The way out of the cave is wrong with %d windows" % found)
		main._close_finale()
		await frames(30)


func begin(seat: int, pouch: int) -> void:
	_forget()
	if seat > 1:
		Progress.record(Campaign.board_at(seat - 1), 9)
	Progress.set_current(seat)
	await start()
	main.trip.data.run.pouch = pouch
	main.trip.save_again()
	main._hud.set_trip(main.trip, seat)


func start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await opened()


func stop() -> void:
	paused = false
	main.queue_free()
	await frames(3)


func relaunch() -> void:
	await stop()
	await start()


func opened() -> void:
	await frames(14)
	while main._changing:
		await process_frame
	await frames(4)


func run() -> Dictionary:
	return main.trip.data.run


func gold() -> int:
	return run().pouch


func pull(id: String) -> void:
	touch_ring(id)
	await frames(2)
	while main.board.busy:
		await process_frame
	await frames(8)


func touch_ring(id: String) -> void:
	var at: Vector2 = root.get_screen_transform() * (main.board.get_global_transform() * main.board.pin(id).home())
	touch(at, true)
	touch(at, false)


func answer(id: String) -> void:
	_press(main._sheet._buttons[id])


## The same finger once more, when the question is already gone.
func answer_again(id: String) -> void:
	_press(main._sheet._buttons[id])


func button(path: String) -> void:
	_press(main.get_node(path))


func _press(node: Node2D) -> void:
	var at: Vector2 = root.get_screen_transform() * node.global_position
	touch(at, true)
	touch(at, false)


func touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func frames(count: int) -> void:
	for i in count:
		await process_frame


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
