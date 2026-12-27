class_name Album
extends RefCounted
## The disaster album: which defeats are worth keeping, and the recipe that plays
## one again. A recipe is data, never a recording. The rules run it again on a board
## of its own, where nothing is charged, earned or remembered.
##
## Recipe, version 1:
## {"v": 1, "id": "13:crocodile", "board": 13, "entry": "none", "pulls": ["gate"],
##  "variant": "quick", "ending": "crocodile", "rules": 2}
## The ID is board:reason. variant is quick, or encore once the long one was seen.

const Rules := preload("res://logic/expedition_rules.gd")
const VERSION := 1
## Raise this when a change of the rules may lead the same pulls elsewhere.
const RULES := 2
## In the order of the pages. The riddle says what is waiting, never which ring.
const ENTRIES := [
	{"id": "13:crocodile", "title": "BLESS YOU", "riddle": "SOMEBODY HAS A COLD"},
	{"id": "13:solid_plug_above_crocodile", "title": "THE LAST DROP", "riddle": "SOMETHING IS STUCK"},
	{"id": "13:hot_trench", "title": "BLOWN OUT", "riddle": "BLOW HARDER"},
	{"id": "15:bridge_collapsed", "title": "MIND THE STEP", "riddle": "HE NOTICES LAST"},
	{"id": "14:crusher_passed_stop_slot", "title": "THE COAT RACK", "riddle": "HAT AND PACK, PLEASE"},
	{"id": "106:runaway_cart", "title": "SPARE WHEEL", "riddle": "NEARLY ALL OF IT SANK"},
]


static func id_of(board: int, reason: String) -> String:
	return "%d:%s" % [board, reason]


static func index_of(id: String) -> int:
	return ENTRIES.find_custom(func(entry: Dictionary) -> bool: return entry.id == id)


static func board_of(id: String) -> int:
	return int(id.get_slice(":", 0))


static func has_room(board: int) -> bool:
	return ENTRIES.any(func(entry: Dictionary) -> bool: return board_of(entry.id) == board)


## The recipe of a defeat, or an empty dictionary when the album has no page for it.
static func recipe(board: int, entry: String, pulls: Array, reason: String) -> Dictionary:
	var id := id_of(board, reason)
	if index_of(id) < 0:
		return {}
	return {"v": VERSION, "id": id, "board": board, "entry": entry, "pulls": pulls.duplicate(), "variant": "quick", "ending": reason, "rules": RULES}


## True when the rules of today still lead this recipe to its ending.
static func is_playable(tape: Variant) -> bool:
	if not tape is Dictionary or not tape.has_all(["v", "id", "board", "entry", "pulls", "ending"]):
		return false
	if not tape.v is int or tape.v > VERSION or not tape.board is int or not tape.pulls is Array or tape.pulls.is_empty() or not tape.entry is String:
		return false
	if not Campaign.SCENES.has(tape.board) or tape.id != id_of(tape.board, str(tape.ending)):
		return false
	var end: Dictionary = Rules.replay(tape.board, tape.entry, tape.pulls)
	return end.status == "lost" and end.reason == tape.ending


## The same defeat without the rings that left the game with the amber. When one of
## those had caused it, the shortest way to the same end takes its place.
static func without_amber(tape: Dictionary) -> Dictionary:
	if not tape.get("board") is int or not tape.get("pulls") is Array or not tape.get("entry") is String:
		return tape
	if not tape.pulls.any(func(pin: Variant) -> bool: return pin in Rules.RETIRED.get(tape.board, []) or pin in Rules.EXTRA.get(tape.board, [])):
		# Every ring of it is still there.
		return tape
	var fresh := tape.duplicate(true)
	fresh.pulls = Rules.still_do(tape.board, tape.entry, tape.pulls)
	if not is_playable(fresh):
		fresh.pulls = Rules.way_to(tape.board, tape.entry, str(tape.get("ending")))
	return fresh if is_playable(fresh) else tape


## The pages of a save. Unknown ones are dropped, broken ones stay found.
static func sound_pages(saved: Variant) -> Dictionary:
	var pages := {}
	if saved is Dictionary:
		for entry: Dictionary in ENTRIES:
			if saved.get(entry.id) is Dictionary:
				pages[entry.id] = without_amber(saved[entry.id])
	return pages


## File name of what belongs to a page, for its picture and its clip.
static func slug(id: String, variant := "quick") -> String:
	return id.replace(":", "_") + ("_long" if variant == "encore" else "")
