class_name Hud
extends Node2D
## Shared header, hint button, outcome messages and pause screen. All words are
## live text, never part of an image. The round button at the bottom turns over
## from hint to retry, so the board and the cause of a loss stay in view.

const ART_WIDTH := 941.0
## Distance of the hint button centre from the bottom edge, in art units.
const HINT_FROM_BOTTOM := 96.0
const MIN_TOUCH_DP := 48.0
## What went wrong, in the player's words, by the rules' loss reason.
const LOSS_TEXT := {
	"solid_plug_above_crocodile": "THE LAVA JAMMED",
	"crocodile": "STILL HUNGRY",
	"hot_trench": "TOO HOT TO CROSS",
}

var _over := false
var _time := 0.0
var _nudge := 0.0

@onready var _header: Node2D = %Header
@onready var _footer: Node2D = %Footer
@onready var _title: Label = %Title
@onready var _pause: Sprite2D = %Pause
@onready var _resume: Node2D = %Resume
@onready var _restart: Sprite2D = %Restart
@onready var _hint: Sprite2D = %Hint
@onready var _retry: Node2D = %Retry
@onready var _halo: Sprite2D = %Halo
@onready var _message: Node2D = %Message
@onready var _text: Label = %Text
@onready var _arch: Node2D = %Arch
@onready var _award: Node2D = %Award
@onready var _score: Label = %Score
@onready var _curtain: CanvasLayer = %Curtain
@onready var _details: Label = %Details
@onready var _paused: Node2D = %Paused


func _process(delta: float) -> void:
	_time += delta
	_nudge = maxf(0.0, _nudge - delta)
	_halo.modulate = Color(0.55, 0.36, 0.12) * (0.55 + 0.45 * sin(_time * 3.4))
	_restart.rotation = sin(_time * 9.0) * 0.18 * smoothstep(0.0, 0.5, _nudge)


## Show the current level number.
func set_level(level: int) -> void:
	_title.text = "LEVEL %d" % level


## Pin the header to the top safe edge and the hint button to the bottom edge.
## The award sits in the arch, so it follows the board.
func fit(view: Vector2, art_scale: float, safe_top: float, board_at: Vector2) -> void:
	var left := (view.x - ART_WIDTH * art_scale) * 0.5
	_header.scale = Vector2.ONE * art_scale
	_header.position = Vector2(left, safe_top)
	_footer.scale = Vector2.ONE * art_scale
	_footer.position = Vector2(view.x * 0.5, view.y - HINT_FROM_BOTTOM * art_scale)
	_arch.scale = Vector2.ONE * art_scale
	_arch.position = board_at
	_paused.scale = Vector2.ONE * art_scale
	_paused.position = view * Vector2(0.5, 0.5)


## Name of the button under a point, or an empty string.
func button_at(point: Vector2, pixels_per_dp: float) -> String:
	var reach := MIN_TOUCH_DP * 0.5 * pixels_per_dp
	var unit := _header.scale.x
	if _curtain.visible and point.distance_to(_paused.position) < 100.0 * unit:
		return "pause"
	if point.distance_to(_pause.global_position) < maxf(56.0 * unit, reach):
		return "pause"
	if point.distance_to(_restart.global_position) < maxf(56.0 * unit, reach):
		return "restart"
	if not _curtain.visible and point.distance_to(_footer.global_position) < maxf(84.0 * unit, reach):
		return "restart" if _over else "hint"
	return ""


## A button gives under the finger and springs back.
func press(button: String, down: bool) -> void:
	var target: Node2D = {"pause": _resume if _curtain.visible else _pause, "restart": _retry if _over else _restart, "hint": _hint}.get(button)
	if target != null:
		var tween := create_tween()
		tween.tween_property(target, "scale", Vector2.ONE * (0.90 if down else 1.0), 0.06 if down else 0.20).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Freeze screen on or off.
func set_paused(on: bool) -> void:
	_curtain.visible = on
	_pause.visible = not on
	_resume.visible = on


## Draw the hidden screens once too. See Board.warm_up.
func warm_up() -> void:
	for node: CanvasItem in [_retry, _message, _award, _resume]:
		node.show()
	_curtain.show()


## Small print under the pause button, for test builds.
func set_details(text: String) -> void:
	_details.text = text


## Fresh try: everything back to the opening state.
func reset() -> void:
	_over = false
	_message.hide()
	_award.hide()
	_retry.hide()
	_hint.show()
	_hint.scale = Vector2.ONE
	set_paused(false)


## Name the cause and offer an instant retry. The board stays visible.
func show_loss(reason: String) -> void:
	_text.text = LOSS_TEXT.get(reason, "TRY AGAIN")
	_turn_over()
	_message.show()
	_message.modulate.a = 0.0
	_message.scale = Vector2(0.9, 0.9)
	var tween := create_tween().set_parallel()
	tween.tween_property(_message, "modulate:a", 1.0, 0.18)
	tween.tween_property(_message, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Celebrate in the empty arch, then offer a replay.
func show_win(pulls: int, best: int) -> void:
	_score.text = "%d PULLS  ·  BEST %d" % [pulls, best]
	_turn_over()
	_award.show()
	_award.modulate.a = 0.0
	_award.scale = Vector2(0.55, 0.55)
	var tween := create_tween().set_parallel()
	tween.tween_property(_award, "modulate:a", 1.0, 0.16)
	tween.tween_property(_award, "scale", Vector2.ONE, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## No solution is left from here, so point at restart.
func nudge_restart() -> void:
	_nudge = 1.6


## Flip the round button like a coin, bulb on one side and retry on the other.
func _turn_over() -> void:
	_over = true
	var tween := create_tween()
	tween.tween_property(_hint, "scale", Vector2(0.0, 1.06), 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_hint.hide()
		_retry.show()
		_retry.scale = Vector2(0.0, 1.06))
	tween.tween_property(_retry, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
