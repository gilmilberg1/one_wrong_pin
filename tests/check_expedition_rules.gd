extends SceneTree
## The rules of the expeditions without a scene: the cases of the brief, the 124
## original runs under the new reducer, every position of every board, and the
## search behind the hints.
## godot --headless --path . --script tests/check_expedition_rules.gd

const Rules := preload("res://logic/expedition_rules.gd")
const Old := preload("res://logic/rescue_rules.gd")
const CASES := "res://docs/campaign/expedition-cases.json"
const ACCEPTANCE := "res://docs/campaign/acceptance.json"

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	_cases()
	_original_runs()
	for board: int in Campaign.ORDER:
		_board(board)
	_details()
	print("Expedition rule failures = ", errors)
	quit(1 if errors else 0)


func _entry(case: Dictionary) -> String:
	return "riding" if case.entry == "riding" else "none"


func _cases() -> void:
	var routes: Array = JSON.parse_string(FileAccess.get_file_as_string(CASES)).routes
	for case: Dictionary in routes:
		var name := "%d %s (%s)" % [case.board, case.pulls, case.entry]
		check(Campaign.board_at(int(case.level)) == int(case.board), name + " is at another position")
		var s := Rules.initial(int(case.board), _entry(case))
		for pin: String in String(case.pulls).split(" "):
			check(s.status == "playing", name + " ended before " + pin)
			check(Rules.available(s, pin), "%s: %s cannot be pulled" % [name, pin])
			var before := s.duplicate(true)
			var next := Rules.apply_pin(s, pin)
			check(s == before, name + " edits its input")
			check(Rules.apply_pin(next, pin) == next, name + " takes a pull twice")
			s = next
		check(s.status == case.status, "%s is %s" % [name, s.status])
		check(Rules.has_treasure(s) == case.treasure, "%s has relic %s" % [name, s.relic])
		check(Rules.stars(s, true) == int(case.stars), "%s earns %d stars" % [name, Rules.stars(s, true)])
		check(Rules.has_diamond(s) == case.diamond, "%s diamond %s" % [name, s.diamond])
		check(s.fox == case.get("foxResult", "none"), "%s leaves the fox %s" % [name, s.fox])
		check(Rules.stars(s, false) <= 2, name + " is clean after a failure")
	print("Cases ", routes.size())


## The original controls alone end every example as they always did.
func _original_runs() -> void:
	var runs := 0
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(ACCEPTANCE)).levels:
		for passenger: String in ["none", "riding"]:
			for path: Array in record.wins + record.losses:
				var old := Old.initial(int(record.board_id))
				var s := Rules.initial(int(record.board_id), passenger)
				for pin: String in path:
					old = Old.apply_pin(old, pin)
					s = Rules.apply_pin(s, pin)
				check(s.status == old.status and s.reason == old.reason and s.open == old.open, "%d %s ends as %s %s" % [record.board_id, path, s.status, s.reason])
				runs += int(passenger == "none")
	check(runs == 124, "Expected 124 original runs, found %d" % runs)


## Walk through every position. Compare with the old rules wherever no new control
## was used, and count what can be reached.
func _board(board: int) -> void:
	var started := Time.get_ticks_msec()
	var positions := 0
	var pulls := 0
	var doomed := {}
	for passenger: String in ["none", "riding"] if board in [109, 110] else ["none"]:
		var queue := [Rules.initial(board, passenger)]
		var seen := {Rules.key(queue[0]): true}
		while not queue.is_empty():
			var s: Dictionary = queue.pop_back()
			if s.status != "playing":
				check(Rules.pins(board).all(func(pin: String) -> bool: return Rules.apply_pin(s, pin) == s), "A finished position changes")
				check(s.reason.is_empty() == (s.status == "won"), "%d has a wrong reason" % board)
				check(s.status == "won" or Hud.LOSS_TEXT.has(s.reason), "No words for the loss " + s.reason)
				continue
			positions += 1
			for pin: String in Rules.pins(board):
				var next := Rules.apply_pin(s, pin)
				if not Rules.available(s, pin):
					check(next == s, "%d %s moves without being available" % [board, pin])
					continue
				pulls += 1
				check(next != s and pin in next.open, "%d %s does nothing" % [board, pin])
				if Rules.EXTRA.get(board, []).all(func(extra: String) -> bool: return extra not in next.open):
					var old := Old.initial(board)
					old.open = s.open.duplicate()
					if s.has("teeth"):
						old.teeth = s.teeth
					old = Old.apply_pin(old, pin)
					check(next.status == old.status and next.reason == old.reason and next.get("teeth") == old.get("teeth"), "%d %s after %s differs from the original" % [board, pin, s.open])
				if not seen.has(Rules.key(next)):
					seen[Rules.key(next)] = true
					queue.append(next)
	var fresh := Rules.initial(board, "riding")
	check(not Rules.find(fresh, func(s: Dictionary) -> bool: return Rules.stars(s, true) == 3).is_empty(), "%d has no clean way to three stars" % board)
	check(not Rules.find(fresh, func(_s: Dictionary) -> bool: return true).is_empty(), "%d cannot be won" % board)
	var hidden := Rules.find(fresh, func(s: Dictionary) -> bool: return s.diamond)
	check(hidden.is_empty() != Rules.SECRET.has(board), "%d hidden find: %s" % [board, hidden])
	# The search never disagrees with itself and never names a hidden control.
	var watch := Time.get_ticks_usec()
	var plan := Rules.plan(fresh)
	watch = Time.get_ticks_usec() - watch
	check(Rules.stars(Rules.replay(board, "riding", plan.path), true) == 3, "%d: the best plan %s is not the best" % [board, plan.path])
	check(Rules.SECRET.get(board, "-") not in plan.path, "%d gives its secret away" % board)
	var s := fresh
	for pin: String in plan.path:
		check(Rules.plan(s).path[0] == pin or Rules.stars(Rules.replay(board, "riding", s.open), true) >= 0, "%d changes its mind" % board)
		s = Rules.apply_pin(s, pin)
	print("Board ", board, " | positions ", positions, " | pulls ", pulls, " | plan ", " ".join(plan.path), " | ", watch / 1000, " ms | hidden ", " ".join(hidden), " | ", Time.get_ticks_msec() - started, " ms")


## Readings that the cases leave open. They are written down in AGENTS.md.
func _details() -> void:
	# The lockout of the four ways of room 10.
	var s := Rules.replay(110, "riding", ["shield"])
	check(not Rules.available(s, "wash") and not Rules.available(s, "mill"), "A lowered shield must keep the ordinary flow")
	s = Rules.replay(110, "riding", ["mill"])
	for pin: String in ["wash", "switch", "shield"]:
		check(not Rules.available(s, pin), "The mill leaves %s in place" % pin)
	check(Rules.apply_pin(Rules.replay(110, "none", ["mill", "water"]), "bridge").status == "lost", "The plank must stay on the hidden way")
	check(Rules.replay(110, "riding", ["cart", "wash", "water", "rocks", "gate"]).fox == "shelter", "The upper way ends at the shelter")
	check(Rules.stars(Rules.replay(110, "riding", ["cart", "wash", "water", "rocks", "gate"]), true) == 3, "A sheltered fox is a safe fox")
	# One cable in room 20.
	s = Rules.replay(120, "none", ["stop", "bait", "cage", "lava", "water", "parcel", "scout"])
	check(not Rules.available(s, "haul"), "A spent cable hauls again")
	check(not Rules.available(Rules.initial(120), "parcel"), "The parcel shows before the stop")
	# The empty bucket is parked, the ramp stays hot.
	check(Rules.replay(114, "none", ["bucket", "weir", "water", "gate"]).status == "won", "A lowered bucket blocks the trough")
	check(not Rules.available(Rules.replay(114, "none", ["weir"]), "tip"), "The bucket still tips on the trough's way")
	check(Rules.replay(114, "none", ["weir", "drain"]).reason == "drained_tank", "A drained tank fills the trough")
	# Hints after a mistake name what is left.
	check(Rules.plan(Rules.replay(108, "none", ["sling"])).goal == "exit", "The fox went home, only the exit is left")
	check(Rules.plan(Rules.replay(109, "riding", ["bait"])).path[0] == "basket", "The hint must think of the fox")
	check(Rules.plan(Rules.replay(115, "none", ["shunt", "bait", "cage"])).goal == "none", "A blocked spur has no way out")
	check(Rules.plan(Rules.replay(14, "none", ["stop", "key"])).goal == "exit", "The hint must not know the echo")
	check(Rules.plan(Rules.replay(14, "none", ["stop", "key", "echo"])).path == ["tray", "gate"], "After the echo the hint may go on")
