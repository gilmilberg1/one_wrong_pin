class_name Spring
extends RefCounted
## One damped spring that stays calm on any phone. A single step per frame runs
## away once a frame takes longer than about 70 ms, and whatever hangs on the
## spring leaves the picture for good. So a long frame is cut into short steps.

const STEP := 0.02


## Move a spring with x as its place and y as its speed. push is an outside
## force, rest is where it wants to be.
static func step(state: Vector2, stiff: float, damp: float, delta: float, push := 0.0, rest := 0.0) -> Vector2:
	var count := maxi(1, ceili(minf(delta, 0.5) / STEP))
	var dt := minf(delta, 0.5) / count
	for i in count:
		state.y += ((rest - state.x) * stiff - state.y * damp + push) * dt
		state.x += state.y * dt
	return state
