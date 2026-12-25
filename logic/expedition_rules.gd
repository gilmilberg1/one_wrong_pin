class_name ExpeditionRules
extends RefCounted
## The puzzle rules of the expeditions: the original reducer plus one new control
## per room, an amber relic, a fox who may come along, and five rooms where a
## one-use thing can be sent somewhere else.
##
## Still pure and deterministic. Every original run ends exactly as it did, which
## tests/check_expedition_rules.gd replays. States must never be edited by the
## caller. Keys of a state:
##   level, open, status, reason, teeth   as in rescue_rules.gd
##   marks    sorted flags of things that happened at the right moment. The sorted
##            list of open pins alone cannot tell "basket, bait" from "bait, basket"
##   relic    waiting, held or missed
##   diamond  true once the hidden find is with them. It counts on a win only
##   fox      none, available, riding, camp, shelter or reunion

const Old := preload("rescue_rules.gd")

## New controls by board. Boards 101 and 102 need none.
const EXTRA := {
	13: ["pan"], 15: ["net"], 14: ["tray", "echo"], 106: ["bag"], 17: ["chute"],
	108: ["sling"], 109: ["basket"], 110: ["wash", "mill"], 111: ["pocket"],
	112: ["scoop"], 113: ["pouch"], 114: ["sieve", "weir"], 115: ["basket", "shunt"],
	16: ["skim"], 117: ["hook"], 118: ["rope"], 119: ["locker"], 120: ["parcel", "haul"],
}
## Controls that lead to a hidden find. Hints never point at them.
const SECRET := {14: "echo", 110: "mill", 115: "shunt", 120: "haul"}
## Rooms the fox can be part of.
const FOX_ROOMS := [108, 109, 110]
## Losses that only exist here, by the reducer's own reasons for all others.
const NEW_REASONS := ["wheel_not_turned", "trough_is_dry", "beast_broke_the_trap", "cart_hit_the_bars", "key_down_the_shaft"]


## All controls of a board, original ones first.
static func pins(level: int) -> Array:
	return Old.PINS[level] + EXTRA.get(level, [])


## A fresh state. passenger is who arrives with the miner: none or riding. Room 8
## always has the fox waiting, whatever is passed.
static func initial(level: int, passenger := "none") -> Dictionary:
	var s := Old.initial(level)
	s.marks = []
	s.relic = "waiting"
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
				return "stop" in p and "key" in p and "tray" not in p
		108:
			if pin == "sling":
				return "water" not in p
		109:
			if pin == "basket":
				return "cage" not in p
		110:
			var chosen := "wash" in p or "mill" in p
			if pin == "wash" or pin == "mill":
				return not chosen and "water" not in p and "switch" not in p and "shield" not in p
			if pin == "switch" or pin == "shield":
				return not chosen
		114:
			if pin == "weir":
				return "water" not in p and "drain" not in p
			if pin == "bucket" or pin == "tip":
				return "weir" not in p
		115:
			if pin == "shunt":
				return "cart" not in p and "bait" not in p and "rocks" not in p and "cage" not in p
			if pin == "cage" or pin == "basket":
				return "bell_struck" not in s.marks
		118:
			if pin == "rope":
				return "north" in p and "key" not in p
		120:
			if pin == "parcel":
				return "stop" in p and "haul" not in p
			if pin == "haul":
				# One cable. Once it has been spent on the parcel there is none left.
				return "scout" in p and "key" not in p and "parcel" not in p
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
		_pull_extra(s, pin)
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


## What a new control costs before it does anything: the crushers that wait for
## the stop, the scale without its pawl, and a tooth once a fuse burns.
static func _pull_extra(s: Dictionary, _pin: String) -> void:
	var p: Array = s.open
	match int(s.level):
		14:
			if "stop" not in p:
				_loss(s, "crusher_passed_stop_slot")
		112:
			if "catch" not in p:
				_loss(s, "spinning_scale")
		113, 119:
			if s.level == 119 and "stop" not in p:
				_loss(s, "press_came_down")
			elif "fuse" in p:
				s.teeth -= 1
				if s.teeth == 0:
					_loss(s, "blast" if s.level == 113 else "flood_clock_ran_out")


## Original controls whose load was sent somewhere else. An empty result means
## that the original rule holds.
static func _reroute(previous: Dictionary, pin: String) -> Dictionary:
	var before: Array = previous.open
	var s := previous.duplicate(true)
	s.open.append(pin)
	s.open.sort()
	match int(s.level):
		110:
			if pin == "water" and ("wash" in before or "mill" in before):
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
		118:
			if pin == "key" and "rope" in before and "catch" not in before:
				return _loss(s, "key_down_the_shaft")
	return {}


## The relic, the hidden finds and the fox after a pull that did not lose.
static func _follow(s: Dictionary, pin: String) -> void:
	var p: Array = s.open
	var won: bool = s.status == "won"
	match int(s.level):
		101, 102:
			# Bundled with the lesson.
			if won:
				s.relic = "held"
		13:
			if pin == "pan":
				_settle(s, "lava" in p and "water" not in p)
			elif pin == "water":
				_expire(s)
		15:
			if pin == "net" and "rocks" in p:
				_expire(s)
			elif pin == "rocks":
				_settle(s, "net" in p)
		14:
			if pin == "key":
				_settle(s, "tray" in p)
			elif pin == "tray" and "echo" in p:
				s.relic = "held"
				s.diamond = true
		106:
			if pin == "bag":
				_arm(s, "bag", "brake" in p and "ore" not in p)
			elif pin == "ore":
				_settle(s, "bag" in s.marks)
		17:
			if pin == "chute":
				_settle(s, "water" in p and "left" not in p and "right" not in p)
			elif pin == "left" or pin == "right":
				_expire(s)
		108:
			if pin == "sling":
				_settle(s, "raft" in p)
				s.fox = "riding" if "raft" in p else "camp"
			elif pin == "water" and s.fox == "available":
				_expire(s)
				s.fox = "camp"
		109:
			if pin == "basket":
				_settle(s, "bait" in p)
				if "bait" in p:
					_mark(s, "basket")
				elif s.fox == "riding":
					s.fox = "camp"
			elif pin == "cage" and "basket" not in s.marks:
				_expire(s)
				if s.fox == "riding":
					s.fox = "camp"
		110:
			if pin == "water" and "wash" in p:
				_settle(s, "cart" in p and "rocks" not in p)
			elif won:
				var family := "switch" in p or "mill" in p
				if family:
					s.relic = "held"
				s.diamond = "mill" in p
				if s.fox == "riding":
					s.fox = "reunion" if family else "shelter"
		111:
			if pin == "pocket":
				_arm(s, "pocket", "gate" in p and "key" not in p)
			elif pin == "key":
				_settle(s, "pocket" in s.marks)
		112:
			if pin == "scoop":
				_settle(s, "sand" in p and int("left" in p) + int("right" in p) == 1)
		113:
			if pin == "pouch":
				_arm(s, "pouch", "guard" in p and "fuse" not in p)
			elif pin == "fuse" and "pouch" not in s.marks:
				_expire(s)
			elif pin == "trolley":
				_settle(s, "pouch" in s.marks)
		114:
			if pin == "sieve":
				if "weir" in p:
					_arm(s, "sieve", "water" not in p)
				else:
					_arm(s, "sieve", "bucket" in p and "water" in p and "gate" not in p)
			elif pin == "gate" and "sieve" not in s.marks:
				_expire(s)
			elif pin == "tip" or pin == "water" and "weir" in p:
				_settle(s, "sieve" in s.marks)
		115:
			if pin == "basket" and "shunt" not in p:
				_arm(s, "basket", "cart" in p and "cage" in p and "rocks" not in p)
			elif pin == "cart" and "shunt" in p:
				_mark(s, "bell_struck")
				s.relic = "held"
				s.diamond = true
			elif pin == "rocks":
				_settle(s, "basket" in s.marks)
		16:
			var wet := "water" in p and "water_in" in p
			var hot := "lava" in p and "lava_in" in p
			if pin == "skim":
				_settle(s, wet and not hot)
			elif wet and hot:
				_expire(s)
		117:
			if pin == "hook":
				_settle(s, "left" in p and "return" not in p)
			elif pin == "return":
				_expire(s)
		118:
			if pin == "rocks":
				s.relic = "held"
			elif pin == "key":
				_settle(s, "rope" in p)
		119:
			if pin == "locker":
				_arm(s, "locker", "raft" in p and "chain" in p and "fuse" not in p)
			elif pin == "fuse" and "locker" not in s.marks:
				_expire(s)
			elif pin == "flood":
				_settle(s, "locker" in s.marks)
		120:
			if pin == "parcel":
				_settle(s, "key" in p and "partner" not in p)
			elif pin == "partner":
				if "haul" in p:
					s.relic = "held"
					s.diamond = true
				else:
					_expire(s)


## Decide the relic now, unless it was decided before.
static func _settle(s: Dictionary, caught: bool) -> void:
	if s.relic == "waiting":
		s.relic = "held" if caught else "missed"


static func _expire(s: Dictionary) -> void:
	_settle(s, false)


## Hang a catcher. At the wrong moment it is spent for nothing.
static func _arm(s: Dictionary, mark: String, ready: bool) -> void:
	if ready:
		_mark(s, mark)
	else:
		_expire(s)


static func _mark(s: Dictionary, mark: String) -> void:
	if mark not in s.marks:
		s.marks.append(mark)
		s.marks.sort()


static func _loss(s: Dictionary, reason: String) -> Dictionary:
	s.status = "lost"
	s.reason = reason
	return s


## --- What a finished room is worth -------------------------------------------

static func has_treasure(s: Dictionary) -> bool:
	return s.status == "won" and s.relic == "held"


static func has_diamond(s: Dictionary) -> bool:
	return s.status == "won" and s.diamond


## Everybody who has to be safe for the third star. In rooms 8 to 10 that is the
## fox too, also for a miner who came alone. The shelter of room 10 is safe.
static func passengers_safe(s: Dictionary) -> bool:
	match int(s.level):
		108, 109:
			return s.fox == "riding"
		110:
			return s.fox == "shelter" or s.fox == "reunion"
	return true


## Stars of one attempt. clean means no failure and no bought hint in this room.
static func stars(s: Dictionary, clean: bool) -> int:
	if s.status != "won":
		return 0
	if not has_treasure(s):
		return 1
	return 3 if clean and passengers_safe(s) else 2


## --- Hints --------------------------------------------------------------------

## Two positions are the same only when everything that can still matter is.
static func key(s: Dictionary) -> String:
	return "%s|%s|%d|%s|%s|%s" % [",".join(s.open), ",".join(s.marks), s.get("teeth", 0), s.relic, s.diamond, s.fox]


## How good a win is for a hint: the fox first, then the relic.
static func _rank(s: Dictionary) -> int:
	var friend := 0
	if s.level in FOX_ROOMS and passengers_safe(s):
		friend = 2 if s.fox == "reunion" else 1
	return friend * 2 + int(has_treasure(s))


## The best that can still happen from here, found breadth first.
##   path   shortest way there. Empty when no rescue is left
##   goal   fox, relic, exit or none
##   state  the state at the end of that way
## With secrets the search may use every control. The game asks for that only to
## know whether it has to keep something to itself.
## without lists controls that the board does not show.
static func plan(start: Dictionary, secrets := false, without: Array = []) -> Dictionary:
	var hidden: Array = without.duplicate()
	if not secrets and SECRET.has(start.level):
		hidden.append(SECRET[start.level])
	var queue: Array = [start]
	var ways: Array = [[]]
	var seen := {key(start): true}
	var best := -1
	var result := {"path": [], "goal": "none", "state": start}
	var top := (6 if start.level == 110 else 3) if start.level in FOX_ROOMS else 1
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
		result.goal = "fox" if best >= 2 else ("relic" if best == 1 else "exit")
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
