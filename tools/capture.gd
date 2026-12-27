extends SceneTree
## Render one board's opening to a PNG. The board ID is optional.
## Needs a display, a virtual one is fine:
## xvfb-run -a -s "-screen 0 1080x1920x24" godot --path . --resolution 1080x1920 \
##   --script tools/capture.gd -- out.png 13

func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	Progress.path = "user://capture_progress.cfg"
	Lesson.offered = false
	var args := OS.get_cmdline_user_args()
	var main: Main = load("res://scenes/main.tscn").instantiate()
	main.start_board = int(args[1]) if args.size() > 1 else 0
	root.add_child(main)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var path := OS.get_cmdline_user_args()[0]
	var image := root.get_texture().get_image()
	print("Captured ", image.get_size(), " to ", path, " error ", image.save_png(path))
	quit()
