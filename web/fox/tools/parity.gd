extends SceneTree
## Print the authoritative result for each four-card order for tools/test.mjs.

const Rules = preload("res://logic/expedition_rules.gd")

func _initialize() -> void:
	_visit([], ["basket", "bait", "cage", "gate"])
	quit()


func _visit(order: Array, left: Array) -> void:
	if not left.is_empty():
		for pin in left:
			var rest := left.duplicate()
			rest.erase(pin)
			_visit(order + [pin], rest)
		return
	var state := Rules.initial(109, "riding")
	var accepted := 0
	var status := "incomplete"
	var blocked := 0
	for pin in order:
		if not Rules.available(state, pin):
			status = "unavailable"
			blocked = accepted + 1
			break
		state = Rules.apply_pin(state, pin)
		accepted += 1
		if state.status == "lost":
			status = "lost"
			break
		if state.status == "won":
			if accepted != order.size():
				status = "early_win"
				blocked = accepted + 1
			else:
				status = "solved" if Rules.stars(state, true) == 3 else "missed"
			break
	print("ROW ", JSON.stringify([order, status, accepted, state.reason, blocked]))
