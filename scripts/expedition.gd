class_name Expedition
extends RefCounted
## The session that outlives the boards: the running trip with its pouch, the
## suspended trip while somebody practises, and everything that is kept forever.
## Boards show, rules decide, and only this class awards.
##
## Every change is one transaction. A method works on a copy, saves it, and only
## a saved copy becomes the truth, so a pull, its debit and its award are stored
## together before anything is drawn. A method that could not save changes
## nothing and returns false or an empty dictionary; `unsaved` is then true.
##
## Invariants: the pouch is never below zero. Stars, hauls, finds, stamps and the
## vault never go down. A room is credited once per trip, a trip is banked once.
## Practice and the fox rescue live in `aside` and cannot touch `run`. A room that
## was won before can still earn its stars and its hidden find there, never gold.

const Rules := preload("res://logic/expedition_rules.gd")
const BonusRules := preload("res://logic/bonus_rules.gd")
const BALANCE := preload("res://logic/balance.tres")
const ROOMS := 5
const TRIPS := 4
## Names shown on the pause screen, by trip.
const TRIP_NAMES := ["THE CISTERN", "THE BLUE TRAIL", "THE OLD WORKS", "THE LAST LIFT"]
## Things the vault unlocks. They change looks only.
const FINISHES := ["clasp", "pack", "moonstone", "helmet", "cart"]
## Mural windows, one per hidden find, by board.
const FINDS := [14, 110, 115, 120]
const FOX_START := 8

## The saved truth. Only read it from outside.
var data := {}
## True after a change could not be written.
var unsaved := false


## The snapshot lies beside the older save and is named after it.
static func file() -> String:
	return Progress.path.get_basename() + "_trip.json"


## Load the last complete snapshot, or carry an older save over.
func open() -> void:
	data = SaveStore.read(file())
	_lay_down(data)
	if not _sound(data):
		data = _carry_over() if data.is_empty() else _mend(data)
		_commit(data.duplicate(true))
	elif data.run.status == "won":
		# The app may have died between this snapshot and the older file.
		_tell_progress(data.run)
	data.bonus = _sound_bonus(data.get("bonus"))
	data.album = Album.sound_pages(data.get("album"))


## --- Reading ------------------------------------------------------------------

## The try on the screen: the trip itself, or what is played beside it.
func place() -> Dictionary:
	return data.run if data.aside.is_empty() else data.aside


## scored, practice or rescue.
func mode() -> String:
	return "scored" if data.aside.is_empty() else data.aside.kind


func board() -> int:
	return Campaign.board_at(place().seat)


## The puzzle state of the try, rebuilt from its ordered pulls.
func state() -> Dictionary:
	return Rules.replay(board(), place().entry, place().pulls)


func vault() -> int:
	return data.hauls.reduce(func(sum: int, haul: int) -> int: return sum + haul, 0)


## The most a trip can bring home, or his own haul from an older build that paid more.
func haul_goal(trip: int) -> int:
	return maxi(BALANCE.seed_gold + ROOMS * (BALANCE.survival + BALANCE.third_star), data.hauls[trip])


func vault_goal() -> int:
	return range(TRIPS).reduce(func(sum: int, trip: int) -> int: return sum + haul_goal(trip), 0)


func stars(board_id: int) -> int:
	return data.stars.get(str(board_id), 0)


## True when a room was won before, or this try already used a pin that a new
## player does not see.
func knows(board_id: int, pulls: Array) -> bool:
	return stars(board_id) > 0 or Progress.best(board_id) > 0 or pulls.any(func(id: String) -> bool: return id in Rules.EXTRA.get(board_id, []) or id in Extras.TRAPS.get(board_id, []))


func has_find(board_id: int) -> bool:
	return data.finds.has(str(board_id))


## True when a win here can still raise the stars of the room: always on a trip, and
## beside it once the room has been won.
func pays_stars() -> bool:
	return data.aside.is_empty() or stars(board()) > 0


## What a win of this try would miss a star for: "mistake", "hint", or both.
static func flaws(here: Dictionary) -> Array:
	return (["mistake"] if here.get("failures", 0) > 0 else []) + (["hint"] if here.hint > 0 else [])


## True while the first hint would cost the star for a win without one.
func hint_costs_star() -> bool:
	return place().hint == 0 and pays_stars() and (data.aside.is_empty() or stars(board()) < 3)


## What the next mistake would cost, never more than the pouch holds.
func at_stake() -> int:
	return mini(data.run.pouch, BALANCE.first_failure if data.run.failures == 0 else BALANCE.later_failure)


## Rooms left on the way to the next vault, this one included.
func rooms_left() -> int:
	return ROOMS - (data.run.seat - 1) % ROOMS - int(data.run.status == "won")


func has_escort() -> bool:
	var s := state()
	return s.status == "playing" and s.fox == "riding"


## Price of the next hint now. The pouch may hold less.
func hint_price() -> int:
	if mode() != "scored" or place().hint >= 2:
		return 0
	return mini(data.run.pouch, BALANCE.clue if place().hint == 0 else BALANCE.reveal)


## Gold from the bonus rooms. It counts for the finishes, never for a haul.
func bonus_gold() -> int:
	return data.bonus.won.values().reduce(func(sum: int, gold: int) -> int: return sum + gold, 0)


## Gold that a bonus room has paid, 0 while it was never won.
func bonus_won(id: int) -> int:
	return data.bonus.won.get(str(id), 0)


## The bonus room that comes before the next level, or 0. It is offered once
## after its level in every trip, until it has been won. beside looks at the trip
## itself while somebody practises.
func bonus_due(beside := false) -> int:
	var run: Dictionary = data.run
	var id := BonusRules.after(run.seat)
	if id == 0 or mode() != "scored" and not beside or run.status != "won" or bonus_won(id) > 0 or data.bonus.left == _bonus_stamp():
		return 0
	return id


func is_unlocked(finish: String) -> bool:
	return vault() + bonus_gold() >= BALANCE.finish_at[FINISHES.find(finish)]


func wears(finish: String) -> bool:
	return is_unlocked(finish) and finish not in data.plain


## --- One try ------------------------------------------------------------------

## Pull a control. Returns the next stable state, already saved with everything it
## costs or earns, or the state it was given when nothing happened.
func pull(before: Dictionary, pin: String) -> Dictionary:
	if place().status != "playing":
		return before
	var next := Rules.apply_pin(before, pin)
	if next == before:
		return before
	var draft := data.duplicate(true)
	var here: Dictionary = draft.run if draft.aside.is_empty() else draft.aside
	here.pulls.append(pin)
	here.event += 1
	here.status = next.status
	if next.status == "lost":
		if not draft.aside.is_empty():
			here.failures = here.get("failures", 0) + 1
		_close(here, "lost", _charge(here) if draft.aside.is_empty() else 0)
		here.receipt.fox_lost = before.fox in ["riding", "available"] and here.entry == "riding"
		_collect(draft, here, next)
	elif next.status == "won":
		if draft.aside.is_empty():
			_award(draft, next)
		else:
			_finish_aside(draft, next)
	if not _commit(draft):
		return before
	if next.status == "won":
		_tell_progress(place())
	return next


## A disaster that is new goes into the album with the pull that caused it, scored
## or practised. It is never taken out and never pays anything.
func _collect(draft: Dictionary, here: Dictionary, next: Dictionary) -> void:
	var tape := Album.recipe(next.level, here.entry, here.pulls, next.reason)
	if not tape.is_empty() and not draft.album.has(tape.id):
		draft.album[tape.id] = tape
		here.receipt.disaster = tape.id


## The long version of a disaster has been seen on the board.
func saw_encore(id: String) -> bool:
	if not data.album.has(id) or data.album[id].get("variant") == "encore":
		return true
	var draft := data.duplicate(true)
	draft.album[id].variant = "encore"
	return _commit(draft)


## Start the room again. After a mistake that is free, the mistake was paid for.
## In the middle of a try it counts as giving up. A won room can only be practised.
func retry() -> bool:
	var draft := data.duplicate(true)
	var here: Dictionary = draft.run if draft.aside.is_empty() else draft.aside
	if here.status == "won":
		if draft.aside.is_empty():
			draft.aside = _aside("practice", here.seat, "none")
			return _commit(draft)
		# Once more from the start, for the stars as well.
		here.failures = 0
		here.hint = 0
	elif here.status == "playing":
		if here.pulls.is_empty():
			return true
		if draft.aside.is_empty():
			_charge(here)
		else:
			here.failures = here.get("failures", 0) + 1
	if here.pulls.size() > 0 and Campaign.board_at(here.seat) != 108:
		here.entry = "none"
	if draft.aside.get("kind", "") == "rescue" and here.entry == "none":
		here.seat = FOX_START
	_fresh_try(here)
	return _commit(draft)


## Go on after a win. Returns next, trip, done when the campaign is over, back
## when a side room is finished, or an empty string.
func advance() -> String:
	var draft := data.duplicate(true)
	if not draft.aside.is_empty():
		var beside: Dictionary = draft.aside
		if beside.status != "won":
			return ""
		if beside.kind == "rescue" and beside.receipt.carry == "riding" and beside.seat < FOX_START + 2:
			beside.seat += 1
			beside.entry = "riding"
			beside.failures = 0
			beside.hint = 0
			_fresh_try(beside)
			return "next" if _commit(draft) else ""
		draft.aside = {}
		return "back" if _commit(draft) else ""
	var run: Dictionary = draft.run
	if run.status != "won":
		return ""
	if run.seat == Campaign.ORDER.size():
		return "done"
	if run.banked:
		draft.run = _trip(draft, run.trip + 1)
		return "trip" if _commit(draft) else ""
	run.seat += 1
	run.entry = run.receipt.carry
	run.failures = 0
	run.hint = 0
	_fresh_try(run)
	return "next" if _commit(draft) else ""


## Buy the next hint: 1 the clue, 2 the move. Paid once per room and trip.
func buy_hint() -> bool:
	var draft := data.duplicate(true)
	var here: Dictionary = draft.run if draft.aside.is_empty() else draft.aside
	if here.hint >= 2 or here.status != "playing":
		return false
	if draft.aside.is_empty():
		here.pouch -= hint_price()
	here.hint += 1
	here.event += 1
	return _commit(draft)


## --- Trips and side rooms -----------------------------------------------------

## Leave the running trip and begin another at its first room.
func start_trip(trip: int) -> bool:
	var draft := data.duplicate(true)
	draft.aside = {}
	draft.run = _trip(draft, trip)
	if not _commit(draft):
		return false
	Progress.set_current(data.run.seat)
	return true


## True when starting another trip throws gold or a passenger away.
func has_open_trip() -> bool:
	return not data.run.banked and not (data.run.credited.is_empty() and data.run.failures == 0 and data.run.pulls.is_empty())


## Go on scored at an open room that was never finished, for a player whose trip
## stands further back. Rooms that are skipped stay without any credit.
func resume_at(seat: int) -> bool:
	var draft := data.duplicate(true)
	draft.aside = {}
	var run: Dictionary = draft.run
	if run.trip == (seat - 1) / ROOMS and seat > run.seat and not run.banked:
		run.seat = seat
		run.entry = "none"
		run.failures = 0
		run.hint = 0
		_fresh_try(run)
	else:
		draft.run = _trip(draft, (seat - 1) / ROOMS, seat)
	if not _commit(draft):
		return false
	Progress.set_current(seat)
	return true


## Open one room directly with a fresh trip, for tests and pictures only.
func jump(seat: int, entry := "none") -> void:
	var draft := data.duplicate(true)
	draft.aside = {}
	draft.run = _trip(draft, (seat - 1) / ROOMS, seat)
	if entry != "none" and Campaign.board_at(seat) != 108:
		draft.run.entry = entry
	_commit(draft)


func practise(seat: int) -> bool:
	var draft := data.duplicate(true)
	draft.aside = _aside("practice", seat, "none")
	return _commit(draft)


## Rooms 8 to 10 once more, only for the fox.
func rescue() -> bool:
	var draft := data.duplicate(true)
	draft.aside = _aside("rescue", FOX_START, "available")
	return _commit(draft)


func leave_aside() -> bool:
	var draft := data.duplicate(true)
	draft.aside = {}
	return _commit(draft)


## Wear a finish or put it away.
func wear(finish: String, on: bool) -> bool:
	if not is_unlocked(finish):
		return false
	var draft := data.duplicate(true)
	draft.plain.erase(finish)
	if not on:
		draft.plain.append(finish)
	return _commit(draft)


## --- Bonus rooms --------------------------------------------------------------

## A bonus room was won. Only the first win pays, and it is paid at once.
func win_bonus(id: int, gold: int) -> bool:
	if bonus_won(id) > 0:
		return true
	var draft := data.duplicate(true)
	draft.bonus.won[str(id)] = maxi(gold, 1)
	return _commit(draft)


## Go on without it, whether it was tried or not. It costs nothing.
func leave_bonus() -> bool:
	var draft := data.duplicate(true)
	draft.bonus.left = _bonus_stamp()
	return _commit(draft)


func _bonus_stamp() -> String:
	return "%d-%d" % [data.run.id, data.run.seat]


## The part of the save that the bonus rooms use. Saves from before 0.20.0 have none.
static func _sound_bonus(saved: Variant) -> Dictionary:
	var sound := {"won": {}, "left": ""}
	if saved is Dictionary and saved.get("won") is Dictionary:
		for id in range(1, BonusRules.rooms().size() + 1):
			var gold: Variant = saved.won.get(str(id))
			if gold is int and gold > 0:
				sound.won[str(id)] = mini(gold, BALANCE.bonus_win + BALANCE.bonus_speed)
		if saved.get("left") is String:
			sound.left = saved.left
	return sound


## Write the same truth again, after the storage had been full.
func save_again() -> bool:
	return _commit(data.duplicate(true))


## --- Inside a transaction -----------------------------------------------------

## Take the debit of one failed try from the pouch.
func _charge(run: Dictionary) -> int:
	var debit := mini(run.pouch, BALANCE.first_failure if run.failures == 0 else BALANCE.later_failure)
	run.pouch -= debit
	run.failures += 1
	return debit


func _close(here: Dictionary, kind: String, debit: int) -> void:
	here.receipt = {
		"kind": kind, "event": "%d-%d-%d-%d" % [here.id, here.seat, here.attempt, here.event],
		"debit": debit, "pouch": here.pouch, "stars": 0, "flaws": [], "find": false, "fox": "none", "carry": "none",
		"gold": 0, "fox_lost": false, "bank": {},
	}


## The first win of this room in this trip: gold, stars, finds, and the bank.
func _award(draft: Dictionary, next: Dictionary) -> void:
	var run: Dictionary = draft.run
	var id := str(next.level)
	if id in run.credited:
		return
	_close(run, "won", 0)
	var earned := _stars_for(run, next)
	var gold: int = BALANCE.survival + BALANCE.third_star * int(earned == 3)
	run.pouch += gold
	run.credited.append(id)
	_fill_receipt(run, next, earned, gold)
	draft.stars[id] = maxi(draft.stars.get(id, 0), earned)
	if Rules.has_diamond(next):
		draft.finds[id] = true
	_stamp(draft, next)
	if run.seat % ROOMS == 0:
		var best: int = draft.hauls[run.trip]
		var credit := maxi(0, run.pouch - best)
		draft.hauls[run.trip] = best + credit
		run.banked = true
		run.receipt.bank = {"haul": run.pouch, "best": best + credit, "credit": credit}


## Nothing here is worth gold. A room that was won before keeps the better stars of
## the two wins and its hidden find. A rescued fox is home for good.
func _finish_aside(draft: Dictionary, next: Dictionary) -> void:
	var beside: Dictionary = draft.aside
	var id := str(next.level)
	_close(beside, "won", 0)
	_fill_receipt(beside, next, _stars_for(beside, next), 0)
	if draft.stars.get(id, 0) > 0:
		beside.receipt["more"] = beside.receipt.stars > draft.stars[id]
		draft.stars[id] = maxi(draft.stars[id], beside.receipt.stars)
		if Rules.has_diamond(next):
			draft.finds[id] = true
	if beside.kind == "rescue":
		_stamp(draft, next)


static func _stars_for(here: Dictionary, next: Dictionary) -> int:
	var missed := flaws(here)
	return Rules.stars(next, "mistake" not in missed, "hint" not in missed)


func _fill_receipt(here: Dictionary, next: Dictionary, earned: int, gold: int) -> void:
	here.receipt.merge({
		"pouch": here.pouch, "stars": earned, "flaws": flaws(here), "find": Rules.has_diamond(next),
		"fox": next.fox, "gold": gold, "carry": "riding" if next.fox == "riding" else "none",
	}, true)


func _stamp(draft: Dictionary, next: Dictionary) -> void:
	if next.fox == "shelter":
		draft.shelter = true
	elif next.fox == "reunion":
		draft.reunion = true


func _fresh_try(here: Dictionary) -> void:
	here.pulls = []
	here.status = "playing"
	here.receipt = {}
	here.attempt += 1
	if Campaign.board_at(here.seat) == 108:
		here.entry = "available"


func _trip(draft: Dictionary, trip: int, seat := 0) -> Dictionary:
	draft.last_id += 1
	var first := trip * ROOMS + 1
	var at := first if seat == 0 else seat
	return {
		"kind": "scored", "id": draft.last_id, "trip": trip, "seat": at, "pouch": BALANCE.seed_gold if at == first else 0,
		"credited": [], "failures": 0, "hint": 0, "attempt": 1, "event": 0, "pulls": [],
		"entry": "available" if Campaign.board_at(at) == 108 else "none", "status": "playing", "receipt": {},
		"banked": false, "balance": BALANCE.revision,
	}


func _aside(kind: String, seat: int, entry: String) -> Dictionary:
	return {
		"kind": kind, "id": 0, "seat": seat, "pouch": 0, "hint": 0, "failures": 0, "attempt": 1, "event": 0, "pulls": [],
		"entry": "available" if Campaign.board_at(seat) == 108 else entry, "status": "playing", "receipt": {},
	}


func _commit(draft: Dictionary) -> bool:
	unsaved = not SaveStore.write(file(), draft)
	if unsaved:
		return false
	data = draft
	return true


## The older file keeps the fewest pulls and the place, as every build before.
## Writing it twice changes nothing.
func _tell_progress(here: Dictionary) -> void:
	var id := Campaign.board_at(here.seat)
	if here.kind == "scored":
		Progress.record(id, here.pulls.size())
		var next := Campaign.next(here.seat)
		if next > 0:
			Progress.set_current(next)
	elif here.kind == "practice":
		Progress.record(id, here.pulls.size(), false)


## A save from before the expeditions. Every finished board has one proven star,
## whatever else it may have had is unknown. The place stays exactly the same.
func _carry_over() -> Dictionary:
	var fresh := {
		"last_id": 0, "stars": {}, "before": {}, "finds": {}, "hauls": [0, 0, 0, 0], "shelter": false, "reunion": false,
		"plain": [], "aside": {}, "bonus": _sound_bonus(null), "album": {},
	}
	for id in Campaign.ORDER:
		if Progress.best(id) > 0:
			fresh.stars[str(id)] = 1
			fresh.before[str(id)] = true
	var seat := Progress.current()
	fresh.run = _trip(fresh, (seat - 1) / ROOMS, seat)
	return fresh


## The amber left the game in 0.33.0 with the fifteen rings that only moved it. A try
## of an older save goes on without those pulls. If it then stands somewhere else,
## the room starts again, and that costs nothing. What was won stays won.
static func _lay_down(saved: Dictionary) -> void:
	for name: String in ["run", "aside"]:
		var here: Variant = saved.get(name)
		if not here is Dictionary or not _has(here, ["seat", "pulls", "entry", "status", "receipt", "attempt"]):
			continue
		if not here.pulls is Array or not here.entry is String or not Campaign.is_playable(here.seat):
			continue
		var id := Campaign.board_at(here.seat)
		if here.pulls.all(func(pin: Variant) -> bool: return pin in Rules.pins(id)) and Rules.replay(id, here.entry, here.pulls).status == here.status:
			here.pulls = Rules.still_do(id, here.entry, here.pulls)
			continue
		if not here.pulls.all(func(pin: Variant) -> bool: return pin in Rules.pins(id) or pin in Rules.RETIRED.get(id, [])):
			# Nothing of ours. _mend looks after that.
			continue
		here.pulls = Rules.still_do(id, here.entry, here.pulls)
		if Rules.replay(id, here.entry, here.pulls).status == here.status or here.status == "won":
			continue
		if here.status == "lost" and id != 108:
			here.entry = "none"
		here.pulls = []
		here.status = "playing"
		here.receipt = {}
		here.attempt += 1


## Mend what a snapshot may lack, so that one bad part never costs the rest. What
## is kept forever is checked piece by piece. A trip that cannot be replayed is
## started again in the same room with the same pouch.
func _mend(saved: Dictionary) -> Dictionary:
	var sound := _carry_over()
	for name: String in ["last_id", "stars", "before", "finds", "hauls", "shelter", "reunion", "plain"]:
		if saved.has(name) and typeof(saved[name]) == typeof(sound[name]):
			sound[name] = saved[name]
	if sound.hauls.size() != TRIPS:
		sound.hauls = [0, 0, 0, 0]
	sound.bonus = _sound_bonus(saved.get("bonus"))
	sound.album = Album.sound_pages(saved.get("album"))
	var run: Variant = saved.get("run")
	if run is Dictionary and _has(run, ["trip", "seat", "pouch"]) and Campaign.is_playable(run.seat) and run.trip == (run.seat - 1) / ROOMS:
		sound.run = _trip(sound, run.trip, run.seat)
		sound.run.pouch = maxi(run.pouch, 0)
		sound.run.credited = run.get("credited", [])
	return sound


## A snapshot that every method can work with as it is.
static func _sound(saved: Dictionary) -> bool:
	if not _has(saved, ["last_id", "stars", "before", "finds", "hauls", "shelter", "reunion", "plain", "aside", "run"]):
		return false
	if not saved.hauls is Array or saved.hauls.size() != TRIPS or not saved.run is Dictionary or not saved.aside is Dictionary:
		return false
	for here: Dictionary in [saved.run] + ([] if saved.aside.is_empty() else [saved.aside]):
		if not _has(here, ["kind", "id", "seat", "pouch", "hint", "attempt", "event", "pulls", "entry", "status", "receipt"]):
			return false
		if not Campaign.is_playable(here.seat) or here.pouch < 0:
			return false
		# The pulls have to lead to the status that was saved with them.
		if Rules.replay(Campaign.board_at(here.seat), here.entry, here.pulls).status != here.status:
			return false
	return _has(saved.run, ["trip", "credited", "failures", "banked"])


static func _has(part: Dictionary, names: Array) -> bool:
	return names.all(func(name: String) -> bool: return part.has(name))
