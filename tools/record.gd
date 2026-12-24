extends SceneTree
## Play a scripted run on the real game with real touch events, for videos and
## frame checks. Use with Godot's movie writer:
## xvfb-run -a -s "-screen 0 1080x1920x24" godot --path . --resolution 1080x1920 \
##   --write-movie /tmp/win.avi --fixed-fps 60 --script tools/record.gd -- lava water gate
## Tokens: board:ID opens that board (first token only), a pin ID taps its ring, drag:ID drags it,
## hint, pause, restart, next, wait:SECONDS. "done" anywhere starts from a save
## with a best run on every board.

var main: Main


func _initialize() -> void:
	Progress.path = "user://record_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	if "done" in OS.get_cmdline_user_args():
		for id: int in Campaign.ORDER:
			Progress.record(id, preload("res://logic/rescue_rules.gd").shortest(preload("res://logic/rescue_rules.gd").initial(id)).size())
	main = load("res://scenes/main.tscn").instantiate()
	for token in OS.get_cmdline_user_args():
		if token.begins_with("board:"):
			main.start_board = int(token.get_slice(":", 1))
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
			"board", "done":
				pass
			"next":
				await _tap(_button("hint"))
				await _wait(1.5)
			"wait":
				await _wait(float(parts[1]))
			"hint", "pause", "restart":
				await _tap(_button(parts[0]))
				await _wait(1.6)
			"drag":
				var pin := main.board.pin(parts[1])
				await _drag(_screen(pin.home()), _screen(pin.home() + pin.pull_direction() * 90.0))
				await _until_idle()
			_:
				await _tap(_screen(main.board.pin(token).home()))
				await _until_idle()
	await _wait(2.4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	quit()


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
	_touch(to, false)
