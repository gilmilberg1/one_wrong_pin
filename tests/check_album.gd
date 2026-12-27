extends SceneTree
## The disaster album and the show around a defeat: what is collected, what a replay
## may never touch, memory, skipping, sound rules. Uses the real game scene.
## godot --headless --fixed-fps 60 --language he --path . --script tests/check_album.gd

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
	Progress.path = "user://test_album_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	_forget()
	_run()


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)


func _run() -> void:
	_recipes()
	await _start(13)
	await _collect_scored()
	await _replay_changes_nothing()
	await _long_version()
	await _skip()
	await _restart_in_the_middle()
	await _practice_is_free()
	await _every_page()
	await _cold_start()
	await _senses()
	await _compare()
	_old_and_broken_saves()
	_forget()
	print("Album failures = ", errors)
	quit(1 if errors else 0)


func _start(board: int) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.start_board = board
	root.add_child(main)
	await _open()


func _open() -> void:
	await frames(3)
	while main._changing:
		await process_frame
	await frames(2)


func frames(count: int) -> void:
	for i in count:
		await process_frame


func settle() -> void:
	await process_frame
	while main.board.busy:
		await process_frame
	await frames(2)


func play(pulls: Array) -> void:
	for pin: String in pulls:
		main.board.pull(pin)
		await settle()


func again() -> void:
	main.restart()
	await _open()


## Shortest way from a fresh room to one ending.
func way(board: int, reason: String) -> Array:
	var open: Array = [[]]
	while not open.is_empty():
		var pulls: Array = open.pop_front()
		var state: Dictionary = Rules.replay(board, "none", pulls)
		if state.status == "lost" and state.reason == reason:
			return pulls
		if state.status == "playing" and pulls.size() < 5:
			for pin: String in Rules.pins(board):
				if Rules.apply_pin(state, pin) != state:
					open.append(pulls + [pin])
	return []


func kept() -> String:
	return var_to_str(SaveStore.read(Expedition.file())) + var_to_str(FileAccess.get_file_as_string(Progress.path))


func _recipes() -> void:
	check(Album.ENTRIES.size() == 6, "The album has six pages")
	for entry: Dictionary in Album.ENTRIES:
		var board := Album.board_of(entry.id)
		var reason: String = entry.id.get_slice(":", 1)
		var pulls := way(board, reason)
		var tape := Album.recipe(board, "none", pulls, reason)
		check(not pulls.is_empty() and Album.is_playable(tape), "%s cannot be reached" % entry.id)
		check(Hud.LOSS_TEXT.has(reason), "%s has no words" % reason)
		for variant: String in ["quick", "encore"] if Show.has_encore(board) else ["quick"]:
			check(Share.has_clip(Album.slug(entry.id, variant)) and FileAccess.file_exists(Share.STILLS % Album.slug(entry.id, variant)), "%s has no %s clip" % [entry.id, variant])
		var wrong := tape.duplicate(true)
		wrong.ending = "crocodile" if reason != "crocodile" else "hot_trench"
		check(not Album.is_playable(wrong), "A recipe with a wrong ending plays")
		wrong = tape.duplicate(true)
		wrong.v = 2
		check(not Album.is_playable(wrong), "A recipe of a later version plays")
	check(Album.recipe(17, "none", ["x"], "crocodile").is_empty(), "A room without a page gives a recipe")


func _collect_scored() -> void:
	main.trip.data.run.pouch = 30
	await play(["gate"])
	check(main.trip.data.album.has("13:crocodile") and main.trip.data.album.size() == 1, "The defeat is not in the album")
	check(main.trip.data.run.pouch == 30 - Expedition.BALANCE.first_failure, "A scored defeat has another price than before")
	check(main._hud._album.visible and "NEW" in main._hud._album.words.text, "The stamp is missing")
	check(SaveStore.read(Expedition.file()).album.has("13:crocodile"), "The page was not saved with the pull")
	await again()
	await play(["gate"])
	check(main.trip.data.album.size() == 1 and "NEW" not in main._hud._album.words.text, "The same defeat counts twice")


func _replay_changes_nothing() -> void:
	var before := kept()
	var gold: int = main.trip.data.run.pouch
	for i in 3:
		await main.open_tape(main.trip.data.album["13:crocodile"])
		await settle()
		check(main._sheet.visible and main.board.state.reason == "crocodile", "The replay has no end")
		check(main.trip.data.run.pouch == gold and kept() == before, "A replay changed the save")
	check(Show.times(13) == 2, "The miner remembers a replay")
	main._answer("leave")
	await _open()
	check(paused and main._hud.menu.album_is_open(), "A replay does not lead back to the album")
	check(main._tape.is_empty() and main.board.state.status == "lost" and kept() == before, "The trip did not wait for the replay")
	main.set_paused(false)


func _long_version() -> void:
	await again()
	check(main.board.lesson == "crocodile", "Twice the same and he has learned nothing")
	main.board.pull("gate")
	check(main.board.variant == "encore", "The third time in a row is not the long one")
	await settle()
	check(main.trip.data.album["13:crocodile"].variant == "encore", "The long version was not kept")
	await again()
	main.board.pull("gate")
	check(main.board.variant == "quick", "The fourth time is long again")
	await settle()


## A tap runs a decided loss to its end, and never a pull that is still open.
func _skip() -> void:
	await again()
	main.board.pull("lava")
	await frames(10)
	check(not main.board.skip(), "A pull that lost nothing can be skipped")
	await settle()
	main.board.pull("gate")
	await frames(20)
	main._finger(Vector2(300, 700), true, 0)
	main._finger(Vector2(300, 700), false, 0)
	check(main.board.skipped, "A tap does not skip")
	var count := 0
	while main.board.busy:
		await process_frame
		count += 1
	check(count < 60, "Skipping takes %d frames" % count)
	await frames(3)
	check(is_equal_approx(Engine.time_scale, 1.0), "Time stays fast after a skip")
	check(main.trip.data.album.has("13:hot_trench"), "A skipped defeat is not kept")
	# The great collapse can be cut short anywhere.
	for when: int in [10, 150, 320, 420, 520, 700]:
		await again()
		Show.forget()
		main.board.pull("gate")
		await frames(maxi(int(when / 60.0 / root.get_process_delta_time()), 2))
		check(main.board.busy and main.board.skip(), "The collapse cannot be skipped after %d frames" % when)
		count = 0
		while main.board.busy:
			await process_frame
			count += 1
		print("  skipped after %.1f s, %d frames" % [when / 60.0, count])
		check(count < 130, "Skipping the collapse takes %d frames" % count)
		await frames(3)
		var scene: Collapse = main.board.find_children("*", "Collapse", true, false)[0]
		check(scene.man.shown == "blank" and scene.beast.shown == "laugh" and is_equal_approx(main.board.zoom, 1.45), "The collapse did not end after a skip")
	Show.forget()


func _restart_in_the_middle() -> void:
	for wait: int in [5, 30, 70, 120, 170, 260, 330, 400, 470, 560, 640, 760]:
		await again()
		main.board.pull("gate")
		await frames(wait)
		await again()
		check(is_equal_approx(Engine.time_scale, 1.0) and main.board.zoom == 1.0 and main.board.state.status == "playing", "A restart after %d frames leaves something behind" % wait)
		check(not main.board.busy, "The new try is still moving")
		main.board.pull("lava")
		check(main.board.pulls == 1, "The new try cannot be played")
		await settle()
	# A pause holds the scene and its slow motion.
	await again()
	main.board.pull("gate")
	await frames(45)
	main.set_paused(true)
	await frames(3)
	var before: Vector2 = main.board._croc.position + main.board._miner.position
	await frames(40)
	check(before == main.board._croc.position + main.board._miner.position, "The scene goes on during a pause")
	main.set_paused(false)
	await settle()


func _practice_is_free() -> void:
	main.trip.practise(3)
	main._travel()
	await _open()
	var gold: int = main.trip.data.run.pouch
	check(not main.trip.data.album.has("13:solid_plug_above_crocodile"), "The test is not fresh")
	await play(["water"])
	check(main.trip.data.album.has("13:solid_plug_above_crocodile") and main.trip.data.run.pouch == gold, "Practice does not collect, or it costs")
	main.trip.leave_aside()


func _every_page() -> void:
	for board: int in [15, 14, 106]:
		main.trip.jump(Campaign.position_of(board))
		main._travel()
		await _open()
		for entry: Dictionary in Album.ENTRIES:
			if Album.board_of(entry.id) == board:
				await play(way(board, entry.id.get_slice(":", 1)))
				check(main.trip.data.album.has(entry.id), "%s is not collected" % entry.id)
	check(main.trip.data.album.size() == 6, "Not all six can be found")
	# Every way to the same ending has to run, not only the shortest.
	for case: Array in [[15, ["rocks", "bridge"]], [14, ["key"]], [13, ["pan", "gate"]]]:
		# The pins of the amber are there only after a first win.
		Progress.record(case[0], 3)
		main.trip.jump(Campaign.position_of(case[0]))
		main._travel()
		await _open()
		await play(case[1])
		check(main.board.state.status == "lost", "Board %d survives %s" % case)
	main.set_paused(true)
	main._hud.menu.show_album(true)
	for i in 6:
		main._hud.menu.refresh(main.trip, 3)
		check(main._hud.menu._album._views[i].visible, "Page %d hides its picture" % i)
	main.set_paused(false)


## A new process plays all six from the save alone.
func _cold_start() -> void:
	main.free()
	Show.forget()
	await _start(0)
	var before := kept()
	for entry: Dictionary in Album.ENTRIES:
		await main.open_tape(main.trip.data.album[entry.id], "quick")
		await settle()
		check(main.board.state.reason == entry.id.get_slice(":", 1), "%s does not replay" % entry.id)
		await frames(20)
		# The collapse stays with its two figures, above the question that follows.
		check(is_equal_approx(main.board.zoom, 1.45 if entry.id == "13:crocodile" else 1.0) and main.board.pace == 1.0, "%s leaves the camera behind" % entry.id)
	check(kept() == before, "Replays after a cold start changed the save")
	check(Share.send("13_crocodile", "x") == "nothing", "This machine has no share sheet")
	for entry: Dictionary in Album.ENTRIES.slice(0, 3):
		await main.open_tape(main.trip.data.album[entry.id], "encore")
		await settle()
		await frames(30)
		check(is_equal_approx(main.board.zoom, 1.0), "The long %s leaves the camera behind" % entry.id)
	main._answer("leave")
	await _open()
	main.set_paused(false)


func _senses() -> void:
	main.trip.jump(3)
	main._travel()
	await _open()
	Sound.log.clear()
	Sound.pulses.clear()
	await play(["gate"])
	check("sneeze" in Sound.log and "pin_out" in Sound.log, "The defeat is silent")
	check(Sound.pulses.size() == 1, "%d pulses for one outcome" % Sound.pulses.size())
	# Behind the shade nothing may be heard: the settled loss is opened again.
	Sound.log.clear()
	Sound.pulses.clear()
	main.free()
	await _start(0)
	check(main.board.state.status == "lost", "The settled loss is gone")
	check(Sound.log.is_empty() and Sound.pulses.is_empty(), "Catching up is loud: %s" % [Sound.log])
	for option: String in ["no_effects", "no_music", "no_touch"]:
		Progress.set_option(option, true)
	main.apply_options()
	await again()
	await play(["gate"])
	check(Sound.pulses.is_empty() and not Sound.effects_on and not Sound.music_on, "The switches do nothing")
	for option: String in ["no_effects", "no_music", "no_touch"]:
		Progress.set_option(option, false)
	main.apply_options()
	# Every sound that is named anywhere exists.
	var named := RegEx.create_from_string("(?:Sound\\.(?:play|some)(?:\\.bind)?|\\tsound)\\(\"([a-z_]+)\"")
	for folder: String in ["res://scripts", "res://scripts/disasters", "res://scripts/extras"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for hit in named.search_all(FileAccess.get_file_as_string(folder + "/" + file)):
					check(ResourceLoader.exists(Sound.FOLDER % hit.get_string(1)), "%s asks for the sound %s" % [file, hit.get_string(1)])


## The old presentation stands on the same start and gives the same result.
func _compare() -> void:
	var ends := []
	# Every wait ends on a frame, so times mean nothing at 10 frames a second.
	var coarse := root.get_process_delta_time() > 0.04
	var known: Array = JSON.parse_string(FileAccess.get_file_as_string("res://docs/baseline/board-13.json")).traces
	for original: bool in [false, true]:
		Progress.set_option("original_show", original)
		main.apply_options()
		Show.forget()
		for pulls: Array in [["gate"], ["water"], ["lava", "gate"], ["lava", "pan", "water", "gate"]]:
			Progress.record(13, 3)
			main.trip.practise(3)
			main._travel()
			await _open()
			var count := 0.0
			for pin: String in pulls:
				main.board.pull(pin)
				while main.board.busy:
					await process_frame
					count += root.get_process_delta_time() / Engine.time_scale * 60.0
			check(main.board.variant == ("original" if original else "quick") or main.board.state.status == "won", "The wrong show")
			ends.append([var_to_str(main.board.state), count])
			if original:
				var other: Array = ends[ends.size() - 5]
				check(other[0] == ends[-1][0], "The two versions end differently")
				# And the old one is what 0.21.0 really did.
				var trace: Dictionary = known.filter(func(t: Dictionary) -> bool: return t.pulls == pulls)[0]
				var seconds: float = trace.steps.reduce(func(sum: float, step: Dictionary) -> float: return sum + step.seconds, 0.0)
				check(trace.steps[-1].status == main.board.state.status and trace.steps[-1].reason == main.board.state.reason and (coarse or absf(seconds - count / 60.0) < 0.15), "%s is not the recorded baseline, %.2f and %.2f s" % [pulls, seconds, count / 60.0])
				var added: float = (other[1] - count) / 60.0
				print("  %s: %.2f s, before %.2f s, added %.2f s" % [pulls, other[1] / 60.0, count / 60.0, added])
				# The gate has the great scene that the owner asked for, the others stay short.
				check(coarse or added < (12.0 if pulls == ["gate"] else 1.5), "%s adds %.2f s" % [pulls, added])
	Progress.set_option("original_show", false)
	main.apply_options()


func _old_and_broken_saves() -> void:
	var saved: Dictionary = SaveStore.read(Expedition.file())
	saved.erase("album")
	saved.run.pouch = 77
	SaveStore.write(Expedition.file(), saved)
	var trip := Expedition.new()
	trip.open()
	check(trip.data.album.is_empty() and trip.data.run.pouch == 77, "A save of 0.21.0 is not read as it is")
	saved.album = {"13:crocodile": "?", "9:nothing": {}, "13:hot_trench": {"v": 9}}
	SaveStore.write(Expedition.file(), saved)
	trip = Expedition.new()
	trip.open()
	check(trip.data.album.keys() == ["13:hot_trench"] and not Album.is_playable(trip.data.album["13:hot_trench"]), "A broken album is not mended")
