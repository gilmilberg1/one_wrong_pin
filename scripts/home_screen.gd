class_name HomeScreen
extends CanvasLayer
## The first screen from the second start on. The owner's painting is the menu: the
## golden pin plays, the chest, the crocodile, the balloon and the backpack lead to
## the pages. It shows an Expedition and names the button under a finger, what a
## button does is decided in Main.
##
## Places are pixels of the painting, 756 x 1344. tools/home/paint.py cuts the layers
## and prints PLACES. Every picture is loaded here and not preloaded, so that all of
## it leaves the memory with the screen.

## Tests of the boards switch it off, so that every start leads to a board.
static var offered := true

const ART := "res://art/home/%s.png"
const PLACES := {
	"scene": Vector2(-150, -200), "miner_calm": Vector2(59, 798), "miner_sip": Vector2(59, 798), "miner_shock": Vector2(60, 790),
	"miner_soaked": Vector2(44, 799), "tank_dry": Vector2(152, 435), "tank_water": Vector2(152, 435), "tank_top": Vector2(158, 440),
	"stone": Vector2(222, 618), "hole": Vector2(222, 618), "pin": Vector2(79, 615), "crocodile": Vector2(428, 914), "lid": Vector2(590, 963),
	"fire": Vector2(336, 947), "fire_glow": Vector2(280, 900), "halo_chest": Vector2(231, 801), "halo_crocodile": Vector2(450, 913),
	"halo_pack": Vector2(43, 986), "scroll": Vector2(74, 965), "lids": Vector2(187, 855),
}
## How wide the bowl is at every tenth row from 470 on.
const WIDTHS := [441, 439, 436, 433, 429, 419, 410, 400, 388, 372, 355, 339, 319, 291, 263, 232, 179, 124]
const WATER_TOP := 478.0
const WATER_END := 640.0
## Middle, width and rows of the painting that a phone shows.
const MIDDLE := 398.2
const WIDTH := 679.0
const ROWS := 1206.0
const UNITS := 941.0
const RING := Vector2(663, 676)
const FACE := Vector2(196, 953)
## What a finger may press, in the painting. The first one wins.
const SPOTS := {
	"home:vault": [Rect2(243, 776, 204, 70), Rect2(262, 838, 126, 116)],
	"home:disasters": [Rect2(486, 948, 240, 84), Rect2(490, 1030, 232, 72)],
	"home:levels": [Rect2(52, 1000, 128, 130), Rect2(62, 1122, 196, 72)],
	"play": [Rect2(80, 640, 660, 74), Rect2(188, 486, 390, 154)],
}
## The pin has to move this far under the finger, in pixels of the painting.
const NOTCH := 34.0
## Moments of the pull in seconds, one thing at a time: the pin is out and he looks up,
## the stone trembles, it opens, the water hits him, the tank is empty, nothing is
## between him and the player any more.
const SHOCK := 0.18
const TREMBLE := 0.44
const POUR := 0.74
const HIT := 0.98
const DRY := 1.95
const CLEAR := 2.22
## The camera comes closer while he sits there with his eyes shut. He opens them and looks
## at the player, the circle closes, the board may load.
const NEARER := 2.12
const OPEN := 2.84
const LOOK := 3.36
const COVERED := 3.84
const REST := 4.20
## A frame never moves the show by more than this, so a phone that stutters shows the
## scene later and skips no part of it.
const LONGEST_STEP := 0.05
## The stone opens like a trapdoor round this corner.
const HINGE := Vector2(332, 646)

## The picture of the soaked miner stands still now, and the board may load.
signal covered

var pages := HomePages.new()

var _world := Node2D.new()
var _front := Node2D.new()
var _play := Node2D.new()
var _parts := {}
var _signs := {}
var _balloon := Node2D.new()
var _title: Sprite2D
var _gear := Node2D.new()
var _number: Label
var _glows: Array[Sprite2D] = []
var _glints: Array[Sprite2D] = []
## Drops off his helmet, off the ground, and the last ones that run down. And the mist.
var _splash: CPUParticles2D
var _bounce: CPUParticles2D
var _drip: CPUParticles2D
var _haze: Array[Sprite2D] = []
var _miners := {}
var _night := ColorRect.new()
var _iris := ColorRect.new()
var _heading: Label
var _rules: Array[Sprite2D] = []
var _view := Vector2(941, 1672)
var _unit := 1.0
var _origin := Vector2.ZERO
var _scale := 1.0
var _balloon_at := Vector2(665, 226)
var _time := 0.0
## How far the finger has drawn the pin, and how far it is.
var _wish := 0.0
var _drawn := 0.0
var _at_notch := false
## Seconds of the pull, below zero before it.
var _show := -1.0
var _speed := 1.0
var _closing := -1.0
var _warming := false
var _warmth: Node2D
var _mood := "calm"


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.name = "Back"
	_cover(back, Color(0.004, 0.012, 0.028))
	_world.name = "World"
	add_child(_world)
	_build_world()
	_front.name = "Front"
	add_child(_front)
	_title = _picture("title", Vector2.ZERO)
	_title.centered = true
	_title.scale = Vector2.ONE
	_front.add_child(_title)
	_gear.name = "Gear"
	_gear.add_child(Ui.picture(PauseMenu.BLANK, Vector2.ZERO, 0.78))
	_gear.add_child(Ui.picture(load(ART % "icon_gear"), Vector2.ZERO, 0.98))
	_front.add_child(_gear)
	_iris.name = "Iris"
	_cover(_iris, Color.WHITE)
	_iris.material = ShaderMaterial.new()
	_iris.material.shader = load("res://shaders/home_iris.gdshader")
	_iris.hide()
	_heading = Ui.label("", 104, Ui.CREAM)
	_heading.hide()
	add_child(_heading)
	for side: float in [-1.0, 1.0]:
		var rule := Ui.picture(load("res://art/shared/hud_rule.png"))
		rule.flip_h = side > 0.0
		rule.hide()
		add_child(rule)
		_rules.append(rule)
	_night.name = "Night"
	_cover(_night, Color(0.006, 0.014, 0.030, 0.94))
	_night.hide()
	pages.name = "Pages"
	add_child(pages)
	pages.hide()


func _cover(rect: ColorRect, tint: Color) -> void:
	rect.layout_direction = Control.LAYOUT_DIRECTION_LTR
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = tint
	add_child(rect)


func _picture(art: String, at: Vector2) -> Sprite2D:
	var item := Sprite2D.new()
	item.name = art.to_pascal_case()
	item.texture = load(ART % art)
	item.centered = false
	item.position = at
	return item


func _part(art: String, shown := true) -> Sprite2D:
	var item := _picture(art, PLACES[art])
	item.visible = shown
	_world.add_child(item)
	_parts[art] = item
	return item


func _live(item: CanvasItem, shader: String) -> void:
	item.material = ShaderMaterial.new()
	item.material.shader = load("res://shaders/%s.gdshader" % shader)


func _glow(at: Vector2, wide: float, tint: Color) -> Sprite2D:
	var item := Ui.picture(load("res://art/shared/glow_soft.png"), at, wide / 256.0)
	item.material = CanvasItemMaterial.new()
	item.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	item.modulate = tint
	return item


func _build_world() -> void:
	_part("scene")
	_part("tank_dry", false)
	_part("tank_water", false)
	_live(_part("tank_top"), "home_ripple")
	_part("hole", false)
	_part("stone", false)
	_part("halo_chest")
	for at: Vector2 in [Vector2(300, 872), Vector2(331, 866), Vector2(352, 884)]:
		var glint := _glow(at, 44.0, Color(1.0, 0.92, 0.62))
		_world.add_child(glint)
		_glints.append(glint)
	_part("fire_glow").material = CanvasItemMaterial.new()
	_parts.fire_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_parts.fire_glow.scale = Vector2(2, 2)
	_live(_part("fire"), "home_fire")
	_part("scroll")
	for mood: String in ["calm", "sip", "shock", "soaked"]:
		_miners[mood] = _part("miner_" + mood, mood == "calm")
	_part("lids", false)
	_part("halo_pack")
	_part("crocodile")
	_part("lid", false)
	_part("halo_crocodile")
	_glows.append(_glow(RING, 330.0, Color(0.62, 0.40, 0.10)))
	_world.add_child(_glows[0])
	_part("pin")
	_glows.append(_glow(RING, 190.0, Color(0.45, 0.32, 0.12)))
	_world.add_child(_glows[1])
	_play.name = "Play"
	_play.position = Vector2(378, 562)
	_world.add_child(_play)
	var letters := _picture("play", Vector2.ZERO)
	letters.centered = true
	letters.position = Vector2(0, -8)
	letters.scale = Vector2.ONE * 0.72
	_play.add_child(letters)
	_number = _words("", 42)
	_number.position += Vector2(0, 58) * 1.386
	_play.add_child(_in_units(_number))
	_play.draw.connect(_draw_chevrons)
	_sign("vault", Vector2(345, 811), 1.5, "", [Vector2(286, 748), Vector2(404, 748)])
	_sign("disasters", Vector2(605, 1067), -1.5, "DISASTERS")
	_sign("levels", Vector2(160, 1158), -2.5, "LEVELS")
	_balloon.name = "Balloon"
	_world.add_child(_balloon)
	var shell := _picture("balloon", Vector2.ZERO)
	shell.centered = true
	shell.scale = Vector2.ONE * 111.0 / 170.0
	_sign("bonus", Vector2(-14, 128), -2.0, "BONUS", [Vector2(-31, 62), Vector2(15, 62)], _balloon)
	_balloon.add_child(shell)
	var fall := _water("fall", Rect2(84, 636, 300, 240))
	fall.material.set_shader_parameter("surface", load(ART % "fall"))
	fall.material.set_shader_parameter("size", fall.size)
	fall.material.set_shader_parameter("half_width", Vector2(47, 50))
	_water("veil", Rect2(12, 794, 350, 344))
	for i in 5:
		var haze := Ui.picture(load("res://art/shared/glow_soft.png"), Vector2(70.0 + i * 62.0, 1098.0 + 10.0 * sin(i * 2.4)))
		haze.hide()
		_world.add_child(haze)
		_haze.append(haze)
	_splash = _drops(Vector2(180, 812), Vector2(26, 5), 60, 0.62, Vector2(0, -1), 74.0, Vector2(130, 430), Vector2(0.45, 1.15))
	_bounce = _drops(Vector2(192, 1108), Vector2(142, 12), 54, 0.40, Vector2(0, -1), 34.0, Vector2(90, 290), Vector2(0.35, 0.95))
	_drip = _drops(Vector2(182, 842), Vector2(44, 5), 7, 0.62, Vector2(0, 1), 4.0, Vector2(0, 20), Vector2(0.45, 0.70))


func _water(what: String, box: Rect2) -> ColorRect:
	var item := ColorRect.new()
	item.name = what.capitalize()
	item.layout_direction = Control.LAYOUT_DIRECTION_LTR
	item.position = box.position
	item.size = box.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live(item, "home_" + what)
	item.hide()
	_world.add_child(item)
	_parts[what] = item
	return item


## Drops that fly in an arc and lie along their way. speed and big are ranges.
func _drops(at: Vector2, extents: Vector2, count: int, seconds: float, way: Vector2, spread: float, speed: Vector2, big: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = load(ART % "drop")
	p.position = at
	p.amount = count
	p.lifetime = seconds
	p.lifetime_randomness = 0.35
	p.emitting = false
	p.local_coords = true
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = way
	p.spread = spread
	p.gravity = Vector2(0.0, 1250.0)
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.particle_flag_align_y = true
	p.scale_amount_min = big.x
	p.scale_amount_max = big.y
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.95))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.75, Color(1, 1, 1, 0.85))
	p.color_ramp = fade
	_world.add_child(p)
	return p


## Letters are drawn at the size of the menus and then made smaller with the painting,
## or they would be blurred.
func _in_units(item: CanvasItem) -> Node2D:
	var holder := Node2D.new()
	holder.scale = Vector2.ONE * WIDTH / UNITS
	holder.add_child(item)
	return holder


func _words(text: String, size: int) -> Label:
	var item := Ui.label(text, size, Color(1.0, 0.94, 0.81), HORIZONTAL_ALIGNMENT_CENTER, 340.0)
	var look := item.label_settings.duplicate() as LabelSettings
	look.outline_size = 12
	look.outline_color = Color(0.165, 0.078, 0.02)
	item.label_settings = look
	return item


## A wooden board. It may hang on two ropes from nails.
func _sign(what: String, at: Vector2, tilt: float, text: String, nails := [], parent: Node2D = _world) -> void:
	var item := Node2D.new()
	item.name = "Sign" + what.capitalize()
	item.position = at
	for nail: Vector2 in nails:
		var rope := Ui.picture(load("res://art/shared/rope.png"))
		var long := (at.y - 22.0 - nail.y)
		rope.region_enabled = true
		rope.region_rect = Rect2(0, 0, 8, long)
		rope.position = nail - at + Vector2(0, long * 0.5)
		item.add_child(rope)
		if parent == _world:
			var knob := Node2D.new()
			knob.position = nail - at
			knob.draw.connect(func() -> void:
				knob.draw_circle(Vector2.ZERO, 6.4, Color(0.10, 0.055, 0.02))
				knob.draw_circle(Vector2(-0.5, -0.7), 4.6, Color(0.72, 0.50, 0.26)))
			item.add_child(knob)
	var board := Node2D.new()
	board.name = "Board"
	board.rotation = deg_to_rad(tilt)
	var shadow := Ui.picture(load(ART % ("sign_" + what)), Vector2(0, 6))
	shadow.modulate = Color(0, 0, 0, 0.5)
	board.add_child(shadow)
	board.add_child(Ui.picture(load(ART % ("sign_" + what))))
	var words := _words(text, 42)
	words.name = "Words"
	words.position.y -= 3.0
	board.add_child(_in_units(words))
	item.add_child(board)
	parent.add_child(item)
	_signs[what] = item
	item.set_meta("words", words)


## Three small golden arrows under the ring show which way it goes.
func _draw_chevrons() -> void:
	for i in 3:
		var at := Vector2(632.0 + i * 28.0, 768.0) - _play.position
		var lit := 0.35 + 0.65 * pow(maxf(0.0, sin(_time * 3.2 - i * 0.8)), 2.0)
		var points := PackedVector2Array([at + Vector2(-7, -12), at + Vector2(6, 0), at + Vector2(-7, 12)])
		_play.draw_polyline(points, Color(0.10, 0.05, 0.02, 0.6 * lit), 10.0, true)
		_play.draw_polyline(points, Color(1.0, 0.80, 0.36, lit), 5.5, true)


## Show a session. seat is the level that the pin opens.
func refresh(trip: Expedition, seat: int) -> void:
	_number.text = "LEVEL %d" % seat
	(_signs.vault.get_meta("words") as Label).text = "VAULT  %d" % (trip.vault() + trip.bonus_gold())
	pages.refresh(trip, seat)


## Open a page, or go back to the painting with an empty name.
func turn_to(page: String) -> void:
	pages.turn_to(page)
	pages.visible = page != ""
	_night.visible = page != "" and not pages.fills()
	_world.visible = not pages.fills()
	_front.visible = page == ""


func fit(view: Vector2, art_scale: float, safe_top: float) -> void:
	_view = view
	_unit = art_scale
	_scale = minf(view.x / WIDTH, view.y / ROWS)
	var shown := view.y / _scale
	var first := 60.0 - 0.495 * (shown - ROWS)
	_origin = Vector2(view.x * 0.5 - MIDDLE * _scale, -first * _scale)
	_front.scale = Vector2.ONE * art_scale
	_front.position = Vector2(view.x * 0.5, 0.0)
	var edge := safe_top / art_scale
	_title.position = Vector2(0.0, maxf(58.0, edge + 8.0) + _title.texture.get_height() * 0.5)
	_gear.position = Vector2(388.0, maxf(97.0, edge + 62.0))
	# On a short screen the balloon has to stay clear of the button above it.
	var under := (_gear.position.y + 62.0) * art_scale / _scale + first
	_balloon_at = Vector2(665.0, maxf(226.0, under + 98.0))
	pages.fit(view, art_scale, safe_top)
	_pose()


## Draw everything of the pull once behind the shade, or the phone would stop to
## compile it in the middle of the show. See Board.warm_up.
func warm_up() -> void:
	_warming = true
	for part: String in ["fall", "veil", "tank_dry", "tank_water", "hole", "stone", "miner_shock", "miner_soaked", "lids"]:
		_parts[part].show()
	for item: CanvasItem in _haze + _rules + [_iris, _heading]:
		item.show()
	for drops: CPUParticles2D in [_splash, _bounce, _drip]:
		drops.emitting = true
	_parts.fall.material.set_shader_parameter("head", 1.0)
	_parts.veil.material.set_shader_parameter("head", 1.0)
	_parts.veil.material.set_shader_parameter("power", 1.0)
	_iris.material.set_shader_parameter("radius", 300.0)
	_warmth = Node2D.new()
	_world.add_child(_warmth)
	Fx.warm_up(_warmth, Vector2(300, 900))


func is_warm() -> void:
	_warming = false
	_warmth.queue_free()
	for item: CanvasItem in _haze + _rules + [_iris, _heading, _parts.miner_shock, _parts.miner_soaked, _parts.lids]:
		item.hide()
	for drops: CPUParticles2D in [_splash, _bounce, _drip]:
		drops.emitting = false
		drops.restart()
		drops.emitting = false
	_pose()


## --- Motion --------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, LONGEST_STEP)
	_time += delta
	if _show >= 0.0:
		_advance(delta)
	else:
		_drawn = lerpf(_drawn, _wish, 1.0 - exp(-delta * 26.0))
	if not _warming:
		_pose()


## The clock of the pull. It stands while the board is loading.
func _advance(delta: float) -> void:
	var before := _show
	if _closing >= 0.0:
		_closing += delta * maxf(_speed, 1.0)
		return
	_show += delta * _speed
	if before < TREMBLE and _show >= TREMBLE:
		Sound.play("creak")
	if before < POUR and _show >= POUR:
		Sound.play("gate")
		Sound.play("water_pour", 3.0)
	if before < HIT and _show >= HIT:
		Sound.play("splash")
		Sound.thump(60, 0.7)
		var steam := Fx.steam(_world, Vector2(402, 1086), Vector2(28, 5), 17, 0.45, Color(0.80, 0.88, 0.94, 1.0), 0.75, 0.5)
		steam.speed_scale = maxf(_speed, 1.0)
	if before < CLEAR + 0.22 and _show >= CLEAR + 0.22:
		Sound.play("plip")
	if before < OPEN and _show >= OPEN:
		Sound.play("blink", 4.0)
	if before < COVERED and _show >= COVERED:
		_show = maxf(COVERED, minf(_show, REST))
		covered.emit()
	_show = minf(_show, REST)


## Put everything where it belongs at this moment.
func _pose() -> void:
	var calm := 0.25 if Fx.calm else 1.0
	var t := _show
	var out := smoothstep(0.0, 0.30, t)
	var ease_out := clampf(t / 0.42, 0.0, 1.0)
	var pin: Sprite2D = _parts.pin
	pin.position = PLACES.pin + Vector2(_drawn + 760.0 * ease_out * ease_out * float(t >= 0.0), 0.0)
	# The ring asks for the finger: a glow that breathes, and a small tug now and then.
	if t < 0.0:
		var tug := pow(maxf(0.0, sin(fmod(_time, 3.4) * TAU / 0.9)), 2.0) * float(fmod(_time, 3.4) < 0.45)
		pin.position.x += 9.0 * tug * calm * float(_wish == 0.0)
		var breath := 0.82 + 0.18 * sin(_time * 3.2)
		_glows[0].modulate = Color(0.98, 0.62, 0.17) * breath * (1.0 + _drawn / 60.0)
		_glows[1].modulate = Color(0.62, 0.45, 0.18) * breath
	for glow in _glows:
		glow.position = RING + pin.position - PLACES.pin
		glow.visible = t < 0.25
	_play.modulate.a = 1.0 - out
	if t < 0.0:
		_play.queue_redraw()
	for what: String in _signs:
		_signs[what].modulate.a = 1.0 - out
	for halo: String in ["halo_chest", "halo_crocodile", "halo_pack"]:
		_parts[halo].modulate.a = (0.74 + 0.16 * sin(_time * 2.1 + halo.length())) * (1.0 - out)
	_front.modulate.a = 1.0 - out
	_balloon.modulate.a = 1.0 - out
	_balloon.position = _balloon_at + Vector2(sin(_time * 0.7) * 3.0, sin(_time * 1.15) * 6.0) * calm
	_balloon.rotation = sin(_time * 0.7 + 0.6) * 0.022 * calm
	_signs.bonus.rotation = sin(_time * 1.15 - 0.7) * 0.030 * calm
	_signs.vault.get_node("Board").rotation = deg_to_rad(1.5) + sin(_time * 1.3) * 0.012 * calm
	var swim := sin(_time * 1.45) * 2.2 * calm
	for part: String in ["crocodile", "halo_crocodile", "lid"]:
		_parts[part].position = PLACES[part] + Vector2(0, swim)
	_signs.disasters.position = Vector2(605, 1067) + Vector2(0, sin(_time * 1.45 - 0.8) * 2.6) * calm
	_parts.lid.visible = fmod(_time + 1.2, 4.3) < 0.13 or fmod(_time + 1.2, 13.0) > 12.87
	for i in _glints.size():
		var share := fmod(_time * 0.42 + i * 0.37, 1.0)
		_glints[i].visible = share < 0.24
		_glints[i].modulate = Color(1.0, 0.90, 0.58) * sin(share / 0.24 * PI) * 0.9
	_parts.tank_top.material.set_shader_parameter("time", _time)
	_parts.fire.material.set_shader_parameter("time", _time)
	_parts.fire_glow.modulate = Color.WHITE * (0.30 + 0.09 * sin(_time * 8.3) + 0.05 * sin(_time * 13.7))
	_pose_miner(t)
	_pose_water(t)
	_pose_camera(t)


func _pose_miner(t: float) -> void:
	var mood := "calm"
	# He starts, and later he ducks under the weight of the water.
	var sprite: Sprite2D = _miners[_mood]
	var tall := 1.0
	var aside := 0.0
	if t >= SHOCK and t < HIT:
		tall += 0.045 * exp(-(t - SHOCK) * 9.0) * cos((t - SHOCK) * 24.0)
	elif t >= HIT and t < CLEAR + 0.3:
		var load_on_him := smoothstep(HIT, HIT + 0.10, t) * (1.0 - smoothstep(DRY, CLEAR + 0.25, t))
		tall -= 0.040 * load_on_him
		aside = sin(t * 47.0) * 1.1 * load_on_him * float(not Fx.calm)
	var place: Vector2 = PLACES["miner_" + _mood]
	sprite.scale.y = tall
	sprite.position = place + Vector2(aside, sprite.texture.get_height() * (1.0 - tall))
	_parts.lids.scale.y = tall
	_parts.lids.position = Vector2(PLACES.lids.x + aside, sprite.position.y + (PLACES.lids.y - place.y) * tall)
	_parts.lids.visible = _mood == "soaked" and t < OPEN and t >= HIT
	if t >= HIT + 0.09:
		mood = "soaked"
	elif t >= SHOCK or _drawn > 12.0:
		mood = "shock"
	elif fmod(_time, 7.5) > 5.2 and fmod(_time, 7.5) < 6.7:
		mood = "sip"
	if mood == _mood:
		return
	if mood == "shock" and _show >= 0.0:
		Sound.play("yell", -3.0)
	_mood = mood
	for other: String in _miners:
		_miners[other].visible = other == mood
	_parts.lids.visible = mood == "soaked" and t < OPEN


func _pose_water(t: float) -> void:
	var gone := smoothstep(POUR - 0.04, DRY + 0.06, t)
	var level := lerpf(WATER_TOP, WATER_END, gone)
	var pouring := t >= POUR
	for part: String in ["tank_dry", "tank_water", "hole"]:
		_parts[part].visible = pouring
	_parts.stone.visible = t >= TREMBLE
	if t >= TREMBLE and not pouring:
		var shake := smoothstep(TREMBLE, POUR, t)
		_parts.stone.rotation = 0.0
		_parts.stone.position = PLACES.stone + Vector2(sin(t * 83.0) * 1.6, 1.2 + sin(t * 61.0) * 1.2) * shake * (0.4 if Fx.calm else 1.0)
	var top: Sprite2D = _parts.tank_top
	if pouring:
		var row := clampf((level - 470.0) / 10.0, 0.0, WIDTHS.size() - 1.01)
		var wide := lerpf(WIDTHS[int(row)], WIDTHS[int(row) + 1], fmod(row, 1.0)) / 441.0
		top.scale = Vector2(wide, wide)
		top.position = Vector2(378.0 - 220.0 * wide, level - 38.0 * wide)
		top.visible = gone < 0.98
		var body: Sprite2D = _parts.tank_water
		var cut := level - PLACES.tank_water.y
		body.region_enabled = true
		body.region_rect = Rect2(0, cut, body.texture.get_width(), maxf(1.0, body.texture.get_height() - cut))
		body.position = PLACES.tank_water + Vector2(0, cut)
		var since := t - POUR
		var swing := minf(since / 0.17, 1.0)
		var turn := -1.42 * (swing * swing + 0.13 * sin(maxf(since - 0.17, 0.0) * 21.0) * exp(-maxf(since - 0.17, 0.0) * 5.0))
		_parts.stone.rotation = turn
		_parts.stone.position = HINGE + (PLACES.stone - HINGE).rotated(turn)
	var fall: ColorRect = _parts.fall
	fall.visible = pouring and t < CLEAR
	if fall.visible:
		fall.material.set_shader_parameter("time", _time)
		fall.material.set_shader_parameter("head", 1.36 * clampf((t - POUR) / (HIT - POUR), 0.0, 1.0))
		fall.material.set_shader_parameter("flow", 1.0 - 0.72 * smoothstep(DRY - 0.45, DRY + 0.08, t))
		fall.material.set_shader_parameter("tail", -0.3 + 1.75 * smoothstep(DRY - 0.04, CLEAR - 0.05, t))
	var veil: ColorRect = _parts.veil
	veil.visible = t >= HIT - 0.02 and t < CLEAR + 0.06
	if veil.visible:
		veil.material.set_shader_parameter("time", _time)
		veil.material.set_shader_parameter("head", 1.36 * clampf((t - HIT + 0.02) / 0.16, 0.0, 1.0))
		veil.material.set_shader_parameter("power", 1.0 - 0.45 * smoothstep(DRY, CLEAR, t))
		veil.material.set_shader_parameter("tail", -0.3 + 1.6 * smoothstep(DRY + 0.02, CLEAR + 0.06, t))
	for drops: CPUParticles2D in [_splash, _bounce, _drip]:
		drops.speed_scale = maxf(_speed, 1.0)
	if not _warming:
		_splash.emitting = t >= HIT - 0.02 and t < DRY + 0.10
		_bounce.emitting = t >= HIT + 0.08 and t < CLEAR - 0.04
		_drip.emitting = t >= CLEAR - 0.05 and _closing < 0.0
	for i in _haze.size():
		var rise := smoothstep(HIT + 0.06, HIT + 0.26, t) * (1.0 - smoothstep(DRY + 0.06, CLEAR + 0.14, t))
		_haze[i].visible = rise > 0.01
		_haze[i].scale = Vector2(0.62 + 0.05 * sin(_time * 5.0 + i * 2.1), 0.30) * (0.7 + 0.5 * smoothstep(HIT, CLEAR, t))
		_haze[i].modulate = Color(0.86, 0.96, 1.0, 0.42 * rise)
	var wet := smoothstep(HIT - 0.05, HIT + 0.12, t)
	_parts.fire.modulate.a = 1.0 - wet
	_parts.fire_glow.modulate.a *= 1.0 - wet


## The camera comes nearer, the night closes round his face, and the number appears.
func _pose_camera(t: float) -> void:
	var near := smoothstep(LOOK, COVERED - 0.04, t)
	var closer := smoothstep(NEARER, OPEN - 0.10, t)
	var zoom := lerpf(lerpf(1.0, 1.42, closer), 1.78, near)
	var target := Vector2(_view.x * 0.5, _view.y * 0.5625)
	var home := _origin + FACE * _scale
	_world.scale = Vector2.ONE * _scale * zoom
	_world.position = home.lerp(target, lerpf(0.80 * closer, 1.0, near)) - FACE * _scale * zoom
	_iris.visible = near > 0.0
	_heading.visible = near > 0.55
	if near <= 0.0:
		for rule in _rules:
			rule.hide()
		return
	var full := _view.length()
	var radius := lerpf(full * 0.62, 379.0 * _unit, pow(near, 0.55))
	if _closing >= 0.0:
		radius *= 1.0 - smoothstep(0.0, 0.24, _closing)
	_iris.material.set_shader_parameter("size", _view)
	_iris.material.set_shader_parameter("centre", target)
	_iris.material.set_shader_parameter("radius", radius if _closing < 0.24 else -100.0)
	_iris.material.set_shader_parameter("rim", 8.0 * _unit)
	var at := target.y - 588.0 * _unit
	var there := smoothstep(0.55, 1.0, near) * (1.0 - smoothstep(0.06, 0.24, _closing))
	_heading.modulate.a = there
	_heading.scale = Vector2.ONE * _unit
	_heading.position = Vector2(_view.x * 0.5, at) - _heading.size * 0.5 * _unit
	for i in 2:
		_rules[i].visible = near > 0.55
		_rules[i].modulate.a = there
		_rules[i].scale = Vector2(1.9, 1.35) * _unit
		_rules[i].position = Vector2(_view.x * 0.5 + (i * 2 - 1) * 200.0 * _unit, at + 108.0 * _unit)


## --- The pull --------------------------------------------------------------------

## The finger draws the pin. Main passes how far it has gone, in viewport units.
func draw_to(moved: float) -> void:
	_wish = clampf(moved / _scale, -4.0, 90.0)
	var there := _wish >= NOTCH
	if there and not _at_notch:
		Sound.play("ring_arm")
		Sound.tick()
	_at_notch = there


## True when the pin may be let go to come out.
func is_drawn() -> bool:
	return _wish >= NOTCH


func let_go() -> void:
	_wish = 0.0
	_at_notch = false


## The whole tank comes down on him. covered tells when the board may load.
func pull(seat: int) -> void:
	_heading.text = "LEVEL %d" % seat
	_show = 0.0
	_speed = 1.0
	Sound.fresh()
	Sound.play("pin_out")
	_pose()


## Any touch during the show ends it as fast as it can. Not the second half of a double
## tap on the pin.
func hurry() -> void:
	if _show >= 0.30:
		_speed = 9.0


## The hole closes, then the board is behind it.
func close() -> void:
	while _show < REST:
		await get_tree().process_frame
	_closing = 0.0
	while _closing < 0.27:
		await get_tree().process_frame


## --- Touch -------------------------------------------------------------------------

## Name of the button under a point, or an empty string.
func button_at(point: Vector2, pixels_per_dp: float) -> String:
	var reach := Hud.MIN_TOUCH_DP * 0.5 * pixels_per_dp
	if pages.visible:
		return pages.button_at(point, reach)
	if point.distance_to(_gear.global_position) < maxf(66.0 * _unit, reach):
		return "home:settings"
	var at := (point - _origin) / _scale
	if Rect2(-64, -112, 128, 212).has_point(at - _balloon_at) or Rect2(-100, 90, 180, 74).has_point(at - _balloon_at):
		return "home:bonus"
	for spot: String in SPOTS:
		for box: Rect2 in SPOTS[spot]:
			if box.has_point(at):
				return spot
	return "play" if at.distance_to(RING) < 74.0 else ""


## A button gives under the finger and springs back.
func press(button: String, down: bool) -> void:
	var item: Node2D
	var full := Vector2.ONE
	if pages.visible:
		item = pages.target(button)
		full = Vector2.ONE * pages.rest_size(button)
	elif button == "play":
		item = _play
		_wish = 7.0 if down else 0.0
	elif button == "home:settings":
		item = _gear
	elif button == "home:bonus":
		item = _balloon
	else:
		item = _signs[button.get_slice(":", 1)].get_node("Board")
	if item == null:
		return
	var tween := create_tween()
	tween.tween_property(item, "scale", full * (0.92 if down else 1.0), 0.06 if down else 0.20).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
