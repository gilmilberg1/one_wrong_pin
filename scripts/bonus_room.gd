class_name BonusRoom
extends CanvasLayer
## One bonus room: daylight, a jam of slim pins and a clock that everybody can
## see, because it is lava or the sea. It shows and times a room of
## logic/bonus_rules.gd. Main opens it, passes the fingers on, asks the questions
## and pays. Lengths called painted are pixels of the owner's paintings, all
## others are board units.

signal won(left: float)
signal lost

const Rules := preload("res://logic/bonus_rules.gd")
const ART := "res://art/bonus/"
## Board units per painted pixel.
const S := 941.0 / 756.0
## Painted rows of the backdrop above and below the painting itself.
const ABOVE := 230.0
const BELOW := 270.0
## Seconds between the first sight of the pins and the start of the clock.
const LOOK := 1.3
## What a blocked pull and a hint cost, in seconds, and how fast they are taken.
const PENALTY := 2.0
const PENALTY_PACE := 3.2
## Longest frame that counts. A phone that stutters should not lose the room.
const LONGEST := 0.12
## The hero column, in units.
const COLUMN := 473.0
const ENVELOPE := 183.0
## Travel of the cart when it floats, and the row of the water around it.
const SUNK := 596.0
const WATER := 1262.0
const WORDS := {
	"gorge": ["LAVA RISES IN THE GORGE", "CLEAR THE WAY UP FOR THE BALLOON", "UP AND AWAY!", "THE LAVA\nWAS FASTER"],
	"volcano": ["LAVA RUNS DOWN THE HILL", "CLEAR THE WAY DOWN TO THE WATER", "SPLASHDOWN!", "THE LAVA\nCAUGHT THE CART"],
	"island": ["THE TIDE IS COMING IN", "CLEAR THE WAY TO THE BOAT", "ALL ABOARD!", "THE SEA\nTOOK THE BEACH"],
	"pier": ["A GIANT WAVE IS COMING", "CLEAR THE STAIRS TO THE LIGHTHOUSE", "HIGH AND DRY!", "THE WAVE\nWAS FASTER"],
	"springs": ["THE HOT SPRING BOILS OVER", "DROP THE BOULDER TO PULL HIM UP", "WHAT A LIFT!", "THE SPRING\nBOILED OVER"],
	"ice": ["THE ICE IS BREAKING", "CLEAR THE WAY FOR THE SLED", "SLED HOME!", "THE ICE\nBROKE AWAY"],
	"jungle": ["THE RIVER PULLS TO THE FALLS", "DROP THE LOG TO HOLD THE RAFT", "WELL CAUGHT!", "THE RAFT\nWENT OVER"],
	"bridge": ["THE BRIDGE IS BURNING", "CLEAR THE WAY ACROSS", "SAFE ACROSS!", "THE FIRE\nWAS FASTER"],
}
## Rows of the golden words and of the coins, in units.
const ROWS := {
	"gorge": [560.0, 900.0], "volcano": [440.0, 1230.0], "island": [640.0, 380.0], "pier": [860.0, 560.0],
	"springs": [760.0, 640.0], "ice": [760.0, 1250.0], "jungle": [760.0, 1200.0], "bridge": [560.0, 1100.0],
}
## Worlds where water is the danger, not heat.
const WET := ["island", "pier", "springs", "ice", "jungle"]

## Tests of the campaign alone switch the offer after a level off.
static var offered := true

enum Phase { WAITING, LOOKING, RUNNING, WON, LOST }

## Room 1 to 8, set before the node enters the tree.
var id := 1
var room: Dictionary
var world := ""
var pins: Array[Pin] = []
## IDs of the pins that are out, in order.
var out: Array = []
var phase := Phase.WAITING
## Share of the time that is gone, 0 to 1.
var danger := 0.0

var _scene := Node2D.new()
var _header := Node2D.new()
var _footer := Node2D.new()
var _shades := Node2D.new()
var _pins := Node2D.new()
var _hero := Node2D.new()
## Who is to be saved, and what it sits in, if anything.
var _figure := BonusHero.new()
var _body: Sprite2D
var _body_look := ShaderMaterial.new()
var _alarm := ColorRect.new()
var _alarm_look := ShaderMaterial.new()
var _hazard := ShaderMaterial.new()
var _hazard_front := ShaderMaterial.new()
var _fall_look := ShaderMaterial.new()
var _fall: Sprite2D
var _ripple := Ripple.new()
var _embers: CPUParticles2D
var _smoke: CPUParticles2D
var _speed_left: Label
var _word: Label
var _buttons := {}
var _clock := 0.0
var _owed := 0.0
var _time := 0.0
var _wait := 0.0
## Travel of the balloon or the cart from its painted place, in units.
var _at := 0.0
var _pace := 0.0
var _tilt := 0.0
var _jolt := 0.0
var _afloat := false
var _beaten := 0.0
var _front := 0.0
var _origin := Vector2.ZERO
## Holds the bursts of warm_up until the first try.
var _warm: Node2D
## The painted point that _hero turns about.
var _pivot := Vector2.ZERO
var _hands: Sprite2D
## The later scenes, each in a file of its own.
var _world: BonusWorld


static func words(of_world: String) -> Array:
	return WORDS[of_world]


func _ready() -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_PAUSABLE
	room = Rules.room(id)
	world = room.world
	add_child(_scene)
	_build_scenery()
	match world:
		"gorge":
			_build_gorge()
		"volcano":
			_build_volcano()
		"island":
			_build_island()
		_:
			_world = load("res://scripts/bonus/%s.gd" % world).new()
			_world.r = self
			_world.build()
	_build_pins()
	_build_frame()
	_reset()


## --- Building -----------------------------------------------------------------

func _load(art: String) -> Texture2D:
	return load(ART + art + ".png")


## A picture with its top left corner at a painted pixel.
func _pic(art: String, at: Vector2, parent: Node, look: ShaderMaterial = null) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = _load(art)
	item.centered = false
	item.position = at * S
	item.scale = Vector2.ONE * S
	item.material = look
	parent.add_child(item)
	return item


func _shader(look: ShaderMaterial, file: String, values := {}) -> ShaderMaterial:
	look.shader = load("res://shaders/bonus/%s.gdshader" % file)
	for key: String in values:
		look.set_shader_parameter(key, values[key])
	return look


func _build_scenery() -> void:
	var look := _shader(ShaderMaterial.new(), "scenery", {"ripples": _load("water"), "water_from": {"gorge": 5000.0, "volcano": 930.0, "island": -ABOVE, "pier": 636.0, "jungle": 905.0}.get(world, 5000.0), "lava_from": 440.0 if world == "bridge" else 5000.0})
	# Mirrored neighbours fill a screen that is wider than the painting.
	for side: int in [-1, 1, 0]:
		var back := _pic(world, Vector2(756.0 * side, -ABOVE), _scene, look)
		back.name = "Back%d" % (side + 1)
		back.flip_h = side != 0


func _build_gorge() -> void:
	_pic("gorge_near", Vector2(0, -ABOVE), _scene, _shader(_hazard, "pool", {"lava": _load("lava")}))
	_scene.add_child(_hero)
	_vehicle("balloon_shell", Vector2(378, 790))
	_body_look.set_shader_parameter("soot_from", 0.62)
	_sit("miner_basket", Vector2(48, 80), [Vector3(48, 47, 11), Vector3(65, 42, 9), Vector3(65, 62, 15)], 7.0)
	_near_side("balloon_shell", 392.0)
	_pic("gorge_near", Vector2(0, -ABOVE), _scene, _shader(_hazard_front, "pool", {"lava": _load("lava"), "front": 1.0}))
	_embers = _rising(Fx.EMBER, 16, Vector2(170, 6))
	_smoke = _rising(Fx.STEAM, 5, Vector2(150, 8))


func _build_volcano() -> void:
	_pic("volcano_flow", Vector2(150, 400), _scene, _shader(_hazard, "river", {"lava": _load("river")}))
	_fall = Sprite2D.new()
	_fall.texture = _white()
	_fall.centered = false
	_fall.material = _shader(_fall_look, "fall", {"lava": _load("river")})
	_scene.add_child(_fall)
	_scene.add_child(_hero)
	_vehicle("cart_shell", Vector2(383, 592))
	_sit("miner_cart", Vector2(60, 90), [Vector3(61, 48, 11), Vector3(79, 48, 10), Vector3(70, 67, 16)], 9.0)
	_figure.threat = Vector2(-1, 0)
	_near_side("cart_shell", 15.0)
	_hands = _pic("miner_hands", _place("miner_hands") - _pivot, _hero)
	_scene.add_child(_ripple)
	_pic("boat_front", _place("boat_front"), _scene)
	_embers = _rising(Fx.EMBER, 8, Vector2(20, 6))
	_smoke = _rising(Fx.STEAM, 4, Vector2(24, 6))


func _build_island() -> void:
	var tide := _pic("island_tide", Vector2.ZERO, _scene, _shader(_hazard, "tide", {"ripples": _load("water")}))
	tide.name = "Tide"
	_scene.add_child(_hero)
	var under := Ui.picture(Fx.SOFT, Vector2(-4, -6))
	under.scale = Vector2(150.0, 46.0) / Fx.SOFT.get_size()
	under.modulate = Color(0.22, 0.10, 0.02, 0.55)
	under.name = "Shade"
	_hero.add_child(under)
	_pivot = Vector2(378, 973)
	_origin = _pivot * S
	_hero.position = _origin
	_sit("scout", Vector2(50, 180), [Vector3(65, 44, 12), Vector3(79, 43, 10), Vector3(74, 60, 12)], 74.0, "scout")
	_figure.threat = Vector2.ZERO
	_body = _figure.body
	_scene.add_child(_ripple)


## Everything that moves hangs in _hero, whose origin is a painted point of it.
func _vehicle(art: String, pivot: Vector2) -> void:
	_pivot = pivot
	_origin = pivot * S
	_hero.position = _origin
	_body = _pic(art, _place(art) - pivot, _hero, _shader(_body_look, "actor"))


## Put the hero where its picture was cut out. foot is the point that stays, in
## its own pixels, features are eyes and mouth, room is how far it can run.
func _sit(art: String, foot: Vector2, features: Array, free: float, called := "miner") -> void:
	_figure.room = free
	_figure.position = (_place(art) + foot - _pivot) * S
	_figure.build(called, _load(art), foot, features)
	_hero.add_child(_figure)


## The near side of a basket or cart, once more over whoever sits in it.
func _near_side(art: String, from: float) -> void:
	var rim := _pic(art, _place(art) - _pivot + Vector2(0, from), _hero, _body_look)
	rim.region_enabled = true
	rim.region_rect = Rect2(0, from, rim.texture.get_width(), rim.texture.get_height() - from)


## Set a value on the hero and on what it sits in.
func _tint(key: String, value: float) -> void:
	_body_look.set_shader_parameter(key, value)
	_figure.look.set_shader_parameter(key, value)


func _place(art: String) -> Vector2:
	var at: Array = JSON.parse_string(FileAccess.get_file_as_string("res://logic/bonus_places.json"))[art]
	return Vector2(at[0], at[1])


static func _white() -> Texture2D:
	var dot := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	dot.fill(Color.WHITE)
	return ImageTexture.create_from_image(dot)


## Embers or smoke that never stop while the room is open.
func _rising(texture: Texture2D, count: int, extents: Vector2) -> CPUParticles2D:
	var p: CPUParticles2D
	if texture == Fx.EMBER:
		p = Fx.sparks(_scene, Vector2.ZERO, extents, count, 100000.0, 0.7)
		p.gravity = Vector2(0, 60)
		p.lifetime = 1.6
		p.spread = 25.0
	else:
		p = Fx.steam(_scene, Vector2.ZERO, extents, count, 100000.0, Color(0.60, 0.47, 0.44), 0.8, 0.8)
		p.lifetime = 2.4
		p.color_ramp = Fx._ramp([[0.0, Color(0.6, 0.47, 0.44, 0.0)], [0.2, Color(0.6, 0.47, 0.44, 0.30)], [1.0, Color(0.6, 0.47, 0.44, 0.0)]])
	return p


func _build_pins() -> void:
	_scene.add_child(_shades)
	_scene.add_child(_pins)
	# The balloon passes behind pins that hang in front of the gorge, the others too.
	for pin_id: String in room.pins:
		var pin := BonusPin.new()
		pin.place(pin_id, room.pins[pin_id])
		var look := _shader(ShaderMaterial.new(), "shadow")
		if world == "gorge":
			look.set_shader_parameter("ground", _load("gorge_near"))
		pin.shadow.material = look
		_shades.add_child(pin.shadow)
		_pins.add_child(pin)
		pins.append(pin)


func _build_frame() -> void:
	_alarm.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_alarm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alarm.material = _shader(_alarm_look, "alarm", {"tint": Color(0.0, 0.42, 0.80, 0.75) if world in WET else Color(1.0, 0.22, 0.02, 0.75)})
	add_child(_alarm)
	add_child(_header)
	add_child(_footer)
	_header.add_child(_soft(Vector2(COLUMN - 2.0, 106), Vector2(640, 190), 0.42))
	_header.add_child(Ui.picture(_load("title"), Vector2(470, 106), S))
	_button("pause", _header, "pause", Vector2(86, 106))
	_button("restart", _header, "restart", Vector2(855, 106))
	_footer.add_child(_soft(Vector2(0, 0), Vector2(1000, 220), 0.35))
	_footer.add_child(Ui.picture(_load("plate_pouch"), Vector2(-292, 0), S))
	_footer.add_child(Ui.picture(_load("plate_coin"), Vector2(292, 0), S))
	_button("hint", _footer, "bulb_lit", Vector2.ZERO)
	_speed_left = _number("+25", Vector2(-275, -2))
	_number("+%d" % Expedition.BALANCE.bonus_win, Vector2(318, -2))
	_word = _shout("")
	add_child(_word)


func _soft(at: Vector2, size: Vector2, dark: float) -> Sprite2D:
	var item := Ui.picture(Fx.SOFT, at)
	item.scale = size / Fx.SOFT.get_size()
	item.modulate = Color(0.02, 0.04, 0.09, dark)
	return item


func _button(called: String, parent: Node2D, art: String, at: Vector2) -> void:
	var item := Ui.picture(_load(art), at, S)
	item.name = called.capitalize()
	parent.add_child(item)
	_buttons[called] = item


func _number(text: String, at: Vector2) -> Label:
	var item := Ui.label(text, 48, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 130.0)
	# Without this a phone in Hebrew writes 50+.
	item.text_direction = Control.TEXT_DIRECTION_LTR
	Ui.place(item, at)
	_footer.add_child(item)
	return item


## Golden words that stay readable on sky, sand and foam.
func _shout(text: String) -> Label:
	var item := Ui.label(text, 170, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 1100.0)
	var look := LabelSettings.new()
	look.font = Ui.FONT
	look.font_size = 104
	look.font_color = Color(1.0, 0.83, 0.42)
	look.outline_size = 26
	look.outline_color = Color(0.20, 0.09, 0.03)
	look.shadow_size = 26
	look.shadow_color = Color(0, 0, 0, 0.45)
	look.shadow_offset = Vector2(0, 7)
	item.label_settings = look
	item.pivot_offset = item.size * 0.5
	item.hide()
	return item


## --- The course of a try ------------------------------------------------------

## Everything back to the painted picture, pins out of sight until start.
func _reset() -> void:
	phase = Phase.WAITING
	out.clear()
	danger = 0.0
	_clock = 0.0
	_owed = 0.0
	_pace = 0.0
	_tilt = 0.0
	_jolt = 0.0
	_beaten = 0.0
	_front = 0.0
	_afloat = false
	_at = 0.0
	_hero.position = _origin
	_hero.rotation = 0.0
	_hero.scale = Vector2.ONE
	_hero.show()
	_tint("hidden_from", 5000.0)
	_tint("soot", 0.0)
	_tint("heat", 0.0)
	_figure.reset()
	if _world != null:
		_world.reset()
	_word.hide()
	_ripple.hide()
	_buttons.hint.modulate = Color.WHITE
	_shades.hide()
	_pins.hide()
	for pin: BonusPin in pins:
		pin.pulled = false
		pin._slide = 0.0
		pin.show()
		pin.modulate.a = 1.0
	_measure()
	_show_danger()


## The question was answered: the pins appear, and after a look the clock runs.
func start() -> void:
	if phase != Phase.WAITING:
		return
	phase = Phase.LOOKING
	_wait = LOOK
	_shades.show()
	_pins.show()
	for i in pins.size():
		var pin: BonusPin = pins[i]
		pin.modulate.a = 0.0
		pin._slide = 46.0
		var tween := create_tween().set_parallel()
		tween.tween_property(pin, "modulate:a", 1.0, 0.18).set_delay(i * 0.05)
		tween.tween_property(pin, "_slide", 0.0, 0.30).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A new try of the same room.
func again() -> void:
	if _warm != null:
		_warm.free()
		_warm = null
	for pin: BonusPin in pins:
		pin.free()
	pins.clear()
	for item in _shades.get_children():
		item.free()
	_scene.remove_child(_shades)
	_scene.remove_child(_pins)
	_build_pins()
	fit(_view, _scale, _notch)
	_reset()


func can_touch() -> bool:
	return phase == Phase.RUNNING or phase == Phase.LOOKING


## Nobody plans while the game stands still.
func conceal(on: bool) -> void:
	_pins.visible = not on and phase != Phase.WAITING
	_shades.visible = _pins.visible


## Pull a pin. Returns true when it came out.
func pull(pin_id: String) -> bool:
	if not can_touch() or pin_id in out or not room.pins.has(pin_id):
		return false
	var pin := _pin(pin_id)
	var way := Rules.blocker(id, out, pin_id)
	if not way.is_empty():
		pin.knock(func() -> void: _clash(pin, _pin(way.by)))
		return false
	out.append(pin_id)
	pin.pull(pin.span() + 240.0, 0.30)
	_measure()
	if Rules.is_won(id, out):
		_win()
	return true


func _clash(pin: BonusPin, other: BonusPin) -> void:
	other.shudder()
	if phase == Phase.RUNNING or phase == Phase.LOOKING:
		_owed += PENALTY
		_jolt = 1.0
		_figure.startle()
		_flash(_speed_left)
	Fx.sparks(_scene, pin.home() + pin.pull_direction() * (minf(pin.room, 72.0) + 26.0), Vector2(4, 4), 14, 0.05, 0.8)


## The bulb shows the next good pull and takes a little time for it.
func hint() -> void:
	if not can_touch():
		return
	var pin := _pin(Rules.hint(id, out))
	if pin != null and not pin.is_hinted():
		pin.pulse_hint()
		_owed += PENALTY
		_flash(_speed_left)


func _pin(pin_id: String) -> BonusPin:
	for pin: BonusPin in pins:
		if pin.pin_id == pin_id:
			return pin
	return null


## Tell every pin how far it can be drawn now.
func _measure() -> void:
	for pin: BonusPin in pins:
		if not pin.pulled:
			pin.room = Rules.blocker(id, out, pin.pin_id).get("at", INF)


func _flash(item: Label) -> void:
	item.modulate = Color(1.0, 0.45, 0.32)
	create_tween().tween_property(item, "modulate", Color.WHITE, 0.7)


func _win() -> void:
	phase = Phase.WON
	_figure.rejoice()
	var left := 1.0 - danger
	_buttons.hint.modulate = Color(1, 1, 1, 0.45)
	for pin: BonusPin in pins:
		if not pin.pulled:
			create_tween().tween_property(pin, "modulate:a", 0.0, 0.5).set_delay(0.2)
	match world:
		"gorge":
			await _pause_for(1.15)
		"volcano":
			while not _afloat:
				await get_tree().process_frame
			await _pause_for(0.7)
		"island":
			await _run_to_the_boat()
		_:
			await _world.win()
	_say(WORDS[world][2])
	for k in 5:
		Fx.coins(_scene, Vector2(190.0 + k * 140.0, _cheer_row()), 12)
		await _pause_for(0.10)
	await _pause_for(0.35)
	won.emit(left)


func _word_row() -> float:
	return ROWS[world][0]


func _cheer_row() -> float:
	return ROWS[world][1]


func _run_to_the_boat() -> void:
	var from := _hero.position
	var to := Vector2(520, 262) * S
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_hero.position = from.lerp(to, t) - Vector2(0, absf(sin(t * PI * 7.0)) * 16.0)
		_hero.scale = Vector2.ONE * lerpf(1.0, 0.74, t), 0.0, 1.0, 1.35)
	await tween.finished
	_hero.get_node("Shade").hide()
	Fx.spray(_scene, Vector2(480, 318) * S, Vector2(90, 6), 24, 0.7)


func _lose() -> void:
	phase = Phase.LOST
	_figure.give_up()
	_buttons.hint.modulate = Color(1, 1, 1, 0.45)
	for pin: BonusPin in pins:
		if not pin.pulled:
			create_tween().tween_property(pin, "modulate:a", 0.35, 0.5)
	_jolt = 1.0
	if _world != null:
		_world.lose()
	elif world == "island":
		Fx.spray(_scene, _hero.position + Vector2(0, -20), Vector2(70, 8), 50, 0.9)
	else:
		Fx.sparks(_scene, _hero.position + Vector2(0, 0 if world == "volcano" else 380), Vector2(60, 10), 34, 0.5, 1.1)
		Fx.steam(_scene, _hero.position + Vector2(0, -90 if world == "volcano" else 330), Vector2(80, 20), 12, 1.6, Color(0.30, 0.25, 0.25), 1.3, 1.1)
	create_tween().tween_property(self, "_beaten", 1.0, 1.0)
	await _pause_for(0.55)
	_say(WORDS[world][3], 88)
	await _pause_for(0.9)
	lost.emit()


func _say(text: String, size := 104) -> void:
	_word.text = text
	_word.label_settings.font_size = size
	_word.show()
	var full := Vector2.ONE * _scale
	_word.scale = full * 0.3
	create_tween().tween_property(_word, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pause_for(seconds: float) -> void:
	await create_tween().tween_interval(seconds).finished


## --- Every frame --------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, LONGEST)
	_time += delta
	RenderingServer.global_shader_parameter_set("board_time", _time)
	if phase == Phase.LOOKING:
		_wait -= delta
		if _wait <= 0.0:
			phase = Phase.RUNNING
	elif phase == Phase.RUNNING:
		var extra := minf(_owed, delta * PENALTY_PACE)
		_owed -= extra
		_clock += delta + extra
		danger = clampf(_clock / room.seconds, 0.0, 1.0)
		if danger >= 1.0:
			_lose()
	elif phase == Phase.WON:
		# The sea draws back, the lava stands still.
		danger = move_toward(danger, 0.0, delta * 0.55) if world == "island" else danger
	_speed_left.text = "+%d" % Rules.prize(Expedition.BALANCE, 1.0 - _clock / room.seconds).speed
	_jolt = move_toward(_jolt, 0.0, delta * 3.0)
	var shake := Vector2(sin(_time * 83.0), cos(_time * 71.0)) * 7.0 * _jolt * (0.0 if Fx.calm else 1.0)
	_scene.position = _scene_at + shake * _scale
	if danger > 0.70 and phase == Phase.RUNNING:
		_buttons.hint.scale = Vector2.ONE * S * (1.0 + 0.04 * sin(_time * 9.0))
	if phase == Phase.RUNNING:
		_figure.fear(danger)
	var glow := smoothstep(0.50, 1.0, danger) * float(phase == Phase.RUNNING)
	_alarm_look.set_shader_parameter("level", glow * (0.62 if Fx.calm else 0.55 + 0.45 * sin(_time * lerpf(4.0, 11.0, glow))))
	match world:
		"gorge":
			_move_balloon(delta)
		"volcano":
			_move_cart(delta)
		"island":
			_move_scout()
		_:
			_world.move(delta)
	_show_danger()


## The balloon rises until the lowest pin that is left stops it.
func _move_balloon(delta: float) -> void:
	var goal := -2600.0 if phase == Phase.WON else 0.0
	if goal == 0.0:
		var centre := Vector2(COLUMN, 768.0 + ENVELOPE)
		goal = 40.0
		while goal > -520.0 and _clears(centre + Vector2(0, goal - 4.0)):
			goal -= 4.0
	var top := 900.0 if phase == Phase.WON else 260.0
	if phase != Phase.WAITING and phase != Phase.LOST:
		_pace = move_toward(_pace, clampf((goal - _at) * 4.0, -top, 160.0), delta * 900.0)
		_at += _pace * delta
	elif phase == Phase.LOST:
		_at += delta * 26.0 * (1.0 - _beaten)
	var calm := 1.0 - 0.6 * smoothstep(0.7, 1.0, danger)
	_hero.position = _origin + Vector2(sin(_time * 1.1) * 5.0, _at + sin(_time * 1.7) * 4.0)
	_hero.rotation = sin(_time * 1.3) * 0.012 * calm + sin(_time * 5.2) * 0.012 * _panic()


## How much the hero rocks what it sits in, 0 to 1.
func _panic() -> float:
	return clampf((_figure.stage - 2) / 3.0, 0.0, 1.0) * float(phase == Phase.RUNNING) * (0.2 if Fx.calm else 1.0)


func _clears(centre: Vector2) -> bool:
	for pin: BonusPin in pins:
		if pin.pulled:
			continue
		var near := Geometry2D.get_closest_point_to_segment(centre, pin.home(), pin.tip())
		if near.distance_to(centre) < ENVELOPE + Rules.ROD or pin.home().distance_to(centre) < ENVELOPE + Rules.RING:
			return false
	return true


## The cart drops from pin to pin and at last into the water.
func _move_cart(delta: float) -> void:
	var goal := SUNK
	var lean := 0.0
	for pin: BonusPin in pins:
		if pin.pulled:
			continue
		var rest := _rest_on(pin)
		if rest.x > _at - 70.0 and rest.x < goal:
			goal = rest.x
			lean = rest.y
	if phase == Phase.WAITING:
		goal = _at
		lean = 0.0
	if not _afloat:
		_pace += 1900.0 * delta
		_at += _pace * delta
		if _at >= goal:
			if goal >= SUNK:
				_afloat = true
				_jolt = 0.8
				Fx.spray(_scene, Vector2(476, WATER), Vector2(120, 8), 60, 1.2)
				_ripple.position = Vector2(476, WATER)
				_ripple.show()
			elif _pace > 260.0:
				_jolt = maxf(_jolt, 0.35)
				Fx.dust(_scene, Vector2(476, goal + 737.0), 6, 0.4)
			_at = goal
			_pace = 0.0 if _pace < 260.0 or _afloat else -_pace * 0.16
	_tilt = lerpf(_tilt, 0.0 if _afloat else lean, 1.0 - exp(-delta * 9.0))
	var bob := sin(_time * 2.1) * 5.0 if _afloat else 0.0
	_hero.position = _origin + Vector2(0, _at + bob)
	_hero.rotation = _tilt + sin(_time * 17.0) * 0.014 * _panic() + (sin(_time * 1.6) * 0.025 if _afloat else 0.0)
	if _afloat or _at > 420.0:
		# Painted rows of the cart that are under water, from its own top.
		_tint("hidden_from", (WATER - _hero.position.y) / S + _origin.y / S - _place_of_body.y)


## Where the cart stands on a pin, as its travel and its lean. A pin under its
## middle carries both wheels, any other one holds it by a corner.
func _rest_on(pin: BonusPin) -> Vector2:
	var a := pin.home()
	var b := pin.tip()
	var slope := (b.y - a.y) / (b.x - a.x) if absf(b.x - a.x) > 1.0 else INF
	if minf(a.x, b.x) < 456.0 and maxf(a.x, b.x) > 496.0 and absf(slope) < 0.9:
		return Vector2(a.y + (476.0 - a.x) * slope - Rules.ROD - 737.0, clampf(atan(slope), -0.34, 0.34))
	var top := INF
	var side := 0.0
	for k in 41:
		var at := a.lerp(b, k / 40.0)
		var high := at.y - (Rules.RING if k == 0 else Rules.ROD) - 737.0
		if absf(at.x - 476.0) < 106.0 and high < top:
			top = high
			side = signf(at.x - 476.0)
	return Vector2(top, -0.10 * side)


func _move_scout() -> void:
	if phase == Phase.WON:
		return
	_hero.position = _origin
	# The dry sand gets smaller, and so does the way to run.
	_figure.room = lerpf(74.0, 12.0, smoothstep(0.30, 0.86, danger))
	_hero.get_node("Shade").position.x = _figure.aside() - 4.0
	if phase == Phase.LOST:
		# Up to the belt in the sea, which carries her.
		_hero.position.y += 26.0 * _beaten + sin(_time * 2.4) * 5.0
		var tall := float(_figure.body.texture.get_height())
		_tint("hidden_from", tall * lerpf(1.01, 0.60, _beaten))
		_ripple.position = _origin + Vector2(-6, -55.0)
		_ripple.modulate.a = _beaten
		_ripple.show()


## Where the lava or the water stands now.
func _show_danger() -> void:
	match world:
		"gorge", "volcano", "island":
			pass
		_:
			_world.show_danger()
	match world:
		"gorge":
			# The pool meets the basket at the end, wherever the balloon hangs by then.
			var basket := 1118.0 + minf(_at, 0.0) / S
			var goal := basket - 128.0
			var level := lerpf(1152.0, goal, danger) - 26.0 * _beaten
			if phase == Phase.WON:
				level = maxf(_front, level)
			_front = level
			_hazard.set_shader_parameter("level", level)
			_hazard_front.set_shader_parameter("level", level)
			_embers.position = Vector2(378, level + 40.0) * S
			_smoke.position = Vector2(378, level + 30.0) * S
			_tint("heat", 0.9 * smoothstep(0.35, 1.0, danger) * float(phase != Phase.WON))
			_tint("soot", _beaten)
		"volcano":
			var rim := 454.0 + _at / S + 14.0
			var drop := maxf(rim - 497.0, 0.0)
			var river := 330.0
			var goal := danger * (river + drop)
			if phase == Phase.WON:
				goal = _front
			_front = goal
			_hazard.set_shader_parameter("reach", clampf(goal / river, 0.0, 1.0) * 1.03)
			var height := maxf(goal - river, 0.0)
			_fall.visible = height > 3.0
			# Once the cart is gone the stream over the ledge runs dry.
			_fall.modulate.a = move_toward(_fall.modulate.a, 0.0, get_process_delta_time() * 2.2) if phase == Phase.WON else 1.0
			var span := Vector2(74.0, height + 16.0)
			_fall.position = Vector2(277.0, 494.0) * S
			_fall.scale = span * S / 4.0
			_fall_look.set_shader_parameter("span", span)
			var head := Vector2(314.0, 497.0 + height) if _fall.visible else Vector2(300.0, 480.0)
			_embers.position = head * S
			_smoke.position = head * S
			_embers.emitting = danger > 0.8
			_smoke.emitting = danger > 0.8
			_tint("heat", 0.8 * smoothstep(0.7, 1.0, danger) * float(phase != Phase.WON))
			_tint("soot", _beaten)
		"island":
			_hazard.set_shader_parameter("level", lerpf(0.17, 0.985, pow(danger, 1.4)) + 0.35 * _beaten)


## --- Screen and fingers -------------------------------------------------------

var _view := Vector2.ONE
var _scale := 1.0
var _notch := 0.0
var _scene_at := Vector2.ZERO
var _place_of_body := Vector2.ZERO


## The painting keeps its shape. What a tall phone has left is shared above and
## below, a wide one sees the mirrored neighbours.
func fit(view: Vector2, art_scale: float, safe_top: float) -> void:
	_view = view
	_notch = safe_top
	# Beyond the painted rows only a larger picture can fill the height.
	_scale = maxf(art_scale, view.y / ((ABOVE + 1344.0 + BELOW) * S))
	var spare := maxf(0.0, view.y - 1344.0 * S * _scale)
	_scene_at = Vector2((view.x - 941.0 * _scale) * 0.5, spare * ABOVE / (ABOVE + BELOW))
	_scene.position = _scene_at
	_scene.scale = Vector2.ONE * _scale
	_header.scale = Vector2.ONE * art_scale
	_header.position = Vector2((view.x - 941.0 * art_scale) * 0.5, safe_top)
	_footer.scale = Vector2.ONE * art_scale
	_footer.position = Vector2(view.x * 0.5, view.y - 92.0 * art_scale)
	_alarm.size = view
	_word.scale = Vector2.ONE * art_scale
	_word.position = Vector2(view.x * 0.5, _scene_at.y + _word_row() * _scale) - _word.pivot_offset
	for pin: BonusPin in pins:
		var look: ShaderMaterial = pin.shadow.material
		look.set_shader_parameter("origin", _scene_at)
		look.set_shader_parameter("unit", _scale)
	_place_of_body = _body.position / S + _pivot


func to_scene(at: Vector2) -> Vector2:
	return (at - _scene_at) / _scale


func unit() -> float:
	return _scale


## Name of the button under a point, or an empty string.
func button_at(point: Vector2, pixels_per_dp: float) -> String:
	var reach := Hud.MIN_TOUCH_DP * 0.5 * pixels_per_dp
	for called: String in _buttons:
		var item: Node2D = _buttons[called]
		if not item.visible or phase == Phase.WAITING:
			continue
		if point.distance_to(item.global_position) < maxf((74.0 if called == "hint" else 54.0) * _header.scale.x, reach):
			return called if can_touch() else ""
	return ""


## There is no other try once the last one runs.
func show_restart(on: bool) -> void:
	_buttons.restart.visible = on


func press(button: String, down: bool) -> void:
	if _buttons.has(button):
		create_tween().tween_property(_buttons[button], "scale", Vector2.ONE * S * (0.90 if down else 1.0), 0.06 if down else 0.20).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Draw everything once behind the shade, so that nothing is compiled in view.
func warm_up() -> void:
	_figure._say("!", 9.0)
	_pins.show()
	_shades.show()
	_ripple.show()
	_word.text = "0"
	_word.show()
	if _fall != null:
		_fall.show()
	_warm = Node2D.new()
	_scene.add_child(_warm)
	Fx.warm_up(_warm, Vector2(470, 800))


## Rings on the water around something that stands in it.
class Ripple:
	extends Node2D

	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		if visible:
			queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.26))
		for i in 3:
			var t := fposmod(_time * 0.45 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, lerpf(92.0, 190.0, t), 0.0, TAU, 44, Color(1, 1, 1, 0.75 * (1.0 - t)), 7.0, true)
