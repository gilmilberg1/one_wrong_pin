extends SceneTree
## Play a scripted run on the real game with real touch events, for videos and
## frame checks. Use with Godot's movie writer:
## xvfb-run -a -s "-screen 0 1080x1920x24" godot --path . --resolution 1080x1920 \
##   --write-movie /tmp/win.avi --fixed-fps 60 --script tools/record.gd -- lava water gate
## Tokens: board:ID opens that board (first token only), with:riding brings the fox
## along, a pin ID taps its ring, drag:ID drags it, hint, pause, restart, next,
## tap:NODE presses any button by its path under the game node, sheet:ID answers a
## question, wait:SECONDS, shot:PATH, hold:ID:DP and drop, fast:FACTOR, option:NAME,
## bonus:N opens a bonus room, way:N pulls its next N good pins, try:ID any of them,
## gold:N fills the pouch, vault:N the vault, finds:N, finale opens the last view. "done" anywhere starts from a save with
## a best run on every board.

var main: Main
var _held_at := Vector2.ZERO


func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	Progress.path = "user://record_%d.cfg" % OS.get_process_id()
	Lesson.offered = "lesson" in OS.get_cmdline_user_args()
	_forget()
	if "done" in OS.get_cmdline_user_args():
		for id: int in Campaign.ORDER:
			Progress.record(id, preload("res://logic/rescue_rules.gd").shortest(preload("res://logic/rescue_rules.gd").initial(id)).size())
	main = load("res://scenes/main.tscn").instantiate()
	for token in OS.get_cmdline_user_args():
		if token.begins_with("board:"):
			main.start_board = int(token.get_slice(":", 1))
		elif token.begins_with("with:"):
			main.start_with = token.get_slice(":", 1)
	root.add_child(main)
	_run()


func _run() -> void:
	await process_frame
	# The notch of the phone this is tested on, 68 of 1600 pixels, on a tall screen.
	var view := root.get_visible_rect().size
	main.test_notch = view.y * 68.0 / 1600.0 if view.y > view.x * 2.0 else 0.0
	main._fit()
	await _wait(1.6)
	for token in OS.get_cmdline_user_args():
		var parts := token.split(":")
		match parts[0]:
			"board", "done", "with", "lesson":
				pass
			"next":
				await _tap(_button("hint"))
				await _wait(1.5)
			"wait":
				await _wait(float(parts[1]))
			"bonus":
				if not main.get_tree().paused:
					await _tap(_button("pause"))
					await _wait(0.4)
				main._hud.menu.show_bonus(true)
				await main.open_bonus(int(parts[1]), true)
				await _wait(0.3)
			"bonuses":
				if not main.get_tree().paused:
					await _tap(_button("pause"))
					await _wait(0.4)
				main._hud.menu.show_bonus(true)
				await _wait(0.3)
			"try":
				await _tap(_ring(parts[1]))
				await _wait(0.5)
			"way":
				for k in int(parts[1]) if parts.size() > 1 else 20:
					var next: String = BonusRoom.Rules.hint(main._bonus.id, main._bonus.out)
					if next == "": break
					await _tap(_ring(next))
					await _wait(0.55)
			"hint", "pause", "restart":
				await _tap(_button(parts[0]))
				await _wait(1.6)
			"tap":
				await _tap(root.get_screen_transform() * (main.get_node(parts[1]) as Node2D).global_position)
				await _wait(0.6)
			"sheet":
				await _tap(root.get_screen_transform() * (main._sheet._buttons[parts[1]] as Node2D).global_position)
				await _wait(0.6)
			"gold", "vault":
				if parts[0] == "gold":
					main.trip.data.run.pouch = int(parts[1])
				else:
					main.trip.data.hauls = [mini(int(parts[1]), 150), clampi(int(parts[1]) - 150, 0, 150), clampi(int(parts[1]) - 300, 0, 150), clampi(int(parts[1]) - 450, 0, 150)]
				main.apply_finishes()
				main._hud.set_trip(main.trip, main.position_in_campaign)
			"finds":
				# finds:3 has found the first three hidden diamonds.
				for id: int in Expedition.FINDS.slice(0, int(parts[1])):
					main.trip.data.finds[str(id)] = true
			"finale":
				await main.show_finale()
			"drag":
				var pin := main.board.pin(parts[1])
				await _drag(_screen(pin.home()), _screen(pin.home() + pin.pull_direction() * 90.0))
				await _until_idle()
			"hold":
				# hold:ID:DP draws a ring out and keeps it there. "drop" lets go.
				var pin := main.board.pin(parts[1])
				_touch(_screen(pin.home()), true)
				await _wait(0.05)
				_held_at = _screen(pin.home() + pin.pull_direction() * float(parts[2]) * main._units_per_dp())
				_move(_held_at)
				await _wait(0.3)
			"go":
				# A tap that does not wait for what follows.
				await _tap(_screen(main.board.pin(parts[1]).home()))
			"drop":
				_touch(_held_at, false)
				await _until_idle()
			"shot":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(token.substr(5))
			"use":
				# Any named button of the game, without looking for its place.
				main._use(token.substr(4))
				await _wait(0.8)
			"tape":
				await main.open_tape(Album.recipe(int(parts[1]), "none", Array(parts[2].split(",")), parts[3]), parts[4] if parts.size() > 4 else "quick")
				# Frame numbers for tools/film.py.
				print("FILM from ", Engine.get_process_frames())
				while main.board.busy:
					await process_frame
				print("FILM to ", Engine.get_process_frames())
			"option":
				Progress.set_option(parts[1], true)
				main.apply_options()
			"fast":
				Engine.time_scale = float(parts[1])
			_:
				await _tap(_screen(main.board.pin(token).home()))
				await _until_idle()
	await _wait(2.4)
	_forget()
	quit()


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))


func _move(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	Input.parse_input_event(event)


func _until_idle() -> void:
	await process_frame
	while main.board.busy:
		await process_frame
	if main.board.state.status == "playing":
		await _wait(0.7)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _screen(point: Vector2) -> Vector2:
	return root.get_screen_transform() * (main.board.get_global_transform() * point)


## Middle of a ring in the open bonus room, on the screen.
func _ring(id: String) -> Vector2:
	return root.get_screen_transform() * (main._bonus._scene_at + main._bonus._pin(id).home() * main._bonus.unit())


func _button(id: String) -> Vector2:
	var node: Node2D = main.get_node({"hint": "Hud/Footer", "pause": "Hud/Header/Pause", "restart": "Hud/Header/Restart"}[id])
	return root.get_screen_transform() * node.global_position


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	Input.parse_input_event(event)


func _tap(at: Vector2) -> void:
	_touch(at, true)
	await _wait(0.09)
	_touch(at, false)


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	for i in 10:
		await process_frame
		var event := InputEventScreenDrag.new()
		event.position = from.lerp(to, (i + 1) / 10.0)
		Input.parse_input_event(event)
		await _wait(0.04)
	await _wait(0.25)
	_touch(to, false)
