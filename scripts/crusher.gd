class_name Crusher
extends Node2D
## A spiked plate that hangs over somebody on two chains. The wheel above it lets
## it down, unless the stone falls on the wheel first. Used by boards 119 and 120.

const REST := -128.0

@onready var _chains: Array[Sprite2D] = [%RigLeft, %RigRight]
@onready var _wheel: Sprite2D = %RigWheel
@onready var _plate: Sprite2D = %Plate
@onready var _gear: Sprite2D = %Gear
@onready var _stone: Sprite2D = %Stone

var jammed := false
var _down := 0.0
var _time := 0.0
var _shudder := 0.0


func _process(delta: float) -> void:
	_time += delta
	_shudder = move_toward(_shudder, 0.0, delta * 9.0)
	var idle := 0.0 if jammed or _down > 1.0 else 0.9 * sin(_time * 2.3)
	var y := _down + idle + sin(_time * 71.0) * _shudder
	_plate.position.y = y
	for chain in _chains:
		chain.position.y = _wheel.position.y
		chain.region_rect = Rect2(0.0, -y / chain.scale.y, 19.0, (y - _wheel.position.y - 4.0) / chain.scale.y)
	_gear.rotation = y / 34.0
	_wheel.rotation = y / 24.0


## The stone drops between wheel and wall. The plate takes one breath and stays.
func jam(board: StageBoard) -> void:
	board._throw(_stone, Vector2(_stone.position.x, REST), 0.34, 0.0, 0.0, 0.14)
	board.glide(self, "_down", 13.0, 0.18, 0.30)
	await board.wait(0.48)
	jammed = true
	_shudder = 4.0
	board.knock(8.0)
	Fx.sparks(board._front, position + Vector2(54, -100), Vector2(12, 4), 20, 0.08, 0.8)
	Fx.dust(board._front, position + Vector2(56, -92), 6, 0.4)
	create_tween().tween_property(_stone, "rotation", 0.07, 0.07)


## Nothing holds the wheel. down is how far the plate travels.
func slam(board: StageBoard, down: float) -> void:
	board.glide(self, "_down", down, 0.34, 0.18, Tween.TRANS_QUAD, Tween.EASE_IN)
	await board.wait(0.52)
	_shudder = 3.0
	board.knock(12.0)
