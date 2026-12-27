class_name Extras
extends Node2D
## What the expeditions add to a board without touching its own script: the new
## ring, the things it moves, the relic and its way, and the routes on which an
## original pin does something else. One script per board in scripts/extras/.
##
## A board script keeps every original motion. An extras script may ride along with
## one through follow(), or take a whole pull over through owns() and play().

const Rules := preload("res://logic/expedition_rules.gd")
const SCRIPTS := "res://scripts/extras/board_%d.gd"
const RING := 0.62

## Boards whose extra pins wait for the first win.
const LATER := [13, 15, 14, 106, 17, 109, 110, 111, 112, 113, 114, 115, 16, 117, 118, 119, 120]
## Pins of the first rules that are only a trap and never part of a rescue. In these
## crowded rooms they wait together with the silver ones, with what belongs to them.
const TRAPS := {113: "vent", 115: "bridge", 117: "drain", 118: "floor"}
## Of those, the ones whose script is there from the start, because the fox lives in
## it or the amber can also be won with the pins of the rescue. While asleep they
## leave out whatever belongs to the pins that wait.
const EARLY := [110, 118]

var board: Board
## True while the pins and the props of this room are still kept back.
var asleep := false
## The amber that counts. A room may show a second one on another way.
var relic: Relic

static var _polish: ShaderMaterial


## The extras of a board. Boards without any get an empty set, and so does a room
## that was never won, if its pins wait for that. A fox in the basket of room 9 has
## to get out of it, so then nothing waits there.
static func of(level: int, plain := false, passenger := "none") -> Extras:
	var early := plain and level in LATER and not (level == 109 and passenger == "riding")
	var path := SCRIPTS % level
	var item: Extras = Extras.new() if early and level not in EARLY or not ResourceLoader.exists(path) else (load(path) as GDScript).new()
	item.asleep = early
	return item


func setup(on: Board) -> void:
	board = on
	name = "Extras"
	if asleep:
		if board.level in EARLY:
			_build()
		refresh(board.state, 0.0)
		return
	if TRAPS.has(board.level):
		board.pin(TRAPS[board.level]).silver = true
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Board.EXTRA_LAYOUT_PATH)).levels
	var tuples: Dictionary = layout.get(str(board.level), {})
	for id: String in tuples:
		board.add_pin(id, tuples[id], RING).silver = true
	_build()
	refresh(board.state, 0.0)


## Rings that cannot be used now fold away, new ones come forward.
func refresh(s: Dictionary, seconds := 0.35) -> void:
	if s.status != "playing":
		return
	for item in board.pins:
		var usable: bool = Rules.available(s, item.pin_id) and not (asleep and TRAPS.get(board.level, "") == item.pin_id)
		if not item.pulled and item.pin_id not in s.open and item.active != usable:
			item.set_active(usable, seconds)


## True when this script plays the pull instead of the board.
func owns(_previous: Dictionary, _next: Dictionary, pin_id: String) -> bool:
	return pin_id in Rules.EXTRA.get(board.level, [])


## Show a pull that this script owns. Await everything that belongs to it.
func play(_previous: Dictionary, _next: Dictionary, pin_id: String) -> void:
	board.pin(pin_id).pull(300.0, 0.24)
	await board.wait(0.6)


## Ride along with an original motion. The board waits for its own motion only.
func follow(_previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	pass


## Node paths, from the board, that a pin holds, for the preview.
func loads(_pin_id: String) -> Array:
	return []


## Add the props and the relic. The board's own nodes are ready.
func _build() -> void:
	pass


## --- Pieces for the boards -----------------------------------------------------

## A new layer of the board right behind one of its own nodes.
func _layer(before: String) -> Node2D:
	var layer := Node2D.new()
	layer.name = "Extra" + before.replace("/", "")
	var node := board.get_node(before)
	node.get_parent().add_child(layer)
	node.get_parent().move_child(layer, node.get_index())
	return layer


## A painted piece. pivot is the point of the picture that sits at the position.
func _pic(parent: Node, art: String, at: Vector2, size := 1.0, pivot := Vector2.INF, tone := 0.88) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = load("res://art/extras/%s.png" % art if not art.begins_with("res:") else art)
	item.position = at
	item.scale = Vector2.ONE * size
	item.modulate = Color(tone, tone, tone)
	if pivot != Vector2.INF:
		item.centered = false
		item.offset = -pivot
	item.material = _smooth()
	parent.add_child(item)
	return item


static func _smooth() -> ShaderMaterial:
	if _polish == null:
		_polish = ShaderMaterial.new()
		_polish.shader = preload("res://shaders/smooth_art.gdshader")
	return _polish


func _cord(parent: Node, from: Vector2, to: Vector2, chain := false, wide := 1.0) -> Cord:
	var item := Cord.new(chain, wide)
	parent.add_child(item)
	item.ends(from, to)
	return item


## The amber on a bracket at the wall, or hanging free.
func _amber(parent: Node, at: Vector2, on_claw := true, size := 0.8) -> Relic:
	if on_claw:
		_pic(parent, "claw", at + Vector2(0, 21.0 * size), size * 0.9, Vector2(28, 14))
	var stone := Relic.new(size)
	stone.position = at
	parent.add_child(stone)
	if relic == null:
		relic = stone
	return stone


## Pull a new ring out of the board while everybody looks up.
func _unpin(pin_id: String, distance := 300.0) -> void:
	board.pin(pin_id).pull(distance, 0.24)
	for who in board.find_children("*", "Miner", true, false):
		board.cue([[0.05, (who as Miner).jolt.bind(0.3)]])


## Drop with a bounce.
func _fall(what: Node2D, to: Vector2, seconds := 0.36, bounce := 5.0) -> void:
	var tween := board.create_tween()
	tween.tween_property(what, "position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(what, "position:y", to.y - bounce, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(what, "position:y", to.y, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Throw along an arc inside one parent. height is the peak above the start.
func _toss(what: Node2D, to: Vector2, seconds := 0.4, height := 40.0, turn := 0.0) -> void:
	var from := what.position
	var angle := what.rotation
	board.create_tween().tween_method(func(t: float) -> void:
		what.position = from.lerp(to, t) - Vector2(0.0, CaveBoard._arc(t, height, to.y - from.y))
		what.rotation = angle + turn * t, 0.0, 1.0, seconds)


## Pick something up in passing. It stays in the hand of whoever walks by.
func _take(stone: Node2D, who: Miner, seconds := 0.26) -> void:
	var from := stone.global_position
	var tween := board.create_tween()
	tween.tween_method(func(t: float) -> void:
		stone.global_position = from.lerp(who.to_global(Vector2(30, -150)), t) - Vector2(0.0, sin(t * PI) * 26.0), 0.0, 1.0, seconds)
	await tween.finished
	stone.reparent(who)
	_glad(who.position + Vector2(20, -70))


## Swing around the pivot and settle.
func _sway(what: Node2D, angle: float, seconds := 1.2) -> void:
	var rest := what.rotation
	board.create_tween().tween_property(what, "rotation", rest + angle, 0.12).set_trans(Tween.TRANS_SINE)
	board.create_tween().tween_property(what, "rotation", rest, seconds).set_delay(0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A small sparkle where something was caught.
func _glad(at: Vector2) -> void:
	Fx.sparks(board.get_node("Front"), at, Vector2(8, 6), 9, 0.06, 0.45)


## Wait until something on the board becomes true, but never forever.
func _until(ready: Callable, longest := 6.0) -> void:
	var left := longest
	while left > 0.0 and not ready.call():
		await board.wait(0.03)
		left -= 0.03
