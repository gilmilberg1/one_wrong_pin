class_name Lesson
extends Node2D
## Shows once, without a word, that a ring can be held to look: a golden hand comes
## to a ring, presses it and stays, a circle fills around it, and the room shows
## what this pin would move. Then the hand lets go and nothing has happened. Any
## touch ends it. It pulls nothing and changes nothing.

## Tests and films switch it off.
static var offered := true

const HAND := preload("res://art/glimpse/hand.png")
const TIP := Vector2(30.0, 18.0)
const AWAY := Vector2(74.0, 96.0)
const COME := 0.55
const HOLD := 2.3
const LEAVE := 0.45
const GOLD := Color(1.0, 0.80, 0.38)

var _board: Board
var _pin: Pin
var _time := 0.0
var _down := false


func _init(board: Board, pin: Pin) -> void:
	name = "Lesson"
	_board = board
	_pin = pin
	z_index = 4


func pin_id() -> String:
	return _pin.pin_id


func is_over() -> bool:
	return _time > COME + HOLD + LEAVE


## Let go at once, because somebody touches the glass or the board moves.
func stop() -> void:
	_lift()
	queue_free()


func _lift() -> void:
	if not _down:
		return
	_down = false
	if is_instance_valid(_pin):
		_pin.hold(false)
	_board.relax()


func _process(delta: float) -> void:
	_time += delta
	if _time > COME and _time < COME + HOLD:
		if not _down:
			_down = true
			_pin.hold(true)
			_board.preview(_pin, 0.0)
	else:
		_lift()
	queue_redraw()


func _draw() -> void:
	var at := _pin.home()
	var held := clampf((_time - COME) / HOLD, 0.0, 1.0)
	var near := smoothstep(0.0, COME, _time) * (1.0 - smoothstep(COME + HOLD, COME + HOLD + LEAVE, _time))
	if _down:
		var r := _pin.ring_radius * 1.55
		draw_arc(at, r, 0.0, TAU, 64, Color(0.05, 0.03, 0.01, 0.45), 13.0, true)
		draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * held, 64, GOLD, 8.0, true)
	# The hand is a little smaller while it presses.
	var size := 0.92 if _down else 1.0
	draw_set_transform(at + Vector2(10, 12) + AWAY * (1.0 - near), 0.0, Vector2.ONE * size)
	draw_texture(HAND, -TIP, Color(1, 1, 1, minf(near * 1.6, 1.0)))
