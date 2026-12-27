extends SceneTree
## Scene checks for the opening of every playable board.
## godot --headless --path . --script tests/check_board.gd

const Rules = preload("res://logic/expedition_rules.gd")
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
	16: ["Shaft/Lift", "Shaft/Slab", "Pipes/WaterTank", "Pipes/LavaTank", "Pipes/WaterFall", "Pipes/LavaFall", "Pipes/WaterBowl", "Pipes/LavaBowl", "Over/PipeLeft", "Over/PipeRight"],
	117: ["Scenery/Tank", "Flow/Channel", "Drop/DropInside/Raft", "Cable/RopeLeft", "Cable/RopeRight", "Cable/BagLeft", "Cable/BagRight", "Scenery/IsleLamp0", "Masonry/Anchor", "Heroes/Explorer"],
	118: ["Links/Winch", "Links/KeyLine", "Links/PlateLine", "Links/Lockbox", "Links/Pedal", "Links/Hook", "Doorway/DoorwayInside/Door", "Lift/LeafLeft", "Cart/Body", "Trap/Plank0", "Treasure/Key", "Heroes/Explorer"],
	119: ["Clock/Drum/Tooth0", "Clock/Drum/Tooth4", "Clock/Cord", "Clock/Barrels/Barrel", "Flow/Seal", "Flow/Channel", "Crusher/Plate", "Crusher/Gear", "Crusher/Stone", "Drop/DropInside/Raft/Strap", "Lift/Collar", "Treasure/ChestShut", "Treasure/Key"],
	120: ["Crusher/Plate", "Crusher/Stone", "Catch/Fish", "Scenery/Door", "Road/Beast/Crocodile", "Gap/WaterTank", "Gap/LavaTank", "Gap/Trap", "Gap/Crust", "Gap/Plug", "Gap/Pipe", "Winch/Car", "Chute", "Treasure/ChestShut", "Treasure/Key", "Heroes/Explorer"],
}

const WALLS := {14: "Scenery/Hall", 106: "Scenery/Hall", 108: "Scenery/Hall", 109: "Scenery/Hall", 110: "Scenery/Hall", 111: "Scenery/Hall", 112: "Scenery/Hall", 113: "Scenery/Hall", 114: "Scenery/Hall", 115: "Scenery/Hall", 16: "Scenery/Hall", 117: "Scenery/Hall", 118: "Scenery/Hall", 119: "Scenery/Hall", 120: "Scenery/Hall"}

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	# The home screen has a suite of its own, check_home.gd.
	HomeScreen.offered = false
	Progress.path = "user://test_board_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	for position in range(1, Campaign.last_playable() + 1):
		await _board(Campaign.board_at(position), position)
		# Once more as somebody who has won it, with every silver ring in its place.
		if Campaign.board_at(position) in Extras.LATER:
			Progress.record(Campaign.board_at(position), 9, false)
			await _board(Campaign.board_at(position), position, true)
			SaveStore.forget(Progress.path)
		await _languages(Campaign.board_at(position))
	await _screens()
	SaveStore.forget(Expedition.file())
	SaveStore.forget(Progress.path)
	print("Boards checked = ", Campaign.last_playable(), " | Board failures = ", errors)
	quit(1 if errors else 0)


## Rings, touch targets and layers of one board.
func _board(id: int, position: int, won := false) -> void:
	var main: Main = load("res://scenes/main.tscn").instantiate()
	main.start_board = id
	root.add_child(main)
	for i in 12:
		await process_frame
	var board: Board = main.board
	check(board.level == id, "Scene of %d holds board %d" % [id, board.level])
	check(main.get_node("Hud/Header/Title").text == "LEVEL %d" % position, "Wrong number on board %d" % id)
	# A fresh save has won nothing, so some rooms keep their extra pins back.
	check(board.pins.size() == Rules.pins(id).size() - (Rules.EXTRA.get(id, []).size() if id in Extras.LATER and not won else 0), "Pin count of %d differs from the rules" % id)
	var together := _together(id)
	for pin in board.pins:
		check(pin.pin_id in Rules.pins(id), "Unknown pin " + pin.pin_id)
		var waits: bool = not won and pin.pin_id in Extras.TRAPS.get(id, [])
		check(pin.active == (Rules.available(board.state, pin.pin_id) and not waits), "%s opens at the wrong time" % pin.pin_id)
	for pin in board.pins:
		# With every ring that can ever be there together with this one.
		for other in board.pins:
			other.active = together.has(pin.pin_id + " " + other.pin_id)
		check(PinInput.pin_at(board.pins, pin.home(), UNITS_PER_DP) == pin, "Hollow centre misses " + pin.pin_id)
		var edge := pin.home() + Vector2(0, pin.ring_radius - 1.0)
		check(PinInput.pin_at(board.pins, edge, UNITS_PER_DP) == pin, "Ring edge misses " + pin.pin_id)
		var reach := PinInput.MIN_TOUCH_DP * 0.5 * UNITS_PER_DP
		check(pin.home().x >= reach * 0.8 and pin.home().x <= 941.0 - reach * 0.8, "%s hangs over the screen edge" % pin.pin_id)
		for other in board.pins:
			if other != pin and together.has(pin.pin_id + " " + other.pin_id):
				var gap := pin.home().distance_to(other.home()) / UNITS_PER_DP
				check(gap >= PinInput.MIN_TOUCH_DP, "%d: %s and %s are %.1f dp apart" % [id, pin.pin_id, other.pin_id, gap])
	for path: String in LAYERS.get(id, []) + [WALLS.get(id, "Masonry/Walls"), "Treasure/Chest", "Heroes/Miner"]:
		check(board.has_node(path), "Board %d misses layer %s" % [id, path])
	main.queue_free()
	await process_frame


## Pairs of rings that a finger can ever find on the board at the same time.
func _together(id: int) -> Dictionary:
	var pairs := {}
	for entry: String in ["none", "riding"]:
		var queue: Array = [Rules.initial(id, entry)]
		var seen := {}
		while not queue.is_empty():
			var s: Dictionary = queue.pop_back()
			var ready: Array = Rules.pins(id).filter(func(pin: String) -> bool: return Rules.available(s, pin))
			for a: String in ready:
				for b: String in ready:
					pairs[a + " " + b] = true
				var next := Rules.apply_pin(s, a)
				if next.status == "playing" and not seen.has(Rules.key(next)):
					seen[Rules.key(next)] = true
					queue.append(next)
	return pairs


## The pause screen and the last screen, on a short phone and on a tall one, in
## three languages: every coin has room for a thumb and no words lie on each other.
func _screens() -> void:
	for size: Vector2i in [Vector2i(941, 1672), Vector2i(941, 2091)]:
		root.content_scale_size = size
		root.size = size
		var places := {}
		for locale: String in ["en", "he", "ar"]:
			TranslationServer.set_locale(locale)
			var main: Main = load("res://scenes/main.tscn").instantiate()
			main.start_board = 120
			main.test_notch = 89.0
			root.add_child(main)
			for i in 12:
				await process_frame
			main.set_paused(true)
			var coins: Array[Node2D] = main._hud.menu.picks.duplicate()
			check(coins.size() == Campaign.ORDER.size(), "The pause screen shows %d levels" % coins.size())
			_coins(coins + [main.get_node("Hud/Curtain/Paused/Rim")], size, 70.0)
			main.set_paused(false)
			await main.show_finale()
			await process_frame
			coins = main._finale._coins.duplicate()
			_coins(coins + [main._finale.get_node("Again")], size, 84.0)
			var lowest: Label = coins[-1].get_node("Best")
			var word: Label = main._finale.get_node("Again/Word")
			check(lowest.global_position.y + lowest.size.y <= word.global_position.y + 8.0, "The words of the last screen overlap at %s" % size)
			var controls: Array = main._finale.find_children("*", "Control", true, false)
			for i in controls.size():
				var item: Control = controls[i]
				check(not item.is_layout_rtl(), "%s mirrors in %s" % [item.name, locale])
				var key := str(i)
				var place := item.get_global_transform() * Rect2(Vector2.ZERO, item.size)
				if locale == "en":
					places[key] = place
				else:
					check(places.get(key, Rect2()).is_equal_approx(place), "%s moves in %s" % [key, locale])
			main.queue_free()
			await process_frame
	TranslationServer.set_locale("en")


func _coins(list: Array, size: Vector2i, last_radius: float) -> void:
	for a: Node2D in list:
		var at := a.global_position
		check(at.x > 60.0 and at.x < size.x - 60.0 and at.y > 100.0 and at.y < size.y - last_radius, "%s leaves the screen of %s" % [a.name, size])
		for b: Node2D in list:
			if a != b:
				check(at.distance_to(b.global_position) / UNITS_PER_DP >= PinInput.MIN_TOUCH_DP, "%s and %s are too close" % [a.name, b.name])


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
		for i in controls.size():
			var item: Control = controls[i]
			var key := str(i)
			var place := item.get_global_transform() * Rect2(Vector2.ZERO, item.size)
			check(not item.is_layout_rtl(), "%s mirrors in %s" % [item.name, locale])
			if locale == "en":
				places[key] = place
			else:
				check(places.get(key, Rect2()).is_equal_approx(place), "%s moves in %s" % [item.name, locale])
		main.queue_free()
		await process_frame
	TranslationServer.set_locale("en")
