extends Node2D
## Single-phone FIX MY FAIL. The controller owns the draft and grading, the
## projector owns animation, and this view owns only layout and input routing.
signal closed

const Session = preload("res://logic/fix_my_fail/session.gd")
const Projector = preload("projector.gd")
const Cards = preload("cards.gd")
const WIDTH := 941.0
const TOP := 200.0
const FOOT := 404.0
const INK := Color("07111e")

var session := Session.new()
var projector := Projector.new()
var _strip := Cards.new()
var _ids := Session.Catalog.ids()
var _index := 0
var _height := 1672.0
var _bounds := Rect2()
var _view := {}
var _trace := {}
var _mine := false
var _token := -1
var _targets := {}
var _held := 0
var _failed := false


func _ready() -> void:
	add_child(projector)
	projector.step.connect(_step)
	projector.finished.connect(_refresh)
	projector.invalid.connect(_invalid)


## Scale in art units inside the safe area. Never stretch the actual actors.
func fit(view: Vector2, safe_top: float) -> void:
	release_card()
	var unit := minf(view.x / WIDTH, (view.y - safe_top) / 1672.0)
	scale = Vector2.ONE * unit
	position = Vector2((view.x - WIDTH * unit) * 0.5, safe_top)
	_bounds = Rect2(-position / unit, view / unit)
	_height = (view.y - safe_top) / unit
	projector.fit(Rect2(0, TOP, WIDTH, _height - TOP - FOOT))
	_refresh()


## Empty input opens the fox tutorial. A personal game has no catalog index.
func begin(recipe := {}) -> void:
	_index = 0 if recipe.is_empty() else -1
	_start(Session.Challenge.invitation(_ids[0]) if recipe.is_empty() else recipe)


func _start(recipe: Dictionary) -> void:
	if session.start(recipe) != "":
		_invalid()
		return
	_failed = false
	_strip.prepare(session.view().cards)
	_play(false)


func _play(submitted: bool) -> void:
	_mine = submitted
	_trace = session.replay(submitted)
	projector.play(session.view(), _trace)
	_refresh()


func _step(_slot: int) -> void:
	queue_redraw()


func _invalid() -> void:
	_failed = true
	projector.clear()
	_refresh()


## A local pause suspends the replay scene and its node-bound tweens only.
func pause_playback(value: bool) -> void:
	release_card()
	session.set_paused(value)
	projector.process_mode = PROCESS_MODE_DISABLED if value else PROCESS_MODE_INHERIT
	projector.visible = not value
	_refresh()


func shutdown() -> void:
	projector.clear()
	session.close()
	hide()


func target(point: Vector2) -> String:
	for action: String in _targets:
		if _targets[action].has_point(point):
			return action
	return ""


func press(action: String) -> void:
	_token = session.generation()
	if action.begins_with("card:"):
		_held = int(action.get_slice(":", 1))
		projector.inspect(_view.cards[_held - 1])
		queue_redraw()


func release_card() -> void:
	if _held:
		_held = 0
		projector.release_card()
		queue_redraw()


## Only still-visible controls can complete a press, including after a pause.
func activate(action: String) -> void:
	if not _targets.has(action) or _token != session.generation():
		return
	match action:
		"Exit":
			closed.emit()
			return
		"Pause", "Resume":
			pause_playback(action == "Pause")
		"Next", "Prev":
			_index = posmod(_index + (1 if action == "Next" else -1), _ids.size())
			_start(Session.Challenge.invitation(_ids[_index]))
		"Undo":
			session.undo()
		"Play":
			if not session.submit(_token).has("error"):
				_play(true)
		"Original", "My swap":
			_play(action == "My swap")
		"Retry":
			if session.retry():
				_mine = false
				_trace = session.replay()
				# Keep the free retry immediate. Rebuild a clean room for inspection.
				projector.still(session.view())
		_:
			if action.begins_with("card:"):
				session.select(int(action.get_slice(":", 1)))
	_refresh()


func _refresh() -> void:
	_view = session.view()
	_targets.clear()
	_targets["Exit"] = Rect2(22, 16, 142, 100)
	queue_redraw()
	if _view.phase == "empty" or _failed:
		return
	if _view.paused:
		_targets["Resume"] = Rect2(235, _height * 0.5, 471, 120)
		return
	_targets["Pause"] = Rect2(777, 16, 142, 100)
	if _index >= 0:
		_targets["Prev"] = Rect2(175, 16, 136, 100)
		_targets["Next"] = Rect2(630, 16, 136, 100)
	if projector.playing:
		return
	var y := _height - 132.0
	if _view.phase == "editing":
		for i in _view.cards.size():
			_targets["card:%d" % (i + 1)] = _card_box(i).grow_individual(0, 12, 0, 0)
		_targets["Original"] = Rect2(24, y, 266, 108)
		if not _view.selected.is_empty():
			_targets["Undo"] = Rect2(307, y, 226, 108)
		if _view.can_play:
			_targets["Play"] = Rect2(550, y, 367, 108)
	else:
		_targets["Original"] = Rect2(24, y, 278, 108)
		_targets["My swap"] = Rect2(317, y, 278, 108)
		_targets["Retry"] = Rect2(610, y, 307, 108)


func _card_box(i: int) -> Rect2:
	var stride: float = (WIDTH - 32.0) / _view.cards.size()
	return Rect2(22.0 + stride * i, _height - 350.0, stride - 12.0, 190.0)


func _message() -> String:
	if projector.playing:
		return "Watch your swap" if _mine else "Watch what went wrong"
	var fox: bool = _view.board == 109 and _view.entry == "riding"
	if _view.phase == "editing":
		if _view.can_play:
			return "Ready? Play your new order."
		if _view.selected.size() == 1:
			return "Pick a second move, even one far away."
		return "Bring them both home. Swap two moves." if fox else "Save the amber. Swap two moves."
	match _trace.outcome:
		"solved":
			return "Both made it home!" if fox else "You saved the amber!"
		"lost":
			return "Lost on move %d · %s" % [_trace.accepted, _trace.reason.replace("_", " ")]
		"unavailable":
			return "Move %d is blocked · %s" % [_trace.blocked_slot, _trace.moves[_trace.blocked_slot - 1].capitalize()]
		"early_win":
			return "You left before move %d." % _trace.blocked_slot
	if fox and _trace.frames.back().fox == "camp":
		return "The fox went back to camp."
	return "The amber stayed behind."


func _button(action: String, box: Rect2, enabled := true) -> void:
	var lit := enabled and action in ["Play", "Retry", "Resume"]
	var rim := Cards.GOLD if lit else Color("46576b")
	Cards.plate(self, box, Color("493319") if lit else Color("0f2031"), rim, 34)
	Cards.words(self, box, action, 37 if box.size.x > 150 else 33, Ui.CREAM if enabled else Color("748399"))


func _draw() -> void:
	draw_rect(_bounds, INK)
	if _view.is_empty():
		return
	for action: String in _targets:
		if not action.begins_with("card:"):
			_button(action, _targets[action])
	Cards.words(self, Rect2(311, 12, 319, 62), "FIX MY FAIL", 43, Cards.GOLD)
	if _failed or _view.phase == "empty":
		Cards.words(self, Rect2(0, 380, WIDTH, 90), "This replay is unavailable.", 42, Ui.CREAM)
		return
	var label := "FRIEND" if _index < 0 else "%02d  /  %02d" % [_index + 1, _ids.size()]
	Cards.words(self, Rect2(311, 70, 319, 48), label, 32, Cards.MUTED)
	if _view.paused:
		Cards.words(self, Rect2(0, _height * 0.5 - 130, WIDTH, 100), "Paused", 64, Ui.CREAM)
		return
	Cards.words(self, Rect2(18, 122, WIDTH - 36, 70), _message(), 44, Ui.CREAM)
	var moves: Array = _trace.moves if projector.playing or _view.phase == "result" else _view.cards
	var caption := "Hold a card to see its pin"
	if projector.playing or _view.phase == "result":
		caption = "MY SWAP" if _mine else "ORIGINAL"
		if not projector.playing and _trace.outcome == "solved":
			caption += "    ·    3 STARS"
	Cards.words(self, Rect2(0, _height - FOOT, WIDTH, 46), caption, 30, Cards.GOLD)
	for i in moves.size():
		var marked: bool = i + 1 in _view.selected and not projector.playing and (_mine or _view.phase == "editing")
		var current := i + 1 == (projector.cursor if projector.playing else _held)
		var failed: bool = not projector.playing and (i + 1 == _trace.blocked_slot or
			(_trace.outcome == "lost" and i + 1 == _trace.accepted))
		_strip.paint(self, _card_box(i), i + 1, moves[i], marked, current, failed)
	if projector.playing:
		var progress := "Move %d of %d" % [projector.cursor, moves.size()] if projector.cursor > 0 else "Watch closely"
		Cards.words(self, Rect2(0, _height - 128, WIDTH, 92), progress, 39, Ui.CREAM)
	elif _view.phase == "editing":
		if not _targets.has("Undo"):
			_button("Undo", Rect2(307, _height - 132, 226, 108), false)
		if not _targets.has("Play"):
			_button("Play", Rect2(550, _height - 132, 367, 108), false)
