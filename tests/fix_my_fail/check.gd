extends SceneTree
## Run with godot --headless --path . --script tests/fix_my_fail/check.gd.
## The answer key is read by this test only. Recheck every pair independently.

const Session = preload("res://logic/fix_my_fail/session.gd")
const Challenge = preload("res://logic/fix_my_fail/challenge.gd")
const Rules = preload("res://logic/expedition_rules.gd")
const Campaign = preload("res://scripts/campaign.gd")
const FIXTURES := "res://docs/fix-my-fail-cases.json"

var errors := 0
var totals := {}
var checks := 0


## Keep failures visible on release builds too.
func check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(context)


## Compare each frame against the existing reducer without skipping invalid pins.
func verify_frames(board: int, entry: String, trace: Dictionary) -> void:
	var s := Rules.initial(board, entry)
	var accepted := 0
	var slot := 0
	check(trace.frames[0] == s, "initial frame")
	for move in trace.moves:
		if s.status != "playing" or not Rules.available(s, move):
			if s.status != "lost":
				slot = accepted + 1
			break
		s = Rules.apply_pin(s, move)
		accepted += 1
		check(trace.frames[accepted] == s, "frame mismatch " + str(trace.moves))
	check(trace.accepted == accepted and trace.frames.size() == accepted + 1, "trace length")
	check(trace.blocked_slot == slot and trace.reason == s.reason, "wrong stop cause")
	var expected := "incomplete"
	if s.status == "lost":
		expected = "lost"
	elif slot > 0:
		expected = "early_win" if s.status == "won" else "unavailable"
	elif s.status == "won":
		expected = "solved" if Rules.stars(s, true) == 3 else "missed"
	check(trace.outcome == expected, "outcome " + str(trace.moves))
	check(trace.stars == (Rules.stars(s, true) if slot == 0 else 0), "incorrect challenge score")


## Replay the original and submit each pair in reverse tap order.
func verify_fixture(f: Dictionary) -> void:
	var s := Session.new()
	var board := int(f.board)
	var invite := Challenge.invitation(f.id)
	check(invite.size() == 2 and invite.has_all(["v", "id"]), "leaked answer " + f.id)
	check(s.start(JSON.parse_string(JSON.stringify(invite))) == "", "load " + f.id)
	if s.view().phase == "empty":
		return
	check(s.view().board == board and Campaign.position_of(board) == int(f.level), "mapping " + f.id)
	check(s.view().entry == f.entry and s.view().cards == f.original, "original " + f.id)
	var original := s.replay()
	verify_frames(board, f.entry, original)
	check(original.outcome == "missed", "not a near-win")
	check((original.frames.back().fox == "camp") == (f.missed == "fox_and_relic"), "fox " + f.id)
	var personal := Challenge.personal(board, f.entry, f.original)
	var local := Challenge.evaluate(JSON.parse_string(JSON.stringify(personal)))
	check(local.get("original", {}) == original, "personal recipe " + f.id)
	var wins := 0
	for i in range(1, f.original.size()):
		for j in range(i + 1, f.original.size() + 1):
			check(s.retry() and s.select(j) and s.select(i), "pair selection")
			var pair: Array = f.original.duplicate()
			pair[i-1] = f.original[j-1]
			pair[j-1] = f.original[i-1]
			check(s.view().cards == pair and s.replay(true).is_empty(), "preview only")
			var trace := s.submit()
			check(trace.moves == pair, "submitted wrong cards")
			verify_frames(board, f.entry, trace)
			totals[trace.outcome] = totals.get(trace.outcome, 0) + 1
			if trace.outcome == "solved":
				wins += 1
				check(i == f.swap[0] and j == f.swap[1], "unexpected winning pair " + f.id)
				check(trace.moves == f.corrected, "correction " + f.id)
			check(s.submit().error == "locked" and not s.undo() and not s.select(1), "double play")
			check(s.replay() == original, "original changed")
	check(wins == 1, "not exactly one repair " + f.id)


## Exercise the host-facing draft, pause, retry and stale callback contract.
func lifecycle() -> void:
	var s := Session.new()
	check(s.view().phase == "empty" and not s.retry() and not s.select(1), "empty session")
	check(s.start_catalog("swap-09-1") == "", "start fox")
	check(s.submit().error == "incomplete_pair", "empty draft")
	check(not s.select(0) and not s.select(5), "bad slots")
	check(s.select(1) and s.select(1) and s.view().selected.is_empty(), "deselect")
	check(s.select(3) and s.select(4) and not s.select(2) and s.undo(), "third tap or undo")
	check(s.view().cards[0] == "basket" and s.select(1), "undo reset")
	s.set_paused(true)
	check(not s.select(2) and not s.retry() and not s.undo(), "paused editing")
	check(s.submit().error == "locked", "paused submit")
	s.set_paused(false)
	check(s.view().selected == [1] and s.select(2) and s.view().can_play, "resume")
	var stale := s.generation()
	check(s.retry() and s.select(1) and s.select(2), "retry draft")
	check(s.submit(stale).error == "stale_attempt" and s.view().can_play, "stale input")
	var trace := s.submit(s.generation())
	check(trace.outcome == "solved" and trace.frames.back().fox == "riding", "fox missing")
	var copy := s.view()
	copy.cards.clear()
	copy.selected.clear()
	trace.frames.back().open.clear()
	trace.moves.clear()
	check(s.view().selected == [1,2] and s.view().cards.size() == 4, "draft leaked")
	check(s.replay(true).frames.back().open.size() == 4 and s.replay(true).moves.size() == 4, "trace leaked")
	check(s.start({"v": 0, "id": "swap-09-1"}) == "unsupported_version", "old version")
	check(s.view().phase == "result" and s.replay(true).stars == 3, "rejected start replaced state")
	s.close()
	check(s.view().phase == "empty" and s.replay().is_empty() and s.replay(true).is_empty(), "close")


## Ensure non-fair or malformed challenges cannot reach the session.
func invalid_inputs() -> void:
	var s := Session.new()
	var known := ["pan","lava","water","gate"]
	var bad := [
		[{}, "unsupported_version"],
		[{"v": 1.5, "id": "swap-03-1"}, "unsupported_version"],
		[{"v": 1, "id": "unknown"}, "unknown_challenge"],
		[{"v": 1, "id": "swap-09-1", "swap":[1,2]}, "invalid_recipe"],
		[{"v": 1, "board": 13.75, "entry": "none", "moves": known}, "invalid_board"],
		[{"v": 1, "board": 13, "entry": "none", "moves": "pan"}, "invalid_length"],
		[Challenge.personal(3,"none",known), "invalid_board"],
		[Challenge.personal(13,"riding",known), "invalid_entry"],
		[Challenge.personal(13,"none",["water","gate"]), "invalid_length"],
		[Challenge.personal(13,"none",["pan","lava","water","gate",1,2,3,4]), "invalid_length"],
		[Challenge.personal(13,"none",["pan","lava","water","pan"]), "invalid_move"],
		[Challenge.personal(13,"none",["pan","lava","water",null]), "invalid_move"],
		[Challenge.personal(13,"none",["pan","lava","water","left"]), "invalid_move"],
		[Challenge.personal(14,"none",["stop","key","echo","tray","gate"]), "secret_move"],
		[Challenge.personal(13,"none",["lava","pan","water","gate"]), "not_near_win"],
		[Challenge.personal(13,"none",["water","pan","lava","gate"]), "not_near_win"],
		[Challenge.personal(13,"none",["lava","water","gate","pan"]), "not_near_win"],
		[Challenge.personal(114,"none",["water","weir","sieve","gate"]), "not_near_win"],
		[Challenge.personal(114,"none",["bucket","water","gate","drain","tip"]), "no_fix"],
		[Challenge.personal(114,"none",["bucket","water","gate","sieve","drain","tip"]), "ambiguous"],
	]
	for row in bad:
		check(s.start(row[0]) == row[1], "reject " + str(row))
	check(s.view().phase == "empty" and Challenge.invitation("unknown").is_empty(), "invalid init")
	check(Challenge.exchange(known,1,1).is_empty() and Challenge.exchange(known,-1,2).is_empty(), "bad pair")
	var custom := Challenge.personal(13,"none",known)
	check(s.start(custom) == "", "personal challenge")
	custom.moves.clear()
	check(s.view().cards == known, "input alias")


## Fail CI if the catalog drifts or any exchange has a different outcome.
func _initialize() -> void:
	var fixtures: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES))
	var ids := Session.Catalog.ids()
	check(ids.slice(0,3) == ["swap-09-1","swap-03-1","swap-13-1"], "tutorial order")
	check(ids.size() == 22 and fixtures.cases.size() == 22, "catalog length")
	for f in fixtures.cases:
		check(f.id in ids, "unexpected fixture")
		ids.erase(f.id)
		verify_fixture(f)
	check(ids.is_empty(), "unverified IDs")
	lifecycle()
	invalid_inputs()
	check(totals == {"solved":22,"lost":152,"missed":28,"early_win":9,"unavailable":4}, "drift")
	print("FIX MY FAIL ", totals, " | checks ", checks, " | failures ", errors)
	quit(1 if errors else 0)
