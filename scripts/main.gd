class_name Main
extends Node2D
## Fits the layers to the phone, routes fingers to rings and buttons, and
## starts a fresh board for every try. The board keeps one uniform scale. On
## tall screens the ceiling follows the top edge, the side galleries follow the
## board, and a far viaduct fills the height between them.

const ART_SIZE := Vector2(941.0, 1672.0)
## Height in art units where the cave meets the lake.
const LAKE_LINE := 1436.0
## Share of the spare height placed above the board.
const SPARE_ABOVE := 0.60
## Board row of the first pixel row of the cave layers.
const CAVE_TOP := 180.0
const FAR_TOP := -400.0
## Row of the ceiling picture where its mist has faded out.
const CEILING_MIST_END := 317.0
const FINALE := "res://scenes/finale.tscn"

## Open one board directly by its ID, for tests. 0 continues the campaign.
@export var start_board := 0
## Pretend a camera notch of this height in viewport units, for desktop tests.
@export var test_notch := 0.0

var board: Board
## Place in the campaign, 1 to 20. This is the number the player sees.
var position_in_campaign := 1

var _scene: PackedScene
var _touch := PinInput.new()
var _button := ""
var _button_finger := -1
var _board_at := Vector2.ZERO
var _changing := false
## The last screen while it is open.
var _finale: Finale
var _speed := PackedFloat32Array()
var _last_frame := 0

@onready var _far: Sprite2D = %Far
@onready var _cave: Sprite2D = %Cave
@onready var _ceiling: Sprite2D = %Ceiling
@onready var _lake: Sprite2D = %Lake
@onready var _glint: Sprite2D = %LakeGlint
@onready var _rocks_left: Sprite2D = %RocksLeft
@onready var _rocks_right: Sprite2D = %RocksRight
@onready var _stage: Node2D = %Stage
@onready var _hud: Hud = %Hud
@onready var _shade: ColorRect = %Shade


func _ready() -> void:
	# The game node keeps listening while the tree is paused, the board does not.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	get_viewport().size_changed.connect(_resized)
	apply_options()
	position_in_campaign = Campaign.position_of(start_board) if start_board > 0 else Progress.current()
	_open()


## Load, draw every effect once behind the shade, then start with a clean board.
func _open() -> void:
	_changing = true
	_scene = load(Campaign.SCENES[Campaign.board_at(position_in_campaign)])
	_load_board()
	board.warm_up()
	_hud.warm_up()
	for i in 4:
		await get_tree().process_frame
	_load_board()
	_hud.reset()
	await get_tree().process_frame
	_changing = false
	_speed.clear()
	create_tween().tween_property(_shade, "color:a", 0.0, 0.25)


## Go to another position of the campaign.
func go_to(position_to: int) -> void:
	if _changing or not Campaign.is_playable(position_to):
		return
	_changing = true
	_let_go()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	set_paused(false)
	_close_finale()
	position_in_campaign = position_to
	Progress.set_current(position_to)
	_open()


## After the last board: the way out, and every level to play again.
func show_finale() -> void:
	if _changing or _finale != null:
		return
	_changing = true
	_let_go()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.30)
	await tween.finished
	_finale = (load(FINALE) as PackedScene).instantiate()
	add_child(_finale)
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.hide()
	_fit()
	# Two frames behind the shade, so that nothing is drawn for the first time in view.
	for i in 3:
		await get_tree().process_frame
	_finale.celebrate()
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.40)


func _close_finale() -> void:
	if _finale == null:
		return
	_finale.free()
	_finale = null
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.show()


## Read the player's settings again after one changed.
func apply_options() -> void:
	_touch.confirm_taps = Progress.option("confirm_taps")
	Fx.calm = Progress.option("calm_motion")


## A turned or folded phone moves every ring away from under the finger.
func _resized() -> void:
	_let_go()
	_fit()


func _process(delta: float) -> void:
	_measure()
	if not get_tree().paused:
		_touch.tick(delta)
	if board != null:
		board.position = _board_at + board.sway * board.scale


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_let_go()
	# A call or a trip to the home screen should never cost the player anything.
	if what == NOTIFICATION_APPLICATION_PAUSED and board != null and board.state.status == "playing":
		set_paused(true)


## Real time between frames while the game is moving, in milliseconds.
func _measure() -> void:
	var now := Time.get_ticks_usec()
	if _last_frame > 0 and not get_tree().paused and not _changing:
		_speed.append((now - _last_frame) / 1000.0)
		if _speed.size() > 3600:
			_speed = _speed.slice(1800)
	_last_frame = now


## What this phone really does: typical speed, worst frame, screen and chip.
func _speed_report() -> String:
	if _speed.is_empty():
		return ""
	var sorted := _speed.duplicate()
	sorted.sort()
	var late := 0
	for ms in _speed:
		late += int(ms > 34.0)
	var window := DisplayServer.window_get_size()
	return "%d FPS · SLOWEST %d MS · LATE %d OF %d\n%s · %d X %d · V%s" % [
		roundi(1000.0 / maxf(sorted[sorted.size() / 2], 0.1)), roundi(sorted[-1]), late, _speed.size(),
		RenderingServer.get_video_adapter_name(), window.x, window.y,
		ProjectSettings.get_setting("application/config/version")]


## Throw the old board away and start over. Its tweens and waiting steps are
## bound to it, so nothing of the previous try can reach the new one.
func restart() -> void:
	if _changing:
		return
	_changing = true
	_let_go()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.10)
	await tween.finished
	set_paused(false)
	_load_board()
	_hud.reset()
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.22)


## End any gesture without a pull and let the board settle back.
func _let_go() -> void:
	_touch.cancel()
	if board != null:
		board.relax()
	if _hud != null:
		_hud.show_selection(false)


func set_paused(on: bool) -> void:
	_let_go()
	if on:
		_hud.set_details(_speed_report())
	get_tree().paused = on
	_hud.set_paused(on)


func _load_board() -> void:
	if board != null:
		_stage.remove_child(board)
		board.free()
	board = _scene.instantiate()
	_stage.add_child(board)
	board.won.connect(_finished)
	board.lost.connect(_hud.show_loss)
	_hud.set_level(position_in_campaign)
	_hud.set_award(board.award_at)
	_fit()


## Save the result under the board's own ID and offer the next position.
func _finished(pulls: int) -> void:
	var best := Progress.record(board.level, pulls)
	var next := Campaign.next(position_in_campaign)
	if next > 0:
		Progress.set_current(next)
		ResourceLoader.load_threaded_request(Campaign.SCENES[Campaign.board_at(next)])
	var finale := position_in_campaign == Campaign.ORDER.size()
	if finale:
		ResourceLoader.load_threaded_request(FINALE)
	_hud.show_win(pulls, best, next > 0 or finale, finale)


## Touch and mouse end up in the same three calls. Events that one makes up for
## the other are ignored, so one gesture can never count twice.
func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			_let_go()
		else:
			_finger(event.position, event.pressed, event.index)
	elif event is InputEventScreenDrag:
		_finger_moved(event.position, event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_finger(event.position, event.pressed, 100)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_finger_moved(event.position, 100)


func _finger(at: Vector2, down: bool, finger: int) -> void:
	if _changing:
		return
	if down:
		var button := _button_at(at)
		# While one finger holds a ring, a second one can only pause.
		if _touch.is_active() and button != "pause":
			return
		if button != "" and _button == "":
			_button = button
			_button_finger = finger
			_give(button, true)
		elif _finale == null and not get_tree().paused and not board.busy and board.state.status == "playing":
			_touch.press(board.pins, _to_board(at), _units_per_dp(), finger)
			_show_gesture()
	elif finger == _button_finger:
		var button := _button
		_button = ""
		_button_finger = -1
		_give(button, false)
		if _button_at(at) == button:
			_use(button)
	elif _touch.is_active():
		var pin := _touch.release(_to_board(at), _units_per_dp(), finger)
		_show_gesture()
		_pull(pin)


func _button_at(at: Vector2) -> String:
	return _finale.button_at(at, _pixels_per_dp()) if _finale != null else _hud.button_at(at, _pixels_per_dp())


func _give(button: String, down: bool) -> void:
	if _finale != null:
		_finale.press(button, down)
	else:
		_hud.press(button, down)


func _finger_moved(at: Vector2, finger: int) -> void:
	if not _changing and not get_tree().paused:
		_touch.drag(_to_board(at), _units_per_dp(), finger)
		_show_gesture()


## The board answers the finger: tension while a ring is held or selected.
func _show_gesture() -> void:
	var held := _touch.pin if _touch.pin != null else _touch.selected
	if held == null:
		board.relax()
	else:
		board.preview(held, maxf(_touch.tension(), 0.45 if held == _touch.selected else 0.0))
	_hud.show_selection(_touch.selected != null)


func _pull(pin: Pin) -> void:
	if pin != null and not get_tree().paused:
		board.pull(pin.pin_id)


func _use(button: String) -> void:
	if button.begins_with("level:"):
		go_to(int(button.get_slice(":", 1)))
		return
	if button.begins_with("option:"):
		var option := button.get_slice(":", 1)
		Progress.set_option(option, not Progress.option(option))
		apply_options()
		_hud.set_paused(true)
		return
	match button:
		"next" when position_in_campaign == Campaign.ORDER.size():
			show_finale()
		"next":
			go_to(Campaign.next(position_in_campaign))
		"again":
			go_to(1)
		"cancel":
			_let_go()
		"pause":
			set_paused(not get_tree().paused)
		"restart":
			restart()
		"hint":
			if not board.hint() and not board.busy:
				_hud.nudge_restart()


func _to_board(at: Vector2) -> Vector2:
	return (at - _board_at) / board.scale.x


## Viewport pixels per dp. Off the phone, act as if the board were 360 dp wide.
func _pixels_per_dp() -> float:
	if OS.has_feature("mobile"):
		var window := float(maxi(DisplayServer.window_get_size().x, 1))
		return DisplayServer.screen_get_dpi() / 160.0 * get_viewport_rect().size.x / window
	return ART_SIZE.x * board.scale.x / 360.0


func _units_per_dp() -> float:
	return _pixels_per_dp() / board.scale.x


## Recompute every layer transform from the current viewport size.
func _fit() -> void:
	var view := get_viewport_rect().size
	var fit := minf(view.x / ART_SIZE.x, view.y / ART_SIZE.y)
	var spare := maxf(0.0, view.y - ART_SIZE.y * fit)
	var left := (view.x - ART_SIZE.x * fit) * 0.5
	var top := spare * SPARE_ABOVE
	board.scale = Vector2.ONE * fit
	_board_at = Vector2(left, top)
	board.position = _board_at
	var shore := top + LAKE_LINE * fit
	# Wide screens stretch the cave sideways, tall ones never enlarge it.
	var wide := view.x / ART_SIZE.x
	_cave.scale = Vector2(wide, fit)
	_cave.position = Vector2(0.0, top + CAVE_TOP * fit)
	# Under a camera notch the opening in the rock stays below the header. The
	# mist still ends at the same height, so it never covers the far viaduct.
	var notch := _safe_top(view)
	_ceiling.scale = Vector2(wide, maxf(fit - notch / CEILING_MIST_END, fit * 0.5))
	_ceiling.position = Vector2(0.0, notch)
	_far.scale = Vector2(wide, fit)
	_far.position = Vector2(0.0, top + FAR_TOP * fit)
	var lake_top := shore - 11.0 * fit
	var lake_size := _lake.texture.get_size()
	_lake.position = Vector2(0.0, lake_top)
	_lake.scale = Vector2(view.x / lake_size.x, (view.y - lake_top) / lake_size.y)
	_glint.position = Vector2(left + 320.0 * fit, shore)
	_glint.scale = Vector2(fit, _lake.scale.y)
	var rock_scale := lerpf(fit, _lake.scale.y, 0.45)
	_rocks_left.scale = Vector2.ONE * rock_scale
	_rocks_left.position = Vector2(0.0, view.y - _rocks_left.texture.get_height() * rock_scale)
	_rocks_right.scale = Vector2.ONE * rock_scale
	_rocks_right.position = view - _rocks_right.texture.get_size() * rock_scale
	_hud.fit(view, fit, _safe_top(view), _board_at)
	if _finale != null:
		_finale.fit(view, fit, _safe_top(view))


## Height of a notch or status bar in viewport units.
func _safe_top(view: Vector2) -> float:
	if not OS.has_feature("mobile"):
		return test_notch
	var window := Vector2(DisplayServer.window_get_size())
	return DisplayServer.get_display_safe_area().position.y * view.y / maxf(window.y, 1.0)
