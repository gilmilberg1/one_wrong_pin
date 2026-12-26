class_name Disaster
extends Node2D
## One funny way to lose, played on the board it belongs to. The rules have already
## decided, this only shows it. A scene has a build-up, a surprise and a punchline,
## and nobody is ever hurt: the miner and the crocodile both come out of it.
##
## Everything runs on the board's own tweens, so a restart ends it at any moment
## and a pause freezes it. A scene is also played at many times its speed behind
## the shade, when the app comes back to a settled loss, so nothing here may count
## on a frame being short.

## The board it plays on. Untyped, because each scene knows its own room.
var board
var miner: Clown
var croc: Diner
## In front of everything on the board.
var front: Node2D
## Things on the glass of the phone, above the buttons.
var glass: CanvasLayer
var _pane: Node2D


func run(on: Board) -> void:
	_meet(on)
	await _play()


## Everything the scene will ever draw, once, behind the shade. See Board.warm_up.
func rehearse(on: Board) -> void:
	_meet(on)


func _play() -> void:
	pass


func _meet(on: Board) -> void:
	board = on
	miner = board._miner
	croc = board.get("_croc") as Diner
	front = board._front


func _process(_delta: float) -> void:
	if _pane != null:
		_pane.transform = board.get_global_transform()


## --- Tools --------------------------------------------------------------------

func wait(seconds: float) -> void:
	await board.wait(seconds)


func glide(what: Object, property: String, to: Variant, seconds: float, delay := 0.0, curve := Tween.TRANS_SINE, easing := Tween.EASE_IN_OUT) -> void:
	board.glide(what, property, to, seconds, delay, curve, easing)


## Move the camera. 1 is the whole board again.
func look(zoom: float, at: Vector2, seconds := 0.25, curve := Tween.TRANS_SINE) -> void:
	if Fx.calm:
		zoom = 1.0 + (zoom - 1.0) * 0.35
	if board.zoom < 1.02:
		board.focus = at
	else:
		glide(board, "focus", at, seconds, 0.0, curve)
	if seconds <= 0.0:
		board.zoom = zoom
	else:
		glide(board, "zoom", zoom, seconds, 0.0, curve, Tween.EASE_OUT if zoom > board.zoom else Tween.EASE_IN_OUT)


## The pane of the phone, in board units.
func pane() -> Node2D:
	if glass == null:
		glass = CanvasLayer.new()
		glass.layer = 3
		add_child(glass)
		_pane = Node2D.new()
		glass.add_child(_pane)
		_pane.transform = board.get_global_transform()
	return _pane


## Hand somebody over to another parent without a jump.
func hand_over(who: Node2D, to: Node) -> void:
	who.reparent(to, true)


## Throw along an arc in the space of the parent. height is the peak above the higher end.
func throw(who: Node2D, to: Vector2, seconds: float, height: float, turns := 0.0) -> void:
	var from := who.position
	var peak := minf(from.y, to.y) - height
	var up := sqrt(maxf(from.y - peak, 0.0))
	var down := sqrt(maxf(to.y - peak, 0.0))
	var top := up / maxf(up + down, 0.001)
	var start: float = who.get("spin") if who is Clown else who.rotation
	board.create_tween().tween_method(func(t: float) -> void:
		var fall := (t - top) / maxf(top if t < top else 1.0 - top, 0.001)
		who.position = Vector2(lerpf(from.x, to.x, t), lerpf(peak, from.y if t < top else to.y, fall * fall))
		if who is Clown:
			who.spin = start + turns * TAU * t
		else:
			who.rotation = start + turns * TAU * t, 0.0, 1.0, seconds)


## Particles that stay glued to the picture while the camera moves.
func puff(at: Vector2, extents: Vector2, count: int, seconds: float, tint := Color.WHITE, size := 1.0, rise := 1.0, where: Node = null) -> CPUParticles2D:
	var p := Fx.steam(front if where == null else where, at, extents, count, seconds, tint, size, rise)
	p.local_coords = true
	return p


func drops(at: Vector2, extents: Vector2, count: int, speed := 1.0, where: Node = null, size := 1.0) -> CPUParticles2D:
	var p := Fx.spray(front if where == null else where, at, extents, count, speed)
	p.scale_amount_min *= size
	p.scale_amount_max *= size
	p.local_coords = true
	return p


## A big painted word, as in a comic. It carries the joke for a phone on mute.
func shout(words: String, at: Vector2, size := 1.0, turn := -0.10, seconds := 0.7, on: Node = null) -> void:
	var word := Boom.new(words, size)
	word.position = at
	word.rotation = turn
	(front if on == null else on).add_child(word)
	word.z_index = 20
	word.scale = Vector2.ZERO
	var tween: Tween = board.create_tween()
	tween.tween_property(word, "scale", Vector2.ONE * 1.12, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(word, "scale", Vector2.ONE, 0.08)
	tween.tween_interval(seconds)
	tween.tween_property(word, "modulate:a", 0.0, 0.16)
	tween.tween_callback(word.queue_free)


func sound(what: String, volume := 0.0, pitch := 1.0, delay := 0.0) -> void:
	if delay <= 0.0:
		Sound.play(what, volume, pitch)
	else:
		board.cue([[delay, Sound.play.bind(what, volume, pitch)]])


## The hit of the scene: the one strong pulse in the hand, and a knock.
func hit(ms := 70, strength := 9.0) -> void:
	board.moment.emit("impact")
	Sound.thump(ms)
	board.knock(strength)


## The joke has landed. From here on it only rings out.
func punchline() -> void:
	board.moment.emit("punchline")


## Letters with a thick dark rim, larger towards the end.
class Boom:
	extends Node2D

	var _words := ""
	var _size := 1.0

	func _init(words := "", size := 1.0) -> void:
		_words = words
		_size = size

	func _draw() -> void:
		var letters := int(96 * _size)
		var wide := Ui.FONT.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var at := Vector2(-wide * 0.5, letters * 0.32)
		draw_string_outline(Ui.FONT, at + Vector2(0, 6) * _size, _words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, int(30 * _size), Color(0.10, 0.03, 0.01))
		draw_string_outline(Ui.FONT, at, _words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, int(12 * _size), Color(0.95, 0.42, 0.05))
		draw_string(Ui.FONT, at, _words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(1.0, 0.93, 0.55))
