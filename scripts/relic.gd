class_name Relic
extends Node2D
## The amber of a room: a warm stone that waits in a holder, travels when a catcher
## has it, and goes dark where it lies once its chance is over.

const STONE := preload("res://art/expedition/relic.png")
const SOFT := preload("res://art/shared/glow_soft.png")

## 1 glows and invites, 0 lies in the dark.
var warmth := 1.0

var _time := 0.0
var _stone := Ui.picture(STONE)
var _glow := Ui.picture(SOFT)


func _init(size := 0.8) -> void:
	_glow.material = Fx._add()
	_glow.scale = Vector2.ONE * 0.62
	add_child(_glow)
	add_child(_stone)
	scale = Vector2.ONE * size


func _process(delta: float) -> void:
	_time += delta
	_glow.modulate = Color(0.55, 0.30, 0.07) * warmth * (0.78 + 0.22 * sin(_time * 2.3))
	_stone.modulate = Color(0.30, 0.33, 0.40).lerp(Color.WHITE, warmth)


## Too late for this one. It stays where it is and shows it.
func dim(seconds := 0.6) -> void:
	create_tween().tween_property(self, "warmth", 0.0, seconds)


## Go to another parent without a jump, keeping its size on the board.
func ride(parent: Node) -> void:
	reparent(parent)
