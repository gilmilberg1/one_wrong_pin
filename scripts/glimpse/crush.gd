extends RefCounted
## The spiked plate of rooms 119 and 120. Nothing but the stone keeps it up, so any
## other pull also lets it down.


func tell(g: Glimpse, crusher: Crusher, pin_id: String, down: float) -> void:
	var from := crusher.position
	if pin_id == "stop":
		g.shifts([crusher._stone], Vector2(0, crusher.REST - crusher._stone.position.y))
		g.rim([crusher._wheel, crusher._gear])
		g.light(from + Vector2(-50, -66), from + Vector2(50, -66), 36.0)
		return
	g.shifts([crusher._plate], Vector2(0, down), [from + Vector2(0, 50), from + Vector2(0, down + 36.0)])
	g.bright([crusher._chains[0], crusher._chains[1], crusher._wheel, crusher._gear], [from + Vector2(-56, -66), from + Vector2(56, -66)])
