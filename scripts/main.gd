class_name Main
extends Node2D
## Fits the layers to the phone. The board keeps one uniform scale. On tall
## screens the cave, lake and rocks are separate layers, so they grow to fill
## the spare height while the header and hint button follow the screen edges.

const ART_SIZE := Vector2(941.0, 1672.0)
## Height in art units where the cave meets the lake.
const LAKE_LINE := 1436.0
## Share of the spare height placed above the board.
const SPARE_ABOVE := 0.60

@onready var _cave: Sprite2D = %Cave
@onready var _lake: Sprite2D = %Lake
@onready var _glint: Sprite2D = %LakeGlint
@onready var _rocks_left: Sprite2D = %RocksLeft
@onready var _rocks_right: Sprite2D = %RocksRight
@onready var _board: Board = %Board
@onready var _hud: Hud = %Hud


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## Recompute every layer transform from the current viewport size.
func _fit() -> void:
	var view := get_viewport_rect().size
	var fit := minf(view.x / ART_SIZE.x, view.y / ART_SIZE.y)
	var spare := maxf(0.0, view.y - ART_SIZE.y * fit)
	var left := (view.x - ART_SIZE.x * fit) * 0.5
	var top := spare * SPARE_ABOVE
	_board.scale = Vector2.ONE * fit
	_board.position = Vector2(left, top)
	var shore := top + LAKE_LINE * fit
	var cave_scale := maxf(view.x / ART_SIZE.x, shore / LAKE_LINE)
	_cave.scale = Vector2.ONE * cave_scale
	_cave.position = Vector2(view.x * 0.5 - ART_SIZE.x * 0.5 * cave_scale, shore - LAKE_LINE * cave_scale)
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
	_hud.fit(view, fit, _safe_top(view))


## Height of a notch or status bar in viewport units.
func _safe_top(view: Vector2) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var window := Vector2(DisplayServer.window_get_size())
	return DisplayServer.get_display_safe_area().position.y * view.y / maxf(window.y, 1.0)
