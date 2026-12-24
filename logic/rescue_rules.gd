extends RefCounted
## Pure, deterministic reference rules for the pull-pin puzzles.
## Use initial(level), then apply_pin(state, pin_id). Never edit a returned
## state's "open" list. Compare successive states to schedule visual effects.
## All IDs are semantic names, independent of the screen coordinates.

const PINS := {
	101: ["gate"],
	102: ["water", "gate"],
	13: ["water", "lava", "gate"],
	14: ["stop", "key", "gate"],
	15: ["rocks", "bridge", "gate"],
	16: ["water", "lava", "water_in", "water_out", "lava_in", "lava_out",
		"basin", "drain", "hero", "chest"],
	17: ["water", "lava", "left", "right"]
}

## Return a fresh state. A terminal status freezes all future input.
static func initial(level: int) -> Dictionary:
	assert(PINS.has(level), "Unknown level")
	return {"level": level, "open": [], "status": "playing", "reason": ""}

## Pull an available pin once. Invalid, repeated and post-game pulls are no-ops.
## Open IDs are kept sorted so equivalent stable positions share a search key.
static func apply_pin(previous: Dictionary, pin: String) -> Dictionary:
	var s: Dictionary = previous.duplicate(true)
	var level: int = s.level
	if s.status != "playing" or not PINS[level].has(pin) or pin in s.open:
		return s
	s.open.append(pin)
	s.open.sort()
	var p: Array = s.open
	match level:
		101:
			s.status = "won"
		102:
			if pin == "gate":
				if "water" not in p:
					return _loss(s, "glowing_channel")
				s.status = "won"
		13:
			if pin == "water" and "lava" not in p:
				return _loss(s, "solid_plug_above_crocodile")
			if pin == "gate":
				if "lava" not in p:
					return _loss(s, "crocodile")
				if "water" not in p:
					return _loss(s, "hot_trench")
				s.status = "won"
		14:
			if "stop" not in p:
				return _loss(s, "crusher_passed_stop_slot")
			if pin == "gate":
				if "key" not in p:
					return _loss(s, "one_way_gate_without_key")
				s.status = "won"
		15:
			if "bridge" in p:
				return _loss(s, "bridge_collapsed")
			if pin == "gate":
				if "rocks" not in p:
					return _loss(s, "troll")
				s.status = "won"
		16:
			return _resolve_sluices(s)
		17:
			if "lava" in p:
				return _loss(s, "landing_buried" if "water" in p else "landing_flooded")
			if "water" not in p:
				return _loss(s, "overheated_landing")
			if "left" in p and "right" in p:
				s.status = "won"
	return s

## Resolve directed flow after each pull. Inlet shutters and source pins
## commute. The bypasses are safe while their corresponding shaft is empty.
## An early open basin spills the first unmixed material. The bridge slab
## needs the bottom support. Both outer gate openings are needed for escape.
static func _resolve_sluices(s: Dictionary) -> Dictionary:
	var p: Array = s.open
	for material in ["water", "lava"]:
		if material in p and material + "_out" in p and not (material + "_in" in p):
			return _loss(s, material + "_bypass")
	var wet: bool = "water" in p and "water_in" in p
	var hot: bool = "lava" in p and "lava_in" in p
	if "drain" in p:
		return _loss(s, "missing_bridge_support")
	if "basin" in p and wet != hot:
		return _loss(s, "unmixed_spill")
	if "hero" in p:
		if not (wet and hot and "basin" in p):
			return _loss(s, "gap")
		if "chest" not in p:
			return _loss(s, "bridge_expires_at_closed_gate")
		s.status = "won"
	return s

## Record an irreversible failure with a stable UI localization key.
static func _loss(s: Dictionary, reason: String) -> Dictionary:
	s.status = "lost"
	s.reason = reason
	return s

## Breadth-first search from any stable position. The first element of a
## nonempty result is a valid hint. An empty path means already won or stuck.
static func shortest(start: Dictionary) -> Array:
	var queue := [[start, []]]
	var seen := {}
	var cursor := 0
	while cursor < queue.size():
		var entry: Array = queue[cursor]
		cursor += 1
		var s: Dictionary = entry[0]
		var path: Array = entry[1]
		if s.status == "won":
			return path
		if s.status != "playing":
			continue
		var key := str(s.open)
		if seen.has(key):
			continue
		seen[key] = true
		for pin in PINS[s.level]:
			if pin not in s.open:
				queue.append([apply_pin(s, pin), path + [pin]])
	return []
