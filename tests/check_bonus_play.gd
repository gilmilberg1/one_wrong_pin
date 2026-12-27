extends SceneTree
## The bonus rooms on the real screens with real touches: every room won and lost,
## blocked pulls, hints, the second try, the offer after a level, the picker, a
## pause, a phone that dies, old saves and a full storage.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_bonus_play.gd
## -- way, rooms, stops or saves runs one part. Run it at 60, 10 and 6 frames a second.

const Rules := preload("res://logic/bonus_rules.gd")
const Rescue := preload("res://logic/rescue_rules.gd")

var errors := 0
var main: Main


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	Progress.path = "user://test_bonus_%d.cfg" % OS.get_process_id()
	_run()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for part: String in ["rooms", "stops", "way", "saves"]:
		if only.is_empty() or part in only:
			await call("_" + part)
	_forget()
	print("Bonus play failures = ", errors)
	quit(1 if errors else 0)


## --- Every room from the pause screen -----------------------------------------

func _rooms() -> void:
	await begin(2)
	await pull(Rescue.shortest(Rescue.initial(main.board.level))[0])
	var state := main.board.state.duplicate(true)
	var hauls: Array = main.trip.data.hauls.duplicate()
	var total := 0
	for id in range(1, 9):
		await pick(id)
		var bonus := main._bonus
		check(bonus.id == id and not bonus._pins.visible, "Room %d shows its pins before it starts" % id)
		tap_beside()
		await frames(5)
		check(main._sheet.visible and bonus.phase == BonusRoom.Phase.WAITING, "A tap beside the question starts or leaves room %d" % id)
		answer("play")
		await seconds(0.8)
		check(bonus._pins.visible and main.board.state == state, "Room %d does not start, or touches the board" % id)
		await _blocked(id)
		var start := bonus._hero.position
		while not Rules.is_won(id, bonus.out):
			var next := Rules.hint(id, bonus.out)
			touch_ring(next)
			await frames(1)
			check(next in bonus.out, "Room %d: a tap does not pull %s" % [id, next])
			if next not in bonus.out:
				break
			await seconds(0.35)
			_apart(id)
		var left: float = 1.0 - bonus._clock / bonus.room.seconds
		await until(func() -> bool: return main._sheet.visible, 12.0)
		check(bonus.phase == BonusRoom.Phase.WON and bonus._hero.position.distance_to(start) > 200.0, "Room %d: the hero does not get away" % id)
		var prize := main.trip.bonus_won(id)
		total += prize
		check(prize == 50 + roundi(25.0 * left), "Room %d pays %d" % [id, prize])
		check("+%d GOLD" % prize == main._sheet._title.text, "Room %d says %s" % [id, main._sheet._title.text])
		check(main.trip.bonus_gold() == total and main.trip.data.hauls == hauls and main.trip.vault() == 0, "The bonus gold went into a haul")
		if id == 1:
			answer("next")
			await opened()
			check(main._bonus != null and main._bonus.id == 2, "Next room leads elsewhere")
		answer("leave")
		await opened()
		check(main._bonus == null and paused and main._hud.menu.get_node("Page").visible, "Back does not lead to the list")
		check(main._hud.menu.get_node("Page")._prizes[id - 1].text == "+%d" % prize, "The list does not show the prize of room %d" % id)
		check(main.board.state == state, "The board behind room %d changed" % id)
	for finish: String in ["clasp", "pack", "moonstone"]:
		check(main.trip.is_unlocked(finish), "%d gold do not unlock the %s" % [total, finish])
	# Out of the list, out of the pause, and on with the board.
	press_menu("bonuses")
	await frames(3)
	check(not main._hud.menu.get_node("Page").visible and main._hud.menu.picks[0].visible, "The list does not turn back")
	press_menu("pause")
	await frames(3)
	check(not paused, "The pause does not end")
	for id: String in Rescue.shortest(main.board.state):
		await pull(id)
	check(main.board.state.status == "won", "The board cannot be finished after the bonus rooms")
	# A second win pays nothing.
	var had := main.trip.bonus_gold()
	await pick(3)
	answer("play")
	await win(3)
	check(main.trip.bonus_gold() == had and main._sheet._title.text == "RESCUED AGAIN", "A second win pays again")
	await stop()


## Every blocked ring of a fresh room stays in and costs time. A free decoy may go.
func _blocked(id: int) -> void:
	var bonus := main._bonus
	var shut: Array = Rules.room(id).pins.keys().filter(func(pin: String) -> bool: return not Rules.blocker(id, [], pin).is_empty())
	var tried := 0
	for pin: String in shut.slice(0, 3):
		var before := bonus._clock + bonus._owed
		touch_ring(pin)
		await frames(1)
		check(pin not in bonus.out and not bonus._pin(pin).pulled, "Room %d: %s goes through another pin" % [id, pin])
		await seconds(0.4)
		var cost := bonus._clock + bonus._owed - before
		check(cost > 1.9 and cost < 3.0, "Room %d: a blocked pull costs %.2f seconds" % [id, cost])
		check(absf(bonus._pin(pin)._slide) < 1.0, "Room %d: %s does not go back" % [id, pin])
		tried += 1
	check(tried == 3, "Room %d has hardly anything to block" % id)


## The balloon and the cart never go through a pin that is still in.
func _apart(id: int) -> void:
	var bonus := main._bonus
	for pin: BonusPin in bonus.pins:
		if pin.pulled:
			continue
		if bonus.world == "gorge":
			var centre := Vector2(473.0, 951.0 + bonus._at)
			var near := Geometry2D.get_closest_point_to_segment(centre, pin.home(), pin.tip())
			check(near.distance_to(centre) > 183.0 - 4.0, "Room %d: the balloon is inside %s" % [id, pin.pin_id])
		elif bonus.world == "volcano":
			var rest := bonus._rest_on(pin)
			check(rest.x == INF or bonus._at <= rest.x + 1.0, "Room %d: the cart is inside %s" % [id, pin.pin_id])


## --- Time, tries, pauses and gestures -----------------------------------------

func _stops() -> void:
	await begin(1)
	for id: int in [1, 2, 3]:
		await pick(id)
		answer("play")
		await frames(2)
		var bonus := main._bonus
		var began := bonus._time
		await until(func() -> bool: return bonus.phase == BonusRoom.Phase.LOST, 60.0)
		var ran := bonus._time - began
		check(absf(ran - Rules.room(id).seconds - BonusRoom.LOOK) < 0.4, "Room %d runs %.1f seconds" % [id, ran])
		touch_ring(Rules.hint(id, []))
		await frames(2)
		check(bonus.out.is_empty(), "A ring can be pulled after the end")
		await until(func() -> bool: return main._sheet.visible, 6.0)
		check(main.trip.bonus_won(id) == 0, "A lost room pays")
		answer("again")
		answer_again("again")
		await opened()
		check(bonus == main._bonus and bonus.phase in [BonusRoom.Phase.LOOKING, BonusRoom.Phase.RUNNING] and bonus.danger < 0.1, "Try again does not start room %d again" % id)
		await seconds(1.6)
		button_of("restart")
		await opened()
		check(bonus._buttons.restart.visible and bonus.danger < 0.05, "The restart button does not start again")
		await win(id)
		check(main.trip.bonus_won(id) > 0, "A room won at the second try does not pay")
		answer("leave")
		await opened()
	# A pause hides the pins and stops the clock.
	await pick(4)
	answer("play")
	await seconds(2.0)
	var room := main._bonus
	for how: String in ["button", "phone"]:
		if how == "button":
			button_of("pause")
		else:
			main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		await frames(3)
		var clock := room._clock
		check(paused and main._sheet.visible and not room._pins.visible, "A pause by %s shows the pins" % how)
		touch_ring(Rules.hint(4, []))
		await seconds(1.0)
		check(room._clock == clock and room.out.is_empty(), "The room goes on during a pause")
		answer("resume")
		await seconds(0.3)
		check(not paused and room._pins.visible and room._clock > clock, "The room does not go on after a pause")
	# The bulb shows a good pull and takes about two seconds.
	var before := room._clock + room._owed
	button_of("hint")
	await frames(2)
	check(room._pin(Rules.hint(4, [])).is_hinted() and room._clock + room._owed - before > 1.9, "The bulb does nothing, or costs nothing")
	button_of("hint")
	await frames(2)
	check(room._clock + room._owed - before < 3.0, "The same hint is charged twice")
	# Drag to the notch, drag back, drag a blocked ring, and two fingers.
	var first := Rules.hint(4, [])
	await drag(first, 14.0)
	check(room.out.is_empty(), "A short drag pulls")
	await drag(first, 30.0)
	check(room.out == [first], "A full drag does not pull")
	var shut: String = room.room.pins.keys().filter(func(pin: String) -> bool: return pin not in room.out and not Rules.blocker(4, room.out, pin).is_empty())[0]
	await drag(shut, 40.0)
	check(shut not in room.out, "A blocked ring can be dragged out")
	button_of("pause")
	await frames(3)
	answer("leave")
	await opened()
	check(main._bonus == null and paused, "Leave does not lead back")
	# Two taps where the player asked for that.
	Progress.set_option("confirm_taps", true)
	main.apply_options()
	await pick(5)
	answer("play")
	await seconds(1.6)
	first = Rules.hint(5, [])
	touch_ring(first)
	await frames(2)
	check(main._bonus.out.is_empty(), "One tap pulls although two are wanted")
	touch_ring(first)
	await frames(2)
	check(main._bonus.out == [first], "The second tap does not pull")
	await stop()


## --- On the way ---------------------------------------------------------------

func _way() -> void:
	# Skipped: on to level 4, and not offered again in this trip.
	await begin(3)
	await solve()
	check(main.get_node("Hud/Footer/Closing").text == "NEXT: BONUS ROOM", "Nothing announces the bonus room")
	var gold: int = main.trip.data.run.pouch
	next()
	await opened()
	check(main._bonus != null and main._bonus.id == 1, "No bonus room after level 3")
	answer("leave")
	await opened()
	check(main._bonus == null and main.position_in_campaign == 4 and main.board.level == Campaign.board_at(4) and main.trip.data.run.pouch == gold, "Skip does not lead to level 4")
	await solve()
	next()
	await opened()
	check(main._bonus == null and main.position_in_campaign == 5, "A bonus room after level 4")
	# Lost twice: the trip goes on, gold and stars stay.
	await solve()
	var stars: Dictionary = main.trip.data.stars.duplicate()
	gold = main.trip.data.run.pouch
	next()
	await opened()
	check(main._bonus.id == 2 and main._bonus._buttons.restart.visible, "No bonus room after level 5")
	answer("play")
	await until(func() -> bool: return main._sheet.visible, 60.0)
	check(main._sheet._buttons.has("again"), "There is no second try")
	answer("again")
	await opened()
	check(not main._bonus._buttons.restart.visible, "A third try is offered by the restart button")
	await until(func() -> bool: return main._sheet.visible, 60.0)
	check(not main._sheet._buttons.has("again") and main.trip.data.run.pouch == gold and main.trip.data.stars == stars, "The second loss costs something, or offers a third try")
	answer("leave")
	await opened()
	check(main.position_in_campaign == 6 and main.trip.data.run.trip == 1, "The next trip does not start after a lost bonus room")
	# Won: paid at once, a phone that dies right then keeps it, and it is not offered again.
	await begin(8)
	await solve()
	next()
	await opened()
	check(main._bonus.id == 3, "No bonus room after level 8")
	answer("play")
	await seconds(1.5)
	await relaunch()
	check(main._bonus == null and main.trip.data.run.status == "won" and main.trip.bonus_due() == 3, "A phone that dies in a bonus room loses it")
	next()
	await opened()
	answer("play")
	await win(3)
	var prize := main.trip.bonus_won(3)
	await relaunch()
	check(prize > 50 and main.trip.bonus_won(3) == prize and main.trip.bonus_due() == 0, "A prize is lost with the phone")
	next()
	await opened()
	check(main._bonus == null and main.position_in_campaign == 9, "A won bonus room is offered again")
	# After level 20 the bonus room comes before the completion view.
	await begin(20)
	await solve()
	next()
	await opened()
	check(main._bonus != null and main._bonus.id == 8 and main._finale == null, "No bonus room after level 20")
	answer("play")
	await win(8)
	answer("leave")
	await until(func() -> bool: return main._finale != null and not main._changing, 10.0)
	check(main._finale != null and main._bonus == null, "The completion view does not follow")
	# Practice offers nothing.
	await begin(3)
	main._go(main.trip.practise(3))
	await opened()
	await solve()
	next()
	await opened()
	check(main._bonus == null, "A bonus room after practice")
	await stop()


## --- Saves --------------------------------------------------------------------

func _saves() -> void:
	# A finished save of 0.19.0 knows nothing of bonus rooms and keeps all it has.
	_forget()
	for id: int in Campaign.ORDER:
		Progress.record(id, 7)
	Progress.set_current(20)
	await start()
	main.trip.data.hauls = [120, 90, 60, 30]
	main.trip.data.erase("bonus")
	SaveStore.write(Expedition.file(), main.trip.data)
	var old := SaveStore.read(Expedition.file())
	await relaunch()
	check(main.trip.vault() == 300 and main.trip.bonus_gold() == 0 and main.trip.data.stars == old.stars, "An old save changed")
	for name: String in old:
		check(main.trip.data[name] == old[name], "The old save lost its " + name)
	await pick(7)
	answer("play")
	# A full storage: nothing is counted until it is written.
	SaveStore.broken = true
	await win(7)
	check(main.trip.bonus_won(7) == 0 and main._sheet._title.text == "THIS COULD NOT BE SAVED", "A full storage is not reported")
	answer("again")
	await frames(3)
	check(main._sheet.visible and main.trip.bonus_won(7) == 0, "The storage is still full")
	SaveStore.broken = false
	answer("again")
	await frames(3)
	check(main.trip.bonus_won(7) > 50 and main.trip.vault() == 300, "The prize is lost with the full storage")
	answer("leave")
	await opened()
	# Nonsense in the new part costs only the new part.
	for bad: Variant in [7, {"won": 3}, {"won": {"1": -5, "2": 9000, "99": 50}, "left": 4}, {}]:
		var data := main.trip.data.duplicate(true)
		data.bonus = bad
		SaveStore.write(Expedition.file(), data)
		await relaunch()
		check(main.trip.vault() == 300 and main.trip.bonus_gold() <= 75, "A damaged bonus part breaks the save: %s" % [bad])
	await stop()


## --- Helpers ------------------------------------------------------------------

func begin(seat: int) -> void:
	if main != null and is_instance_valid(main):
		await stop()
	_forget()
	for i in range(1, seat):
		Progress.record(Campaign.board_at(i), 9)
	Progress.set_current(seat)
	await start()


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
	await seconds(0.25)
	while main._changing:
		await process_frame
	await seconds(0.1)


## Pause, open the list, and tap a card, with real touches.
func pick(id: int) -> void:
	if not paused:
		_press(main._hud._pause)
		await frames(3)
	if not main._hud.menu.get_node("Page").visible:
		press_menu("bonuses")
		await frames(3)
	check(main._hud.menu.get_node("Page").visible, "The door to the bonus rooms does not open")
	press_menu("bonus:%d" % id)
	await opened()
	check(main._bonus != null and main._bonus.id == id and main._sheet.visible, "Room %d does not open" % id)


## Follow the good pulls to the end.
func win(id: int) -> void:
	await seconds(0.5)
	while not Rules.is_won(id, main._bonus.out):
		var pin := Rules.hint(id, main._bonus.out)
		touch_ring(pin)
		await seconds(0.25)
		if pin not in main._bonus.out:
			check(false, "Room %d: %s cannot be pulled" % [id, pin])
			return
	await until(func() -> bool: return main._sheet.visible, 12.0)


## Win the board on the screen.
func solve() -> void:
	for id: String in Rescue.shortest(main.board.state):
		await pull(id)
	await seconds(0.6)
	check(main.board.state.status == "won", "Board %d is not won" % main.board.level)


func next() -> void:
	_press(main.get_node("Hud/Footer"))


func pull(id: String) -> void:
	var at: Vector2 = root.get_screen_transform() * (main.board.get_global_transform() * main.board.pin(id).home())
	touch(at, true)
	touch(at, false)
	await frames(2)
	while main.board.busy:
		await process_frame
	await frames(8)


func ring(id: String) -> Vector2:
	return root.get_screen_transform() * (main._bonus._scene_at + main._bonus._pin(id).home() * main._bonus.unit())


func touch_ring(id: String) -> void:
	touch(ring(id), true)
	touch(ring(id), false)


func drag(id: String, dp: float) -> void:
	var from := ring(id)
	var way: Vector2 = main._bonus._pin(id).pull_direction()
	touch(from, true)
	for i in 6:
		await process_frame
		var event := InputEventScreenDrag.new()
		event.position = from + way * dp * main._pixels_per_dp() * (i + 1) / 6.0 * root.get_screen_transform().get_scale()
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await seconds(0.3)
	touch(from + way * dp * main._pixels_per_dp() * root.get_screen_transform().get_scale(), false)
	await seconds(0.4)


func answer(id: String) -> void:
	_press(main._sheet._buttons[id])


## The same finger once more, when the question is already gone.
func answer_again(id: String) -> void:
	_press(main._sheet._buttons[id])


func press_menu(id: String) -> void:
	_press(main._hud.menu.target(id) if id != "pause" else main._hud.menu._resume)


func button_of(id: String) -> void:
	_press(main._bonus._buttons[id])


func tap_beside() -> void:
	var at := root.get_screen_transform() * Vector2(470, 500)
	touch(at, true)
	touch(at, false)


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


func seconds(count: float) -> void:
	await create_timer(count).timeout


func until(done: Callable, most: float) -> void:
	var from := Time.get_ticks_msec()
	var waited := 0.0
	while not done.call() and waited < most:
		await process_frame
		waited += root.get_process_delta_time()
	check(done.call(), "Waited in vain for %.0f seconds (%d ms)" % [most, Time.get_ticks_msec() - from])


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
