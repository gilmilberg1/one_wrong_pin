extends SceneTree
## Scene checks for the level 13 opening board.
## godot --headless --path . --script tests/check_board.gd

const Rules = preload("res://logic/rescue_rules.gd")
## Board units per dp on a 360 dp wide phone, the narrowest supported size.
const UNITS_PER_DP := 941.0 / 360.0

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var board: Board = main.board
	check(board.pins.size() == Rules.PINS[13].size(), "Pin count differs from the rules")
	for pin in board.pins:
		check(pin.pin_id in Rules.PINS[13], "Unknown pin " + pin.pin_id)
		check(PinInput.pin_at(board.pins, pin.home(), UNITS_PER_DP) == pin, "Hollow centre misses " + pin.pin_id)
		var edge := pin.home() + Vector2(0, pin.ring_radius - 1.0)
		check(PinInput.pin_at(board.pins, edge, UNITS_PER_DP) == pin, "Ring edge misses " + pin.pin_id)
		for other in board.pins:
			if other != pin:
				var gap := pin.home().distance_to(other.home()) / UNITS_PER_DP
				check(gap >= PinInput.MIN_TOUCH_DP, "%s and %s are %.1f dp apart" % [pin.pin_id, other.pin_id, gap])
	check(PinInput.pin_at(board.pins, Vector2(470, 1000), UNITS_PER_DP) == null, "Empty shaft picks a pin")
	for path in ["Scenery/ChamberWall", "Fluids/Water", "Fluids/Lava", "Trench/Floor", "Actors/Den/Crocodile", "Masonry/Walls", "Treasure/Chest", "Heroes/Miner", "Flow/LavaDrop", "Flow/Bridge", "Flow/WaterDrop", "Flow/Plug"]:
		check(board.has_node(path), "Missing layer " + path)
	main.queue_free()
	await _languages()
	print("Board failures = ", errors)
	quit(1 if errors else 0)


## A phone in a right-to-left language must show the very same picture. Godot
## mirrors Control nodes there, which once hid the gate, the crocodile and all text.
func _languages() -> void:
	var places := {}
	for locale: String in ["en", "he", "ar"]:
		TranslationServer.set_locale(locale)
		var main: Main = load("res://scenes/main.tscn").instantiate()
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
