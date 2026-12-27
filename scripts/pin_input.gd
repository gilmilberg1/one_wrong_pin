class_name PinInput
extends RefCounted
## Turns touches into pulls, separate from drawing and from the rules.
##
## Nothing is ever pulled before the finger leaves the glass. A short tap pulls
## on release. A long press only looks: the board shows what this pin would move,
## and letting go pulls nothing. A drag first shows its tension, arms at a notch,
## can still be pushed back in, and pulls only when it is let go while armed. One
## finger at a time, and every gesture ends in at most one pull. All distances are
## in dp, so they feel alike on every phone.

## Android's recommended minimum touch target, as a diameter in dp.
const MIN_TOUCH_DP := 48.0
## A gesture that never leaves this circle is a tap.
const TAP_DP := 6.0
const TAP_SECONDS := 0.22
## Outward travel that meets the notch, and how far back it lets go again.
const ARM_DP := 24.0
const DISARM_DP := 18.0
const CANCEL_BACK_DP := 9.0
const CANCEL_SIDE_DP := 34.0
## A finger that rests on a ring rolls and trembles. While it looks it may wander
## this far before the picture goes, and it has to mean it to pull.
const LOOK_SLACK_DP := 48.0
const LOOK_ARM_DP := 36.0
## Longest share of one slow frame that counts as holding still. The engine
## gives no time stamps, so a quick tap across two long frames stays a tap.
const FRAME_SHARE := 0.05
const HAIR := 0.02

enum Phase { IDLE, PRESSED, PULLING, ARMED, CANCELLED }

var phase := Phase.IDLE
## The ring under the finger while a gesture is alive, or null.
var pin: Pin
## Outward travel in dp.
var outward := 0.0

var _from := Vector2.ZERO
var _finger := -1
var _held := 0.0
var _tap := false
## True once the finger has rested longer than a tap without a drag.
var _look := false


## Return the pin whose ring centre is nearest to a board-space point, or null.
## Overlapping targets resolve to the nearest centre. The hollow middle counts.
static func pin_at(pins: Array[Pin], point: Vector2, units_per_dp: float) -> Pin:
	var best: Pin = null
	var best_distance := INF
	for item in pins:
		if item.pulled or not item.active:
			continue
		var reach := maxf(item.ring_radius, MIN_TOUCH_DP * 0.5 * units_per_dp)
		var distance := item.home().distance_to(point)
		if distance <= reach and distance < best_distance:
			best = item
			best_distance = distance
	return best


## True while a finger owns a ring, also after its gesture was cancelled.
func is_active() -> bool:
	return _finger != -1


## Seconds that the finger has only looked, 0 while it taps or drags.
func looking() -> float:
	return _held if _look and _finger != -1 and phase != Phase.CANCELLED else 0.0


## How far the load should react, 0 at rest and 1 at the notch.
func tension() -> float:
	return clampf(outward / ARM_DP, 0.0, 1.0) if phase == Phase.PULLING or phase == Phase.ARMED else 0.0


## Finger down. Returns true when it landed on a ring.
func press(pins: Array[Pin], point: Vector2, units_per_dp: float, finger := 0) -> bool:
	if _finger != -1:
		return false
	var hit := pin_at(pins, point, units_per_dp)
	if hit == null:
		return false
	pin = hit
	outward = 0.0
	phase = Phase.PRESSED
	_from = point
	_finger = finger
	_held = 0.0
	_tap = true
	_look = false
	pin.hold(true)
	return true


## Time passes while the finger is down.
func tick(delta: float) -> void:
	if _finger == -1:
		return
	_held += minf(delta, FRAME_SHARE)
	if _held > TAP_SECONDS:
		# A first tremble is no drag yet.
		if _tap or phase == Phase.PULLING and outward < ARM_DP * 0.5:
			_look = true
		_tap = false


## Finger moved. Only ever changes the preview.
func drag(point: Vector2, units_per_dp: float, finger := 0) -> void:
	if finger != _finger or pin == null or phase == Phase.CANCELLED:
		return
	var moved := (point - _from) / units_per_dp
	outward = moved.dot(pin.pull_direction())
	var sideways := absf(moved.dot(pin.pull_direction().orthogonal()))
	var arm := LOOK_ARM_DP if _look else ARM_DP
	if outward < -(LOOK_SLACK_DP if _look else CANCEL_BACK_DP) - HAIR or sideways > (LOOK_SLACK_DP if _look else CANCEL_SIDE_DP) + HAIR:
		_let_go()
		phase = Phase.CANCELLED
		return
	if moved.length() >= TAP_DP - HAIR:
		_tap = false
	if phase == Phase.PRESSED and outward >= TAP_DP - HAIR:
		phase = Phase.PULLING
	if phase == Phase.PULLING and outward >= arm - HAIR:
		phase = Phase.ARMED
	elif phase == Phase.ARMED and outward < arm - ARM_DP + DISARM_DP - HAIR:
		phase = Phase.PULLING
	pin.follow(outward * units_per_dp, arm * units_per_dp, phase == Phase.ARMED)


## Finger up at a point. Returns the pin when this gesture pulls it.
func release(point: Vector2, units_per_dp: float, finger := 0) -> Pin:
	if finger != _finger:
		return null
	drag(point, units_per_dp, finger)
	var done: Pin = null
	if phase == Phase.ARMED:
		done = pin
	elif phase != Phase.CANCELLED and _tap:
		done = pin
	if done == null:
		_let_go()
	_finish()
	return done


## Forget the finger: pause, a new board, a call.
func cancel() -> void:
	_let_go()
	_finish()


func _let_go() -> void:
	if pin != null and is_instance_valid(pin):
		pin.hold(false)
	pin = null
	outward = 0.0


func _finish() -> void:
	pin = null
	outward = 0.0
	_finger = -1
	_tap = false
	_look = false
	phase = Phase.IDLE
