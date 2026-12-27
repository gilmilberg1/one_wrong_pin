class_name ExpeditionRules
extends RefCounted
## The puzzle rules of the expeditions: the original reducer, a fox who may come
## along, and five rooms where a one-use thing can be sent somewhere else.
##
## Still pure and deterministic. Every original run ends exactly as it did, which
## tests/check_expedition_rules.gd replays. States must never be edited by the
## caller. Keys of a state:
##   level, open, status, reason, teeth   as in rescue_rules.gd
##   marks    sorted flags of things that happened at the right moment. The sorted
##            list of open pins alone cannot tell "basket, bait" from "bait, basket"
##   diamond  true once the hidden find is with them. It counts on a win only
##   fox      none, available, riding, camp, shelter or reunion

const Old := preload("rescue_rules.gd")

## New controls by board. The other boards have none.
const EXTRA := {
	14: ["tray", "echo"], 108: ["sling"], 109: ["basket"], 110: ["mill"],
	114: ["weir"], 115: ["shunt"], 120: ["haul"],
}
## Controls that saves of older builds may still name. They only moved the amber,
## which is no longer in the game.
const RETIRED := {
	13: ["pan"], 15: ["net"], 106: ["bag"], 17: ["chute"], 110: ["wash"], 111: ["pocket"], 112: ["scoop"],
	113: ["pouch"], 114: ["sieve"], 115: ["basket"], 16: ["skim"], 117: ["hook"], 118: ["rope"], 119: ["locker"], 120: ["parcel"],
}
## Controls that lead to a hidden find. Hints never point at them.
const SECRET := {14: "echo", 110: "mill", 115: "shunt", 120: "haul"}
## A silver ring of a way beside the rescue. Hints leave it alone too, until somebody
## has taken that way.
const BESIDE := {114: "weir"}
## Rooms the fox can be part of.
const FOX_ROOMS := [108, 109, 110]
## Losses that only exist here, by the reducer's own reasons for all others.
const NEW_REASONS := ["wheel_not_turned", "trough_is_dry", "beast_broke_the_trap", "cart_hit_the_bars"]


## All controls of a board, original ones first.
static func pins(level: int) -> Array:
	return Old.PINS[level] + EXTRA.get(level, [])


## A fresh state. passenger is who arrives with the miner: none or riding. Room 8
## always has the fox waiting, whatever is passed.
static func initial(level: int, passenger := "none") -> Dictionary:
	var s := Old.initial(level)
	s.marks = []
	s.diamond = false
	s.fox = "available" if level == 108 else (passenger if level in FOX_ROOMS else "none")
	return s


## True when a control can be pulled now. A control that is not revealed yet or
## was folded away takes no pull, no gear tooth and no hint.
static func available(s: Dictionary, pin: String) -> bool:
	var p: Array = s.open
	if s.status != "playing" or pin in p or pin not in pins(s.level):
		return false
	match int(s.level):
		14:
			if pin == "echo":
				return "stop" in p and "key" in p
			if pin == "tray":
				return "echo" in p
		108:
			if pin == "sling":
				return "water" not in p
		109:
			if pin == "basket":
				return s.fox == "riding" and "cage" not in p
		110:
			if pin == "mill":
				return "water" not in p and "switch" not in p and "shield" not in p
			if pin == "switch" or pin == "shield":
				return "mill" not in p
		114:
			if pin == "weir":
				return "water" not in p and "drain" not in p
			if pin == "bucket" or pin == "tip":
				return "weir" not in p
		115:
			if pin == "shunt":
				return "cart" not in p and "bait" not in p and "rocks" not in p and "cage" not in p
			if pin == "cage":
				return "bell_struck" not in s.marks
		120:
			if pin == "haul":
				return "scout" in p and "key" not in p
	return true


## Pull a control. Anything that is not available is a no-op.
static func apply_pin(previous: Dictionary, pin: String) -> Dictionary:
	if not available(previous, pin):
		return previous.duplicate(true)
	var s: Dictionary
	if pin in EXTRA.get(previous.level, []):
		s = previous.duplicate(true)
		s.open.append(pin)
		s.open.sort()
	else:
		s = _reroute(previous, pin)
		if s.is_empty():
			s = Old.apply_pin(previous, pin)
	if s.status != "lost":
		_follow(s, pin)
	else:
		# Nobody is hurt and nothing is carried out of a lost room.
		s.fox = "none"
	return s


## Original controls whose load was sent somewhere else. An empty result means
## that the original rule holds.
static func _reroute(previous: Dictionary, pin: String) -> Dictionary:
	var before: Array = previous.open
	var s := previous.duplicate(true)
	s.open.append(pin)
	s.open.sort()
	match int(s.level):
		110:
			if pin == "water" and "mill" in before:
				return s
			if pin == "gate" and "mill" in before and "bridge" not in before:
				if "water" not in before:
					return _loss(s, "wheel_not_turned")
				s.status = "won"
				return s
		114:
			if pin == "gate" and "weir" in before:
				if "water" not in before:
					return _loss(s, "trough_is_dry")
				s.status = "won"
				return s
		115:
			if "shunt" in before:
				if pin == "rocks":
					return _loss(s, "smashed_road")
				if pin == "cart":
					if "bait" not in before:
						return _loss(s, "beast_broke_the_trap")
					if "cage" in before:
						return _loss(s, "cart_hit_the_bars")
					return s
				if pin == "gate" and "bell_struck" in s.marks:
					s.status = "won"
					return s
	return {}


## The hidden finds and the fox after a pull that did not lose.
static func _follow(s: Dictionary, pin: String) -> void:
	var p: Array = s.open
	match int(s.level):
		14:
			if pin == "tray":
				s.diamond = true
		108:
			if pin == "sling":
				s.fox = "riding" if "raft" in p else "camp"
			elif pin == "water" and s.fox == "available":
				s.fox = "camp"
		109:
			if pin == "basket":
				if "bait" in p:
					_mark(s, "basket")
				else:
					s.fox = "camp"
			elif pin == "cage" and "basket" not in s.marks and s.fox == "riding":
				s.fox = "camp"
		110:
			if s.status == "won":
				s.diamond = "mill" in p
				if s.fox == "riding":
					s.fox = "reunion" if "switch" in p or "mill" in p else "shelter"
		115:
			if pin == "cart" and "shunt" in p:
				_mark(s, "bell_struck")
				s.diamond = true
		120:
			if pin == "partner" and "haul" in p:
				s.diamond = true


static func _mark(s: Dictionary, mark: String) -> void:
	if mark not in s.marks:
		s.marks.append(mark)
		s.marks.sort()


static func _loss(s: Dictionary, reason: String) -> Dictionary:
	s.status = "lost"
	s.reason = reason
	return s


## --- What a finished room is worth -------------------------------------------

static func has_diamond(s: Dictionary) -> bool:
	return s.status == "won" and s.diamond


## True when the fox found a safe place, or the room has none. It has a badge of its
## own and decides no star.
static func passengers_safe(s: Dictionary) -> bool:
	match int(s.level):
		108, 109:
			return s.fox == "riding"
		110:
			return s.fox == "shelter" or s.fox == "reunion"
	return true


## Stars of one attempt: one for the rescue, one more without a mistake, and one more
## without a hint. The last two do not depend on each other.
static func stars(s: Dictionary, faultless: bool, unaided: bool) -> int:
	return 1 + int(faultless) + int(unaided) if s.status == "won" else 0


## --- Hints --------------------------------------------------------------------

## Two positions are the same only when everything that can still matter is.
static func key(s: Dictionary) -> String:
	return "%s|%s|%d|%s|%s" % [",".join(s.open), ",".join(s.marks), s.get("teeth", 0), s.diamond, s.fox]


## How good a win is for a hint: the fox first, then a hidden find.
static func _rank(s: Dictionary) -> int:
	var friend := 0
	if s.level in FOX_ROOMS and passengers_safe(s):
		friend = 2 if s.fox == "reunion" else 1
	return friend * 2 + int(s.diamond)


## The best that can still happen from here, found breadth first.
##   path   shortest way there. Empty when no rescue is left
##   goal   fox, find, exit or none. A find only counts once its way was begun
##   state  the state at the end of that way
## With secrets the search may use every control. The game asks for that only to
## know whether it has to keep something to itself.
## without lists controls that the board does not show.
static func plan(start: Dictionary, secrets := false, without: Array = []) -> Dictionary:
	var hidden: Array = without.duplicate()
	if not secrets and SECRET.has(start.level):
		hidden.append(SECRET[start.level])
	if BESIDE.has(start.level):
		hidden.append(BESIDE[start.level])
	var queue: Array = [start]
	var ways: Array = [[]]
	var seen := {key(start): true}
	var best := -1
	var result := {"path": [], "goal": "none", "state": start}
	var top := (4 if start.level == 110 else 2) if start.level in FOX_ROOMS else 0
	if SECRET.has(start.level) and (secrets or SECRET[start.level] in start.open):
		top += 1
	var cursor := 0
	while cursor < queue.size():
		var s: Dictionary = queue[cursor]
		var way: Array = ways[cursor]
		cursor += 1
		if s.status == "won":
			var rank := _rank(s)
			if rank > best:
				best = rank
				result = {"path": way, "goal": "exit", "state": s}
				if rank >= top:
					break
			continue
		for pin: String in pins(s.level):
			if pin in hidden or not available(s, pin):
				continue
			var next := apply_pin(s, pin)
			if next.status == "lost":
				continue
			var name := key(next)
			if seen.has(name):
				continue
			seen[name] = true
			queue.append(next)
			ways.append(way + [pin])
	if best >= 0:
		result.goal = "fox" if best >= 2 else ("find" if best == 1 else "exit")
	return result


## A shortest way that meets a condition on the final state, over all controls.
static func find(start: Dictionary, wanted: Callable) -> Array:
	var queue: Array = [[start, []]]
	var seen := {}
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		var s: Dictionary = entry[0]
		if s.status == "won" and wanted.call(s):
			return entry[1]
		var name := key(s)
		if s.status != "playing" or seen.has(name):
			continue
		seen[name] = true
		for pin: String in pins(s.level):
			if available(s, pin):
				queue.append([apply_pin(s, pin), entry[1] + [pin]])
	return []


## Rebuild a state from its ordered pulls.
static func replay(level: int, passenger: String, pulled: Array) -> Dictionary:
	var s := initial(level, passenger)
	for pin: String in pulled:
		s = apply_pin(s, pin)
	return s


## The pulls of a save that still do something. Rings that were taken out of the
## game since then, or that show later now, did no more than move the amber.
static func still_do(level: int, passenger: String, pulled: Array) -> Array:
	var s := initial(level, passenger)
	var kept := []
	for pin: String in pulled:
		if level == 110 and pin == "water" and "wash" in pulled.slice(0, pulled.find(pin)):
			# Another pipe took it over the upper deck, where it met no fire.
			continue
		var next := apply_pin(s, pin)
		if next != s:
			kept.append(pin)
		s = next
	return kept


## A shortest way to a loss, for the album.
static func way_to(level: int, passenger: String, reason: String) -> Array:
	var queue: Array = [[initial(level, passenger), []]]
	while not queue.is_empty():
		var entry: Array = queue.pop_front()
		for pin: String in pins(level):
			if not available(entry[0], pin):
				continue
			var next := apply_pin(entry[0], pin)
			if next.reason == reason:
				return entry[1] + [pin]
			queue.append([next, entry[1] + [pin]])
	return []
