extends SceneTree
## Run from the kit root with godot --headless --path . --script logic/check_rules.gd
## Exercises wins, alternate orders, known losses, duplicate input, restart,
## terminal state immutability and shortest paths through the actual reducer.
const Rules = preload("rescue_rules.gd")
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
			count += 1
	check(count == 23, "Expected 23 rings")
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
	print("Failures = ", errors)
	quit(1 if errors else 0)
