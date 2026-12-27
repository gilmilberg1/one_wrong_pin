extends SceneTree
## The home screen: who sees it, what the saves keep, every door and the way back, the
## pull by tap and by drag, and the languages and screens it has to survive.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_home.gd
## Also passes with --fixed-fps 10. Its parts run side by side: -- start, won, doors, trail, screens

var errors := 0
var main: Main


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	Progress.path = "user://test_home_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	_run()


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)


func _run() -> void:
	await process_frame
	var parts := OS.get_cmdline_user_args()
	if parts.is_empty() or "start" in parts:
		await _first_start()
		await _second_start()
		await _what_play_opens()
	if parts.is_empty() or "won" in parts:
		await _after_every_level()
	if parts.is_empty() or "doors" in parts:
		await _old_save()
		await _doors()
		await _side_rooms()
		await _touch()
	if parts.is_empty() or "trail" in parts:
		_drawn_way()
		await _trail()
		await _fingers()
	if parts.is_empty() or "screens" in parts:
		await _some_progress()
		await _screens()
	_forget()
	print("Home failures = ", errors)
	quit(1 if errors else 0)


func _start() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _rest()


func _stop() -> void:
	paused = false
	main.free()
	main = null
	await process_frame


func _rest() -> void:
	for i in 3:
		await process_frame
	while main._changing:
		await process_frame
	for i in 2:
		await process_frame


func _use(button: String) -> void:
	main._use(button)
	await _rest()


## Exactly what lies in the files.
func _bytes() -> String:
	var all := ""
	for file: String in [Progress.path, Expedition.file()]:
		all += FileAccess.get_file_as_string(file)
	return all


## Nobody has played yet: the first room, no menu.
func _first_start() -> void:
	_forget()
	await _start()
	check(main._home == null and main.board != null and main.board.level == 101, "A fresh phone does not start in level 1")
	check(main._shade.color.a < 1.0, "Level 1 stays dark")
	await _stop()


## The app was opened once, even without a single pull.
func _second_start() -> void:
	var before := _bytes()
	await _start()
	check(main._home != null and main.board == null, "The second start does not open the home screen")
	check(not main._stage.visible and not main._hud.visible, "The game is drawn behind the home screen")
	check(_bytes() == before, "Looking at the home screen changes the save")
	check(main._home._number.text == "LEVEL 1", "The pin does not name level 1")
	await _use("play")
	check(main._home == null and main.board != null and main.board.level == 101, "The pin does not open level 1")
	check(main._stage.visible and main._hud.visible, "The board stays hidden after the pull")
	check(_bytes() == before, "Opening a room without a pull changes the save")
	await _stop()


## Mid try, lost, won, a practice, a due bonus room, the end of a trip and of the game.
func _what_play_opens() -> void:
	var trip := Expedition.new()
	_forget()
	trip.open()
	trip.jump(3)
	var good := _way(trip.state())
	trip.pull(trip.state(), good[0])
	var before := _bytes()
	await _start()
	check(main._home._number.text == "LEVEL 3", "An open try is not named")
	await _use("play")
	check(main.trip.place().pulls == [good[0]] and main.board.pulls == 1, "An open try does not go on where it stood")
	check(_bytes() == before, "Going on with a try changes the save")
	# To the home screen and back in the middle of it.
	main.set_paused(true)
	await _use("home")
	check(main._home != null and main.board == null and not paused, "The house does not lead home")
	await _use("play")
	check(main.trip.place().pulls == [good[0]], "The way home costs a pull")
	await _stop()

	trip.jump(3)
	for pin: String in Expedition.Rules.pins(13) + Expedition.Rules.pins(13):
		if Expedition.Rules.apply_pin(trip.state(), pin).status != "won":
			trip.pull(trip.state(), pin)
	check(trip.place().status == "lost", "The test lost its loss")
	var gold: int = trip.data.run.pouch
	await _start()
	await _use("play")
	check(main.trip.place().status == "playing" and main.trip.place().pulls.is_empty() and main.trip.data.run.pouch == gold, "A lost try does not start again for free")
	await _stop()

	trip.jump(1)
	_win(trip)
	await _start()
	var due := main.trip.bonus_due()
	check(due > 0 or main._home._number.text == "LEVEL 2", "A won room does not lead on")
	await _use("play")
	check(main.trip.place().seat == (1 if due > 0 else 2), "PLAY opens the wrong room after a win")
	await _stop()

	trip.jump(6)
	trip.practise(1)
	await _start()
	check(main._home._number.text == "LEVEL 6", "A practice hides the trip")
	await _use("play")
	check(main.trip.mode() == "scored" and main.trip.place().seat == 6, "PLAY does not go back to the trip")
	await _stop()


## After every won level the pin names what it opens.
func _after_every_level() -> void:
	var trip := Expedition.new()
	trip.open()
	for seat: int in range(1, 21):
		trip.jump(seat)
		_win(trip)
		await _start()
		var named := int(main._home._number.text.get_slice(" ", 1))
		await _use("play")
		check(main.trip.place().seat == named, "After level %d the pin names %d and opens %d" % [seat, named, main.trip.place().seat])
		check(named == mini(seat + 1, 20) or main.trip.bonus_due() > 0, "After level %d the pin opens %d" % [seat, named])
		await _stop()


## Win the room of the trip by the shortest way.
func _win(trip: Expedition) -> void:
	for pin: String in _way(trip.state()):
		trip.pull(trip.state(), pin)
	check(trip.place().status == "won", "No way to win board %d" % trip.board())


func _way(start: Dictionary) -> Array:
	return Expedition.Rules.find(start, func(s: Dictionary) -> bool: return s.status == "won")


func _some_progress() -> void:
	_forget()
	for seat in range(1, 10):
		Progress.record(Campaign.board_at(seat), 4)
	Progress.set_current(10)


## A phone that comes from a build before the trips: its progress is all there.
func _old_save() -> void:
	_some_progress()
	await _start()
	check(main._home != null and main._home._number.text == "LEVEL 10", "An old save does not open the home screen at its level")
	check(Progress.reached() == 10 and Progress.best(101) == 4, "An old save lost something")
	await _use("home:levels")
	var page: Node2D = main._home.pages._open
	for i in 20:
		check(page.picks[i].get_node("Star1").texture == (PauseMenu.STAR if i < 9 else PauseMenu.NO_STAR), "Level %d shows the wrong stars" % (i + 1))
	await _stop()


## Every door, by touch, and the way back.
func _doors() -> void:
	await _start()
	var home := main._home
	for page: String in HomePages.HEADINGS:
		await _tap(_middle("home:" + page))
		check(home.pages.page == page and home.pages.visible, "The door to %s does not open" % page)
		await _tap(home.pages._back.global_position)
		check(home.pages.page == "" and not home.pages.visible, "There is no way back from " + page)
	for page: String in ["bonus", "disasters"]:
		await _use("home:" + page)
		await _tap(home.pages._open.back.global_position)
		check(home.pages.page == "", "The lower BACK of %s does nothing" % page)
	# Settings.
	await _use("home:settings")
	for option: String in ["no_effects", "no_music", "no_touch", "calm_motion"]:
		var before := Progress.option(option)
		await _tap(home.pages.target("option:" + option).global_position)
		check(Progress.option(option) != before, "The switch %s does nothing" % option)
		await _tap(home.pages.target("option:" + option).global_position)
		check(Progress.option(option) == before, "The switch %s does not go back" % option)
	# The vault.
	var data := main.trip.data.duplicate(true)
	data.hauls = [150, 150, 150, 150]
	SaveStore.write(Expedition.file(), data)
	await _stop()
	await _start()
	await _use("home:vault")
	for finish: String in Expedition.FINISHES:
		var worn := main.trip.wears(finish)
		await _tap(main._home.pages.target("finish:" + finish).global_position)
		check(main.trip.wears(finish) != worn, "%s cannot be changed on the home screen" % finish)
		await _tap(main._home.pages.target("finish:" + finish).global_position)
	# A level that is open, one that is not.
	await _use("home:levels")
	await _tap(_coin(15))
	check(main._home != null and not main._changing, "A locked level opens")
	await _tap(_coin(2))
	check(main._home == null and main.trip.mode() == "practice" and main.board.level == 102, "A level cannot be practised from the home screen")
	await _stop()
	# The level of the open trip, from its card.
	await _start()
	await _use("home:levels")
	await _tap(_coin(10))
	check(main._home == null and main.trip.mode() == "scored" and main.trip.place().seat == 10, "The card of the open level does not lead there")
	await _use("home")
	await _use("home:levels")
	await _use("trip:0")
	if main._sheet.visible:
		await _use("sheet:yes")
	check(main._home == null and main.trip.place().seat == 1 and main.trip.data.run.trip == 0, "A new trip cannot be started from the home screen")
	await _stop()


## Bring a level of the trail into view, and where it is then.
func _coin(seat: int) -> Vector2:
	var page: Node2D = main._home.pages._open
	if page is TrailPage:
		page.show_level(seat)
	return page.picks[seat - 1].global_position


## The way never crosses itself, stays on the picture, and leaves the coins room.
func _drawn_way() -> void:
	var legs: Array[float] = []
	var curve := TrailMap.way(legs)
	check(legs.size() == 20, "The way does not lead past twenty coins")
	for i in range(1, legs.size()):
		check(legs[i] > legs[i - 1], "The way does not reach level %d after level %d" % [i + 1, i])
	var points := PackedVector2Array()
	for i in int(curve.get_baked_length() / 12.0):
		points.append(curve.sample_baked(i * 12.0))
		check(points[-1].x > 30.0 and points[-1].x < TrailMap.WIDE - 30.0, "The way leaves the picture at %s" % points[-1])
	for i in points.size() - 1:
		for k in range(i + 2, points.size() - 1):
			if absf(points[i].y - points[k].y) < 30.0 and Geometry2D.segment_intersects_segment(points[i], points[i + 1], points[k], points[k + 1]) != null:
				check(false, "The way crosses itself at %s" % points[i])
	for seat in range(1, 21):
		var here := TrailMap.coin(seat)
		check(TrailMap.region_of(here.y) == (seat - 1) / 5, "Level %d lies in the wrong place" % seat)
		var side: int = TrailMap.SIDES[(seat - 1) / 5][(seat - 1) % 5]
		var miner := Rect2(here.x + side * TrailPage.MINER_AWAY / 1.2447 - 45.0, here.y - 130.0, 90.0, 176.0)
		check(miner.position.x > 0.0 and miner.end.x < TrailMap.WIDE, "The miner leaves the picture at level %d" % seat)
		for other in range(1, 21):
			if other != seat:
				var there := TrailMap.coin(other)
				check(here.distance_to(there) > 125.0, "Levels %d and %d are too close" % [seat, other])
				check(not miner.intersects(Rect2(there - Vector2(38, 38), Vector2(76, 76))), "At level %d the miner hides level %d" % [seat, other])


## All twenty levels, locked and open, on short, tall and notched screens.
func _trail() -> void:
	for size: Vector2i in [Vector2i(941, 1672), Vector2i(941, 2091), Vector2i(941, 2230), Vector2i(1254, 1672)]:
		root.content_scale_size = size
		root.size = size
		for reached: int in [1, 7, 20]:
			_forget()
			for seat in range(1, reached):
				Progress.record(Campaign.board_at(seat), 4)
			Progress.set_current(reached)
			await _start()
			for notch: float in [0.0, 90.0]:
				main.test_notch = notch
				main._fit()
				main._home.turn_to("")
				main._home.turn_to("levels")
				await process_frame
				var page: TrailPage = main._home.pages._open
				var small := main._pixels_per_dp()
				var own: Vector2 = page.picks[reached - 1].global_position
				check(main._home.button_at(own, small) == "level:%d" % reached, "The trail does not open at level %d at %s" % [reached, size])
				check(page._miner.visible and page._region == (reached - 1) / 5, "The miner does not wait at level %d" % reached)
				for seat in range(1, 21):
					var at := _coin(seat)
					check(Rect2(Vector2(50, notch), Vector2(size) - Vector2(100, notch)).has_point(at), "Level %d is off the screen at %s" % [seat, size])
					check(main._home.button_at(at, small) == ("level:%d" % seat if seat <= reached else ""), "Level %d answers %s with %d open" % [seat, main._home.button_at(at, small), reached])
					check(page._region == (seat - 1) / 5, "The heading is wrong at level %d" % seat)
					check(page._fresh.visible == (page._region * 5 < reached), "NEW TRIP is wrong at level %d" % seat)
					if page._fresh.visible:
						check(main._home.button_at(page._fresh.global_position, small) == "trip:%d" % page._region, "NEW TRIP does not answer")
				# From place to place by the ways at the lower edge, up and down again.
				page.show_level(1)
				for step: int in [1, 1, 1, -1, -1, -1]:
					var pill: Ui.Pill = page._up if step > 0 else page._down
					var to := page._region + step
					var way := main._home.button_at(pill.global_position, small)
					check(way == "walk:%d" % to, "The way to place %d answers %s" % [to, way])
					main._use(way)
					while page._goal != INF:
						await process_frame
					check(page._region == to, "The way leads to place %d and not to %d" % [page._region, to])
				check(not page._down.visible and page._up.visible, "There is a way below the lowest place")
			await _stop()
	root.content_scale_size = Vector2i(941, 1672)
	root.size = Vector2i(941, 1672)


## Drag, throw, stop, both ends, and a finger that starts on a coin.
func _fingers() -> void:
	_some_progress()
	await _start()
	await _use("home:levels")
	var page: TrailPage = main._home.pages._open
	var at := _coin(8)
	var before := page._at
	_send(at, true)
	await process_frame
	check(main._button == "level:8", "A finger on level 8 does not press it")
	for i in 12:
		_move(at + Vector2(0, 14.0 * (i + 1)))
		await process_frame
	check(main._button == "", "A moving finger still presses the level")
	check(absf(before - page._at - (168.0 - 9.0 * main._pixels_per_dp())) < 2.0, "The picture does not follow the finger: %f" % (before - page._at))
	_send(at + Vector2(0, 168), false)
	check(main._home != null and not main._changing, "A moved finger opens a level")
	var there := page._at
	for i in 4:
		await process_frame
	check(page._at < there - 10.0, "A thrown picture does not slide")
	_send(at, true)
	there = page._at
	check(main._button == "", "The finger that stops the picture presses a level")
	_send(at, false)
	for i in 10:
		await process_frame
	check(page._at == there and main._home != null, "The picture does not stop under the finger")
	# Resting before letting go throws nothing.
	_send(at, true)
	for i in 5:
		_move(at + Vector2(0, -20.0 * (i + 1)))
		await process_frame
	for i in 14:
		await process_frame
	_send(at + Vector2(0, -100), false)
	there = page._at
	for i in 6:
		await process_frame
	check(page._at == there, "A resting finger throws the picture")
	# Both ends hold.
	for way: float in [1.0, -1.0]:
		for pull in 40:
			_send(Vector2(470, 800), true)
			for i in 5:
				_move(Vector2(470, 800.0 + way * 110.0 * (i + 1)))
				await process_frame
			_send(Vector2(470, 800.0 + way * 550.0), false)
		for i in 240:
			await process_frame
		check(absf(page._at - (0.0 if way > 0.0 else page._last_row())) < 1.0, "The end of the trail does not hold: %f" % page._at)
	# A canceled touch leaves nothing behind, a small tremble is still a tap.
	_send(Vector2(470, 800), true)
	main._let_go()
	check(page._finger == -1, "A canceled finger stays on the picture")
	page.show_level(10)
	at = page.picks[9].global_position
	_send(at, true)
	_move(at + Vector2(3, 9))
	await process_frame
	_send(at + Vector2(3, 9), false)
	await _rest()
	check(main._home == null and main.trip.place().seat == 10, "A trembling tap does not open the level")
	await _stop()


## Bonus rooms and replays lead back to the page they were opened from.
func _side_rooms() -> void:
	await _start()
	var trip_before: Dictionary = main.trip.data.run.duplicate(true)
	await _use("home:bonus")
	await _use("bonus:2")
	check(main._bonus != null and main._home == null, "A bonus room does not open from the home screen")
	await _use("sheet:leave")
	check(main._bonus == null and main._home != null and main._home.pages.page == "bonus", "A bonus room does not lead back to its page")
	await _use("bonus:1")
	await _use("sheet:play")
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _rest()
	await _use("sheet:leave")
	check(main._home != null and not paused, "Leaving a paused bonus room does not lead home")
	# A disaster that was found.
	var trip := main.trip
	trip.practise(3)
	var tape := {}
	for order: Array in [["lava"], ["water"], ["gate"], ["lava", "gate"], ["lava", "water"], ["gate", "lava"], ["water", "lava"], ["gate", "water"]]:
		trip.practise(3)
		for pin: String in order:
			trip.pull(trip.state(), pin)
		if not trip.data.album.is_empty():
			tape = trip.data.album.values()[0]
			break
	check(not tape.is_empty(), "The test found no disaster")
	trip.leave_aside()
	main._home.turn_to("disasters")
	await _use("page:%d" % Album.index_of(tape.id))
	check(main._home == null and main.board != null and not main._tape.is_empty(), "A replay does not start from the home screen")
	while not main._sheet.visible:
		await process_frame
	await _use("sheet:leave")
	check(main._home != null and main._home.pages.page == "disasters" and main.board == null and main._tape.is_empty(), "A replay does not lead back to its page")
	check(main.trip.data.run == trip_before, "The side rooms changed the trip")
	# The pause screen still has its own way back.
	await _use("home:")
	await _use("play")
	main.set_paused(true)
	await _use("bonus:1")
	await _use("sheet:leave")
	check(main._home == null and paused and main._hud.menu.get_node("Page").visible, "A bonus room of the pause screen leads to the home screen")
	await _stop()


## The pin by tap, by drag, and let go too early.
func _touch() -> void:
	for how: String in ["ring", "word", "drag", "short", "hurry"]:
		await _start()
		var home := main._home
		var ring := home._origin + HomeScreen.RING * home._scale
		match how:
			"ring", "hurry":
				_send(ring, true)
				await process_frame
				_send(ring, false)
			"word":
				var word := home._origin + Vector2(300, 560) * home._scale
				_send(word, true)
				await process_frame
				_send(word, false)
			"drag", "short":
				var far := 60.0 if how == "drag" else 16.0
				_send(ring, true)
				for i in 6:
					await process_frame
					_move(ring + Vector2(far * home._scale * (i + 1) / 6.0, 4.0))
				check(home.is_drawn() == (how == "drag"), "The notch of the pin is wrong for " + how)
				# Out of the zone of the ring and up in the air.
				_send(ring + Vector2(far * home._scale, -260.0 * home._scale), false)
		if how == "hurry":
			_send(Vector2(100, 100), true)
			_send(Vector2(100, 100), false)
			check(home._speed == 1.0, "A double tap on the pin skips the show")
			while home._show < 0.4:
				await process_frame
			_send(Vector2(100, 100), true)
			_send(Vector2(100, 100), false)
			check(home._speed > 3.0, "A tap does not shorten the show")
		await _rest()
		if how == "short":
			check(main._home != null and home._show < 0.0 and home._wish == 0.0, "Half a pull opens the level")
		else:
			check(main._home == null and main.board != null, "The pin does not open the level by " + how)
		await _stop()


## Mirrored languages, short, tall and wide screens, and a notch: every target is on the
## screen, large enough, and no two lie over each other.
func _screens() -> void:
	for locale: String in ["en", "he", "ar"]:
		TranslationServer.set_locale(locale)
		for size: Vector2i in [Vector2i(941, 1672), Vector2i(941, 2091), Vector2i(941, 2230), Vector2i(1254, 1672)]:
			root.content_scale_size = size
			root.size = size
			await _start()
			for notch: float in [0.0, 90.0]:
				main.test_notch = notch
				main._fit()
				await process_frame
				var home := main._home
				var view := Vector2(size)
				var doors := ["play", "home:settings", "home:bonus", "home:vault", "home:disasters", "home:levels"]
				var small := 48.0 * main._pixels_per_dp()
				for door: String in doors:
					var area := _area(door, view)
					check(area.size.x + 16.0 >= small and area.size.y + 16.0 >= small, "%s is too small at %s: %s" % [door, size, area])
					check(home.button_at(_middle(door), main._pixels_per_dp()) == door, "%s is covered at %s" % [door, size])
				var title := home._title
				var edge: float = title.global_position.y - title.texture.get_height() * 0.5 * home._unit
				check(edge >= notch, "The title is under the notch at %s" % size)
				for page: String in HomePages.HEADINGS:
					home.turn_to(page)
					await process_frame
					for item in home.pages.find_children("*", "Label", true, false):
						var label := item as Label
						# The coins of the trail come and go with the picture, see _trail.
						if not label.is_visible_in_tree() or label.text == "" or label.get_parent() is LevelCoin:
							continue
						check(label.global_position.y >= notch - 20.0 and label.global_position.y + label.size.y * home._unit <= view.y + 2.0, "%s: '%s' is off the screen at %s" % [page, label.text, size])
				home.turn_to("")
			await _stop()
	TranslationServer.set_locale("en")


## The part of the screen that answers with a button, asked every 16 pixels.
func _area(button: String, view: Vector2) -> Rect2:
	var found := Rect2()
	var any := false
	for y in range(0, int(view.y), 16):
		for x in range(0, int(view.x), 16):
			if main._home.button_at(Vector2(x, y), main._pixels_per_dp()) == button:
				found = found.expand(Vector2(x, y)) if any else Rect2(x, y, 0, 0)
				any = true
	return found


func _middle(button: String) -> Vector2:
	var home := main._home
	if button == "play":
		return home._origin + HomeScreen.RING * home._scale
	if button == "home:settings":
		return home._gear.global_position
	if button == "home:bonus":
		return home._origin + home._balloon_at * home._scale
	return home._origin + (HomeScreen.SPOTS[button][-1] as Rect2).get_center() * home._scale


func _tap(at: Vector2) -> void:
	_send(at, true)
	await process_frame
	_send(at, false)
	await _rest()


func _send(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	main._unhandled_input(event)


func _move(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	main._unhandled_input(event)
