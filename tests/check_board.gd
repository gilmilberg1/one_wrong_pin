extends SceneTree
## Scene checks for the opening of every playable board.
## godot --headless --path . --script tests/check_board.gd

const Rules = preload("res://logic/rescue_rules.gd")
## Board units per dp on a 360 dp wide phone, the narrowest supported size.
const UNITS_PER_DP := 941.0 / 360.0
## Layers that have to be separate, per board.
const LAYERS := {
	102: ["Scenery/BackWall", "Fluids/Water", "Fluids/Lava", "Flow/WaterDrop", "Flow/Bridge"],
	13: ["Scenery/ChamberWall", "Fluids/Water", "Fluids/Lava", "Trench/Floor", "Actors/Den/Crocodile", "Flow/LavaDrop", "Flow/Bridge", "Flow/WaterDrop", "Flow/Plug"],
	15: ["Scenery/Hall", "Scenery/Doorway", "Drop/Inside/Giant", "Drop/Inside/Bridge", "Drop/Inside/Boulder1", "Drop/Inside/Boulder2", "Drop/Inside/Boulder3"],
	17: ["Fluids/Water", "Fluids/Lava", "Flow/Crust", "Flow/WaterDrop", "Flood/LavaDrop", "Masonry/StripLeft", "Masonry/StripRight", "Heroes/Explorer"],
	106: ["Track/Rail", "Track/Cart/Body", "Track/Cart/WheelFront", "Drop/Inside/Beam/Planks", "Masonry/Catch", "Masonry/Chain"],
	108: ["Drop/Inside/Raft/Strap", "Light/Tank", "Masonry/Chain", "Masonry/Anchor", "Masonry/ShutterLeft", "Lock/Pool", "Tunnel/Outflow"],
	109: ["Scenery/Den/DenWall", "Scenery/Den/Door", "Scenery/Den/Catch/Fish", "Scenery/Bell", "Drop/Inside/Beast/Crocodile", "Drop/Inside/Beast/Tail"],
	14: ["Machine/Press/Plate", "Machine/Rod", "Machine/GearTop", "Machine/GearMiddle", "Machine/GearLow", "Machine/Stone", "Doorway/Door", "Treasure/ChestShut", "Treasure/Key"],
	110: ["Pipes/Water", "Pipes/Pipe", "Pipes/Stream", "Pipes/Shield", "Channel/Lava", "Channel/Crust", "Track/Deck", "Track/Tongue", "Track/Plank/Boards", "Cart/Pads", "Giant", "Rock"],
	111: ["Lift/LeafLeft", "Lift/LeafRight", "Lift/Collar", "Shaft/Weight", "Treasure/ChestShut", "Treasure/Key"],
	112: ["Scenery/Dial", "Machine/Scale/Beam", "Machine/Scale/Needle", "Machine/PanLeft", "Machine/PanRight", "Machine/Pawl", "Machine/Flap", "Machine/Sand", "Heroes/Explorer"],
	113: ["Clock/Drum/Tooth0", "Clock/Drum/Tooth1", "Clock/Drum/Tooth2", "Clock/Cord", "Clock/Barrels/BarrelFront", "Clock/Canopy", "Clock/Vent", "Treasure/Bed", "Treasure/ChestShut", "Clock/Key"],
	114: ["Pipes/Water", "Track/Rail", "Track/Hanger/Yoke", "Track/Hanger/Load/Bucket/Tub", "Track/Hanger/Load/Bucket/Fill", "Haul", "Treadle", "Channel/Lava", "Fall/Pour"],
	115: ["Lair/PenWall", "Lair/Door", "Scenery/Bell", "Catch/Fish", "Road/Beast/Crocodile", "Bridge/Plank0", "Giant", "Cart/Pads", "Rock"],
}

const WALLS := {14: "Scenery/Hall", 106: "Scenery/Hall", 108: "Scenery/Hall", 109: "Scenery/Hall", 110: "Scenery/Hall", 111: "Scenery/Hall", 112: "Scenery/Hall", 113: "Scenery/Hall", 114: "Scenery/Hall", 115: "Scenery/Hall"}

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	Progress.path = "user://test_board.cfg"
	for position in range(1, Campaign.last_playable() + 1):
		await _board(Campaign.board_at(position), position)
		await _languages(Campaign.board_at(position))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	print("Boards checked = ", Campaign.last_playable(), " | Board failures = ", errors)
	quit(1 if errors else 0)


## Rings, touch targets and layers of one board.
func _board(id: int, position: int) -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	main.start_board = id
	root.add_child(main)
	for i in 12:
		await process_frame
	var board: Board = main.board
	check(board.level == id, "Scene of %d holds board %d" % [id, board.level])
	check(main.get_node("Hud/Header/Title").text == "LEVEL %d" % position, "Wrong number on board %d" % id)
	check(board.pins.size() == Rules.PINS[id].size(), "Pin count of %d differs from the rules" % id)
	for pin in board.pins:
		check(pin.pin_id in Rules.PINS[id], "Unknown pin " + pin.pin_id)
		check(PinInput.pin_at(board.pins, pin.home(), UNITS_PER_DP) == pin, "Hollow centre misses " + pin.pin_id)
		var edge := pin.home() + Vector2(0, pin.ring_radius - 1.0)
		check(PinInput.pin_at(board.pins, edge, UNITS_PER_DP) == pin, "Ring edge misses " + pin.pin_id)
		var reach := PinInput.MIN_TOUCH_DP * 0.5 * UNITS_PER_DP
		check(pin.home().x >= reach * 0.8 and pin.home().x <= 941.0 - reach * 0.8, "%s hangs over the screen edge" % pin.pin_id)
		for other in board.pins:
			if other != pin:
				var gap := pin.home().distance_to(other.home()) / UNITS_PER_DP
				check(gap >= PinInput.MIN_TOUCH_DP, "%d: %s and %s are %.1f dp apart" % [id, pin.pin_id, other.pin_id, gap])
	for path: String in LAYERS.get(id, []) + [WALLS.get(id, "Masonry/Walls"), "Treasure/Chest", "Heroes/Miner"]:
		check(board.has_node(path), "Board %d misses layer %s" % [id, path])
	main.queue_free()
	await process_frame


## A phone in a right-to-left language must show the very same picture. Godot
## mirrors Control nodes there, which once hid the gate, the crocodile and all text.
func _languages(id: int) -> void:
	var places := {}
	for locale: String in ["en", "he", "ar"]:
		TranslationServer.set_locale(locale)
		var main: Main = load("res://scenes/main.tscn").instantiate()
		main.start_board = id
		root.add_child(main)
		for i in 10:
			await process_frame
		var controls := main.find_children("*", "Control", true, false)
		check(controls.size() >= 8, "The controls were not found")
		for item: Control in controls:
			var key := str(main.get_path_to(item)).get_slice("@", 0) + item.name
			var place := item.get_global_transform() * Rect2(Vector2.ZERO, item.size)
			check(not item.is_layout_rtl(), "%s mirrors in %s" % [item.name, locale])
			if locale == "en":
				places[key] = place
			else:
				check(places.get(key, Rect2()).is_equal_approx(place), "%s moves in %s" % [item.name, locale])
		main.queue_free()
		await process_frame
	TranslationServer.set_locale("en")
