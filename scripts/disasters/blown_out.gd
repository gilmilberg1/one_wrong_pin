class_name BlownOut
extends Disaster
## Lava, then the gate, in the owner's words: a boot starts smoking, the miner hops
## back and tries to blow it out, and then the lamp on his helmet flickers off.

var _smoke: CPUParticles2D


func rehearse(on: Board) -> void:
	super(on)
	miner.hot_boot = 1.0


func _play() -> void:
	board._lift_gate()
	sound("gate")
	await wait(0.16)
	miner.feel(Miner.Mood.CALM)
	glide(miner, "tall", 0.8, 0.25)
	miner.pace = 230.0
	miner.walk_to(216.0)
	await miner.arrived
	sound("ignite", -5.0)
	glide(miner, "heat", 0.55, 0.3)
	glide(miner, "hot_boot", 1.0, 0.25)
	_smoke = Fx.steam(front, Vector2(250, 1148), Vector2(8, 4), 12, 30.0, Color(0.50, 0.47, 0.45), 0.36, 0.6)
	_smoke.local_coords = true
	_smoke.lifetime = 0.9
	look(2.15, Vector2(215, 1090), 0.40)
	await wait(0.22)
	# Down, at us, down again.
	miner.lids = 0.0
	miner.stare = Vector2(4, 9)
	glide(miner, "nod", 0.16, 0.08)
	await wait(0.22)
	miner.says = "oh"
	miner.stare = Vector2.ZERO
	glide(miner, "nod", 0.0, 0.08)
	glide(miner, "eyes", 1.6, 0.08)
	glide(miner, "pupils", 0.5, 0.08)
	Sound.music(false, 0.05)
	await wait(0.30)
	# Back he hops, on the other foot.
	miner.feel(Miner.Mood.SHOUT)
	miner.says = ""
	miner.gape = 1.6
	hit(60, 5.0)
	sound("yell", -3.0, 1.15)
	glide(miner, "lift", 1.0, 0.12)
	glide(miner, "tall", 0.0, 0.2)
	miner.hop(2, 30.0)
	glide(miner, "position:x", 146.0, 0.42)
	glide(_smoke, "position", Vector2(182, 1118), 0.42)
	await wait(0.46)
	miner.feel(Miner.Mood.ALARM)
	miner.eyes = 1.25
	miner.pupils = 0.8
	glide(miner, "bow", 0.16, 0.12)
	glide(miner, "nod", 0.26, 0.12)
	# Blow. It only gets brighter. Blow harder.
	for i in 2:
		miner.says = "oh"
		miner.gape = 1.0
		miner.lids = 0.0
		miner.stare = Vector2(5, 9)
		glide(miner, "press", Vector2(1.10, 1.04), 0.10)
		await wait(0.11)
		miner.lids = 0.8
		miner.gape = 0.7
		glide(miner, "press", Vector2(0.96, 0.98), 0.12)
		sound("blow", 0.0, 1.0 + i * 0.12)
		var wind := puff(miner.position + Vector2(52, -92), Vector2(2, 2), 7, 0.12, Color(0.86, 0.93, 1.0), 0.26, 0.0)
		wind.direction = Vector2(0.35, 1.0)
		wind.spread = 12.0
		wind.gravity = Vector2.ZERO
		wind.initial_velocity_min = 160.0
		wind.initial_velocity_max = 260.0
		wind.lifetime = 0.35
		glide(miner, "hot_boot", 1.5 if i == 0 else 0.0, 0.12, 0.10)
		await wait(0.21)
	_smoke.emitting = false
	sound("pfft")
	board._heat(0.75, 0.3, 0.0, "trench")
	# Out! And so is the lamp.
	glide(miner, "lift", 0.0, 0.14)
	glide(miner, "bow", 0.0, 0.14)
	glide(miner, "nod", 0.0, 0.14)
	glide(miner, "press", Vector2.ONE, 0.14)
	miner.feel(Miner.Mood.HAPPY)
	miner.says = ""
	miner.gape = 1.0
	miner.lids = -1.0
	miner.stare = Vector2.INF
	miner.boot_soot = 0.8
	glide(miner, "heat", 0.12, 0.3)
	await wait(0.32)
	for spec: Array in [[0.15, 0.05], [0.9, 0.07], [0.1, 0.06], [0.7, 0.08], [0.0, 0.0]]:
		miner.lamp = spec[0]
		sound("lamp_click", -3.0, 0.9)
		await wait(spec[1])
	punchline()
	puff(miner.position + Vector2(18, -168), Vector2(4, 2), 4, 0.1, Color(0.45, 0.43, 0.42), 0.30, 0.6)
	miner.feel(Miner.Mood.SOOTY)
	miner.lids = 0.45
	miner.eyes = 1.0
	miner.pupils = 1.0
	miner.stare = Vector2(2, -9)
	miner.says = "sad"
	await wait(0.34)
	miner.stare = Vector2.ZERO
	await wait(0.34)
	look(1.0, Vector2(215, 1090), 0.22)
	await wait(0.10)
