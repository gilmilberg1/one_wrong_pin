extends SceneTree
## Plays the new ways of the expeditions on the real boards.
## godot --headless --fixed-fps 60 --path . --script tests/check_routes.gd -- 108 109
## Without boards it takes all twenty. For every board it plays the examples of
## expedition-cases.json and then, from every position the rules can reach, every
## pull at least once, with and without the fox. "part:2:4" is the second of four
## parts. Several boards run side by side to save time.

const Rules = preload("res://logic/expedition_rules.gd")
const CASES := "res://docs/campaign/expedition-cases.json"
const SIDE_BY_SIDE := 6

var errors := 0
var _queue: Array = []
var _working := 0
var _pulls := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	_run()


func _run() -> void:
	var parts := [1, 1]
	var boards := []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("part:"):
			parts = [int(argument.get_slice(":", 1)), int(argument.get_slice(":", 2))]
		else:
			boards.append(int(argument))
	if boards.is_empty():
		boards = Campaign.ORDER.duplicate()
	var runs := []
	for route: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(CASES)).routes:
		if int(route.board) in boards:
			runs.append([int(route.board), "riding" if route.entry == "riding" else "none", Array(route.pulls.split(" ")), route])
	for id: int in boards:
		for passenger: String in ["none", "riding"] if id in [109, 110] else ["none"]:
			runs.append_array(_cover(id, passenger))
	for i in runs.size():
		if i % parts[1] == parts[0] - 1:
			_queue.append(runs[i])
	var total := _queue.size()
	for i in SIDE_BY_SIDE:
		_work()
	await process_frame
	while _working > 0:
		await process_frame
	print("Route failures = ", errors, " | boards ", boards, " | runs ", total, " of ", runs.size(), " | pulls ", _pulls)
	quit(1 if errors else 0)


## Runs that together take every pull from every position.
func _cover(id: int, passenger: String) -> Array:
	var start := Rules.initial(id, passenger)
	var ways := {str(start): []}
	var queue := [start]
	var left := {}
	while not queue.is_empty():
		var state: Dictionary = queue.pop_front()
		for pin: String in Rules.pins(id):
			if not Rules.available(state, pin):
				continue
			left[[str(state), pin]] = state
			var next := Rules.apply_pin(state, pin)
			if next.status == "playing" and not ways.has(str(next)):
				ways[str(next)] = ways[str(state)] + [pin]
				queue.append(next)
	var runs := []
	while not left.is_empty():
		var last: Array = left.keys()[left.size() - 1]
		var path: Array = ways[last[0]] + [last[1]]
		var state := start
		var i := 0
		while state.status == "playing":
			var pin := ""
			if i < path.size():
				pin = path[i]
			else:
				for other: String in Rules.pins(id):
					if left.has([str(state), other]) and (pin == "" or Rules.apply_pin(state, other).status == "playing"):
						pin = other
				if pin == "":
					break
				path.append(pin)
			left.erase([str(state), pin])
			state = Rules.apply_pin(state, pin)
			i += 1
		runs.append([id, passenger, path, {}])
	return runs


func _work() -> void:
	_working += 1
	while not _queue.is_empty():
		var run: Array = _queue.pop_front()
		await _play(run[0], run[1], run[2], run[3])
	_working -= 1


func _play(id: int, passenger: String, path: Array, route: Dictionary) -> void:
	var named := "%d %s %s" % [id, passenger, " ".join(path)]
	var board: Board = load(Campaign.SCENES[id]).instantiate()
	board.passenger = passenger
	root.add_child(board)
	var ends := []
	board.won.connect(func(_pulls_used: int) -> void: ends.append("won"))
	board.lost.connect(func(reason: String) -> void: ends.append(reason))
	await _frames(20)
	var state := Rules.initial(id, passenger)
	for pin: String in path:
		check(board.pin(pin) != null, "%d has no ring for %s" % [id, pin])
		if board.pin(pin) == null:
			break
		check(board.pin(pin).active, "%s: the ring of %s is folded away" % [named, pin])
		state = Rules.apply_pin(state, pin)
		board.pull(pin)
		_pulls += 1
		check(board.state == state, "%s: the board and the rules disagree at %s" % [named, pin])
		var waited := 0
		while board.busy and waited < 2400:
			await process_frame
			waited += 1
		check(not board.busy, "%s: %s never settles" % [named, pin])
	await _frames(75)
	for item in board.pins:
		check(item.pulled or item.active == Rules.available(state, item.pin_id) or state.status != "playing", "%s: the ring of %s shows the wrong thing" % [named, item.pin_id])
	var end: Array = [] if state.status == "playing" else ["won" if state.status == "won" else state.reason]
	check(ends == end, "%s ended as %s instead of %s" % [named, ends, end])
	if state.status == "lost":
		check(Hud.LOSS_TEXT.has(state.reason), "No words for " + state.reason)
	if not route.is_empty():
		check(state.status == route.status, "%s is not %s" % [named, route.status])
	_look(board, state, named)
	board.queue_free()
	await process_frame


## What stands on the board has to tell the same story as the rules.
func _look(board: Board, state: Dictionary, named: String) -> void:
	for node: Node2D in board.find_children("*", "Node2D", true, false):
		var at := node.global_position
		if not node.global_transform.is_finite() or absf(at.x) > 5000.0 or absf(at.y) > 5000.0:
			check(false, "%s throws %s out of the picture" % [named, node.name])
			break
	var relic := board.extras.relic
	if state.relic == "held" and state.status == "won":
		check(relic != null and relic.warmth > 0.5 and relic.is_visible_in_tree(), "%s: the amber is held but does not look like it" % named)
	elif state.relic == "missed":
		check(relic == null or relic.warmth < 0.5, "%s: the amber still glows although it is out of reach" % named)
	if board.extras is FoxRoom:
		var fox: Fox = board.extras.fox
		match state.fox:
			"riding", "reunion", "shelter":
				if board.passenger == "riding" or state.level == 108:
					check(fox != null and fox.is_visible_in_tree(), "%s: the fox is %s but nobody sees it" % [named, state.fox])
			"camp":
				check(fox == null or not fox.visible, "%s: the fox went to camp but is still here" % named)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
