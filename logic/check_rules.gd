extends SceneTree
## Run from the kit root with godot --headless --path . --script logic/check_rules.gd
## Exercises wins, alternate orders, known losses, duplicate input, restart,
## terminal state immutability and shortest paths through the actual reducer.
const Rules = preload("rescue_rules.gd")
## The five boards that existed before the campaign, with their 23 rings.
const FIRST_BOARDS := [13, 14, 15, 16, 17]
const ACCEPTANCE := "res://docs/campaign/acceptance.json"
const WINS := {
	13: ["lava", "water", "gate"],
	14: ["stop", "key", "gate"],
	15: ["rocks", "gate"],
	16: ["water", "water_in", "lava", "lava_in", "basin", "chest", "hero"],
	17: ["water", "left", "right"]
}
const LOSSES := {
	13: [["gate"], ["water"], ["lava", "gate"]],
	14: [["key"], ["gate"], ["stop", "gate"]],
	15: [["gate"], ["bridge"], ["rocks", "bridge"]],
	16: [["hero"], ["water", "water_out"], ["lava_out", "lava"], ["drain"],
		["water", "water_in", "basin"], ["water", "lava", "water_in", "lava_in", "basin", "hero"]],
	17: [["left"], ["right"], ["water", "lava"], ["lava"]]
}
var errors := 0

## Keep assertions active even when the executable uses release defaults.
func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)

## Replay without UI, checking that the last input decides the round.
func replay(level: int, path: Array, outcome: String) -> void:
	var s := Rules.initial(level)
	for pin in path:
		check(s.status == "playing", "Unexpected early terminal state " + str(path))
		var before := s.duplicate(true)
		var after := Rules.apply_pin(s, pin)
		check(s == before, "Input state mutated")
		check(Rules.apply_pin(after, pin) == after, "Duplicate pull accepted")
		s = after
	check(s.status == outcome, "Unexpected result for " + str(path))
	check(not s.reason.is_empty() if outcome == "lost" else s.reason.is_empty(), "Invalid reason")
	for pin in Rules.PINS[level]:
		check(Rules.apply_pin(s, pin) == s, "Terminal state mutated")
	check(Rules.initial(level).open.is_empty(), "Restart leaked state")

## Execute the acceptance suite and return a CI-friendly exit status.
func _initialize() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("pins.json")))
	var count := 0
	for level in Rules.PINS:
		var board: Dictionary = layout.levels[str(level)]
		check(board.size() == Rules.PINS[level].size(), "Pin count mismatch")
		for pin in Rules.PINS[level]:
			check(board.has(pin), "Missing ring for " + pin)
			var r: Array = board[pin]
			check((r[0] == r[2]) != (r[1] == r[3]), "Invalid rod axis")
			for i in range(4):
				check(r[i] >= 0 and r[i] < layout.reference_size[i % 2], "Outside art")
			count += int(level in FIRST_BOARDS)
	check(count == 23, "Expected 23 rings")
	_rings(layout)
	for level in WINS:
		var s := Rules.initial(level)
		var best := Rules.shortest(s)
		check(best.size() == WINS[level].size(), "Shortest length mismatch")
		check(Rules.apply_pin(s, "invalid") == s, "Invalid input accepted")
		replay(level, WINS[level], "won")
		replay(level, best, "won")
		for path in LOSSES[level]:
			replay(level, path, "lost")
		print("Level ", level, " | shortest ", best.size(), " | ", best)
	replay(17, ["water", "right", "left"], "won")
	replay(16, ["chest", "lava_in", "water_in", "lava", "water", "basin", "hero"], "won")
	check(Rules.shortest(Rules.apply_pin(Rules.initial(17), "water")).size() == 2, "Bad hint")
	_campaign(layout)
	print("Failures = ", errors)
	quit(1 if errors else 0)


## Every ring of the campaign: 112 of them, none too close to another for a thumb.
func _rings(layout: Dictionary) -> void:
	var rings := 0
	var nearest := INF
	for board in Campaign.ORDER:
		var pins: Dictionary = layout.levels[str(board)]
		check(Campaign.SCENES.has(board) and ResourceLoader.exists(Campaign.SCENES[board]), "No scene for %d" % board)
		for pin: String in pins:
			rings += 1
			for other: String in pins:
				if other > pin:
					nearest = minf(nearest, Vector2(pins[pin][0], pins[pin][1]).distance_to(Vector2(pins[other][0], pins[other][1])))
	check(rings == 112, "Expected 112 rings, found %d" % rings)
	check(nearest >= 48.0 * 941.0 / 360.0, "Two rings are only %.0f units apart" % nearest)
	print("Rings ", rings, " | nearest two ", snappedf(nearest * 360.0 / 941.0, 0.1), " dp")


## Replay the campaign's own examples for every board that has rules.
func _campaign(layout: Dictionary) -> void:
	var records: Array = JSON.parse_string(FileAccess.get_file_as_string(ACCEPTANCE)).levels
	check(records.size() == Campaign.ORDER.size(), "The campaign has another length")
	var boards := 0
	var runs := 0
	for record: Dictionary in records:
		var board := int(record.board_id)
		check(Campaign.board_at(int(record.level)) == board, "Board %d is at another position" % board)
		check(Campaign.position_of(board) == int(record.level), "Position of %d is wrong" % board)
		if not Rules.PINS.has(board):
			check(not Campaign.SCENES.has(board), "A playable board needs rules")
			continue
		boards += 1
		var ids: Array = record.pins.duplicate()
		var known: Array = Rules.PINS[board].duplicate()
		ids.sort()
		known.sort()
		check(ids == known, "Pin IDs of %d differ" % board)
		check(layout.levels.has(str(board)), "No coordinates for %d" % board)
		check(Rules.shortest(Rules.initial(board)).size() == int(record.par), "Par of %d is wrong" % board)
		for path: Array in record.wins:
			replay(board, path, "won")
			runs += 1
		for path: Array in record.losses:
			replay(board, path, "lost")
			runs += 1
	print("Campaign | boards with rules ", boards, " of ", records.size(), " | runs ", runs, " | playable to ", Campaign.last_playable())
