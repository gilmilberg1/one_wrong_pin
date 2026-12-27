class_name Level113
extends StageBoard
## Three Teeth. The fuse is lit once, and from then on every pull breaks a
## golden tooth off the wheel and lets the flame eat a third of the cord. What
## can be done before should be.

const HUB := Vector2(492.0, 450.0)
const STOP := Vector2(618.0, 450.0)
const DOCK := -245.0
const ROOF := 902.0
const FLOOR := 1326.0
## Parts of the cord left after each tooth.
const LEFT := [1.0, 0.66, 0.33, 0.0]

## The rope that holds the trolley: from its tail up through the wall and over a
## pulley to the hook under the striker, where the first spark bites through it.
const TIE := [Vector2(706, 506), Vector2(842, 506), Vector2(850, 514), Vector2(850, 1276), Vector2(842, 1288), Vector2(796, 1288)]
## Where stone hides it: the floor of the clock room and the lintel of the tunnel.
const HOLES := [[640.0, 676.0], [1138.0, 1166.0]]

var _tie := Curve2D.new()
var _gone := 0.0
var _strands: Array[Line2D] = []
var _thirds: Array[Sprite2D] = []
var _teeth := 3
var _burn := 0.0
var _lit := false
var _covered := false
var _docked := false
var _path := Curve2D.new()

@onready var _drum: Node2D = %Drum
@onready var _tooth: Array[Sprite2D] = [%Tooth0, %Tooth1, %Tooth2]
@onready var _cord: Line2D = %Cord
@onready var _flame: CPUParticles2D = %Flame
@onready var _flame_glow: Sprite2D = %FlameGlow
@onready var _rain: CPUParticles2D = %Rain
@onready var _rain_glow: Sprite2D = %RainGlow
@onready var _canopy: Sprite2D = %Canopy
@onready var _trolley: Node2D = $Treasure
@onready var _wheels: Array[Sprite2D] = [%WheelBack, %WheelFront]


func _ready() -> void:
	super()
	_trolley.position.x = -22.0
	%Coupling.hide()
	%Vent.hide()
	pin("vent").active = false
	for spot: Vector2 in TIE:
		_tie.add_point(spot)
	for i in 3:
		var strand := Line2D.new()
		strand.width = 17.0
		strand.texture = load("res://art/level_113/cord.png")
		strand.texture_mode = Line2D.LINE_TEXTURE_TILE
		strand.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		strand.joint_mode = Line2D.LINE_JOINT_ROUND
		strand.default_color = Color(0.92, 0.78, 0.62)
		strand.add_child(Edge.new(1.0))
		$Clock.add_child(strand)
		$Clock.move_child(strand, 1)
		_strands.append(strand)
	for at: Array in [["res://art/shared/pulley.png", Vector2(846, 510), 0.42], ["res://art/level_111/collar.png", Vector2(850, 636), 0.72], ["res://art/level_111/collar.png", Vector2(850, 1168), 0.72], ["res://art/shared/pulley.png", Vector2(846, 1284), 0.34], ["res://art/level_114/button_knot.png", Vector2(698, 506), 1.1]]:
		var part := Sprite2D.new()
		part.texture = load(at[0])
		part.position = at[1]
		part.scale = Vector2.ONE * at[2]
		$Clock.add_child(part)
		if at[1].y > 1100.0:
			$Clock.move_child(part, 4)
	_draw_tie()
	var points := [Vector2(682, 456), Vector2(700, 500), Vector2(676, 548), Vector2(644, 584), Vector2(630, 616), Vector2(654, 634), Vector2(690, 618), Vector2(714, 578), Vector2(738, 541)]
	for i in points.size():
		var along: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_path.add_point(points[i], -along, along)
	for part in [0.36, 0.68]:
		var ring := Sprite2D.new()
		ring.texture = load("res://art/level_111/collar.png")
		ring.scale = Vector2.ONE * 0.40
		ring.position = _path.sample_baked(_path.get_baked_length() * part)
		ring.rotation = _path.sample_baked_with_rotation(_path.get_baked_length() * part).get_rotation() + PI / 2.0
		ring.set_meta("part", part)
		$Clock.add_child(ring)
		_thirds.append(ring)
	_draw_cord()
	_flame.emitting = false
	_rain.emitting = false
	_flame_glow.modulate = Color.BLACK
	_rain_glow.modulate = Color.BLACK


func _process(delta: float) -> void:
	super(delta)
	pin("vent").visible = false
	if not _lit:
		return
	var shake := 0.78 + 0.22 * sin(_clock * 31.0) * sin(_clock * 13.0)
	_flame_glow.modulate = Color(1.0, 0.62, 0.22) * shake
	_rain_glow.modulate = Color(0.46, 0.24, 0.07) * (0.7 + 0.3 * shake)


## What is left of the rope, in three pieces, because the stone hides the rest.
func _draw_tie() -> void:
	var length := _tie.get_baked_length()
	var spans := [[0.0, HOLES[0][0]], [HOLES[0][1], HOLES[1][0]], [HOLES[1][1], 9999.0]]
	for i in 3:
		var points := PackedVector2Array()
		for k in 161:
			var spot := _tie.sample_baked(lerpf(_gone, 1.0, k / 160.0) * length)
			if spot.y >= spans[i][0] and spot.y <= spans[i][1]:
				points.append(spot)
		_strands[i].points = points
		_strands[i].visible = points.size() > 1 and _gone < 0.97


## The unburnt part of the cord, with the flame at its end.
func _draw_cord() -> void:
	var length := _path.get_baked_length()
	var points := PackedVector2Array()
	for i in 41:
		points.append(_path.sample_baked(lerpf(_burn, 1.0, i / 40.0) * length))
	_cord.points = points
	_cord.visible = _burn < 0.985
	for ring in _thirds:
		ring.modulate = Color.WHITE if _burn < float(ring.get_meta("part")) else Color(0.34, 0.30, 0.30)
	_flame.position = points[0]
	_flame_glow.position = points[0]


func _play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if _lit and pin_id != "fuse":
		_take_a_tooth(3 - int(previous.teeth))
	if next.reason == "blast":
		pin(pin_id).pull(420.0, 0.26)
		await _blow_up()
		return
	match pin_id:
		"key":
			await _drop_the_key()
		"guard":
			await _fold_the_canopy()
		"fuse":
			await _light_the_fuse()
		"trolley" when next.status == "lost":
			await _shear_the_coupling()
		"trolley":
			await _roll_the_trolley()
		"vent":
			await _burn_the_rails()
		"gate" when next.reason == "no_trolley_yet":
			await _find_no_trolley("guard" in previous.open)
		"gate" when next.reason == "no_guard":
			await _walk_into_the_rain()
		"gate" when next.reason == "chest_without_key":
			await _stand_before_the_lock()
		"gate":
			await _walk_to_the_chest()


## The wheel turns until a tooth meets the stop. The tooth loses.
func _take_a_tooth(which: int) -> void:
	_teeth -= 1
	var from := _drum.rotation
	var turn := create_tween()
	turn.tween_property(_drum, "rotation", from + PI / 3.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	turn.tween_property(_drum, "rotation", from + PI / 3.0 - 0.06, 0.05)
	turn.tween_property(_drum, "rotation", from + TAU / 3.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(t: float) -> void: _burn = t; _draw_cord(), _burn, 1.0 - LEFT[3 - _teeth], 0.9)
	cue([[0.22, func() -> void:
		knock(5.0)
		var tooth := _tooth[which]
		var spot := tooth.global_transform
		tooth.reparent(_front, false)
		tooth.transform = _front.global_transform.affine_inverse() * spot
		create_tween().tween_property(%Anvil, "position:x", %Anvil.position.x + 5.0, 0.04)
		create_tween().tween_property(%Anvil, "position:x", %Anvil.position.x, 0.12).set_delay(0.05)
		Fx.sparks(_front, STOP, Vector2(6, 14), 20, 0.05, 0.9)
		_throw(tooth, Vector2(600.0 - which * 34.0, 628.0), 0.46, 60.0, -7.0 - which)
		cue([[0.46, func() -> void: Fx.dust(_front, Vector2(600.0 - which * 34.0, 636.0), 4, 0.3)]])
		glide(tooth, "modulate", Color(0.62, 0.58, 0.60), 0.5, 0.5)]])


func _drop_the_key() -> void:
	pin("key").pull(420.0, 0.26)
	_startle()
	_throw(_key, _miner.position + KEY_HAND + Vector2(-4, -16), 0.62, 0.0, 2.2, 0.14)
	glide(_key, "scale", Vector2.ONE * 0.46, 0.4, 0.3)
	await wait(0.64)
	_miner.hop(1, 24.0)
	await wait(0.12)
	_take_key()
	_miner.feel(Miner.Mood.HAPPY)
	await wait(0.7)
	_miner.feel(Miner.Mood.CALM)


## The plate swings down over the walkway and rests on its stop.
func _fold_the_canopy() -> void:
	pin("guard").pull(460.0, 0.26)
	_startle()
	var fall := create_tween()
	fall.tween_property(_canopy, "rotation", 0.0, 0.38).set_delay(0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_canopy, "rotation", 0.10, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.tween_property(_canopy, "rotation", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.54)
	knock(6.0)
	Fx.dust(_front, Vector2(590, ROOF + 14.0), 7, 0.45)
	_covered = true
	_aim_the_rain()
	await wait(0.4)
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.4)
	_miner.feel(Miner.Mood.CALM)


## Sparks die on whatever is under them.
func _aim_the_rain() -> void:
	%Fall.offset_bottom = ROOF if _covered else FLOOR + 6.0
	_rain_glow.position = Vector2(472.0, ROOF - 8.0 if _covered else FLOOR - 24.0)


func _light_the_fuse() -> void:
	pin("fuse").pull(320.0, 0.24)
	_startle()
	Fx.sparks(_front, Vector2(684, 452), Vector2(6, 6), 26, 0.12, 0.8)
	await wait(0.14)
	_lit = true
	_flame.emitting = true
	knock(3.0)
	# The clock lets go of the trolley's chain.
	create_tween().tween_property(_drum, "rotation", 0.10, 0.10)
	create_tween().tween_property(_drum, "rotation", 0.0, 0.22).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(0.22)
	_aim_the_rain()
	_rain.emitting = true
	Fx.sparks(_front, TIE[0], Vector2(8, 8), 22, 0.06, 0.8)
	create_tween().tween_method(func(t: float) -> void: _gone = t; _draw_tie(), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.75)
	_miner.feel(Miner.Mood.SCARED)
	await wait(0.2)


func _move_trolley(to: float, seconds: float, ease := Tween.EASE_IN_OUT) -> void:
	var from := _trolley.position.x
	create_tween().tween_method(func(t: float) -> void:
		_trolley.position.x = lerpf(from, to, t)
		for wheel in _wheels:
			wheel.rotation = (_trolley.position.x) / 19.0, 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(ease)


func _roll_the_trolley() -> void:
	pin("trolley").pull(260.0, 0.22)
	_miner.feel(Miner.Mood.ALARM)
	await wait(0.14)
	_move_trolley(DOCK, 0.95)
	Fx.dust(_steam, Vector2(790, FLOOR), 6, 0.4)
	await wait(0.95)
	knock(4.0)
	Fx.sparks(_steam, Vector2(450, FLOOR - 4.0), Vector2(8, 2), 8, 0.05, 0.4)
	# From here on it stands still, so its place becomes the place of its parts.
	for part: Node2D in _trolley.get_children():
		part.position.x += DOCK
	_trolley.position.x = 0.0
	%ChestRays.position.x += DOCK
	_docked = true
	_miner.feel(Miner.Mood.RELIEF)
	await wait(0.35)
	_miner.feel(Miner.Mood.CALM)


## The chock is out while the chain still holds. Something has to give.
func _shear_the_coupling() -> void:
	pin("trolley").pull(260.0, 0.22)
	_startle()
	await wait(0.14)
	_move_trolley(-46.0, 0.24, Tween.EASE_IN)
	await wait(0.24)
	knock(8.0)
	Fx.sparks(_front, Vector2(826, 1288), Vector2(8, 6), 24, 0.08, 0.9)
	%Coupling.reparent(_front)
	_throw(%Coupling, Vector2(812, 1320), 0.4, 40.0, 1.6)
	# The front axle tears out and the bed drops on its nose.
	var lost := _wheels[0]
	var spot := lost.position + _trolley.position
	lost.reparent(_front, false)
	lost.position = spot
	_throw(lost, Vector2(470, FLOOR - 19.0), 0.62, 46.0, -9.0)
	cue([[0.62, func() -> void: knock(2.0); Fx.dust(_front, Vector2(470, FLOOR), 5, 0.35)]])
	var pivot := Vector2(792.0, FLOOR - 19.0)
	var home := _trolley.position
	create_tween().tween_method(func(t: float) -> void:
		var turn := -0.16 * t
		_trolley.rotation = turn
		_trolley.position = home + pivot - pivot.rotated(turn), 0.0, 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.18)
	knock(6.0)
	Fx.dust(_front, Vector2(640, FLOOR), 10, 0.55)
	await wait(0.8)
	pin("fuse").beckon()
	await _give_up(1.0)


## A tongue of fire out of the red mouth, along the rails and over the chest.
func _burn_the_rails() -> void:
	pin("vent").pull(300.0, 0.24)
	_startle()
	await wait(0.24)
	knock(6.0)
	_jet(Vector2(748, 1172), Vector2(0.0, 1.0), 380.0, 0.34, 0.9, 0.5)
	await wait(0.22)
	_jet(Vector2(690, FLOOR - 26.0), Vector2(-1.0, -0.06), 560.0, 0.46, 0.9, 0.45)
	var glow: Sprite2D = _flame_glow.duplicate()
	$Light.add_child(glow)
	glow.position = Vector2(600, 1280)
	glow.scale = Vector2(4.4, 1.9)
	glow.modulate = Color.BLACK
	glide(glow, "modulate", Color(1.0, 0.46, 0.12), 0.2)
	glide(glow, "modulate", Color(0.20, 0.06, 0.01), 0.9, 0.9)
	glide(_trolley, "modulate", Color(0.26, 0.21, 0.20), 0.6, 0.2)
	_miner.feel(Miner.Mood.SHOUT)
	_miner.hop(2, 40.0)
	await wait(1.1)
	Fx.steam(_front, Vector2(560, 1290), Vector2(150, 10), 16, 0.9, Color(0.22, 0.19, 0.18), 0.9, 0.8)
	await wait(0.3)
	await _give_up(0.9)


## Fire: smoke puffs in the colours of the lava, added to the light.
func _jet(at: Vector2, way: Vector2, speed: float, life: float, seconds: float, share := 1.0) -> void:
	for spec: Array in [[Color(1.0, 0.42, 0.08), 0.62, 34], [Color(1.0, 0.86, 0.42), 0.32, 20]]:
		var fire := Fx.steam(_front, at, Vector2(14, 6), int(spec[2] * share), seconds, spec[0], spec[1], 0.0)
		fire.material = %Flame.material
		fire.direction = way
		fire.spread = 9.0
		fire.gravity = Vector2(0.0, -60.0)
		fire.initial_velocity_min = speed * 0.7
		fire.initial_velocity_max = speed * 1.15
		fire.lifetime = life


func _find_no_trolley(covered: bool) -> void:
	await _set_off()
	if _lit and not covered:
		await _walk_into_the_rain()
		return
	_miner.walk_to(470.0)
	await _miner.arrived
	_miner.feel(Miner.Mood.ALARM)
	await wait(0.4)
	_miner.look_back(true)
	await wait(0.4)
	_miner.look_back(false)
	pin("trolley").beckon()
	if not _lit:
		pin("fuse").beckon()
	await _give_up(1.0)


## One step under the sparks, and he dances out again.
func _walk_into_the_rain() -> void:
	if not pin("gate").pulled:
		await _set_off()
	elif _miner.position.x < 200.0:
		await _set_off()
	_miner.walk_to(396.0)
	await _miner.arrived
	_miner.feel(Miner.Mood.SHOUT)
	for i in 3:
		Fx.sparks(_front, _miner.position + Vector2(-10 + i * 12, -134), Vector2(16, 5), 9, 0.1, 0.45)
		_miner.hop(1, 34.0)
		glide(_miner, "heat", 0.3 + 0.2 * i, 0.15)
		await wait(0.24)
	var smoke := Fx.steam(_front, _miner.position + Vector2(0, -120), Vector2(20, 10), 10, 0.5, Color(0.30, 0.27, 0.26), 0.5, 0.8)
	smoke.lifetime = 1.0
	_throw(_miner, Vector2(170.0, FLOOR), 0.52, 70.0)
	await wait(0.54)
	Fx.dust(_front, Vector2(170.0, FLOOR), 7, 0.42)
	glide(_miner, "heat", 0.2, 0.6)
	_miner.feel(Miner.Mood.SOOTY)
	pin("guard").beckon()
	await wait(0.7)
	await _give_up(0.9)


func _stand_before_the_lock() -> void:
	await _set_off()
	_miner.walk_to(treasure_x)
	await _miner.arrived
	await _rattle_chest()
	_miner.feel(Miner.Mood.ALARM)
	await wait(0.4)
	_miner.look_back(true)
	pin("key").beckon()
	await _give_up(1.0)


func _walk_to_the_chest() -> void:
	await _set_off()
	_miner.walk_to(treasure_x)
	await _miner.arrived
	await _unlock_chest()
	glide(_drum, "modulate", Color(0.22, 0.22, 0.28), 0.7, 0.9)
	await _find_treasure()
	# The last of the cord goes out in his joy.
	_rain.emitting = false
	_rain_glow.hide()


## No teeth, no cord. The powder has the last word.
func _blow_up() -> void:
	_startle()
	await wait(0.62)
	_miner.feel(Miner.Mood.SHOUT)
	await wait(0.34)
	_lit = false
	_flame.emitting = false
	_rain.emitting = false
	_rain_glow.modulate = Color.BLACK
	var at := Vector2(752, 590)
	%Barrels.hide()
	knock(16.0)
	var glow := _flame_glow
	glow.position = at
	glow.modulate = Color(0.9, 0.52, 0.18)
	glide(glow, "scale", Vector2(7.0, 5.5), 0.16, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	glide(glow, "modulate", Color(0.0, 0.0, 0.0), 0.9, 0.2)
	for i in 7:
		_jet(at, Vector2.from_angle(TAU * i / 7.0 + 0.2), 460.0, 0.42, 0.10, 0.4)
	Fx.sparks(_front, at, Vector2(60, 30), 60, 0.08, 1.6)
	# Fire comes down through the opening and rolls along the walkway.
	cue([[0.10, func() -> void: _jet(Vector2(472, 690), Vector2(0.0, 1.0), 900.0, 0.6, 0.3)]])
	for spec: Array in [[0.26, Vector2(640, 540)], [0.32, Vector2(470, 560)], [0.34, Vector2(470, 820)], [0.46, Vector2(440, 1060)], [0.58, Vector2(360, 1250)]]:
		cue([[spec[0], func() -> void: Fx.steam(_front, spec[1], Vector2(90, 60), 14, 0.3, Color(0.16, 0.14, 0.14), 1.7, 0.5)]])
	glide(_drum, "rotation", _drum.rotation + 1.1, 0.7, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	for part: CanvasItem in [_drum, %Anvil, _canopy, _trolley]:
		glide(part, "modulate", Color(0.34, 0.30, 0.30), 0.4, 0.2)
	await wait(0.46)
	_miner.wear_helmet(false)
	_toss_helmet(_miner.position + Vector2(0, -130), 210.0, 120.0)
	_miner.hop(1, 60.0)
	_miner.jolt(2.4)
	glide(_miner, "heat", 0.6, 0.1)
	glide(_miner, "heat", 0.1, 0.9, 0.2)
	await wait(0.4)
	_miner.feel(Miner.Mood.SOOTY)
	_miner.boot_soot = 1.0
	await wait(1.5)
	await _give_up(0.8)
