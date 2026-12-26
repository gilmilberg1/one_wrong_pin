extends Control
## Shows a validated trace on a disposable campaign scene. All animation belongs
## to that scene. No live judge, global time scaling, reward or save callbacks.
signal step(slot: int)
signal finished
signal invalid

const FAR := preload("res://art/shared/cave_far.png")
const WALLS := preload("res://art/shared/cave_sides.png")

var board: Board
var playing := false
var cursor := 0
var _run := {}
var _delay := 0.0
var _inspect: Board
var _room: PackedScene
var _entry := ""
var _far := Ui.picture(FAR)
var _walls := Ui.picture(WALLS)
var _ring := Line2D.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	layout_direction = LAYOUT_DIRECTION_LTR
	clip_contents = true
	for picture in [_far, _walls]:
		picture.centered = false
		add_child(picture)
	_ring.default_color = Ui.GOLD
	_ring.width = 7.0
	_ring.closed = true
	_ring.z_index = 100
	for i in 48:
		_ring.add_point(Vector2.RIGHT.rotated(TAU * i / 48.0))
	_ring.hide()
	add_child(_ring)


## The frame is always the same shape as the puzzle, even on very tall phones.
func fit(box: Rect2) -> void:
	position = box.position
	size = box.size
	for picture in [_far, _walls]:
		picture.scale = Vector2(size.x / 941.0, _unit())
		picture.position = Vector2(0, _origin().y + (-400 if picture == _far else 180) * _unit())
	if board != null:
		_place(board)
	if _inspect != null:
		_place(_inspect)


func _unit() -> float:
	return minf(size.x / 941.0, size.y / 1320.0)


func _origin() -> Vector2:
	return size * 0.5 - Vector2(470.5, 800.0) * _unit()


func _place(actor: Board) -> void:
	actor.scale = Vector2.ONE * _unit()
	actor.position = _origin() + actor.sway * _unit()


func _fresh() -> Board:
	var actor: Board = _room.instantiate()
	actor.passenger = _entry
	add_child(actor)
	_place(actor)
	return actor


## Free the old scene synchronously, just as Main does between attempts.
func clear() -> void:
	playing = false
	_ring.hide()
	if _inspect != null:
		_inspect.free()
		_inspect = null
	if board != null:
		board.free()
		board = null
	_run = {}


func play(view: Dictionary, run: Dictionary) -> void:
	clear()
	_room = load(Campaign.SCENES[view.board])
	_entry = view.entry
	_run = run
	cursor = 0
	_delay = 0.55
	board = _fresh()
	playing = true


## Hold a card to see the matching load on an intact board, even after that
## pin has vanished. Releasing restores the exact frozen ending.
func inspect(move: String) -> void:
	if playing or board == null:
		return
	if _inspect == null:
		_inspect = _fresh()
	var item := _inspect.pin(move)
	if item == null:
		return
	board.hide()
	_inspect.process_mode = PROCESS_MODE_INHERIT
	_inspect.show()
	_inspect.preview(item, 0.86)
	_ring.position = _inspect.position + item.home() * _unit()
	_ring.scale = Vector2.ONE * (item.ring_radius + 17.0) * _unit()
	_ring.width = 5.0 / _ring.scale.x
	_ring.show()


func release_card() -> void:
	if _inspect != null and _inspect.visible:
		_inspect.relax()
		_inspect.hide()
		_inspect.process_mode = PROCESS_MODE_DISABLED
		_ring.hide()
		board.show()
		RenderingServer.global_shader_parameter_set("board_time", board._clock)


## Poll the actual animations, including a settling beat after the final pull.
## An illegal next move is reported by the trace, never sent to Board.pull.
func _process(delta: float) -> void:
	if not playing:
		return
	_place(board)
	if board.busy:
		return
	if board.state != _run.frames[cursor]:
		playing = false
		invalid.emit()
		return
	_delay -= delta
	if _delay > 0:
		return
	if cursor == _run.accepted:
		playing = false
		board.process_mode = PROCESS_MODE_DISABLED
		finished.emit()
		return
	var move: String = _run.moves[cursor]
	if not Board.Rules.available(board.state, move) or board.pin(move) == null:
		playing = false
		invalid.emit()
		return
	cursor += 1
	step.emit(cursor)
	board.pull(move)
	_delay = 0.40 if cursor == _run.accepted else 0.17


## Clean initial frame for an immediate retry without another forced replay.
func still(view: Dictionary) -> void:
	clear()
	_room = load(Campaign.SCENES[view.board])
	_entry = view.entry
	board = _fresh()
	board.process_mode = PROCESS_MODE_DISABLED
