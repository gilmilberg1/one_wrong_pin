class_name Show
extends RefCounted
## How a loss is presented, and what the miner remembers of the last ones. Only for
## this session of play: nothing here is saved, charged or awarded.

## A loss of the same kind in a row, this many times, earns the long version.
const ENCORE_EVERY := 3
## So many of the same kind and he takes a precaution before the next try.
const LESSON_AFTER := 2

## False shows room 3 as it was in 0.21.0, for a comparison.
static var enhanced := true
## Board ID to [reason, how often in a row].
static var _memory := {}


## A try was lost. Returns the presentation: original, quick or encore.
static func lost(board: int, reason: String) -> String:
	var known: Array = _memory.get(board, ["", 0])
	var times: int = known[1] + 1 if known[0] == reason else 1
	_memory[board] = [reason, times]
	if not enhanced and board == 13:
		return "original"
	return "encore" if times % ENCORE_EVERY == 0 and has_encore(board) else "quick"


static func won(board: int) -> void:
	_memory.erase(board)


## How often the last loss of this board happened in a row.
static func times(board: int) -> int:
	return _memory.get(board, ["", 0])[1]


## The loss he prepares for at the start of a try, or an empty string.
static func lesson(board: int) -> String:
	var known: Array = _memory.get(board, ["", 0])
	return known[0] if enhanced and known[1] >= LESSON_AFTER else ""


static func has_encore(board: int) -> bool:
	return board == 13


static func forget() -> void:
	_memory.clear()
