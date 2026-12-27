class_name Board
extends Node2D
## A puzzle board built from separate layers in 941 x 1672 art units.
## The rules decide what a pull means. The board only shows the way from the
## old state to the new one. Levels extend this class and override _play.

signal pin_pulled(pin_id: String)
## The motion of a pull is over and the next pull is welcome.
signal settled
signal won(pulls: int)
signal lost(reason: String)
## A visible moment of the show, for sound, touch, tests and whoever films it:
## grip, notch, release, impact, punchline, over. It never changes the puzzle.
signal moment(name: String)

const Rules := preload("res://logic/expedition_rules.gd")
const LAYOUT_PATH := "res://logic/pins.json"
## Rings of the expeditions, in the same form. The older file keeps its 112.
const EXTRA_LAYOUT_PATH := "res://logic/expedition_pins.json"
const SLOT_RISE := 54.0

@export var level := 13
## Painted pin type per ID. Everything not listed uses the long rod.
@export var gate_pins: PackedStringArray = ["gate"]
## Painted size per pin ID. Shorter pins use smaller handles, as in the concept.
@export var pin_scales := {"water": 1.0, "lava": 0.9, "gate": 0.70}
## Board height of the stone edge a gate pin slides behind when it is lifted.
@export var gate_slot_y := 862.0
## Where the golden words of a win appear.
@export var award_at := Vector2(470.0, 452.0)

var pins: Array[Pin] = []
var state := {}
## Who arrives with the miner, none or riding. Set it before the board is added.
var passenger := "none"
## A room that was never won shows only the pins of its rescue. The ones for the
## amber and the secrets come forward after the first win. Set it before the board
## is added.
var plain := false
## Decides and stores a pull: takes the state and a pin ID, returns the next state,
## or the same one when nothing may happen. Without it the rules alone decide.
var judge := Callable()
## The new control of this room, its relic and the ways it opens.
var extras: Extras
## True while a pull is playing. Further pulls wait until the motion settles.
var busy := false
var pulls := 0
## Offset of a short knock. Main adds it to the board position.
var sway := Vector2.ZERO
## Chooses how a loss is shown: takes the reason, returns original, quick or encore.
var presenter := Callable()
var variant := "quick"
## Speed of time on this board, 1 as always. Main applies it.
var pace := 1.0
## The player has seen enough of this loss. Main runs it to its end at once.
var skipped := false
## Camera for a scene: how close it is, and the board point it looks at. Main moves
## the whole picture behind the header with it. At 1 the board stands as always.
var zoom := 1.0
var focus := Vector2(470.0, 836.0)

## A painted cave of its own instead of the common one, and how much daylight falls
## into it: 0 while there is a puzzle in front of it, 1 when nothing is.
var cave: Texture2D
var daylight := 0.0

var _clock := 0.0
var _shake := 0.0
var _tension := Tension.new()
## What the held pin will set in motion. Boards without a teller show the tension.
var sight := Glimpse.new()
var _slot: Control
## A gate drawn a little by the finger stays in front of the stone. Only once it
## is pulled does it slide behind it.
var _slot_rise := 0.0:
	set(value):
		_slot_rise = value
		_slot.position = Vector2(0.0, gate_slot_y - value)
		_slot.size = Vector2(941.0, 1672.0 - gate_slot_y + value)
		(_slot.get_child(0) as Node2D).position = -_slot.position

@onready var _pin_layer: Node2D = %Pins


func _ready() -> void:
	state = Rules.initial(level, passenger)
	var slot := Control.new()
	slot.name = "GateSlot"
	slot.layout_direction = Control.LAYOUT_DIRECTION_LTR
	slot.clip_contents = true
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin_layer.add_child(slot)
	var gates := Node2D.new()
	slot.add_child(gates)
	_slot = slot
	_slot_rise = SLOT_RISE
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	var tuples: Dictionary = layout.levels[str(level)]
	for id: String in tuples:
		var is_gate := id in gate_pins
		add_pin(id, tuples[id], float(pin_scales.get(id, 1.0)), gates if is_gate else _pin_layer, "gate" if is_gate else "rod")
	extras = Extras.of(level, plain, passenger)
	add_child(extras)
	extras.setup(self)
	add_child(_tension)
	_tension.setup(self)
	add_child(sight)
	sight.setup(self)


func _process(delta: float) -> void:
	# One clock feeds every shader, so a paused board is completely still.
	_clock += delta
	RenderingServer.global_shader_parameter_set("board_time", _clock)
	_shake = move_toward(_shake, 0.0, delta * 9.0)
	sway = Vector2(sin(_clock * 71.0), cos(_clock * 59.0)) * _shake


## Pull a pin by ID. Returns false when the pull is not allowed right now.
func pull(pin_id: String) -> bool:
	if busy or state.status != "playing":
		return false
	var next: Dictionary = judge.call(state, pin_id) if judge.is_valid() else Rules.apply_pin(state, pin_id)
	if next == state:
		return false
	var previous := state
	state = next
	busy = true
	_tension.drop()
	sight.drop()
	create_tween().tween_property(self, "_slot_rise", 0.0, 0.07)
	pulls += 1
	pin_pulled.emit(pin_id)
	moment.emit("release")
	if state.status == "lost" and presenter.is_valid():
		variant = presenter.call(state.reason)
	extras.refresh(next)
	if extras.owns(previous, next, pin_id):
		await extras.play(previous, next, pin_id)
	else:
		extras.follow(previous, next, pin_id)
		await _play(previous, next, pin_id)
	busy = false
	_slot_rise = SLOT_RISE
	pace = 1.0
	moment.emit("over")
	settled.emit()
	if state.status == "won":
		won.emit(pulls)
	elif state.status == "lost":
		lost.emit(state.reason)
	return true


## Pulse the ring that the best plan starts with. False when no rescue is left.
func hint() -> bool:
	if busy or state.status != "playing":
		return false
	var path: Array = plan().path
	if path.is_empty():
		return false
	pin(path[0]).pulse_hint()
	return true


## The best that can still be reached here, as ExpeditionRules.plan gives it.
func plan(secrets := false) -> Dictionary:
	return Rules.plan(state, secrets, Rules.pins(level).filter(func(id: String) -> bool: return pin(id) == null))


## Build a ring at a [ring_x, ring_y, tip_x, tip_y] tuple and put it into play.
func add_pin(id: String, tuple: Array, size: float, layer: Node = _pin_layer, kit := "rod") -> Pin:
	# Standing rods have the slim collar. The wide one above a short shaft would
	# look like a cross with a ring.
	if absf(float(tuple[3]) - float(tuple[1])) > absf(float(tuple[2]) - float(tuple[0])):
		kit = "gate"
	var item := Pin.new()
	item.setup(id, tuple, kit, size)
	layer.add_child(item)
	pins.append(item)
	return item


## Show what a half-pulled pin holds, 0 at rest and 1 at the notch. Nothing here
## touches the puzzle, and the look depends on the kind of load alone.
func preview(held: Pin, amount: float) -> void:
	if not busy:
		_tension.show_load(held, amount)
		sight.show_pin(held)


## Things on this board that a new control holds, for the preview.
func extra_loads(pin_id: String) -> Array:
	return extras.loads(pin_id)


## The ring was let go without a pull. Everything returns to rest.
func relax() -> void:
	_tension.relax()
	sight.relax()


func pin(pin_id: String) -> Pin:
	for item in pins:
		if item.pin_id == pin_id:
			return item
	return null


## Give the board a short knock, in art units.
func knock(strength: float) -> void:
	if level != 13 and strength >= 2.0:
		Sound.some("thud_far", clampf(strength - 9.0, -9.0, 0.0), 1.25 - strength * 0.03)
	if not Fx.calm:
		_shake = maxf(_shake, strength)


## Draw everything this board can ever show, once, behind the closing shade.
## A phone compiles an effect when it is first drawn, which freezes the picture.
func warm_up() -> void:
	for node: Node in find_children("*", "CanvasItem", true, false):
		(node as CanvasItem).show()
	Fx.warm_up(self, Vector2(470, 700))


## The loss he has just learned from, see Show.lesson. Set before greet.
var lesson := ""


## The board is in view and may be played. Rooms with a character say hello here,
## and nothing of it may ever delay or steer the first pull.
func greet() -> void:
	pass


## Slow motion: time runs at a share of its speed for so many real seconds.
func slow(share: float, seconds: float) -> void:
	if Fx.calm:
		return
	pace = share
	var tween := create_tween()
	tween.tween_interval(seconds * share)
	tween.tween_callback(func() -> void: pace = 1.0)


## Run through the rest of a loss that is already decided. Nothing else changes.
func skip() -> bool:
	if not busy or state.status != "lost" or skipped:
		return false
	skipped = true
	return true


## Show the way from one state to the next. Levels override this coroutine.
func _play(_previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	await wait(0.2)


## Give the board to a scene of its own.
func stage(scene: Disaster) -> void:
	scene.name = "Disaster"
	add_child(scene)
	await scene.run(self)


## Wait on the board's own time. It stops with a pause and ends with the board,
## so a restart can never be followed by something from the previous try.
func wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


## Run callables at fixed times: [[seconds, callable], ...]
func cue(list: Array) -> void:
	var tween := create_tween().set_parallel()
	for entry: Array in list:
		tween.tween_callback(entry[1]).set_delay(entry[0])


## Animate a shader value or a property from where it is now.
func glide(target: Object, property: String, to: Variant, seconds: float, delay := 0.0, curve := Tween.TRANS_SINE, easing := Tween.EASE_IN_OUT) -> void:
	create_tween().tween_property(target, property, to, seconds).set_delay(delay).set_trans(curve).set_ease(easing)
