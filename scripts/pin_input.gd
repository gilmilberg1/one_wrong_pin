class_name PinInput
extends RefCounted
## Hit testing for ring handles, separate from drawing and from the rules.

## Android's recommended minimum touch target, as a diameter in dp.
const MIN_TOUCH_DP := 48.0


## Return the pin whose ring centre is nearest to a board-space point, or null.
## Overlapping targets resolve to the nearest centre. The hollow middle counts.
static func pin_at(pins: Array[Pin], point: Vector2, units_per_dp: float) -> Pin:
	var best: Pin = null
	var best_distance := INF
	for pin in pins:
		var reach := maxf(pin.ring_radius, MIN_TOUCH_DP * 0.5 * units_per_dp)
		var distance := pin.position.distance_to(point)
		if distance <= reach and distance < best_distance:
			best = pin
			best_distance = distance
	return best
