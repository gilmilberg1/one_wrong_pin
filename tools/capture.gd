extends SceneTree
## Render the opening board to a PNG. Needs a display, a virtual one is fine:
## xvfb-run -a -s "-screen 0 1080x1920x24" godot --path . --resolution 1080x1920 \
##   --script tools/capture.gd -- out.png

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_cmdline_user_args()[0]
	var image := root.get_texture().get_image()
	print("Captured ", image.get_size(), " to ", path, " error ", image.save_png(path))
	quit()
