extends SceneTree
## Pictures of the trail from the real game, at any level.
## xvfb-run -a -s "-screen 0 720x1600x24" godot --path . --resolution 720x1600 --language he \
##   --rendering-driver opengl3_es --fixed-fps 30 --script tools/home/trail_shots.gd -- /tmp/shots 7 [notch] [view:3] ...
## The first number is the level that is open, view:n shows the page at another one.

var main: Main
var folder := "/tmp"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var seat := int(args[1])
	Progress.path = "user://trail_%d.cfg" % OS.get_process_id()
	for n in range(1, seat):
		Progress.record(Campaign.board_at(n), 3)
	Progress.set_current(seat)
	var trip := Expedition.new()
	trip.open()
	var data := trip.data.duplicate(true)
	for n in range(1, seat):
		data.stars[str(Campaign.board_at(n))] = [3, 2, 3, 1, 3, 2][n % 6]
		data.hauls[(n - 1) / 5] = mini(150, data.hauls[(n - 1) / 5] + 30)
	SaveStore.write(Expedition.file(), data)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run(args, seat)


func _run(args: PackedStringArray, seat: int) -> void:
	await _wait(0.1)
	main.test_notch = 68.0 * 941.0 / 720.0 if "notch" in args else 0.0
	main._fit()
	await _wait(0.6)
	main._use("home:levels")
	await _wait(0.4)
	await _shot("trail_at_%02d" % seat)
	for arg in args:
		if arg.begins_with("view:"):
			main._home.pages._open.show_level(int(arg.get_slice(":", 1)))
			await _wait(0.2)
			await _shot("trail_%02d_view_%s" % [seat, arg.get_slice(":", 1)])
		if arg.begins_with("row:"):
			main._home.pages._open._go(float(arg.get_slice(":", 1)))
			main._home.pages._open._look()
			await _wait(0.2)
			await _shot("trail_%02d_row_%s" % [seat, arg.get_slice(":", 1)])
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, what])
