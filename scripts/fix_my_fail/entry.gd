extends CanvasLayer
## A pause-menu extension. Main owns the live session and remains paused while
## this layer owns input. Never connect a replay board to Main's judge or signals.

const Screen = preload("screen.gd")
const Session = preload("res://logic/fix_my_fail/session.gd")

var _host: Main
var _open := Ui.Pill.new("FIX MY FAIL", Vector2(420, 88), 35)
var _friend := Ui.Pill.new("CHALLENGE A FRIEND", Vector2(446, 88), 30)
var _personal := {}
var _finger := -1
var _pressed := ""
var screen: Screen


func _ready() -> void:
	name = "FixMyFail"
	layer = 90
	process_mode = PROCESS_MODE_ALWAYS
	_host = get_parent()
	_open.lit = true
	add_child(_open)
	add_child(_friend)
	_open.hide()
	_friend.hide()


## Derive an invitation only from a completed, uniquely repairable near-win.
## Losses, including M2 disaster recipes, never enter the invitation path.
func _offer() -> Dictionary:
	var here: Dictionary = _host.trip.place()
	if here.status != "won":
		return {}
	var recipe := Session.Challenge.personal(_host.trip.board(), here.entry, here.pulls)
	return {} if Session.Challenge.evaluate(recipe).has("error") else recipe


func _available() -> bool:
	return get_tree().paused and not _host._changing and not _host._sheet.visible \
		and _host._hud.menu.is_visible_in_tree() and not _host._hud.menu.get_node("Page").visible


func _process(_delta: float) -> void:
	if screen != null:
		return
	if not _available():
		_open.hide()
		_friend.hide()
		return
	if not _open.visible:
		_personal = _offer()
		_friend.visible = not _personal.is_empty()
		_open.show()
	var menu: Node2D = _host._hud.menu
	var view := get_viewport().get_visible_rect().size
	var unit := menu.scale.x
	var start := menu.global_position.y + 1360.0 * unit
	var height := clampf(view.y - start, 84.0 * unit, 112.0 * unit)
	start = minf(start, view.y - height)
	var centre := Vector2(view.x * 0.5, start + height * 0.5)
	_open.scale = Vector2.ONE * minf(unit, height / 100.0)
	_friend.scale = _open.scale
	_open.position = centre - Vector2(230 * unit if _friend.visible else 0.0, 0)
	_friend.position = centre + Vector2(215 * unit, 0)


func _launch(personal: bool) -> void:
	_host._let_go()
	_open.hide()
	_friend.hide()
	screen = Screen.new()
	add_child(screen)
	screen.closed.connect(_close)
	get_viewport().size_changed.connect(_fit)
	_fit()
	screen.begin(_personal if personal else {})


func _fit() -> void:
	var view := get_viewport().get_visible_rect().size
	screen.fit(view, _host._safe_top(view))


func _close() -> void:
	get_viewport().size_changed.disconnect(_fit)
	screen.shutdown()
	screen.queue_free()
	screen = null
	# Board uses a shared shader clock. Restore the frozen campaign's time.
	RenderingServer.global_shader_parameter_set("board_time", _host.board._clock)
	_cancel()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_cancel()
		if screen != null:
			screen.pause_playback(true)


func _cancel() -> void:
	_finger = -1
	_pressed = ""
	if screen != null:
		screen.release_card()


func _target(at: Vector2) -> String:
	if screen != null:
		return screen.target(screen.to_local(at))
	for item in [_open, _friend]:
		if item.visible and Rect2(-item.size * 0.5, item.size).has_point(item.to_local(at)):
			return "open" if item == _open else "personal"
	return ""


## Intercept just the launcher when idle and all input while modal. Activate on
## release over the original target, ignoring duplicate emulated mouse events.
func _input(event: InputEvent) -> void:
	if screen != null:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel"):
			_close()
			return
	elif _finger < 0 and (not _open.visible or not _available()):
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := 100
	if event is InputEventScreenTouch:
		finger = event.index
	elif not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _finger >= 0 and _finger != finger:
		get_viewport().set_input_as_handled()
		return
	var action := _target(event.position)
	if event.pressed and not event.canceled:
		if action == "" or _finger >= 0:
			return
		get_viewport().set_input_as_handled()
		_pressed = action
		_finger = finger
		if screen != null:
			screen.press(action)
	elif _finger == finger:
		get_viewport().set_input_as_handled()
		var activate: bool = not event.canceled and action == _pressed
		_cancel()
		if activate and screen != null:
			screen.activate(action)
		elif activate and _available():
			_launch(action == "personal")
