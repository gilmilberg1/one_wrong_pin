extends RefCounted
## One-swap puzzles on top of ExpeditionRules. No nodes, account data or saves.
## Card positions are one-based. Ordered move IDs are never replaced by s.open.

const Rules = preload("../expedition_rules.gd")
const Catalog = preload("catalog.gd")
const VERSION := 1
const MIN_MOVES := 4
const MAX_MOVES := 7


## A curated invitation carries only a protocol revision and an opaque catalog ID.
static func invitation(id: String) -> Dictionary:
	return {} if Catalog.lookup(id).is_empty() else {"v": VERSION, "id": id}


## Build a local challenge candidate from a completed run, without player metadata.
## The caller must still open it through evaluate() before offering a challenge.
static func personal(board: int, entry: String, moves: Array) -> Dictionary:
	return {"v": VERSION, "board": board, "entry": entry, "moves": moves.duplicate()}


## JSON numbers arrive as floats. Accept 1.0 but never truncate e.g. 1.9.
static func _integer(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floor(value))


## Check the narrow input schema before invoking the game rules on untrusted IDs.
static func _decode(recipe: Dictionary) -> Dictionary:
	var version: Variant = recipe.get("v")
	if not _integer(version) or version != VERSION:
		return {"error": "unsupported_version"}
	var run: Dictionary
	if recipe.has("id"):
		if recipe.size() != 2 or not recipe.id is String:
			return {"error": "invalid_recipe"}
		run = Catalog.lookup(recipe.id)
		if run.is_empty():
			return {"error": "unknown_challenge"}
	else:
		if recipe.size() != 4 or not recipe.has_all(["board", "entry", "moves"]):
			return {"error": "invalid_recipe"}
		if not _integer(recipe.board) or recipe.board < 1 or recipe.board > 999:
			return {"error": "invalid_board"}
		run = {"board": int(recipe.board), "entry": recipe.entry, "moves": recipe.moves}
	if not Rules.Old.PINS.has(run.board):
		return {"error": "invalid_board"}
	if not run.entry is String or (run.entry != "none" and
			(run.entry != "riding" or run.board not in [109, 110])):
		return {"error": "invalid_entry"}
	if not run.moves is Array or run.moves.size() < MIN_MOVES or run.moves.size() > MAX_MOVES:
		return {"error": "invalid_length"}
	var used := {}
	var known := Rules.pins(run.board)
	for move in run.moves:
		if not move is String or move not in known or used.has(move):
			return {"error": "invalid_move"}
		if Rules.SECRET.get(run.board, "") == move:
			return {"error": "secret_move"}
		used[move] = true
	return run.duplicate(true)


## Return a new deck with exactly two positions exchanged. A bad pair returns [].
static func exchange(moves: Array, first: int, second: int) -> Array:
	if first == second or mini(first, second) < 1 or maxi(first, second) > moves.size():
		return []
	var order := moves.duplicate()
	order[first - 1] = moves[second - 1]
	order[second - 1] = moves[first - 1]
	return order


## Simulate a validated deck. The first frame is the starting state. The rest
## correspond only to accepted actions. A loss keeps its reason even if later
## cards remain, while a winning prefix with surplus cards is never a fix.
static func _trace(run: Dictionary, moves: Array, capture: bool) -> Dictionary:
	var state := Rules.initial(run.board, run.entry)
	var frames: Array = [state] if capture else []
	var accepted := 0
	var outcome := "incomplete"
	var blocked_slot := 0
	for move in moves:
		if state.status != "playing":
			break
		if not Rules.available(state, move):
			outcome = "unavailable"
			blocked_slot = accepted + 1
			break
		state = Rules.apply_pin(state, move)
		accepted += 1
		if capture:
			frames.append(state)
	var stars := 0
	if state.status == "lost":
		outcome = "lost"
	elif state.status == "won":
		if accepted != moves.size():
			outcome = "early_win"
			blocked_slot = accepted + 1
		else:
			stars = Rules.stars(state, true)
			outcome = "solved" if stars == 3 else "missed"
	return {
		"outcome": outcome, "stars": stars, "reason": state.reason,
		"accepted": accepted, "blocked_slot": blocked_slot,
		"moves": moves.duplicate(), "frames": frames,
	}


## Admit only playable near-wins with a unique clean solution. Never expose
## the solving indices. Revalidate curated puzzles too, in case rules changed.
static func evaluate(recipe: Dictionary) -> Dictionary:
	var run := _decode(recipe)
	if run.has("error"):
		return run
	var original := _trace(run, run.moves, true)
	if original.outcome != "missed":
		return {"error": "not_near_win", "outcome": original.outcome}
	var fixes := 0
	for i in range(1, run.moves.size()):
		for j in range(i + 1, run.moves.size() + 1):
			var candidate := exchange(run.moves, i, j)
			if _trace(run, candidate, false).outcome == "solved":
				fixes += 1
	if fixes != 1:
		return {"error": "no_fix" if fixes == 0 else "ambiguous"}
	return {"board": run.board, "entry": run.entry, "original": original}


## Grade a proposed exchange from a previously accepted challenge. This method
## only returns the attempted trace. Use session.gd for the one-submit policy.
static func grade(challenge: Dictionary, first: int, second: int) -> Dictionary:
	var cards := exchange(challenge.original.moves, first, second)
	if cards.is_empty():
		return {"error": "invalid_pair"}
	return _trace(challenge, cards, true)
