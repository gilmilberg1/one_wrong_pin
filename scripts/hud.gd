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
	"glowing_channel": "SCORCHED BOOTS",
	"solid_plug_above_crocodile": "THE LAVA JAMMED",
	"crocodile": "STILL HUNGRY",
	"hot_trench": "TOO HOT TO CROSS",
	"crusher_passed_stop_slot": "ONE TOOTH TOO FAR",
	"one_way_gate_without_key": "LOCKED OUT",
	"troll": "NOBODY PASSES",
	"bridge_collapsed": "NO WAY ACROSS",
	"runaway_cart": "THE CART GOT AWAY",
	"unweighted_bridge": "TOO LIGHT ON THAT END",
	"span_dropped": "NOTHING HOLDS IT NOW",
	"overheated_landing": "HOT LANDING",
	"landing_flooded": "A POOL OF LAVA",
	"landing_buried": "BURIED TREASURE",
	"wasted_surge": "ONLY ONE WAVE",
	"raft_escaped": "THERE GOES THE RAFT",
	"drained_lock": "PULLED THE PLUG",
	"missed_the_deck": "THE DECK IS NOT UP YET",
	"empty_cage": "DINNER IS OUTSIDE",
	"open_hatch": "A HOLE IN THE FLOOR",
	"free_crocodile": "HE GUARDS THE ROAD",
	"distracted_crocodile": "ONLY A STARTER",
	"plank_removed": "NO PLANK, NO PATH",
	"plank_smashed": "THE ROCK TOOK THE PLANK",
	"steam_blast": "A FACE FULL OF STEAM",
	"hot_bypass": "STILL TOO HOT DOWN THERE",
	"troll_on_the_rail": "HE HAS NOT MOVED",
	"empty_shaft": "NO LIFT YET",
	"key_through_the_grate": "NOBODY CAUGHT THE KEY",
	"empty_lift": "IT LEFT WITHOUT YOU",
	"locked_chest": "THE KEY IS STILL DOWN THERE",
	"lift_without_floor": "MIND THE GAP",
	"spinning_scale": "NOTHING STOPS THE WHEEL",
	"sand_tipped": "THE SAND WAS TOO SOON",
	"overloaded_pan": "TWO WERE TOO MANY",
	"gantry_at_wrong_height": "WRONG HEIGHT",
	"scale_broken": "THE SCALE FELL APART",
	"blast": "OUT OF TEETH",
	"flame_on_the_rails": "FIRE ON THE RAILS",
	"sheared_coupling": "IT WAS STILL LOCKED",
	"no_trolley_yet": "THE CHEST IS NOT HERE",
	"no_guard": "NO SHIELD FROM THE SPARKS",
	"chest_without_key": "NO KEY FOR IT",
	"cable_released": "THE CABLE IS LOOSE",
	"drained_tank": "ALL THE WATER IS GONE",
	"locked_bucket": "THE BUCKET IS STILL HOOKED",
	"light_bucket": "AN EMPTY BUCKET IS TOO LIGHT",
	"tipped_too_soon": "TIPPED TOO SOON",
	"road_dropped": "NO ROAD LEFT",
	"empty_pen": "HE IS STILL OUTSIDE",
	"smashed_road": "STRAIGHT THROUGH THE ROAD",
	"beast_on_the_road": "HE IS STILL HUNGRY",
	"beast_off_his_fish": "A FISH IS NOT A LOCK",
	"second_guard": "ONE MORE GUARD",
	"water_bypass": "WATER TOOK THE OTHER WAY",
	"lava_bypass": "LAVA TOOK THE OTHER WAY",
	"missing_bridge_support": "NOTHING HOLDS THE LIFT",
	"unmixed_spill": "IT RAN OUT BEFORE THEY MET",
	"gap": "NO BRIDGE YET",
	"bridge_expires_at_closed_gate": "THE SECOND GATE IS SHUT",
	"drained_channel": "THE CHANNEL RAN DRY",
	"surge_without_ferry": "NOTHING TO LIFT",
	"ferry_adrift": "THERE GOES THE FERRY",
	"no_ferry_at_the_bank": "NO FERRY YET",
	"wound_too_soon": "IT LEFT WITHOUT ANYONE",
	"ferry_on_the_other_side": "THE FERRY IS OVER THERE",
	"ferry_left_empty": "CAST OFF TOO SOON",
	"lane_without_floor": "NO FLOOR DOWN THERE",
	"nobody_on_the_lift": "THE LIFT NEEDS SOMEONE",
	"key_in_the_lift": "THE KEY JAMMED THE LIFT",
	"cart_without_brake": "NOTHING STOPPED THE CART",
	"rock_without_cart": "NO CART UNDER IT",
	"bell_too_early": "THE DOOR IS STILL SHUT",
	"lane_still_empty": "NOBODY IS DOWN THERE",
	"press_came_down": "ONE TOOTH TOO FAR",
	"flood_clock_ran_out": "OUT OF TEETH",
	"drained_dock": "PULLED THE PLUG",
	"sealed_flood_gate": "THE GATE WAS SEALED",
	"flood_without_raft": "NOTHING TO FLOAT ON",
	"raft_without_chain": "NOTHING HELD THE RAFT",
	"raft_still_below": "THE RAFT IS STILL DOWN",
	"key_in_the_shaft": "NOBODY CAUGHT THE KEY",
	"lift_left_empty": "IT LEFT WITHOUT YOU",
	"chest_still_locked": "THE KEY IS STILL UP THERE",
	"spikes_came_down": "STOP THE SPIKES FIRST",
	"support_pulled": "NOTHING HOLDS THE BRIDGE",
	"winch_flooded": "THE WINCH IS UNDER WATER",
	"bars_without_beast": "HE IS STILL OUTSIDE",
	"plugged_furnace": "THE LAVA JAMMED",
	"scout_met_the_beast": "HE WAS STILL LOOSE",
	"scout_at_the_gap": "NO WAY OVER THE GAP",
	"nobody_under_the_chute": "NOBODY CAUGHT THE KEY",
	"partner_cannot_lead": "WRONG ONE FIRST",
	"chute_shut_too_soon": "THE CHUTE SHUT TOO SOON",
	"one_seat_empty": "ONE SEAT WAS EMPTY",
}

## Grid of positions on the pause screen, in art units.
const PICK_COLUMNS := 5
const PICK_STEP := Vector2(158.0, 150.0)
const PICK_TOP := 214.0
## The pause screen sits this much above the middle, so that four rows fit a short phone.
const PAUSE_RISE := 300.0

## Settings on the pause screen: name in the save, words on the pill.
const TOGGLES := [["confirm_taps", "CONFIRM TAPS"], ["calm_motion", "CALM MOTION"]]

var _over := false
var _toggles := {}
## Shown while a first tap has only selected a ring.
var _cancel := Ui.Pill.new("CANCEL", Vector2(230.0, 84.0), 34)
## A win with another board behind it. The round button then leads there.
var _has_next := false
var _picks: Array[Node2D] = []
var _shown := 1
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
@onready var _retry_icon: Sprite2D = %RetryIcon
@onready var _next_icon: Sprite2D = %NextIcon
@onready var _closing: Label = %Closing
@onready var _pick: Node2D = %Pick


func _ready() -> void:
	_build_picker()
	_cancel.name = "Cancel"
	_cancel.position = Vector2(250.0, 0.0)
	_cancel.hide()
	_footer.add_child(_cancel)


func _process(delta: float) -> void:
	_time += delta
	_nudge = maxf(0.0, _nudge - delta)
	_halo.modulate = Color(0.55, 0.36, 0.12) * (0.55 + 0.45 * sin(_time * 3.4))
	_restart.rotation = sin(_time * 9.0) * 0.18 * smoothstep(0.0, 0.5, _nudge)


## Show the place in the campaign, which is not the board's ID.
func set_level(position_shown: int) -> void:
	_title.text = "LEVEL %d" % position_shown
	_shown = position_shown


## One coin per playable position. Later positions appear as they are built.
func _build_picker() -> void:
	var count := Campaign.last_playable()
	for i in count:
		var coin: Node2D = _pick.duplicate()
		var row := i / PICK_COLUMNS
		var in_row := mini(PICK_COLUMNS, count - row * PICK_COLUMNS)
		coin.position = Vector2((i % PICK_COLUMNS - (in_row - 1) * 0.5) * PICK_STEP.x, PICK_TOP + row * PICK_STEP.y)
		coin.name = "Pick%d" % (i + 1)
		(coin.get_node("Number") as Label).text = str(i + 1)
		coin.show()
		_paused.add_child(coin)
		_picks.append(coin)
	var below := PICK_TOP + ceilf(count / float(PICK_COLUMNS)) * PICK_STEP.y
	for i in TOGGLES.size():
		var pill := Ui.Pill.new("", Vector2(400.0, 88.0), 30)
		pill.name = "Toggle_" + TOGGLES[i][0]
		pill.position = Vector2((i - 0.5) * 424.0, below - 10.0)
		_paused.add_child(pill)
		_toggles[TOGGLES[i][0]] = pill
	_details.position.y = below + 60.0


## Light the coins that may be picked.
func _refresh_picker() -> void:
	for entry: Array in TOGGLES:
		var on := Progress.option(entry[0])
		_toggles[entry[0]].lit = on
		_toggles[entry[0]].words.text = "%s  ·  %s" % [entry[1], "ON" if on else "OFF"]
	for i in _picks.size():
		_picks[i].modulate = Color.WHITE if Progress.is_open(i + 1) else Color(0.42, 0.46, 0.55, 0.75)
		_picks[i].scale = Vector2.ONE * (1.16 if i + 1 == _shown else 1.0)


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
	_paused.position = view * 0.5 - Vector2(0.0, PAUSE_RISE * art_scale)


## Put the golden words of a win where this board has room for them.
func set_award(at: Vector2) -> void:
	_award.position = at


## Name of the button under a point, or an empty string.
func button_at(point: Vector2, pixels_per_dp: float) -> String:
	var reach := MIN_TOUCH_DP * 0.5 * pixels_per_dp
	var unit := _header.scale.x
	if _curtain.visible:
		if point.distance_to(_paused.position) < 100.0 * unit:
			return "pause"
		for i in _picks.size():
			if point.distance_to(_picks[i].global_position) < maxf(62.0 * unit, reach):
				return "level:%d" % (i + 1) if Progress.is_open(i + 1) else ""
		for option: String in _toggles:
			if _toggles[option].holds(_paused.to_local(point), reach / unit):
				return "option:" + option
	elif _cancel.visible and _cancel.holds(_footer.to_local(point), reach / unit):
		return "cancel"
	if point.distance_to(_pause.global_position) < maxf(56.0 * unit, reach):
		return "pause"
	if point.distance_to(_restart.global_position) < maxf(56.0 * unit, reach):
		return "restart"
	if not _curtain.visible and point.distance_to(_footer.global_position) < maxf(84.0 * unit, reach):
		return ("next" if _has_next else "restart") if _over else "hint"
	return ""


## A button gives under the finger and springs back.
func press(button: String, down: bool) -> void:
	var target: Node2D = {"pause": _resume if _curtain.visible else _pause, "restart": _retry if _over and not _has_next else _restart, "hint": _hint, "next": _retry}.get(button)
	if button.begins_with("level:"):
		target = _picks[int(button.get_slice(":", 1)) - 1]
	elif button.begins_with("option:"):
		target = _toggles[button.get_slice(":", 1)]
	elif button == "cancel":
		target = _cancel
	if target != null:
		var tween := create_tween()
		tween.tween_property(target, "scale", Vector2.ONE * (0.90 if down else 1.0) * (1.16 if button == "level:%d" % _shown else 1.0), 0.06 if down else 0.20).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A first tap has selected a ring, so offer the way back.
func show_selection(on: bool) -> void:
	if _cancel.visible != on:
		_cancel.visible = on
		_cancel.scale = Vector2.ONE


## Freeze screen on or off.
func set_paused(on: bool) -> void:
	if on:
		_refresh_picker()
	_curtain.visible = on
	_pause.visible = not on
	_resume.visible = on


## Draw the hidden screens once too. See Board.warm_up.
func warm_up() -> void:
	for node: CanvasItem in [_retry, _message, _award, _resume, _next_icon, _closing]:
		node.show()
	_curtain.show()


## Small print under the pause button, for test builds.
func set_details(text: String) -> void:
	_details.text = text


## Fresh try: everything back to the opening state.
func reset() -> void:
	_over = false
	_has_next = false
	_retry_icon.show()
	_next_icon.hide()
	_closing.hide()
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


## Celebrate above the board and lead on, from the last board to the last screen.
## The button at the top still replays.
func show_win(pulls: int, best: int, has_next := false, finale := false) -> void:
	_score.text = "%d %s  ·  BEST %d" % [pulls, "PULL" if pulls == 1 else "PULLS", best]
	_has_next = has_next
	_retry_icon.visible = not has_next
	_next_icon.visible = has_next
	_closing.visible = finale or not has_next
	_closing.text = "CAMPAIGN COMPLETE" if finale else "MORE LEVELS TO COME"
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
