class_name Hud
extends Node2D
## Shared header, the trip and the hint button at the bottom, outcome messages
## and the pause screen. All words are live text, never part of an image. The
## round button turns over from hint to retry, so the board and the cause of a
## loss stay in view. The HUD shows what an Expedition says and decides nothing.

const ART_WIDTH := 941.0
## Distance of the hint button centre from the bottom edge, in art units.
const HINT_FROM_BOTTOM := 96.0
const MIN_TOUCH_DP := 48.0
## Words of a loss whose short scene tells another story than the rule.
const SCENE_TEXT := {"crocodile": "BLESS YOU"}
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
	"wheel_not_turned": "THE WHEEL HAS NOT TURNED",
	"trough_is_dry": "THE TROUGH IS STILL DRY",
	"beast_broke_the_trap": "HE WAS STILL OUTSIDE",
	"cart_hit_the_bars": "THE BARS STOPPED THE CART",
	"key_down_the_shaft": "THE KEY SWUNG AWAY",
}

const STAR := preload("res://art/expedition/star.png")
const NO_STAR := preload("res://art/expedition/star_empty.png")
const RELIC := preload("res://art/expedition/relic.png")
const DIAMOND := preload("res://art/expedition/diamond.png")
const PAW := preload("res://art/expedition/paw.png")
const LINE_STEP := 44.0

var menu: PauseMenu
var purse := Purse.new()

var _over := false
## Shown while a first tap has only selected a ring.
var _cancel := Ui.Pill.new("CANCEL", Vector2(230.0, 84.0), 34)
## The way back to room 8 for a fox that was left behind.
var _fox := Ui.Pill.new("BRING THE FOX", Vector2(296.0, 84.0), 27)
## The disaster album, after a defeat in one of its rooms.
var _album := Ui.Pill.new("", Vector2(300.0, 84.0), 27)
## A win with another board behind it. The round button then leads there.
var _has_next := false
var _time := 0.0
var _nudge := 0.0
var _stars: Array[Sprite2D] = []
var _lines: Array[Node2D] = []
var _award_foot := 0.0
var _debit := Ui.label("", 32, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
var _telling: Tween
var _shade := Ui.picture(preload("res://art/shared/glow_soft.png"))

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
@onready var _retry_icon: Sprite2D = %RetryIcon
@onready var _next_icon: Sprite2D = %NextIcon
@onready var _closing: Label = %Closing


func _ready() -> void:
	menu = %Paused
	purse.name = "Purse"
	_footer.add_child(purse)
	_footer.move_child(purse, 0)
	_cancel.name = "Cancel"
	_cancel.position = Vector2(250.0, 0.0)
	_cancel.hide()
	_footer.add_child(_cancel)
	_fox.name = "Fox"
	_fox.position = Vector2(286.0, 0.0)
	_fox.words.position.x += 22.0
	_fox.add_child(Ui.picture(PAW, Vector2(-116, 0), 0.8))
	_fox.hide()
	_footer.add_child(_fox)
	_album.name = "Album"
	_album.position = Vector2(286.0, 0.0)
	_album.hide()
	_footer.add_child(_album)
	Ui.place(_debit, Vector2(0, 46))
	_message.add_child(_debit)
	# The words of a win may lie on gears, chains and bricks. A soft night behind them.
	_shade.modulate = Color(0.012, 0.022, 0.04, 0.86)
	_award.add_child(_shade)
	_award.move_child(_shade, 0)
	for i in 3:
		var star := Ui.picture(NO_STAR, Vector2((i - 1) * 84.0, -112.0 - (14.0 if i == 1 else 0.0)), 1.3)
		star.name = "Star%d" % (i + 1)
		_award.add_child(star)
		_stars.append(star)


func _process(delta: float) -> void:
	_time += delta
	_nudge = maxf(0.0, _nudge - delta)
	_halo.modulate = Color(0.55, 0.36, 0.12) * (0.55 + 0.45 * sin(_time * 3.4))
	_restart.rotation = sin(_time * 9.0) * 0.18 * smoothstep(0.0, 0.5, _nudge)


## Show the place in the campaign, which is not the board's ID.
func set_level(position_shown: int) -> void:
	_title.text = "LEVEL %d" % position_shown


## Show a session at rest: its gold, the way to the vault, or that this is beside it.
func set_trip(trip: Expedition, shown: int) -> void:
	purse.show_trip(trip)
	menu.refresh(trip, shown)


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
	var top := safe_top + 112.0 * art_scale
	menu.scale = Vector2.ONE * art_scale
	menu.position = Vector2(view.x * 0.5, top + maxf(0.0, view.y - top - PauseMenu.HEIGHT * art_scale) * 0.4)


## How far the words of a win reach down, on the board.
func award_foot() -> float:
	return _award.position.y + _award_foot


## Put the golden words of a win where this board has room for them.
func set_award(at: Vector2) -> void:
	_award.position = at


## Name of the button under a point, or an empty string.
func button_at(point: Vector2, pixels_per_dp: float) -> String:
	var reach := MIN_TOUCH_DP * 0.5 * pixels_per_dp
	var unit := _header.scale.x
	if point.distance_to(_pause.global_position) < maxf(56.0 * unit, reach):
		return "pause"
	if point.distance_to(_restart.global_position) < maxf(56.0 * unit, reach):
		return "restart"
	if _curtain.visible:
		return menu.button_at(point, reach)
	for pill: Ui.Pill in [_cancel, _fox, _album]:
		if pill.holds(_footer.to_local(point), reach / unit):
			return pill.name.to_lower()
	if point.distance_to(_footer.global_position) < maxf(84.0 * unit, reach):
		return ("next" if _has_next else "restart") if _over else "hint"
	return ""


## A button gives under the finger and springs back.
func press(button: String, down: bool) -> void:
	var target: Node2D = {"pause": _pause, "restart": _retry if _over and not _has_next else _restart, "hint": _hint, "next": _retry, "cancel": _cancel, "fox": _fox, "album": _album}.get(button)
	var rest := 1.0
	if _curtain.visible and button != "restart":
		target = menu.target(button)
		if button.begins_with("level:"):
			rest = menu.rest_size(int(button.get_slice(":", 1)))
	if target != null:
		var tween := create_tween()
		tween.tween_property(target, "scale", Vector2.ONE * (0.90 if down else 1.0) * rest, 0.06 if down else 0.20).set_trans(Tween.TRANS_BACK if not down else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A first tap has selected a ring, so offer the way back.
func show_selection(on: bool) -> void:
	if _cancel.visible != on:
		_cancel.visible = on
		_cancel.scale = Vector2.ONE


## Freeze screen on or off.
func set_paused(on: bool) -> void:
	_curtain.visible = on
	_pause.visible = not on
	_resume.visible = on


## Draw the hidden screens once too. See Board.warm_up.
func warm_up() -> void:
	for node: CanvasItem in [_retry, _message, _award, _resume, _next_icon, _closing, _fox, _cancel, _album]:
		node.show()
	_curtain.show()


## Small print on the pause screen.
func set_details(text: String, speed := "") -> void:
	menu.set_details(text, speed)


## Fresh try: everything back to the opening state.
func reset() -> void:
	_over = false
	_has_next = false
	if _telling != null:
		_telling.kill()
	_retry_icon.show()
	_next_icon.hide()
	_closing.hide()
	_message.hide()
	_award.hide()
	_retry.hide()
	_fox.hide()
	_album.hide()
	show_selection(false)
	_hint.show()
	_hint.scale = Vector2.ONE
	set_paused(false)


## One line above the bulb that goes away by itself.
func tell(words: String, seconds := 3.2) -> void:
	if _over:
		return
	_text.text = words
	_debit.text = ""
	_pop(_message)
	_telling = create_tween()
	_telling.tween_interval(seconds)
	_telling.tween_property(_message, "modulate:a", 0.0, 0.3)
	_telling.tween_callback(_message.hide)


## Name the cause, take the gold that was really lost, and offer an instant retry.
## The board stays visible. receipt is empty or as Expedition writes it.
func show_loss(reason: String, receipt := {}, trip: Expedition = null, with_fox := false, variant := "") -> void:
	_text.text = SCENE_TEXT.get(reason, LOSS_TEXT.get(reason, "TRY AGAIN")) if variant == "quick" else LOSS_TEXT.get(reason, "TRY AGAIN")
	var scored := trip != null and trip.mode() == "scored"
	_debit.text = ""
	if scored and receipt.get("debit", 0) > 0:
		_debit.text = "−%d  ·  %d LEFT" % [receipt.debit, receipt.pouch]
	elif scored:
		_debit.text = "NO GOLD LOST"
	if receipt.get("fox_lost", false):
		_debit.text += "   ·   THE FOX WENT BACK TO CAMP" if _debit.text != "" else "THE FOX WENT BACK TO CAMP"
	if scored:
		purse.change(receipt.get("pouch", 0), trip)
	_turn_over()
	_fox.visible = with_fox
	if with_fox:
		purse.hide_way()
	_pop(_message)


## The way into the album. fresh stamps a page that has just been found.
func show_album(found: int, fresh: bool) -> void:
	purse.hide_way()
	_album.lit = fresh
	_album.words.text = ("NEW DISASTER  %d/%d" if fresh else "DISASTERS  %d/%d") % [found, Album.ENTRIES.size()]
	_album.show()
	_album.scale = Vector2.ONE
	if fresh:
		_album.modulate.a = 0.0
		_album.scale = Vector2.ONE * 2.2
		_album.rotation = -0.20
		var tween := create_tween().set_parallel()
		tween.tween_property(_album, "modulate:a", 1.0, 0.10).set_delay(0.25)
		tween.tween_property(_album, "scale", Vector2.ONE, 0.16).set_delay(0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(_album, "rotation", 0.0, 0.16).set_delay(0.25)
		tween.tween_callback(Sound.play.bind("stamp")).set_delay(0.40)


## Celebrate above the board and lead on. The button at the top still replays.
## closing is the line over the round button. silver is true after the first win of
## a room that kept pins back: nobody has seen its amber yet.
func show_win(pulls: int, best: int, receipt: Dictionary, trip: Expedition, closing := "", with_fox := false, silver := false) -> void:
	_has_next = true
	_retry_icon.hide()
	_next_icon.show()
	_closing.visible = closing != ""
	_closing.text = closing
	_fox.visible = with_fox
	if with_fox:
		purse.hide_way()
	for line in _lines:
		line.queue_free()
	_lines.clear()
	var kept := trip.stars(trip.board())
	if trip.mode() == "scored":
		_score.text = "+%d GOLD" % receipt.gold
	elif trip.mode() == "practice":
		_score.text = "PRACTICE  ·  %d %s  ·  BEST %d" % [pulls, "PULL" if pulls == 1 else "PULLS", best]
	else:
		_score.text = "FOX RESCUE"
	for i in 3:
		_stars[i].visible = trip.mode() == "scored"
		_stars[i].texture = STAR if i < receipt.stars else NO_STAR
		_stars[i].scale = Vector2.ONE * 1.3
		if i < receipt.stars:
			_stars[i].scale = Vector2.ZERO
			create_tween().tween_property(_stars[i], "scale", Vector2.ONE * 1.3, 0.36).set_delay(0.30 + i * 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not receipt.bank.is_empty():
		_line("TRIP %d  ·  BEST %d  ·  VAULT +%d" % [receipt.bank.haul, receipt.bank.best, receipt.bank.credit], Ui.GOLD)
	if receipt.find:
		_line("A HIDDEN DIAMOND", Color(0.62, 0.88, 1.0), DIAMOND, 0.72)
	if Copy.FOX.has(receipt.fox):
		_line(Copy.FOX[receipt.fox], Ui.CREAM, PAW, 0.66)
	if silver:
		_line("SILVER PINS ARE WAITING HERE NOW", Ui.CREAM)
	elif not receipt.relic:
		_line("THE AMBER STAYED BEHIND", Ui.CREAM, RELIC, 0.62, Color(0.34, 0.38, 0.48))
	if trip.mode() == "scored" and kept > receipt.stars:
		_line("YOUR BEST HERE IS %d STARS" % kept, Ui.CREAM)
	_award_foot = 90.0 + _lines.size() * LINE_STEP
	_put_shade(-190.0 if _stars[0].visible else -90.0, _award_foot)
	if trip.mode() == "scored":
		purse.change(receipt.pouch, trip)
	_turn_over()
	_pop(_award, 0.55)


## Darken the board from top to bottom of the award, fading out all round.
func _put_shade(top: float, bottom: float) -> void:
	var box := _shade.texture.get_size()
	_shade.position = Vector2(0.0, (top + bottom) * 0.5)
	_shade.scale = Vector2(1180.0, (bottom - top) * 1.55) / box


## Fly something from the board into the pouch. at is a point on the screen.
func collect(texture: Texture2D, at: Vector2) -> void:
	var item := Ui.picture(texture, _footer.to_local(at), 0.8)
	_footer.add_child(item)
	var to := purse.mouth()
	var from := item.position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		item.position = from.lerp(to, t) - Vector2(0.0, sin(t * PI) * 90.0)
		item.scale = Vector2.ONE * lerpf(0.8, 0.42, t), 0.0, 1.0, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(item.queue_free)


## One line under the golden words, with a small picture before it.
func _line(words: String, color: Color, art: Texture2D = null, size := 1.0, tint := Color.WHITE) -> void:
	var line := Node2D.new()
	line.position = Vector2(0.0, 104.0 + _lines.size() * LINE_STEP)
	var label := Ui.label(words, 30, color)
	line.add_child(label)
	if art != null:
		var half := Ui.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x * 0.5
		label.position.x += 20.0
		var icon := Ui.picture(art, Vector2(-half - 12.0, 0), size)
		icon.modulate = tint
		line.add_child(icon)
	_award.add_child(line)
	_lines.append(line)


func _pop(what: Node2D, from := 0.9) -> void:
	if _telling != null:
		_telling.kill()
	what.show()
	what.modulate.a = 0.0
	what.scale = Vector2.ONE * from
	var tween := create_tween().set_parallel()
	tween.tween_property(what, "modulate:a", 1.0, 0.18)
	tween.tween_property(what, "scale", Vector2.ONE, 0.32 if from > 0.8 else 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
