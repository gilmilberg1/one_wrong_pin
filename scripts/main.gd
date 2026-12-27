class_name Main
extends Node2D
## Fits the layers to the phone, routes fingers to rings and buttons, starts a
## fresh board for every try, and owns the session that outlives the boards. It
## asks before anything costs gold, but what things cost and earn is decided in
## Expedition. The board keeps one uniform scale. On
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
## First row of the painted cave that is drawn again in front, just above its surface.
const PAINTED_LAKE := 1376.0
## Row of the ceiling picture where its mist has faded out.
const CEILING_MIST_END := 317.0
const FINALE := "res://scenes/finale.tscn"
## In the first two rooms the next ring pulses by itself after so many seconds.
const TUTOR_AFTER := 5.0
const TUTOR_ROOMS := 2
## The room in which the golden hand shows that a ring can be held, until the player
## has done it once, and how often it comes. Room 1 has nothing to choose yet, and
## from room 3 on it would give the first move away.
const LESSON_ROOM := 2
const LESSONS := 2
## A look of this length, in seconds, counts as understood.
const LEARNED := 0.45

## Open one board directly by its ID, for tests. 0 continues the campaign.
@export var start_board := 0
## Who arrives with the miner in start_board, none or riding.
@export var start_with := "none"
## Pretend a camera notch of this height in viewport units, for desktop tests.
@export var test_notch := 0.0

var board: Board
## Place in the campaign, 1 to 20. This is the number the player sees.
var position_in_campaign := 1
## The trip, its pouch, and what is played beside it.
var trip := Expedition.new()

var _scene: PackedScene
var _touch := PinInput.new()
var _button := ""
var _button_finger := -1
var _lesson: Lesson
var _lessons := 0
var _knows_look := false
var _board_at := Vector2.ZERO
var _changing := false
## The last screen while it is open.
var _finale: Finale
## A bonus room while it is open, and whether it was opened from the pause screen.
var _bonus: BonusRoom
var _bonus_picked := false
## Tries of the bonus room so far. On the way there are two.
var _bonus_tries := 0
## The home screen while it is open, and the page of it that a bonus room or a replay
## was opened from. An empty name leads back to the pause screen.
var _home: HomeScreen
var _from_home := ""
## Where the finger took hold of the pin of the home screen.
var _held_at := Vector2.ZERO
## Scale of the board, also while there is none.
var _unit := 1.0
## The recipe that is played again, or empty, and how it is presented. A replay has a
## board of its own and never asks the trip anything. See Album.
var _tape := {}
var _tape_show := "quick"
## After a replay: the pause screen with the album open.
var _to_album := false
var _speed := PackedFloat32Array()
## Times of the last gestures for the small print, in milliseconds.
var _watch := Stopwatch.new()
var _last_frame := 0
var _sheet := Sheet.new()
## What each button of the open question does.
var _answers := {}
## True while the saved pulls of a room are played again behind the shade.
var _catching_up := false
var _idle := 0.0
## The speed of time that the board asked for last, and whether it is rushed now.
var _pace := 1.0
var _running := false
## The painted cave of a room that has one, and the same from its lake down in front.
var _painting := Sprite2D.new()
var _painting_front := Sprite2D.new()
## What the finger did last, for sound and touch.
var _feel := ""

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
	add_child(Sound.new())
	apply_options()
	add_child(_sheet)
	for picture: Sprite2D in [_painting, _painting_front]:
		picture.centered = false
		picture.material = ShaderMaterial.new()
		picture.material.shader = preload("res://shaders/cave.gdshader")
		picture.hide()
	_painting_front.material.set_shader_parameter("front", true)
	# Further down the front one covers the other, so that is never drawn.
	_painting.region_enabled = true
	_painting.region_rect = Rect2(0, 0, 756, PAINTED_LAKE + 28.0)
	_painting_front.region_enabled = true
	_painting_front.region_rect = Rect2(0, PAINTED_LAKE, 756, 1844 - PAINTED_LAKE)
	$Backdrop.add_child(_painting)
	$Foreground.add_child(_painting_front)
	# Whoever plays for the first time lands in the first room, without any menu.
	var known := is_known()
	trip.open()
	if start_board > 0:
		trip.jump(Campaign.position_of(start_board), start_with)
	apply_finishes()
	if HomeScreen.offered and known and start_board == 0:
		_changing = true
		_open_home()
	else:
		_open()


## True when this phone has a save of any build.
static func is_known() -> bool:
	return [Progress.path, Expedition.file(), Expedition.file() + ".new", Expedition.file() + ".old"].any(FileAccess.file_exists)


## Load the room of the session, draw every effect once behind the shade, then
## start with a clean board, or where the player left it.
func _open() -> void:
	_changing = true
	Sound.hushed = true
	position_in_campaign = trip.place().seat
	_scene = load(Campaign.SCENES[trip.board()])
	_load_board()
	board.warm_up()
	_hud.warm_up()
	for i in 4:
		await get_tree().process_frame
	_load_board()
	_hud.reset()
	await get_tree().process_frame
	await _catch_up()
	if _to_album:
		_to_album = false
		set_paused(true)
		_hud.menu.show_album(true)
	if _home != null:
		await _home.close()
		_shade.color.a = 1.0
		_close_home()
	_changing = false
	_speed.clear()
	create_tween().tween_property(_shade, "color:a", 0.0, 0.25)


## Leave for the room where the session stands now.
func _travel() -> void:
	if _changing:
		return
	_changing = true
	_let_go()
	_sheet.hide()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	set_paused(false)
	_close_finale()
	_close_bonus()
	_close_home()
	_open()


## Play the saved pulls again, fast, silent and without any reward, so that every
## prop stands where it stood. A finished try shows its settled result at once.
func _catch_up() -> void:
	var done: Array = trip.place().pulls.duplicate()
	if not done.is_empty():
		var calm := Fx.calm
		Fx.calm = true
		_catching_up = true
		for pin_id: String in done:
			await board.pull(pin_id)
		_catching_up = false
		Fx.calm = calm
	_go_live()
	if trip.place().status != "playing":
		_show_outcome(true)


## From here on every pull is stored and counted.
func _go_live() -> void:
	Sound.silent_board = not Show.enhanced and board.level == 13
	Sound.hushed = false
	Sound.fresh()
	Sound.music(true)
	board.judge = _judge
	board.presenter = func(reason: String) -> String: return Show.lost(board.level, reason)
	board.lesson = Show.lesson(board.level)
	board.greet()
	board.pin_pulled.connect(func(pin_id: String) -> void: _release_sound(pin_id))
	board.won.connect(func(_pulls: int) -> void:
		Show.won(board.level)
		_show_outcome(false))
	board.lost.connect(func(reason: String) -> void:
		if board.variant == "encore":
			trip.saw_encore(Album.id_of(board.level, reason))
		_show_outcome(false))
	_watch.follow(board)
	_hud.set_trip(trip, position_in_campaign)
	_idle = 0.0


## The one place where a pull is accepted. It is saved before anything moves.
func _judge(before: Dictionary, pin_id: String) -> Dictionary:
	var next := trip.pull(before, pin_id)
	_idle = 0.0
	if trip.unsaved:
		_ask_to_save()
	return next


## After the last board: the way out, and every level to play again.
func show_finale() -> void:
	if _changing or _finale != null:
		return
	_changing = true
	_let_go()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.30)
	await tween.finished
	_close_bonus()
	_finale = (load(FINALE) as PackedScene).instantiate()
	_finale.trip = trip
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


## --- The home screen ----------------------------------------------------------

## Leave the board for the home screen. Every pull is saved, so PLAY leads back to
## exactly this place.
func go_home() -> void:
	if _changing or _home != null:
		return
	_changing = true
	_let_go()
	_sheet.hide()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	set_paused(false)
	_open_home()


## Behind the shade: the board leaves the memory, the painting comes.
func _open_home(page := "") -> void:
	_from_home = ""
	Sound.stop()
	Sound.hushed = true
	Sound.silent_board = false
	_drop_board()
	_home = HomeScreen.new()
	add_child(_home)
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.hide()
	_home.refresh(trip, _next_seat())
	_fit()
	_home.warm_up()
	for i in 2:
		await get_tree().process_frame
	_home.is_warm()
	_home.turn_to(page)
	await get_tree().process_frame
	Sound.hushed = false
	Sound.fresh()
	Sound.music(true)
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.30)


func _close_home() -> void:
	if _home == null:
		return
	_home.free()
	_home = null
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.show()


func _drop_board() -> void:
	if _pace != 1.0 or _running:
		Engine.time_scale = 1.0
		_pace = 1.0
		_running = false
	if board != null:
		_stage.remove_child(board)
		board.free()
		board = null
	_scene = null
	for picture: Sprite2D in [_painting, _painting_front]:
		picture.texture = null


## The level that the golden pin opens.
func _next_seat() -> int:
	if trip.mode() == "rescue":
		return trip.place().seat
	var run: Dictionary = trip.data.run
	var on: bool = run.status == "won" and run.seat < Campaign.ORDER.size() and not (BonusRoom.offered and trip.bonus_due(true) > 0)
	return run.seat + int(on)


## Make the session ready for PLAY: a practice is left, a lost try starts again, and a
## won room leads to the next one. An open try is not touched.
func _settle() -> bool:
	if trip.mode() == "practice" and not trip.leave_aside():
		return false
	var here := trip.place()
	if here.status == "lost":
		return trip.retry()
	if here.status == "won" and trip.mode() == "scored" and _next_seat() != here.seat:
		return trip.advance() != ""
	return true


## The golden pin came out. The board loads while the soaked miner looks at the player.
func _play() -> void:
	if _changing or _home == null:
		return
	if not _settle():
		_home.let_go()
		_ask_to_save(_play)
		return
	_changing = true
	_sheet.hide()
	ResourceLoader.load_threaded_request(Campaign.SCENES[trip.board()])
	_home.pull(trip.place().seat)
	await _home.covered
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.show()
	_open()


## --- Bonus rooms --------------------------------------------------------------

## Open a bonus room, on the way after a level, or picked on the pause screen. The
## board waits behind it exactly as it is.
func open_bonus(id: int, picked := false) -> void:
	if _changing:
		return
	_changing = true
	_let_go()
	_sheet.hide()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	set_paused(false)
	_close_bonus()
	_close_home()
	_bonus_picked = picked
	_bonus_tries = 1
	_bonus = BonusRoom.new()
	_bonus.id = id
	add_child(_bonus)
	_stage.process_mode = Node.PROCESS_MODE_DISABLED
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.hide()
	_bonus.won.connect(_bonus_won)
	_bonus.lost.connect(_bonus_lost)
	_fit()
	_bonus.warm_up()
	for i in 4:
		await get_tree().process_frame
	_bonus.again()
	_bonus.show_restart(true)
	await get_tree().process_frame
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.25)
	var words := BonusRoom.words(_bonus.world)
	_ask(words[0], words[1], [["play", "PLAY", true], ["leave", "BACK" if picked else "SKIP", false]], {"play": _bonus.start, "leave": _leave_bonus}, "NO PIN CAN SLIDE PAST ANOTHER")


func _close_bonus() -> void:
	if _bonus == null:
		return
	_bonus.free()
	_bonus = null
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	for layer: CanvasItem in [$Backdrop, _stage, $Foreground, _hud]:
		layer.show()


## On with the trip, or back to the page it was picked from.
func _leave_bonus() -> void:
	if _changing:
		return
	get_tree().paused = false
	if not _bonus_picked:
		if trip.bonus_due() > 0 and not trip.leave_bonus():
			_ask_to_save(_leave_bonus)
			return
		_advance()
		return
	_changing = true
	_let_go()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	_close_bonus()
	if _from_home != "":
		_open_home(_from_home)
		return
	set_paused(true)
	_hud.menu.show_bonus(true)
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.22)


func _bonus_again() -> void:
	if _changing or not _may_try():
		return
	_changing = true
	_let_go()
	get_tree().paused = false
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.10)
	await tween.finished
	_bonus_tries += 1
	_bonus.again()
	_bonus.show_restart(_may_try())
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.20)
	_bonus.start()


func _may_try() -> bool:
	return _bonus_picked or _bonus_tries < 2


func _bonus_won(left: float) -> void:
	Sound.play("win", -4.0)
	var id := _bonus.id
	var prize := BonusRoom.Rules.prize(Expedition.BALANCE, left)
	var fresh := trip.bonus_won(id) == 0
	var before: Array = Expedition.FINISHES.filter(trip.is_unlocked)
	if not trip.win_bonus(id, prize.gold):
		_ask_to_save(_bonus_won.bind(left))
		return
	apply_finishes()
	var news := ""
	for finish: String in Expedition.FINISHES:
		if trip.is_unlocked(finish) and finish not in before:
			news = "NEW: " + PauseMenu.FINISH_NAMES[finish]
	var title := "+%d GOLD" % prize.gold if fresh else "RESCUED AGAIN"
	var line := "%d FOR THE RESCUE  ·  %d FOR SPEED" % [prize.win, prize.speed] if fresh else "THE PRIZE IS IN YOUR VAULT ALREADY"
	var next := id % BonusRoom.Rules.rooms().size() + 1
	var buttons := [["next", "NEXT ROOM", true], ["leave", "BACK", false]] if _bonus_picked else [["leave", "GO ON", true]]
	_ask(title, line, buttons, {"next": open_bonus.bind(next, true), "leave": _leave_bonus}, news if news != "" else ("SAFE IN YOUR VAULT" if fresh else ""))


func _bonus_lost() -> void:
	Sound.play("lose", -7.0)
	var buttons := [["leave", "BACK" if _bonus_picked else "GO ON", not _may_try()]]
	if _may_try():
		buttons.push_front(["again", "TRY AGAIN", true])
	_ask("NOTHING IS LOST", "YOUR GOLD AND YOUR STARS ARE SAFE", buttons, {"again": _bonus_again, "leave": _leave_bonus}, "" if _bonus_picked else ("ONE MORE TRY" if _may_try() else "IT WAITS UNDER BONUS ROOMS"))


## The pins go out of sight, so that a pause is no time to think.
func _pause_bonus() -> void:
	if _changing or not _bonus.can_touch():
		return
	_let_go()
	_bonus.conceal(true)
	get_tree().paused = true
	_ask("PAUSED", "THE CLOCK STANDS STILL", [["resume", "RESUME", true], ["leave", "LEAVE", false]], {
		"resume": func() -> void:
			get_tree().paused = false
			_bonus.conceal(false),
		"leave": _leave_bonus,
	})


## --- The disaster album -------------------------------------------------------

## Play a found disaster again on a board of its own. The trip waits untouched.
func open_tape(tape: Dictionary, variant := "") -> void:
	if _changing or not Album.is_playable(tape):
		return
	_changing = true
	_let_go()
	_sheet.hide()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	set_paused(false)
	_close_home()
	_hud.hide()
	Sound.hushed = true
	_tape = tape
	_tape_show = variant if variant != "" else String(tape.get("variant", "quick"))
	_scene = load(Campaign.SCENES[tape.board])
	_load_board()
	board.warm_up()
	for i in 4:
		await get_tree().process_frame
	_load_board()
	await get_tree().process_frame
	var calm := Fx.calm
	Fx.calm = true
	_catching_up = true
	for pin_id: String in tape.pulls.slice(0, -1):
		await board.pull(pin_id)
	_catching_up = false
	Fx.calm = calm
	board.presenter = func(_reason: String) -> String: return _tape_show
	Sound.silent_board = false
	Sound.hushed = false
	Sound.fresh()
	Sound.music(true)
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.25)
	board.lost.connect(func(_reason: String) -> void: _tape_is_over())
	board.pin_pulled.connect(func(pin_id: String) -> void: _release_sound(pin_id))
	await board.wait(0.55)
	board.pull(tape.pulls[-1])


func _tape_is_over() -> void:
	Sound.hushed = false
	var entry: Dictionary = Album.ENTRIES[Album.index_of(_tape.id)]
	var other := "quick" if _tape_show == "encore" else "encore"
	var both: bool = _tape.get("variant") == "encore"
	_ask(entry.title, "DISASTER %d OF %d" % [Album.index_of(_tape.id) + 1, Album.ENTRIES.size()], [
		["again", "AGAIN" if not both else ("LONG ONE" if other == "encore" else "SHORT ONE"), false], ["send", "SEND CLIP", true], ["leave", "BACK", false],
	], {"again": open_tape.bind(_tape, other if both else _tape_show), "send": _send_tape, "leave": _leave_tape})


## Only this button ever opens the share sheet of the phone.
func _send_tape() -> void:
	var title: String = Album.ENTRIES[Album.index_of(_tape.id)].title
	var went := Share.send(Album.slug(_tape.id, _tape_show), title)
	_tape_is_over()
	if went == "nothing":
		_sheet.note("THIS PHONE COULD NOT SHARE IT")
	elif went != "clip":
		_sheet.note("NO CLIP ON THIS PHONE, SO IT SENDS A %s" % ("PICTURE" if went == "still" else "LINK"))


func _leave_tape() -> void:
	if _changing:
		return
	_changing = true
	_let_go()
	_sheet.hide()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.16)
	await tween.finished
	_tape = {}
	_hud.show()
	if _from_home != "":
		_open_home(_from_home)
		return
	_to_album = true
	_open()


## A page of the album: play it again, or look for it in a free practice.
func _turn_page(index: int) -> void:
	var id: String = Album.ENTRIES[index].id
	var seat := Campaign.position_of(Album.board_of(id))
	if trip.data.album.has(id):
		if Album.is_playable(trip.data.album[id]):
			open_tape(trip.data.album[id])
		else:
			_ask(Album.ENTRIES[index].title, "THIS ONE IS FROM AN OLDER GAME. ONLY ITS PICTURE IS LEFT", [["no", "CLOSE", true]], {})
	elif Progress.is_open(seat):
		_ask("LOOK FOR IT IN LEVEL %d?" % seat, "PRACTICE COSTS NOTHING, AND IT COUNTS", [["go", "PRACTICE", true], ["no", "CANCEL", false]], {
			"go": func() -> void: _go(trip.practise(seat)),
		})
	else:
		_ask("LEVEL %d IS NOT OPEN YET" % seat, "THIS DISASTER WAITS FOR YOU THERE", [["no", "CLOSE", true]], {})


## Level 3 as it was or as it is now, from the same start, in a free practice.
func _compare() -> void:
	Progress.set_option("original_show", not Progress.option("original_show"))
	Progress.set_option("timing", true)
	apply_options()
	Show.forget()
	_go(trip.practise(Campaign.position_of(13)))


## Read the player's settings again after one changed.
func apply_options() -> void:
	Fx.calm = Progress.option("calm_motion")
	_knows_look = Progress.option("knows_look")
	Show.enhanced = not Progress.option("original_show")
	Sound.apply_options()


## Looks that the vault has unlocked. They change nothing else.
func apply_finishes() -> void:
	Miner.trimmed = trip.wears("pack")
	Miner.steel = trip.wears("helmet")
	Pin.moonstone = trip.wears("moonstone")
	Miner.keepsake = trip.data.reunion
	if board != null:
		for who in board.find_children("*", "Miner", true, false):
			(who as Miner).dress()


## A turned or folded phone moves every ring away from under the finger.
func _resized() -> void:
	_let_go()
	_fit()


func _process(delta: float) -> void:
	_measure()
	_watch.look(board)
	$Foreground.modulate = Color.WHITE.lerp(Color(0.40, 0.42, 0.48), board.sight.dark if board != null else 0.0)
	if _catching_up or board != null and board.skipped and board.busy and not get_tree().paused:
		# As fast as the longest frame that the springs of a board are tested with.
		Engine.time_scale = clampf(0.16 * Engine.time_scale / maxf(delta, 0.001), 1.0, 14.0)
		_running = true
	else:
		var pace := board.pace if board != null and _bonus == null else 1.0
		# Only when it changes, so that a test may set a speed of its own.
		if _running or pace != _pace:
			Engine.time_scale = pace
		_running = false
		_pace = pace
	if not get_tree().paused:
		_touch.tick(delta)
		_tutor(delta)
	if board != null:
		board.position = _board_at + board.sway * board.scale
		_look_closer()
		if board.cave != null:
			for picture: Sprite2D in [_painting, _painting_front]:
				picture.material.set_shader_parameter("daylight", board.daylight)


## Move the picture as the camera of the board asks, never past its edges.
func _look_closer() -> void:
	var near := maxf(board.zoom, 1.0)
	var at := Vector2.ZERO
	if near > 1.001:
		var view := get_viewport_rect().size
		var point := _board_at + board.focus * board.scale
		at = point - point * near + (view * Vector2(0.5, 0.57) - point) * clampf((near - 1.0) * 2.4, 0.0, 1.0)
		at = at.clamp(view * (1.0 - near), Vector2.ZERO)
	for layer: Node2D in [$Backdrop, _stage, $Foreground]:
		layer.scale = Vector2.ONE * near
		layer.position = at


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_let_go()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		Sound.sleep(what == NOTIFICATION_APPLICATION_PAUSED)
	# A call or a trip to the home screen should never cost the player anything.
	if what == NOTIFICATION_APPLICATION_PAUSED and _bonus != null:
		_pause_bonus()
	elif what == NOTIFICATION_APPLICATION_PAUSED and board != null and not _changing and _finale == null and _tape.is_empty() and board.state.status == "playing":
		set_paused(true)


## The first rooms teach. The hand shows how to look, and the next ring of the first
## two asks for attention by itself, free.
func _tutor(delta: float) -> void:
	if not _knows_look and _touch.looking() > LEARNED and _bonus == null:
		_knows_look = true
		Progress.set_option("knows_look", true)
	if board == null or _changing or _finale != null or _home != null or _bonus != null or not _tape.is_empty() or _sheet.visible or board.busy or _touch.is_active() or board.state.status != "playing":
		_idle = 0.0
		_end_lesson()
		return
	if _lesson != null:
		if _lesson.is_over():
			_end_lesson()
		return
	_idle += delta
	if Lesson.offered and not _knows_look and position_in_campaign == LESSON_ROOM and _lessons < LESSONS:
		if _idle > (1.2 if _lessons == 0 else 3.0):
			_idle = 0.0
			_start_lesson()
	elif position_in_campaign <= TUTOR_ROOMS and _idle > TUTOR_AFTER:
		_idle = 0.0
		board.hint()


## The hand comes to the next good ring.
func _start_lesson() -> void:
	var path: Array = board.plan().path
	if path.is_empty():
		return
	_lessons += 1
	_lesson = Lesson.new(board, board.pin(path[0]))
	board.add_child(_lesson)


func _end_lesson() -> void:
	if is_instance_valid(_lesson):
		_lesson.stop()
	_lesson = null


## Real time between frames while the game is moving, in milliseconds.
func _measure() -> void:
	var now := Time.get_ticks_usec()
	if _last_frame > 0 and not get_tree().paused and not _changing:
		_speed.append((now - _last_frame) / 1000.0)
		if _speed.size() > 3600:
			_speed = _speed.slice(1800)
	_last_frame = now


## Best run, what a coin does, what is not known about an older save, and speed.
func _small_print() -> String:
	var id := trip.board()
	var best := Progress.best(id)
	var line := "TAP A LEVEL TO PLAY IT AGAIN"
	if best > 0:
		line = "LEVEL %d · BEST %d %s · " % [position_in_campaign, best, "PULL" if best == 1 else "PULLS"] + line
	if trip.data.before.has(str(id)) and trip.stars(id) == 1:
		line += "\nFINISHED BEFORE TRIPS · OLDER STARS UNKNOWN"
	return line + "\n" + _speed_report() + _watch.report()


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


## The restart button. In the middle of a scored try it costs, so it asks.
func ask_restart() -> void:
	if _changing:
		return
	var here := trip.place()
	if trip.mode() != "scored" or here.status != "playing" or here.pulls.is_empty():
		restart()
		return
	var cost := trip.at_stake()
	var escort := trip.has_escort()
	_ask("RESTART THIS ROOM?", "%d GOLD STAY IN THE POUCH" % (here.pouch - cost) if cost > 0 else "THE POUCH IS EMPTY, NOTHING TO LOSE", [
		["restart", "RESTART · LOSE %d" % cost, true], ["no", "CANCEL", false],
	], {"restart": restart}, "THE FOX GOES BACK TO CAMP" if escort else "", Hud.PAW if escort else null)


## Throw the old board away and start over. Its tweens and waiting steps are
## bound to it, so nothing of the previous try can reach the new one.
func restart() -> void:
	if _changing:
		return
	_watch.asked()
	if not trip.retry():
		_ask_to_save()
		return
	if trip.place().seat != position_in_campaign:
		_travel()
		return
	_changing = true
	_let_go()
	_sheet.hide()
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, 0.10)
	await tween.finished
	set_paused(false)
	_load_board()
	_hud.reset()
	_go_live()
	_watch.retried()
	_changing = false
	create_tween().tween_property(_shade, "color:a", 0.0, 0.22)


## End any gesture without a pull and let the board settle back.
func _let_go() -> void:
	_feel = ""
	_touch.cancel()
	if _home != null:
		_home.pages.release(-1)
	if board != null:
		board.relax()


func set_paused(on: bool) -> void:
	_let_go()
	_hud.menu.show_bonus(false)
	_hud.menu.show_album(false)
	if on:
		_hud.menu.refresh(trip, position_in_campaign)
		_hud.set_details(_small_print(), _speed_report().get_slice(" ·", 0))
	get_tree().paused = on
	_hud.set_paused(on)


func _load_board() -> void:
	Sound.stop()
	if _pace != 1.0 or _running:
		Engine.time_scale = 1.0
		_pace = 1.0
		_running = false
	if board != null:
		_stage.remove_child(board)
		board.free()
	board = _scene.instantiate()
	_lesson = null
	_lessons = 0
	board.passenger = trip.place().entry if _tape.is_empty() else _tape.entry
	board.plain = _tape.is_empty() and not trip.knows(trip.board(), trip.place().pulls)
	_stage.add_child(board)
	_hud.set_level(position_in_campaign)
	_hud.set_award(board.award_at)
	var painted := board.cave != null
	for picture: Sprite2D in [_painting, _painting_front]:
		picture.texture = board.cave
		picture.visible = painted
	for common: CanvasItem in [_far, _cave, _ceiling, _lake, _glint, _rocks_left, _rocks_right]:
		common.visible = not painted
	_fit()


## Show the result that was stored with the last pull. A settled one, seen again
## after the app was closed, is the same receipt without the flying gold.
func _show_outcome(settled: bool) -> void:
	var here := trip.place()
	# An old board may still end its motion while the next try is on its way.
	if here.status == "playing" or _changing and not settled:
		return
	var receipt: Dictionary = here.receipt
	Sound.hushed = false
	Sound.music(true)
	if here.status == "lost":
		if not settled and not board.skipped:
			Sound.play("lose", -7.0)
		_hud.show_loss(board.state.reason, receipt, trip, _fox_waits(), board.variant)
		if Album.has_room(board.level):
			_hud.show_album(trip.data.album.size(), not settled and receipt.has("disaster"))
		return
	if not settled:
		Sound.play("win", -4.0)
	var closing := ""
	if trip.mode() == "practice" or trip.mode() == "rescue" and (receipt.carry != "riding" or here.seat == Expedition.FOX_START + 2):
		closing = "BACK TO YOUR TRIP"
	elif here.seat == Campaign.ORDER.size():
		closing = "CAMPAIGN COMPLETE"
		ResourceLoader.load_threaded_request(FINALE)
	else:
		if trip.data.run.banked and trip.mode() == "scored":
			closing = "NEXT: " + Expedition.TRIP_NAMES[trip.data.run.trip + 1]
		if BonusRoom.offered and trip.bonus_due() > 0:
			closing = "NEXT: BONUS ROOM"
		ResourceLoader.load_threaded_request(Campaign.SCENES[Campaign.board_at(here.seat + 1)])
	_hud.show_win(here.pulls.size(), Progress.best(board.level), receipt, trip, closing, _fox_waits(), board.extras.asleep)
	# A rod that nobody needs any more steps back behind the words.
	for pin in board.pins:
		if not pin.pulled and absf(pin.pull_direction().x) > 0.5 and absf(pin.home().y - _hud.award_foot() + 60.0) < 80.0:
			create_tween().tween_property(pin, "modulate:a", 0.25, 0.4).set_delay(0.4)
	if not settled and trip.mode() == "scored":
		if receipt.relic and board.extras.relic != null:
			_hud.collect(Hud.RELIC, board.extras.relic.global_position)
			board.extras.relic.hide()
			create_tween().tween_callback(Sound.play.bind("coins", -4.0)).set_delay(0.55)


## True when the fox could still be fetched for this room and is not here.
func _fox_waits() -> bool:
	if board.level not in ExpeditionRules.FOX_ROOMS or trip.mode() != "scored" or trip.data.reunion:
		return false
	if board.state.status == "lost":
		return board.level != 108
	return not ExpeditionRules.passengers_safe(board.state)


## --- Questions ----------------------------------------------------------------

## Ask over the board. actions holds what each button does, "no" only closes.
func _ask(title: String, line: String, buttons: Array, actions: Dictionary, note := "", icon: Texture2D = null) -> void:
	_let_go()
	_answers = actions
	_sheet.ask(title, line, buttons, note, icon)


func _answer(id: String) -> void:
	if id == "":
		return
	_sheet.hide()
	if _answers.has(id):
		_answers[id].call()


## Nothing was charged and nothing was pulled. The same truth is written again.
func _ask_to_save(then := Callable()) -> void:
	_ask("THIS COULD NOT BE SAVED", "NOTHING WAS COUNTED. FREE SOME SPACE ON THE PHONE", [["again", "TRY AGAIN", true], ["no", "CLOSE", false]], {
		"again": func() -> void:
			if not trip.save_again():
				_ask_to_save(then)
			elif then.is_valid():
				then.call(),
	})


## The bulb. A clue first, then the move itself, each with its price before it is
## paid. A free look is never charged, and an empty hint costs nothing.
func _hint() -> void:
	if board.busy or board.state.status != "playing":
		return
	if position_in_campaign <= TUTOR_ROOMS:
		board.hint()
		return
	var plan := board.plan()
	if plan.goal == "none":
		var scored := trip.mode() == "scored"
		_hud.nudge_restart()
		_ask("NO RESCUE IS LEFT", Copy.STUCK.get(board.level, "SOMETHING HERE IS SPENT"), [["restart", "RESTART · LOSE %d" % trip.at_stake() if scored else "RESTART", true], ["no", "KEEP LOOKING", false]], {"restart": restart})
		return
	var price := trip.hint_price()
	var tag := "FREE" if trip.mode() != "scored" else ("%d GOLD" % price if price > 0 else "FREE, THE POUCH IS EMPTY")
	var stars := "NO THIRD STAR IN THIS ROOM AFTER THAT" if trip.third_star_open() else ""
	match int(trip.place().hint):
		0:
			_ask("SHOW A CLUE?", tag, [["clue", "SHOW" if price == 0 else "SHOW · %d" % price, true], ["no", "CANCEL", false]], {"clue": _buy_hint.bind(plan)}, stars)
		1:
			_show_clue(plan)
		_:
			board.hint()
			var words := _left(plan)
			if words != "":
				_hud.tell(words)


func _buy_hint(plan: Dictionary) -> void:
	if not trip.buy_hint():
		_ask_to_save()
		return
	if trip.mode() == "scored":
		_hud.purse.change(trip.data.run.pouch, trip)
	if trip.place().hint == 1:
		_show_clue(plan)
	else:
		_hint()


func _show_clue(plan: Dictionary) -> void:
	var price := trip.hint_price()
	_ask(Copy.clue(board.level, plan.goal), _left(plan), [["move", "SHOW MOVE" if price == 0 else "SHOW MOVE · %d" % price, false], ["no", "GOT IT", true]], {"move": _buy_hint.bind(plan)})


## What a hint admits when the best is out of reach.
func _left(plan: Dictionary) -> String:
	# Nobody was told about anything but the way out yet.
	if board.extras.asleep:
		return ""
	var secret: bool = plan.goal == "exit" and board.plan(true).goal != "exit"
	return Copy.left(plan.goal, board.state, secret)


## Another trip costs the open pouch, so it asks when there is something to lose.
func _begin_trip(index: int) -> void:
	var begin := func() -> void:
		if trip.start_trip(index):
			_travel()
		else:
			_ask_to_save()
	if not trip.has_open_trip():
		begin.call()
		return
	var gold: int = trip.data.run.pouch
	var escort: bool = ExpeditionRules.replay(Campaign.board_at(trip.data.run.seat), trip.data.run.entry, trip.data.run.pulls).fox == "riding"
	_ask("START %s?" % Expedition.TRIP_NAMES[index], "THE %d GOLD IN YOUR POUCH STAY BEHIND" % gold if gold > 0 else "YOUR OPEN TRIP ENDS", [["yes", "START", true], ["no", "CANCEL", false]], {"yes": begin}, "THE FOX GOES BACK TO CAMP" if escort else "STARS AND BEST HAULS STAY", Hud.PAW if escort else null)


## A coin of the picker. The open trip waits exactly as it is.
func _pick(position_to: int) -> void:
	if not Progress.is_open(position_to):
		return
	var beside := trip.mode() != "scored"
	if position_to == trip.data.run.seat and trip.data.run.status == "playing":
		if beside:
			_go(trip.leave_aside())
		else:
			_resume()
	elif beside and position_to == trip.place().seat and trip.place().status == "playing":
		_resume()
	elif position_to == Progress.reached() and trip.stars(Campaign.board_at(position_to)) == 0:
		# The frontier. Nobody has to win an older room again to get on.
		var gold: int = trip.data.run.pouch
		var stays: bool = trip.data.run.trip == (position_to - 1) / Expedition.ROOMS and not trip.data.run.banked
		_ask("GO ON AT LEVEL %d?" % position_to, "" if stays or not trip.has_open_trip() else "THE %d GOLD IN YOUR POUCH STAY BEHIND" % gold, [["go", "GO ON", true], ["try", "PRACTICE", false]], {
			"go": func() -> void: _go(trip.resume_at(position_to)), "try": func() -> void: _go(trip.practise(position_to)),
		})
	else:
		_go(trip.practise(position_to))


## The room of this session, from the pause screen or from the home screen.
func _resume() -> void:
	if _home != null:
		_travel()
	else:
		set_paused(false)


func _go(saved: bool) -> void:
	if saved:
		_travel()
	else:
		_ask_to_save()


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
		if down and _home != null:
			_home.hurry()
		return
	if down:
		if _home != null and not _sheet.visible and _home.pages.grab(at, finger):
			return
		var button := _button_at(at)
		# Whoever has seen this loss before may tap it away.
		if button == "" and not _sheet.visible and _bonus == null and _finale == null and board != null and not get_tree().paused and board.skip():
			Sound.stop()
			Sound.hushed = true
			return
		# While one finger holds a ring, a second one can only pause.
		if _touch.is_active() and button != "pause":
			return
		if button != "" and _button == "":
			_button = button
			_button_finger = finger
			_held_at = at
			_give(button, true)
		elif _bonus != null:
			if button == "" and not get_tree().paused and _bonus.can_touch():
				_touch.press(_bonus.pins, _to_board(at), _units_per_dp(), finger)
		elif button == "" and board != null and _finale == null and _tape.is_empty() and not get_tree().paused and not board.busy and board.state.status == "playing":
			_watch.touched()
			_end_lesson()
			_touch.press(board.pins, _to_board(at), _units_per_dp(), finger)
			_show_gesture()
		return
	if _home != null:
		_home.pages.release(finger)
	if finger == _button_finger:
		var button := _button
		_button = ""
		_button_finger = -1
		if button == "play" and _home.is_drawn():
			_use(button)
			return
		_give(button, false)
		if _button_at(at) == button:
			_use(button)
	elif _touch.is_active():
		var pin := _touch.release(_to_board(at), _units_per_dp(), finger)
		_show_gesture()
		_pull(pin)


func _button_at(at: Vector2) -> String:
	if _sheet.visible:
		var id := _sheet.button_at(at, Hud.MIN_TOUCH_DP * 0.5 * _pixels_per_dp())
		# A tap beside a question in a bonus room must not start or end anything.
		return "sheet:" + ("" if (_bonus != null or not _tape.is_empty()) and id == "no" and not _answers.has("no") else id)
	if not _tape.is_empty():
		return ""
	if _bonus != null:
		return _bonus.button_at(at, _pixels_per_dp())
	if _home != null:
		return _home.button_at(at, _pixels_per_dp())
	return _finale.button_at(at, _pixels_per_dp()) if _finale != null else _hud.button_at(at, _pixels_per_dp())


func _give(button: String, down: bool) -> void:
	if down:
		Sound.play("tap")
	if button.begins_with("sheet:"):
		_sheet.press(button.get_slice(":", 1), down)
	elif _bonus != null:
		_bonus.press(button, down)
	elif _home != null:
		_home.press(button, down)
	elif _finale != null:
		_finale.press(button, down)
	else:
		_hud.press(button, down)


func _finger_moved(at: Vector2, finger: int) -> void:
	if _home != null:
		if _button == "play" and finger == _button_finger and not _changing:
			_home.draw_to(at.x - _held_at.x)
		elif _home.pages.drag(at, finger, 9.0 * _pixels_per_dp()) and _button != "" and finger == _button_finger:
			# The finger moves the trail, so it no longer presses what lies under it.
			_give(_button, false)
			_button = ""
			_button_finger = -1
		return
	if (board != null or _bonus != null) and not _changing and not get_tree().paused:
		_touch.drag(_to_board(at), _units_per_dp(), finger)
		_show_gesture()


## The board answers the finger: while a ring is held it shows what would move.
func _show_gesture() -> void:
	if _bonus != null:
		return
	_feel_gesture()
	if _touch.pin == null:
		board.relax()
	else:
		board.preview(_touch.pin, _touch.tension())


## What the hand hears and feels: the grip, metal under strain, the notch.
func _feel_gesture() -> void:
	var now := ""
	if _touch.is_active():
		now = {PinInput.Phase.PRESSED: "grip", PinInput.Phase.PULLING: "strain", PinInput.Phase.ARMED: "notch"}.get(_touch.phase, "")
	if now == _feel:
		return
	var before := _feel
	_feel = now
	match now:
		"grip":
			Sound.play("ring_touch")
			board.moment.emit("grip")
		"strain" when before == "grip":
			Sound.play("grip")
		"notch":
			Sound.play("ring_arm")
			Sound.tick()
			board.moment.emit("notch")


func _release_sound(pin_id: String) -> void:
	Sound.fresh()
	Sound.play("pin_out", 0.0, 1.0 if board.pin(pin_id).ring_radius > 40.0 else 1.18)


func _pull(pin: Pin) -> void:
	if pin == null or get_tree().paused:
		return
	if _bonus != null:
		if _bonus.pull(pin.pin_id):
			Sound.play("pin_out", -2.0, 1.18)
	else:
		board.pull(pin.pin_id)


func _use(button: String) -> void:
	var id := button.get_slice(":", 1)
	match button.get_slice(":", 0):
		"sheet":
			_answer(id)
		"play":
			_play()
		"home":
			if _home != null:
				_home.turn_to(id)
			else:
				go_home()
		"level":
			_pick(int(id))
		"walk":
			_home.pages.walk_to(int(id))
		"trip":
			_begin_trip(int(id))
		"option":
			Progress.set_option(id, not Progress.option(id))
			apply_options()
			_hud.menu.refresh(trip, position_in_campaign)
			_refresh_home()
		"details":
			_hud.menu.show_details(not _hud.menu.get_node("Details").lit)
		"finish":
			trip.wear(id, not trip.wears(id))
			apply_finishes()
			_hud.set_trip(trip, position_in_campaign)
			_refresh_home()
		"next":
			if BonusRoom.offered and trip.bonus_due() > 0:
				open_bonus(trip.bonus_due())
			else:
				_advance()
		"disasters":
			_hud.menu.show_album(not _hud.menu.album_is_open())
		"album":
			set_paused(true)
			_hud.menu.show_album(true)
		"page":
			_from_home = _home.pages.page if _home != null else ""
			_turn_page(int(id))
		"compare":
			_compare()
		"bonuses":
			_hud.menu.show_bonus(not _hud.menu.get_node("Page").visible)
		"bonus":
			_from_home = _home.pages.page if _home != null else ""
			open_bonus(int(id), true)
		"again":
			_begin_trip(0)
		"back":
			_go(trip.leave_aside())
		"fox":
			_ask("BRING THE FOX FROM LEVEL 8?", "FOX RESCUE ONLY, NO GOLD AND NO STARS", [["yes", "GO", true], ["no", "CANCEL", false]], {"yes": func() -> void: _go(trip.rescue())}, "YOUR TRIP WAITS FOR YOU", Hud.PAW)
		"pause":
			if _bonus != null:
				_pause_bonus()
			else:
				set_paused(not get_tree().paused)
		"restart":
			if _bonus != null:
				_bonus_again()
			else:
				ask_restart()
		"hint":
			if _bonus != null:
				_bonus.hint()
			else:
				_hint()


func _refresh_home() -> void:
	if _home != null:
		_home.refresh(trip, _next_seat())


## On to the next level, the next trip, or the completion view.
func _advance() -> void:
	match trip.advance():
		"done":
			show_finale()
		"":
			_ask_to_save()
		_:
			_travel()


func _to_board(at: Vector2) -> Vector2:
	if _bonus != null:
		return _bonus.to_scene(at)
	return (at - _board_at) / _unit


## Viewport pixels per dp. Off the phone, act as if the board were 360 dp wide.
func _pixels_per_dp() -> float:
	if OS.has_feature("mobile"):
		var window := float(maxi(DisplayServer.window_get_size().x, 1))
		return DisplayServer.screen_get_dpi() / 160.0 * get_viewport_rect().size.x / window
	return ART_SIZE.x * _unit / 360.0


func _units_per_dp() -> float:
	return _pixels_per_dp() / (_bonus.unit() if _bonus != null else _unit)


## Recompute every layer transform from the current viewport size.
func _fit() -> void:
	var view := get_viewport_rect().size
	var fit := minf(view.x / ART_SIZE.x, view.y / ART_SIZE.y)
	var spare := maxf(0.0, view.y - ART_SIZE.y * fit)
	var left := (view.x - ART_SIZE.x * fit) * 0.5
	var top := spare * SPARE_ABOVE
	_unit = fit
	_board_at = Vector2(left, top)
	if board != null:
		board.scale = Vector2.ONE * fit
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
	# The painting is 756 pixels for the width of a board, with 230 more rows above.
	var pixel := Vector2(wide, fit) * ART_SIZE.x / 756.0
	_painting.scale = pixel
	_painting.position = Vector2(0.0, top - 230.0 * pixel.y)
	_painting_front.scale = pixel
	_painting_front.position = _painting.position + Vector2(0.0, PAINTED_LAKE * pixel.y)
	_hud.fit(view, fit, _safe_top(view), _board_at)
	_sheet.fit(view, fit)
	if _finale != null:
		_finale.fit(view, fit, _safe_top(view))
	if _bonus != null:
		_bonus.fit(view, fit, _safe_top(view))
	if _home != null:
		_home.fit(view, fit, _safe_top(view))


## Height of a notch or status bar in viewport units.
func _safe_top(view: Vector2) -> float:
	# A replay has no header, so the cave goes up to the edge.
	if not _tape.is_empty():
		return 0.0
	if not OS.has_feature("mobile"):
		return test_notch
	var window := Vector2(DisplayServer.window_get_size())
	return DisplayServer.get_display_safe_area().position.y * view.y / maxf(window.y, 1.0)
