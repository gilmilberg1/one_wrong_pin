class_name Extras
extends Node2D
## What the expeditions add to a board without touching its own script: the new
## ring, the things it moves, the relic and its way, and the routes on which an
## original pin does something else. One script per board in scripts/extras/.
##
## A board script keeps every original motion. An extras script may ride along with
## one through follow(), or take a whole pull over through owns() and play().

const Rules := preload("res://logic/expedition_rules.gd")
const SCRIPTS := "res://scripts/extras/board_%d.gd"
const RING := 0.62

var board: Board
var relic: Relic


## The extras of a board. Boards without any get an empty set.
static func of(level: int) -> Extras:
	var path := SCRIPTS % level
	return (load(path) as GDScript).new() if ResourceLoader.exists(path) else Extras.new()


func setup(on: Board) -> void:
	board = on
	name = "Extras"
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Board.EXTRA_LAYOUT_PATH)).levels
	var tuples: Dictionary = layout.get(str(board.level), {})
	for id: String in tuples:
		board.add_pin(id, tuples[id], RING)
	_build()
	refresh(board.state, 0.0)


## Rings that cannot be used now fold away, new ones come forward.
func refresh(s: Dictionary, seconds := 0.35) -> void:
	if s.status != "playing":
		return
	for item in board.pins:
		var usable: bool = Rules.available(s, item.pin_id)
		if not item.pulled and item.pin_id not in s.open and item.active != usable:
			item.set_active(usable, seconds)


## True when this script plays the pull instead of the board.
func owns(_previous: Dictionary, _next: Dictionary, pin_id: String) -> bool:
	return pin_id in Rules.EXTRA.get(board.level, [])


## Show a pull that this script owns. Await everything that belongs to it.
func play(_previous: Dictionary, _next: Dictionary, pin_id: String) -> void:
	board.pin(pin_id).pull(300.0, 0.24)
	await board.wait(0.6)


## Ride along with an original motion. The board waits for its own motion only.
func follow(_previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	pass


## Node paths, from the board, that a pin holds, for the preview.
func loads(_pin_id: String) -> Array:
	return []


## Add the props and the relic. The board's own nodes are ready.
func _build() -> void:
	pass
