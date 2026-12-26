extends SceneTree
## Contact sheet of clown poses, to judge a face without playing a scene.
## xvfb-run godot --path . --resolution 1500x1500 --script tools/poses.gd -- /tmp/a.png

const LIST := [
	{"mood": Miner.Mood.CALM}, {"mood": Miner.Mood.CALM, "tall": 1.0}, {"mood": Miner.Mood.HAPPY, "tall": 1.0},
	{"mood": Miner.Mood.SHOUT, "eyes": 1.5, "pupils": 0.5, "gape": 1.9, "tall": 0.6},
	{"mood": Miner.Mood.SHOUT, "eyes": 1.9, "pupils": 0.45, "gape": 2.3, "spread": 1.0, "straddle": 1.0, "stare": Vector2.ZERO},
	{"mood": Miner.Mood.SOOTY, "lids": 0.5, "stare": Vector2(0, 0), "says": "sad"},
	{"mood": Miner.Mood.CALM, "facing": -1.0, "tall": 0.5, "lids": 1.0, "bow": 0.25},
	{"mood": Miner.Mood.ALARM, "facing": -1.0, "look": -1.0, "eyes": 1.6, "pupils": 0.5},
	{"mood": Miner.Mood.SHOUT, "sprint": 4.0, "spin": 0.4}, {"mood": Miner.Mood.SHOUT, "spin": 2.4, "sprint": 4.0},
	{"mood": Miner.Mood.HAPPY, "lids": 0.0, "gape": 1.3, "stare": Vector2(0, 1), "eyes": 1.2},
	{"mood": Miner.Mood.SAD, "hat": false, "lids": 0.45, "stare": Vector2(0, 0)},
]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var back := ColorRect.new()
	back.color = Color(0.22, 0.27, 0.33)
	back.size = Vector2(4000, 4000)
	root.add_child(back)
	var i := 0
	for spec: Dictionary in LIST:
		var who := Clown.new()
		who.size = 1.0
		who.position = Vector2(200 + (i % 4) * 370, 440 + i / 4 * 480)
		root.add_child(who)
		for key: String in spec:
			match key:
				"mood": who.feel(spec.mood)
				"hat": who.wear_helmet(spec.hat)
				_: who.set(key, spec[key])
		i += 1
	var crocs := [
		{}, {"jaw": 1.0, "lid": 0.5, "gaze": Vector2(-6, -4), "bored": 1.0}, {"jaw": -0.42},
		{"jaw": -0.3, "in": true, "eye": 1.5, "pupil": 0.5, "gaze": Vector2(-3, 3), "lid": 0.0, "bored": 1.0},
		{"jaw": 1.0, "hat": true, "lid": 0.5, "bored": 1.0, "gaze": Vector2(0, 0)}, {"flat": 1.0, "jaw": 0.8, "eye": 1.7, "pupil": 0.4, "lid": 0.0},
		{"jaw": 1.0, "puffed": 1.0, "queasy": 1.0, "eye": 1.4, "pupil": 0.5, "lid": 0.0, "lit": 1.0}, {"jaw": 0.55, "in": true, "lit": 1.0, "lid": 0.0},
	]
	for n in crocs.size():
		var c := Diner.new()
		c.position = Vector2(1700 + (n % 2) * 520, 360 + n / 2 * 370)
		root.add_child(c)
		c.mood = Crocodile.Mood.STARTLED if n == 2 else Crocodile.Mood.SMUG
		for key: String in crocs[n]:
			match key:
				"hat": c.wear(true); c.shine(true)
				"in":
					var guest := Clown.new()
					guest.size = 0.42
					c.mouth.add_child(guest)
					guest.position = Vector2(-22, 34)
					guest.feel(Miner.Mood.HAPPY)
					guest.lids = 0.0
					guest.stare = Vector2.ZERO
					guest.tall = 1.0
				_: c.set(key, crocs[n][key])
	for k in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
