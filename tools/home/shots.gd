extends SceneTree
## Pictures of the home screen, its pages and the pull, from the real game.
## xvfb-run -a -s "-screen 0 720x1600x24" godot --path . --resolution 720x1600 --language he \
##   --fixed-fps 60 --script tools/home/shots.gd -- /tmp/shots [home] [pages] [pull] [pause]

var main: Main
var folder := "/tmp"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	Progress.path = "user://shots_%d.cfg" % OS.get_process_id()
	for seat in range(1, 7):
		Progress.record(Campaign.board_at(seat), 3)
	Progress.set_current(7)
	var trip := Expedition.new()
	trip.open()
	var data := trip.data.duplicate(true)
	data.hauls = [150, 40, 0, 0]
	for seat in range(1, 7):
		data.stars[str(Campaign.board_at(seat))] = [3, 2, 3, 1, 3, 2][seat - 1]
	data.bonus.won = {"1": 50}
	SaveStore.write(Expedition.file(), data)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run(args)


func _run(args: PackedStringArray) -> void:
	await _wait(0.1)
	main.test_notch = 68.0 * 941.0 / 720.0 if "notch" in args else 0.0
	main._fit()
	await _wait(1.0)
	if "home" in args:
		await _shot("home")
	if "pages" in args:
		for page: String in HomePages.HEADINGS:
			main._home.turn_to(page)
			await _wait(0.2)
			await _shot("page_" + page)
		main._home.turn_to("")
	if "pull" in args:
		main._use("play")
		var at := 0.0
		for next: float in [0.12, 0.28, 0.42, 0.56, 0.70, 0.90, 1.15, 1.30, 1.45, 1.75]:
			await _wait(next - at)
			at = next
			await _shot("pull_%03d" % roundi(next * 100))
		await _wait(1.6)
		await _shot("level")
	if "pause" in args:
		main.set_paused(true)
		await _wait(0.3)
		await _shot("pause")
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, what])
