extends RefCounted
## Offline controller for one FIX MY FAIL attempt. Owned by the future mode,
## never by the scored expedition. All returned arrays and frames are copies.

const Challenge = preload("challenge.gd")
const Catalog = preload("catalog.gd")

var _challenge: Dictionary = {}
var _selection: Array = []
var _result: Dictionary = {}
var _paused := false
var _generation := 0


## Validate before replacement. A rejected recipe leaves any live game intact.
## Returns an empty string on success, otherwise a stable diagnostic code.
func start(recipe: Dictionary) -> String:
	var candidate := Challenge.evaluate(recipe)
	if candidate.has("error"):
		return candidate.error
	_challenge = candidate
	_reset()
	return ""


## Start from an answer-free catalog ID.
func start_catalog(id: String) -> String:
	return start({"v": Challenge.VERSION, "id": id})


## A monotonic token for the host to discard callbacks from an older playthrough.
func generation() -> int:
	return _generation


## Return read-only presentation data by value. The preview swaps card labels
## only. It never evaluates outcomes before the player presses Play.
func view() -> Dictionary:
	if _challenge.is_empty():
		return {"phase": "empty"}
	var preview: Array = _challenge.original.moves.duplicate()
	if _selection.size() == 2:
		preview = Challenge.exchange(preview, _selection[0], _selection[1])
	var phase := "result" if not _result.is_empty() else "editing"
	return {
		"phase": phase, "paused": _paused, "generation": _generation,
		"board": _challenge.board, "entry": _challenge.entry,
		"selected": _selection.duplicate(), "cards": preview,
		"can_play": phase == "editing" and not _paused and _selection.size() == 2,
	}


## Return the missed run or the player's submitted run for isolated playback.
## Empty means there is no such run yet. Never apply these frames to a live save.
func replay(submitted := false) -> Dictionary:
	if _challenge.is_empty():
		return {}
	var trace: Dictionary = _result if submitted else _challenge.original
	return trace.duplicate(true)


## Toggle one one-based slot. Deselect or undo before choosing a third slot.
func select(slot: int) -> bool:
	if not _editable() or slot < 1 or slot > _challenge.original.moves.size():
		return false
	if slot in _selection:
		_selection.erase(slot)
	elif _selection.size() < 2:
		_selection.append(slot)
	else:
		return false
	return true


## Clear an unsubmitted pair and restore the original order.
func undo() -> bool:
	if not _editable() or _selection.is_empty():
		return false
	_selection.clear()
	return true


## Submit once. An accepted but impossible swap also consumes this attempt.
## The host may pass the generation captured on pointer-down to reject stale input.
func submit(expected_generation := -1) -> Dictionary:
	if expected_generation != -1 and expected_generation != _generation:
		return {"error": "stale_attempt"}
	if not _editable():
		return {"error": "locked"}
	if _selection.size() != 2:
		return {"error": "incomplete_pair"}
	_result = Challenge.grade(_challenge, _selection[0], _selection[1])
	return replay(true)


## Suspend input without changing the draft or result. Playback is host-owned.
func set_paused(value: bool) -> void:
	if not _challenge.is_empty():
		_paused = value


## Free local retry. Invalidate host callbacks, keep the approved original.
func retry() -> bool:
	if _challenge.is_empty() or _paused:
		return false
	_reset()
	return true


## Discard the isolated run without interacting with expedition progress.
func close() -> void:
	_challenge = {}
	_reset()


func _editable() -> bool:
	return not _challenge.is_empty() and _result.is_empty() and not _paused


func _reset() -> void:
	_generation += 1
	_selection.clear()
	_result = {}
	_paused = false
