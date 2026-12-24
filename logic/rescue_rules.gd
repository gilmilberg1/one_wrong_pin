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
	17: ["water", "lava", "left", "right"],
	106: ["brake", "ore", "gate", "axle"],
	108: ["raft", "anchor", "water", "gate", "drain"],
	109: ["bait", "cage", "gate", "hatch"],
	110: ["switch", "cart", "rocks", "shield", "water", "gate", "bridge"],
	111: ["dock", "gate", "key", "latch", "floor"],
	112: ["left", "right", "sand", "bell", "catch", "axle"],
	113: ["key", "guard", "fuse", "trolley", "gate", "vent"],
	114: ["bucket", "water", "gate", "tip", "drain", "hook"],
	115: ["bait", "cage", "cart", "rocks", "gate", "bridge"],
	117: ["anchor", "raft", "water", "left", "return", "right", "dock", "drain"],
	118: ["north", "south", "key", "catch", "cart", "rocks", "bell", "exit", "floor"],
	119: ["stop", "raft", "chain", "fuse", "flood", "gate", "key", "lift", "drain"],
	120: ["stop", "bait", "cage", "lava", "water", "scout", "key", "partner",
		"winch", "bridge", "spill"]
}

## Teeth on the gears of boards 113 and 119 when the fuse is lit.
const TEETH := {113: 3, 119: 5}

## Return a fresh state. A terminal status freezes all future input.
static func initial(level: int) -> Dictionary:
	assert(PINS.has(level), "Unknown level")
	var s := {"level": level, "open": [], "status": "playing", "reason": ""}
	if TEETH.has(level):
		s.teeth = TEETH[level]
	return s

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
		106:
			# The loaded cart levels the bridge, and only the catch can hold it.
			if "axle" in p:
				return _loss(s, "span_dropped")
			if pin == "ore" and "brake" not in p:
				return _loss(s, "runaway_cart")
			if pin == "gate":
				if "ore" not in p:
					return _loss(s, "unweighted_bridge")
				s.status = "won"
		108:
			# One surge only. It has to find the raft and the boom in place.
			if "drain" in p:
				return _loss(s, "drained_lock")
			if pin == "water":
				if "raft" not in p:
					return _loss(s, "wasted_surge")
				if "anchor" not in p:
					return _loss(s, "raft_escaped")
			if pin == "gate":
				if "water" not in p:
					return _loss(s, "missed_the_deck")
				s.status = "won"
		109:
			# The fish draws the crocodile in, only the door keeps it there.
			if "hatch" in p:
				return _loss(s, "open_hatch")
			if pin == "cage" and "bait" not in p:
				return _loss(s, "empty_cage")
			if pin == "gate":
				if "cage" not in p:
					return _loss(s, "distracted_crocodile" if "bait" in p else "free_crocodile")
				s.status = "won"
		110:
			# Two ways from one plank. The gate commits him to the rail he sees.
			if "bridge" in p:
				return _loss(s, "plank_removed")
			if pin == "rocks" and "cart" not in p:
				return _loss(s, "plank_smashed")
			if pin == "water" and "shield" not in p:
				return _loss(s, "steam_blast")
			if pin == "gate":
				if "switch" in p and "water" not in p:
					return _loss(s, "hot_bypass")
				if "switch" not in p and "rocks" not in p:
					return _loss(s, "troll_on_the_rail")
				s.status = "won"
		111:
			# The key needs his open pack below it, and the pack needs the lift.
			if "floor" in p:
				return _loss(s, "lift_without_floor")
			if pin == "gate" and "dock" not in p:
				return _loss(s, "empty_shaft")
			if pin == "key" and "gate" not in p:
				return _loss(s, "key_through_the_grate")
			if pin == "latch":
				if "gate" not in p:
					return _loss(s, "empty_lift")
				if "key" not in p:
					return _loss(s, "locked_chest")
				s.status = "won"
		112:
			return _resolve_scale(s, pin)
		113:
			return _resolve_fuse(s, pin)
		114:
			# The bucket hangs under the spout in both places, so the order of
			# filling and lowering is free. Once it is full the tank is empty.
			if "hook" in p:
				return _loss(s, "cable_released")
			if pin == "drain" and "water" not in p:
				return _loss(s, "drained_tank")
			if pin == "gate":
				if "bucket" not in p:
					return _loss(s, "locked_bucket")
				if "water" not in p:
					return _loss(s, "light_bucket")
			if pin == "tip":
				if "gate" not in p:
					return _loss(s, "tipped_too_soon")
				s.status = "won"
		115:
			# Two jobs that do not know each other. Both have to be done.
			if "bridge" in p:
				return _loss(s, "road_dropped")
			if pin == "cage" and "bait" not in p:
				return _loss(s, "empty_pen")
			if pin == "rocks" and "cart" not in p:
				return _loss(s, "smashed_road")
			if pin == "gate":
				if "cage" not in p:
					return _loss(s, "beast_off_his_fish" if "bait" in p else "beast_on_the_road")
				if "rocks" not in p:
					return _loss(s, "second_guard")
				s.status = "won"
		117:
			return _resolve_ferry(s, pin)
		118:
			return _resolve_crew(s, pin)
		119:
			return _resolve_flood(s, pin)
		120:
			return _resolve_finale(s, pin)
	return s

## The one small ferry of board 117. It carries one explorer at a time, so it
## has to come back empty before the second one can board.
static func _resolve_ferry(s: Dictionary, pin: String) -> Dictionary:
	var p: Array = s.open
	match pin:
		"drain":
			return _loss(s, "drained_channel")
		"water":
			if "raft" not in p:
				return _loss(s, "surge_without_ferry")
			if "anchor" not in p:
				return _loss(s, "ferry_adrift")
		"left":
			if "water" not in p:
				return _loss(s, "no_ferry_at_the_bank")
		"return":
			if "left" not in p:
				return _loss(s, "wound_too_soon")
		"right":
			if "return" not in p:
				return _loss(s, "ferry_on_the_other_side")
		"dock":
			if "right" not in p:
				return _loss(s, "ferry_left_empty")
			s.status = "won"
	return s

## Two ways to lift the door of board 118, and only one explorer may leave the
## lift for either. The bell takes both down once the door stands open.
static func _resolve_crew(s: Dictionary, pin: String) -> Dictionary:
	var p: Array = s.open
	if pin == "floor":
		return _loss(s, "lane_without_floor")
	if "north" in p and "south" in p:
		return _loss(s, "nobody_on_the_lift")
	var by_key := "north" in p and "key" in p
	var by_weight := "south" in p and "catch" in p and "cart" in p and "rocks" in p
	match pin:
		"key":
			if "north" not in p:
				return _loss(s, "key_in_the_lift")
		"cart":
			if "south" not in p or "catch" not in p:
				return _loss(s, "cart_without_brake")
		"rocks":
			if "cart" not in p:
				return _loss(s, "rock_without_cart")
		"bell":
			if not (by_key or by_weight):
				return _loss(s, "bell_too_early")
		"exit":
			if "bell" not in p:
				return _loss(s, "lane_still_empty")
			s.status = "won"
	return s

## The press of board 119 takes its last tooth with the first pull, unless that
## pull drops the stop. Then a clock of five teeth, which the fuse starts. The
## fuse is free, and at zero the powder goes off whatever was pulled.
static func _resolve_flood(s: Dictionary, pin: String) -> Dictionary:
	var p: Array = s.open
	if "stop" not in p:
		return _loss(s, "press_came_down")
	if pin != "fuse" and "fuse" in p:
		s.teeth -= 1
		if s.teeth == 0:
			return _loss(s, "flood_clock_ran_out")
	match pin:
		"drain":
			return _loss(s, "drained_dock")
		"flood":
			if "fuse" not in p:
				return _loss(s, "sealed_flood_gate")
			if "raft" not in p:
				return _loss(s, "flood_without_raft")
			if "chain" not in p:
				return _loss(s, "raft_without_chain")
		"gate":
			if "flood" not in p:
				return _loss(s, "raft_still_below")
		"key":
			if "gate" not in p:
				return _loss(s, "key_in_the_shaft")
		"lift":
			if "gate" not in p:
				return _loss(s, "lift_left_empty")
			if "key" not in p:
				return _loss(s, "chest_still_locked")
			s.status = "won"
	return s

## The finale. Stop the press, then a pen and a stone bridge in any order. The
## scout goes first, because the partner's plate shuts the key's chute.
static func _resolve_finale(s: Dictionary, pin: String) -> Dictionary:
	var p: Array = s.open
	if "stop" not in p:
		return _loss(s, "spikes_came_down")
	match pin:
		"bridge":
			return _loss(s, "support_pulled")
		"spill":
			return _loss(s, "winch_flooded")
		"cage":
			if "bait" not in p:
				return _loss(s, "bars_without_beast")
		"water":
			if "lava" not in p:
				return _loss(s, "plugged_furnace")
		"scout":
			if "cage" not in p:
				return _loss(s, "scout_met_the_beast")
			if "water" not in p:
				return _loss(s, "scout_at_the_gap")
		"key":
			if "scout" not in p:
				return _loss(s, "nobody_under_the_chute")
		"partner":
			if "scout" not in p:
				return _loss(s, "partner_cannot_lead")
			if "key" not in p:
				return _loss(s, "chute_shut_too_soon")
		"winch":
			if "partner" not in p:
				return _loss(s, "one_seat_empty")
			s.status = "won"
	return s

## The scale of board 112. The pointer may leave the middle by one mark, and
## only with the pawl in the teeth. Bell locks the gantry at its own height.
static func _resolve_scale(s: Dictionary, pin: String) -> Dictionary:
	var p: Array = s.open
	if "axle" in p:
		return _loss(s, "scale_broken")
	var riders := int("left" in p) + int("right" in p)
	if pin == "bell":
		if riders < 2 or "sand" not in p:
			return _loss(s, "gantry_at_wrong_height")
		s.status = "won"
		return s
	if pin == "catch":
		return s
	if "catch" not in p:
		return _loss(s, "spinning_scale")
	var tilt := scale_tilt(p)
	if tilt > 0:
		return _loss(s, "sand_tipped")
	if tilt < -1:
		return _loss(s, "overloaded_pan")
	return s

## Marks the pointer of board 112 is off the middle. Negative is down on the
## left, where the explorers land.
static func scale_tilt(open: Array) -> int:
	return int("sand" in open) - int("left" in open) - int("right" in open)

## The clock of board 113. Lighting the fuse is free, each later pull costs a
## tooth, and the last one sets off the blast before anything else can happen.
static func _resolve_fuse(s: Dictionary, pin: String) -> Dictionary:
	var p: Array = s.open
	if pin != "fuse" and "fuse" in p:
		s.teeth -= 1
		if s.teeth == 0:
			return _loss(s, "blast")
	if "vent" in p:
		return _loss(s, "flame_on_the_rails")
	if pin == "trolley" and "fuse" not in p:
		return _loss(s, "sheared_coupling")
	if pin == "gate":
		if "trolley" not in p:
			return _loss(s, "no_trolley_yet")
		if "guard" not in p:
			return _loss(s, "no_guard")
		if "key" not in p:
			return _loss(s, "chest_without_key")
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
		# The same open pins with fewer teeth left are another position.
		var key := str(s.open, s.get("teeth", 0))
		if seen.has(key):
			continue
		seen[key] = true
		for pin in PINS[s.level]:
			if pin not in s.open:
				queue.append([apply_pin(s, pin), path + [pin]])
	return []
