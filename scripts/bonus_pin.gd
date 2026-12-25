class_name BonusPin
extends Pin
## The slim pin of the bonus paintings. Its rod repeats at any length. A pin that
## another one blocks can be drawn only up to that one.

const ART := preload("res://art/bonus/pin.png")
## Half a unit of the paintings per texture pixel.
const SCALE := 0.6223545
const PAINTED := {
	"texture": ART, "flip": true, "ring": Vector2(60.0, 60.0), "ring_radius": 50.0,
	"head": Vector2(-44.0, 160.0), "rod": Vector2(170.0, 520.0), "foot": Vector2(578.0, 626.0),
}
## Texture column where the rod ends inside its foot.
const TIP := 611.0

## How far the ring can go before it meets another pin.
var room := INF
var shadow := Shadow.new()


func place(id: String, tuple: Array) -> void:
	setup(id, tuple, "gate", SCALE)
	_kit = PAINTED
	ring_radius = PAINTED.ring_radius * SCALE
	_clip.setup(_kit, SCALE, _length)
	shadow.pin = self
	queue_redraw()


func span() -> float:
	return _length


func follow(outward: float, notch: float, armed: bool) -> void:
	super(outward, notch, armed)
	_slide = minf(_slide, room)


## Slide to the pin in the way and jump back. strike is called as they touch.
func knock(strike: Callable) -> void:
	if _rest != null:
		_rest.kill()
	_held = false
	_armed = false
	_rest = create_tween()
	_rest.tween_property(self, "_slide", minf(room, 72.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_rest.tween_callback(strike)
	_rest.tween_property(self, "_slide", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The pin that was hit rings for a moment.
func shudder() -> void:
	_glint = 1.0
	var at := (tip() - home()).angle()
	var tween := create_tween()
	for turn: float in [0.030, -0.022, 0.012, 0.0]:
		tween.tween_property(self, "rotation", at + turn, 0.055)


func tip() -> Vector2:
	return _home - _out * _length


func _process(delta: float) -> void:
	super(delta)
	shadow.transform = Transform2D(rotation, position + Vector2(8.0, 15.0))
	shadow.modulate.a = modulate.a
	shadow.visible = visible


func _draw() -> void:
	draw_on(self)


## The painted light lies on the upper side of the rod, whichever way it points.
func draw_on(canvas: CanvasItem) -> void:
	var down := 1.0 if cos(rotation) >= 0.0 else -1.0
	var ring: Vector2 = PAINTED.ring
	var size := Vector2(SCALE, SCALE * down)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, size)
	var stop := ring.x + _length / SCALE - (TIP - 560.0)
	_piece(canvas, 0.0, 160.0, 0.0)
	var x := 160.0
	while x < stop - 0.01:
		var w := minf(400.0, stop - x)
		_piece(canvas, 160.0, w, x)
		x += w
	_piece(canvas, 560.0, 80.0, stop)


func _piece(canvas: CanvasItem, from: float, wide: float, at: float) -> void:
	canvas.draw_texture_rect_region(ART, Rect2(Vector2(at, 0.0) - PAINTED.ring, Vector2(wide, 120.0)), Rect2(from, 0.0, wide, 120.0))


## The same pin once more, dark and soft, on the ground behind it.
class Shadow:
	extends Node2D

	var pin: BonusPin

	func _draw() -> void:
		pin.draw_on(self)
