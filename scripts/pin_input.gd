class_name PinInput
extends RefCounted
## Turns touches into pulls, separate from drawing and from the rules.
## A tap anywhere on a ring pulls it. A drag pulls once it has moved outward far
## enough. A drag that goes back in or strays sideways is cancelled. One finger
## at a time, and every gesture ends in at most one pull.

## Android's recommended minimum touch target, as a diameter in dp.
const MIN_TOUCH_DP := 48.0
const DRAG_PULL_DP := 13.0
const CANCEL_BACK_DP := 9.0
const CANCEL_SIDE_DP := 34.0

var _pin: Pin
var _from := Vector2.ZERO
var _finger := -1
var _cancelled := false


## Return the pin whose ring centre is nearest to a board-space point, or null.
## Overlapping targets resolve to the nearest centre. The hollow middle counts.
static func pin_at(pins: Array[Pin], point: Vector2, units_per_dp: float) -> Pin:
	var best: Pin = null
	var best_distance := INF
	for pin in pins:
		if pin.pulled:
			continue
		var reach := maxf(pin.ring_radius, MIN_TOUCH_DP * 0.5 * units_per_dp)
		var distance := pin.home().distance_to(point)
		if distance <= reach and distance < best_distance:
			best = pin
			best_distance = distance
	return best


## Finger down. Returns true when it landed on a ring.
func press(pins: Array[Pin], point: Vector2, units_per_dp: float, finger := 0) -> bool:
	if _finger != -1:
		return false
	var pin := pin_at(pins, point, units_per_dp)
	if pin == null:
		return false
	_pin = pin
	_from = point
	_finger = finger
	_cancelled = false
	_pin.hold(true)
	return true


## Finger moved. Returns the pin when the drag has just pulled it loose.
func drag(point: Vector2, units_per_dp: float, finger := 0) -> Pin:
	if finger != _finger or _pin == null or _cancelled:
		return null
	var moved := point - _from
	var outward := moved.dot(_pin.pull_direction())
	var sideways := absf(moved.dot(_pin.pull_direction().orthogonal()))
	if outward < -CANCEL_BACK_DP * units_per_dp or sideways > CANCEL_SIDE_DP * units_per_dp:
		_cancelled = true
		_pin.hold(false)
		return null
	if outward >= DRAG_PULL_DP * units_per_dp:
		var pin := _pin
		_pin = null
		_cancelled = true
		return pin
	_pin.follow(outward)
	return null


## Finger up. Returns the pin when the gesture was a tap on its ring.
func release(finger := 0) -> Pin:
	if finger != _finger:
		return null
	var pin := _pin if not _cancelled else null
	if _pin != null:
		_pin.hold(false)
	_pin = null
	_finger = -1
	return pin


## Forget the current gesture, for a pause or a restart.
func cancel() -> void:
	if _pin != null and is_instance_valid(_pin):
		_pin.hold(false)
	_pin = null
	_finger = -1
	_cancelled = false
