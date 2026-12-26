extends SceneTree
## Godot 4.8 integration smoke test with real Main, boards, input and save files.
## Run after importing the project, with --headless --fixed-fps 30 --script
## tests/fix_my_fail/screen.gd. No player files are used.

const Entry = preload("res://scripts/fix_my_fail/entry.gd")
const Screen = preload("res://scripts/fix_my_fail/screen.gd")
const CASES := "res://docs/fix-my-fail-cases.json"
var failures := 0
var checks := 0
var main: Main
var entry: Entry
var ui: Screen


func _initialize() -> void:
	_run.call_deferred()


func _check(valid: bool, message: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		push_error(message)


## Exercise real touch propagation. The underlying paused menu must not react.
func _touch(at: Vector2, down: bool, cancelled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.canceled = cancelled
	root.push_input(event, true)


func _tap(at: Vector2) -> void:
	_touch(at, true)
	_touch(at, false)


func _press(action: String) -> void:
	_check(ui._targets.has(action), "Missing target " + action)
	if ui._targets.has(action):
		_tap(ui.to_global(ui._targets[action].get_center()))


func _settled() -> void:
	for frame in 2400:
		if not ui.projector.playing:
			break
		await process_frame
	_check(not ui.projector.playing and not ui._failed, "Replay timed out or diverged")
	if ui.projector.board != null:
		_check(not ui.projector.board.judge.is_valid(), "Live judge attached")
		_check(ui.projector.board.state == ui._trace.frames.back(), "Wrong final frame")


func _snapshot() -> Array:
	var files := []
	for path: String in [Progress.path, Expedition.file(), Expedition.file() + ".old", Expedition.file() + ".new"]:
		files.append(FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null)
	return [main.trip.data.duplicate(true), main.board.state.duplicate(true), files]


func _run() -> void:
	Progress.path = "user://m3_test_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	BonusRoom.offered = false
	main = load("res://scenes/main.tscn").instantiate()
	main.start_board = 13
	root.add_child(main)
	for frame in 30:
		await process_frame
	main.set_paused(true)
	await process_frame
	await process_frame
	entry = main.get_node("FixMyFail")
	_check(entry._open.visible and not entry._friend.visible, "Wrong offer on an unfinished room")
	main._hud.menu.show_bonus(true)
	await process_frame
	await process_frame
	_check(not entry._open.visible, "Bonus menu overlap")
	main._hud.menu.show_bonus(false)
	await process_frame
	await process_frame
	var before := _snapshot()
	_tap(entry._open.global_position)
	ui = entry.screen
	if ui == null:
		_check(false, "Launcher did not open")
		_finish()
		return
	_check(ui.session.view().board == 109 and paused, "Fox tutorial or campaign pause missing")
	for frame in 100:
		if ui.projector.board.busy:
			break
		await process_frame
	_check(ui.projector.board.busy, "First pull should be moving")
	_press("Pause")
	var clock := ui.projector.board._clock
	for frame in 24:
		await process_frame
	_check(ui.projector.board._clock == clock and ui.projector.board.busy, "Paused animation moved")
	_press("Resume")
	await _settled()
	_check(ui.projector.board.state.fox == "camp", "The fox should retreat to camp")
	for size: Vector2 in [Vector2(941, 2100), Vector2(941, 1672), Vector2(1200, 1672)]:
		ui.fit(size, 84)
		for rect: Rect2 in ui._targets.values():
			_check(Rect2(Vector2.ZERO, size).has_point(ui.to_global(rect.get_center())), "Offscreen control")
	entry._fit()
	var first := ui.to_global(ui._targets["card:1"].get_center())
	_touch(first, true)
	_check(ui.projector._ring.visible, "Missing hold highlight")
	_touch(first, false, true)
	_check(ui.session.view().selected.is_empty() and not ui.projector._ring.visible, "Cancelled selection")
	_press("card:1")
	_press("card:2")
	_check(ui.session.view().cards[0] == "bait", "Swap preview")
	_press("Undo")
	_check(ui.session.view().cards[0] == "basket", "Undo")
	var solutions := {}
	for fixture: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(CASES)).cases:
		solutions[fixture.id] = fixture.swap
	for i in ui._ids.size():
		if i > 0:
			_press("Next")
			await _settled()
		var id: String = ui._ids[i]
		_check(ui._trace.outcome == "missed", "Incorrect incident " + id)
		for slot in solutions[id]:
			_press("card:%d" % int(slot))
		_press("Play")
		_check(not ui._targets.has("Play"), "Duplicate Play " + id)
		await _settled()
		_check(ui._trace.outcome == "solved" and ui._trace.stars == 3, "Unsolved " + id)
		if i == 0:
			_check(ui.projector.board.state.fox == "riding", "Fox missing after fix")
			_press("Original")
			await _settled()
			_press("My swap")
			await _settled()
			_press("Retry")
			_press("card:1")
			_press("card:4")
			_press("Play")
			await _settled()
			_check(ui._trace.outcome == "lost", "Wrong swap should lose")
		if id == "swap-14-4":
			_press("Retry")
			_press("card:1")
			_press("card:3")
			_press("Play")
			await _settled()
			_check(ui._trace.blocked_slot == 2 and ui.projector.board.pulls == 1, "Blocked pin was sent to Board")
		_check(_snapshot() == before, "Campaign or files changed " + id)
	_press("Next")
	_press("Exit")
	await process_frame
	_check(paused and entry.screen == null and _snapshot() == before, "Exit leaked to campaign")
	# A real near-win should offer a local handoff, without replaying rewards.
	main.set_paused(false)
	await process_frame
	for move: String in ["pan", "lava", "water", "gate"]:
		await main.board.pull(move)
	# Main preloads the next campaign board on a win. Complete that request
	# before shutting down the test without advancing the campaign.
	var next_scene: String = Campaign.SCENES[Campaign.board_at(4)]
	if ResourceLoader.load_threaded_get_status(next_scene) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_get(next_scene)
	main.set_paused(true)
	await process_frame
	await process_frame
	_check(entry._friend.visible, "No personal challenge offer")
	before = _snapshot()
	_tap(entry._friend.global_position)
	ui = entry.screen
	if ui != null:
		await _settled()
		_check(ui.session.view().board == 13 and not ui._targets.has("Next"), "Wrong personal challenge")
		_press("card:1")
		_press("card:2")
		_press("Play")
		await _settled()
		_check(ui._trace.outcome == "solved", "Personal challenge failed")
		_press("Exit")
		_check(_snapshot() == before, "Personal replay changed save")
	else:
		_check(false, "Personal launcher failed")
	# M2 has a loss ID and a variant. It cannot start or replace an M3 invitation.
	var example := {"v": 1, "id": "13:crocodile", "board": 13, "entry": "none",
		"pulls": ["gate"], "variant": "quick", "ending": "crocodile", "rules": 1}
	var loss := ExpeditionRules.replay(example.board, example.entry, example.pulls)
	_check(loss.status == "lost" and loss.reason == example.ending, "M2 example mismatched")
	var session := Screen.Session.new()
	for variant: String in ["quick", "future"]:
		example.variant = variant
		_check(session.start(example) != "" and session.view().phase == "empty", "Accepted M2 loss")
	_finish()


func _finish() -> void:
	paused = false
	main.free()
	SaveStore.forget(Expedition.file())
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))
	print("M3 screen | checks ", checks, " | failures ", failures)
	quit(0 if failures == 0 else 1)
