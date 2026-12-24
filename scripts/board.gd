class_name Board
extends Node2D
## A puzzle board built from separate layers in 941 x 1672 art units.
## Loads its pins from logic/pins.json, the same source the rules tests use.

const LAYOUT_PATH := "res://logic/pins.json"

@export var level := 13
## Painted pin type per ID. Everything not listed uses the long rod.
@export var gate_pins: PackedStringArray = ["gate"]
## Painted size per pin ID. Shorter pins use smaller handles, as in the concept.
@export var pin_scales := {"water": 1.0, "lava": 0.9, "gate": 0.70}

var pins: Array[Pin] = []

@onready var _pin_layer: Node2D = %Pins


func _ready() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	var tuples: Dictionary = layout.levels[str(level)]
	for id: String in tuples:
		var pin := Pin.new()
		var is_gate := id in gate_pins
		pin.setup(id, tuples[id], "gate" if is_gate else "rod", float(pin_scales.get(id, 1.0)))
		_pin_layer.add_child(pin)
		pins.append(pin)
