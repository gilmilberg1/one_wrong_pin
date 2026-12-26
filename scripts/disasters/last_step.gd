class_name LastStep
extends Disaster
## Board 15, the pin under the planks. The bridge goes, the giant stays, because he
## has not noticed yet. Then he has. He comes up again with one plank on his head.

var giant: Giant


func _play() -> void:
	giant = board._giant
	board.pin("bridge").pull(560.0, 0.32)
	miner.feel(Miner.Mood.ALARM)
	miner.jolt(0.8)
	sound("creak")
	await wait(0.24)
	_drop_the_planks()
	var laughed: bool = giant.get_parent() == board._den
	if laughed:
		# From his doorway he saw it all, and comes out to laugh.
		giant.feel(Giant.Mood.SMUG)
		giant.duck = 0.0
		glide(giant, "shadow", 0.0, 0.3)
		glide(giant, "size", 1.0, 0.44)
		giant.hurry = 0.7
		giant.reparent(board._bridge.get_parent())
		glide(giant, "position", Vector2(464.0, 1160.0), 0.44)
		sound("croc_laugh", -4.0, 0.62)
		await wait(0.40)
		giant.hurry = 0.0
	else:
		giant.feel(Giant.Mood.SMUG)
	look(1.22, Vector2(380, 900), 0.34)
	miner.lids = 0.0
	miner.stare = Vector2(8, 5)
	await wait(0.10 if laughed else 0.46)
	Sound.music(false, 0.05)
	# Down. At us. Down again.
	glide(giant, "lunge", Vector2(-4, 20), 0.12)
	giant.stare = Vector2(-1, 6)
	sound("hm", -2.0, 0.7)
	await wait(0.26)
	glide(giant, "lunge", Vector2.ZERO, 0.10)
	giant.feel(Giant.Mood.STARTLED)
	giant.stare = Vector2.ZERO
	sound("blink", 0.0, 0.8)
	await wait(0.32)
	board.slow(0.4, 0.22)
	giant.jolt(-0.7)
	await wait(0.09)
	sound("fall", 0.0, 0.72)
	look(1.0, Vector2(380, 900), 0.20)
	glide(giant, "shadow", 0.6, 0.4, 0.1)
	glide(giant, "position:y", Level15.WATER_Y + 560.0, 0.46, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	await wait(0.36)
	board._splash(Vector2(464, Level15.WATER_Y - 6.0), 2.6)
	sound("flood", 0.0, 1.1)
	hit(90, 13.0)
	shout("SPLOSH!", Vector2(440, 1190), 0.9, 0.06, 0.26)
	await wait(0.22)
	giant.hide()
	# What goes up comes down on somebody who only wanted to watch.
	drops(miner.position + Vector2(10, -190), Vector2(50, 16), 40, 0.7)
	miner.feel(Miner.Mood.SAD)
	miner.lids = 1.0
	miner.jolt(1.1)
	glide(miner, "lamp", 0.0, 0.1)
	sound("pfft")
	await wait(0.20)
	await _up_again()


func _drop_the_planks() -> void:
	board._planks_gone = true
	sound("crunch", -2.0, 0.9)
	var planks: Array = board._planks
	for i in planks.size():
		var plank: Node2D = planks[i]
		var late := 0.028 * absf(i - 5.0) + 0.03 * (i % 3)
		board._throw(plank, plank.position + Vector2((i - 5.0) * -7.0, Level15.WATER_Y - 1040.0), 0.62, 5.0, (1.0 if i % 2 else -1.0) * (0.8 + 0.23 * (i % 4)), late)
		glide(plank, "modulate", Color(0.25, 0.30, 0.40), 0.5, late + 0.15)
		board.cue([[late + 0.62, plank.hide]])


func _up_again() -> void:
	var lake := Control.new()
	lake.layout_direction = Control.LAYOUT_DIRECTION_LTR
	lake.clip_contents = true
	lake.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lake.size = Vector2(941, Level15.WATER_Y + 2.0)
	front.add_child(lake)
	giant.reparent(lake, false)
	giant.position = Vector2(464, Level15.WATER_Y + 560.0)
	giant.size = 1.0
	giant.shadow = 0.12
	giant.lunge = Vector2.ZERO
	giant.feel(Giant.Mood.GRUMPY)
	giant.stare = Vector2(-9, -4)
	giant.show()
	var plank := (board._planks[5] as Polygon2D).duplicate() as Polygon2D
	plank.modulate = Color.WHITE
	plank.rotation = PI * 0.5 + 0.10
	plank.scale = Vector2(1.5, 3.2)
	plank.position = Vector2(26, -262)
	plank.show()
	giant._head.add_child(plank)
	plank.position = Vector2(8, -172)
	glide(giant, "position:y", Level15.WATER_Y + 226.0, 0.34, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	sound("surface", 0.0, 0.8)
	look(1.32, Vector2(340, 1210), 0.24)
	await wait(0.30)
	drops(Vector2(464, 1360), Vector2(90, 6), 16, 0.4)
	punchline()
	miner.lids = 0.0
	miner.eyes = 1.3
	miner.stare = Vector2(8, 9)
	await wait(0.36)
	miner.eyes = 1.0
	miner.says = "grin"
	miner.stare = Vector2.ZERO
	sound("uh_oh", -3.0)
	await wait(0.32)
	giant.stare = Vector2.ZERO
	await wait(0.26)
	look(1.0, Vector2(340, 1210), 0.24)
	await wait(0.12)
