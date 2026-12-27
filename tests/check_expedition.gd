extends SceneTree
## The trip, its pouch and its save, without a scene: the accounting, banking and
## session cases of the brief, a full storage, and a kill after every single step.
## godot --headless --path . --script tests/check_expedition.gd

const Rules := preload("res://logic/expedition_rules.gd")
const CASES := "res://docs/campaign/expedition-cases.json"

var errors := 0
var trip: Expedition


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	Progress.path = "user://test_trip_%d.cfg" % OS.get_process_id()
	Lesson.offered = false
	var cases: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASES))
	var b := Expedition.BALANCE
	check([b.seed_gold, b.first_failure, b.later_failure, b.clue, b.reveal, b.survival, b.third_star] == SaveStore.whole([cases.balance.seed, cases.balance.firstFailure, cases.balance.laterFailure, cases.balance.clue, cases.balance.reveal, cases.balance.survival, cases.balance.allStars]), "The balance differs from the brief")
	for case: Dictionary in cases.accounting:
		_accounting(case)
	for case: Dictionary in cases.banking:
		_banking(case)
	_whole_campaign()
	_escort()
	_practice()
	_rescue()
	_older_saves()
	_storage()
	_without_amber()
	_forget()
	print("Expedition failures = ", errors)
	quit(1 if errors else 0)


func _forget() -> void:
	SaveStore.forget(Expedition.file())
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.path))


func _begin(seat := 1, pouch := 25) -> void:
	_forget()
	if seat > 1:
		Progress.set_current(seat)
	trip = Expedition.new()
	trip.open()
	trip.data.run.pouch = pouch
	trip.save_again()


## A phone that dies and starts again. Nothing but the files is left.
func _kill() -> void:
	var before := trip.data.duplicate(true)
	trip = Expedition.new()
	trip.open()
	check(trip.data == before, "A restart changed the session: %s" % [_differences(before, trip.data)])


func _differences(a: Dictionary, b: Dictionary) -> Array:
	return a.keys().filter(func(name: String) -> bool: return a[name] != b.get(name)).map(func(name: String) -> String: return "%s %s to %s" % [name, a[name], b.get(name)])


func _play(path: String) -> Dictionary:
	var s := trip.state()
	for pin in path.split(" ", false):
		s = trip.pull(s, pin)
		_kill()
		check(trip.state() == s, "The puzzle came back differently after " + pin)
	return s


## Room 3 has a loss in one pull and a rescue in three.
func _accounting(case: Dictionary) -> void:
	_begin(3, int(case.start))
	for event in String(case.events).split(" "):
		match event:
			"fail":
				_play("water")
				check(trip.data.run.receipt.debit <= 12 and trip.data.run.status == "lost", "A defeat is not settled")
			"abandon":
				_play("lava")
				trip.retry()
			"retry":
				if trip.data.run.status == "lost":
					trip.retry()
					trip.retry()
				_kill()
			"clue":
				if trip.place().hint < 1:
					trip.buy_hint()
			"reveal":
				if trip.place().hint < 2:
					trip.buy_hint()
			"rescue":
				_play("lava water gate")
			"free_restart":
				trip.retry()
			"cancel":
				pass
	check(trip.data.run.pouch == int(case.end), "%s from %d ends with %d, not %d" % [case.events, case.start, trip.data.run.pouch, case.end])
	check(trip.data.run.receipt.stars == int(case.stars), "%s earns %d stars" % [case.events, trip.data.run.receipt.stars])


func _banking(case: Dictionary) -> void:
	_begin(5)
	trip.data.hauls[0] = int(case.prior)
	trip.data.run.pouch = int(case.finish) - 20
	trip.save_again()
	var vault := trip.vault()
	_play("stop key gate")
	check(trip.data.hauls[0] == int(case.newBest) and trip.vault() - vault == int(case.credit), "Banking %s gives %s" % [case, trip.data.hauls])
	check(trip.data.run.receipt.bank == {"haul": int(case.finish), "best": int(case.newBest), "credit": int(case.credit)}, "The receipt of the bank is wrong")
	var after := trip.data.duplicate(true)
	for i in 3:
		_kill()
		trip.pull(trip.state(), "gate")
	check(trip.data == after, "A settled win pays twice")


## Twenty clean rooms: 125 a trip, all four hauls, and every finish.
func _whole_campaign() -> void:
	_begin()
	for seat in range(1, 21):
		check(trip.place().seat == seat and trip.data.run.trip == (seat - 1) / 5, "Room %d is not next" % seat)
		if seat % 5 == 1:
			check(trip.data.run.pouch == 25, "A trip starts with %d" % trip.data.run.pouch)
		var path := Rules.find(trip.state(), func(s: Dictionary) -> bool: return (s.diamond or not Rules.SECRET.has(s.level)) and Rules.passengers_safe(s))
		_play(" ".join(path))
		check(trip.stars(trip.board()) == 3, "Room %d earned %d stars" % [seat, trip.stars(trip.board())])
		check(trip.data.run.pouch == 25 + 20 * ((seat - 1) % 5 + 1), "The pouch holds %d after room %d" % [trip.data.run.pouch, seat])
		check(Progress.best(trip.board()) == path.size(), "The fewest pulls of room %d were lost" % seat)
		var went := trip.advance()
		check(went == ("done" if seat == 20 else ("trip" if seat % 5 == 0 else "next")), "Room %d leads to %s" % [seat, went])
		_kill()
	check(trip.data.hauls == [125, 125, 125, 125] and trip.vault() == 500, "A perfect campaign is worth %d" % trip.vault())
	check(trip.data.finds.size() == 4 and trip.data.reunion, "Something was not found")
	check(trip.vault_goal() == 500 and Expedition.BALANCE.finish_at[-1] == 500, "The ladder promises more than the campaign gives")
	for finish: String in Expedition.FINISHES:
		check(trip.wears(finish), finish + " stays locked")
	# Nobody loses a finish to the lower ladder, and an older, richer haul is its own goal.
	var kept: Array = trip.data.hauls
	for total in range(0, 601, 10):
		trip.data.hauls = [mini(total, 150), clampi(total - 150, 0, 150), clampi(total - 300, 0, 150), clampi(total - 450, 0, 150)]
		for i in 5:
			check(trip.is_unlocked(Expedition.FINISHES[i]) or total < [100, 250, 400, 550, 600][i], "%d gold lost the %s" % [total, Expedition.FINISHES[i]])
		check(trip.vault() <= trip.vault_goal() and trip.vault_goal() >= 500, "%d gold of %d" % [total, trip.vault_goal()])
	trip.data.hauls = kept
	trip.wear("helmet", false)
	_kill()
	check(not trip.wears("helmet") and trip.wears("pack"), "A finish cannot be put away")
	# A poorer second trip takes nothing back.
	trip.start_trip(0)
	check(trip.data.run.pouch == 25 and trip.place().seat == 1, "A new trip starts wrong")
	_play("gate")
	check(trip.vault() == 500 and trip.stars(101) == 3 and trip.data.run.pouch == 45, "A second trip pays wrong")


## The fox from room 8 to its family, and the ways to lose it.
func _escort() -> void:
	_begin(8, 25)
	check(trip.state().fox == "available", "Nobody waits in room 8")
	_play("raft sling anchor water gate")
	check(trip.data.run.receipt.carry == "riding", "The fox stays behind")
	trip.advance()
	_play("bait")
	check(trip.state().fox == "riding" and trip.has_escort(), "The phone dropped the fox")
	check(Rules.available(trip.state(), "basket"), "The basket has to stay usable")
	var pouch: int = trip.data.run.pouch
	_kill()
	check(trip.data.run.pouch == pouch, "A restart of the app costs gold")
	# Given up in the middle: one debit, alone from here, nothing locked.
	trip.retry()
	check(trip.data.run.pouch == pouch - 8 and trip.data.run.failures == 1, "Giving up costs %d" % (pouch - trip.data.run.pouch))
	check(trip.state().fox == "none" and trip.place().seat == 9 and Progress.is_open(9), "The try after giving up is wrong")
	trip.retry()
	check(trip.data.run.pouch == pouch - 8, "A restart before the first pull costs gold")
	check(not Rules.available(trip.state(), "basket"), "The basket waits for nobody")
	_play("bait cage gate")
	check(trip.data.run.receipt.stars == 2 and trip.data.run.receipt.flaws == ["mistake"], "Alone and after a failure there are two stars")
	trip.advance()
	check(trip.state().fox == "none", "A passenger appeared out of nowhere")
	# A lost room ends the escort, also with the fox on the far side.
	_begin(8)
	_play("raft sling anchor water gate")
	trip.advance()
	_play("bait basket gate")
	check(trip.data.run.receipt.fox_lost and trip.data.run.receipt.debit == 8, "Losing the escort is one defeat")
	trip.retry()
	check(trip.state().fox == "none", "The fox came back by itself")
	# Before the first pull it stays aboard.
	_begin(8)
	_play("raft sling anchor water gate")
	trip.advance()
	trip.retry()
	check(trip.state().fox == "riding", "A free restart lost the fox")
	_play("bait basket cage gate")
	trip.advance()
	_play("cart rocks gate")
	check(trip.data.shelter and not trip.data.reunion and trip.data.run.receipt.fox == "shelter", "The shelter gives no stamp")


## Practice beside a live trip, in the middle of a room with everything at stake.
func _practice() -> void:
	_begin(8)
	_play("raft sling anchor water gate")
	trip.advance()
	trip.buy_hint()
	_play("bait")
	var run: Dictionary = trip.data.run.duplicate(true)
	var kept := [trip.data.stars.duplicate(), trip.data.finds.duplicate(), trip.data.hauls.duplicate(), Progress.current(), Progress.reached()]
	trip.practise(5)
	_play("stop key echo tray gate")
	check(Progress.best(14) == 5, "Practice may improve the fewest pulls")
	trip.retry()
	_play("key")
	trip.retry()
	check(trip.hint_price() == 0, "Practice sells hints")
	trip.buy_hint()
	check(trip.data.run == run, "Practice touched the trip")
	check([trip.data.stars, trip.data.finds, trip.data.hauls, Progress.current(), Progress.reached()] == kept, "Practice paid something")
	trip.leave_aside()
	_kill()
	check(trip.data.run == run and trip.state().fox == "riding" and trip.place().hint == 1, "The trip came back changed")
	# A won room is practised, never paid again.
	_begin(1)
	_play("gate")
	run = trip.data.run.duplicate(true)
	trip.retry()
	check(trip.mode() == "practice" and trip.place().seat == 1, "Replaying a result is not practice")
	_play("gate")
	check(trip.data.run == run and trip.data.run.pouch == 45, "A replay paid")
	check(trip.advance() == "back" and trip.mode() == "scored", "Practice does not end")
	check(trip.advance() == "next" and trip.place().seat == 2, "The pending next room was lost")
	_replay_for_stars()
	# The last room of a trip, played again from its result.
	_begin(5)
	_play("stop key gate")
	run = trip.data.run.duplicate(true)
	trip.retry()
	_play("stop key gate")
	trip.advance()
	check(trip.data.run == run, "A replayed vault paid twice")


## A won room gives the stars that were left behind, once, and never gold. No mistake
## and no hint count on their own.
func _replay_for_stars() -> void:
	_begin(5)
	_play("key")
	trip.retry()
	trip.buy_hint()
	_play("stop key gate")
	check(trip.stars(14) == 1 and trip.data.run.receipt.flaws == ["mistake", "hint"], "A mistake and a hint leave %d stars" % trip.stars(14))
	check(trip.data.run.receipt.gold == 15, "One star pays %d" % trip.data.run.receipt.gold)
	var run: Dictionary = trip.data.run.duplicate(true)
	var vault := trip.vault()
	trip.retry()
	check(trip.hint_costs_star(), "The star for no hint is out of reach in a replay")
	_play("key")
	trip.retry()
	_play("stop key gate")
	check(trip.stars(14) == 2 and trip.place().receipt.flaws == ["mistake"], "A replay after a mistake gives %d stars" % trip.stars(14))
	check(trip.place().receipt.more and trip.place().receipt.gold == 0, "The receipt of a replay is wrong")
	trip.retry()
	trip.buy_hint()
	check(not trip.hint_costs_star(), "The same star is lost twice")
	_play("stop key gate")
	check(trip.stars(14) == 2 and trip.place().receipt.flaws == ["hint"], "A hint does not cost its star")
	trip.retry()
	_play("stop key gate")
	check(trip.stars(14) == 3, "A clean replay gives %d stars" % trip.stars(14))
	_kill()
	check(trip.stars(14) == 3 and trip.data.run == run and trip.vault() == vault, "A replay touched the trip")
	trip.retry()
	check(not trip.hint_costs_star(), "There is no star left to lose")
	trip.leave_aside()
	trip.practise(12)
	_play("left")
	check(trip.stars(112) == 0 and not trip.hint_costs_star(), "A room that was never won pays stars beside the trip")
	trip.leave_aside()


## Fetch the fox without the trip.
func _rescue() -> void:
	_begin(10)
	_play("cart")
	var run: Dictionary = trip.data.run.duplicate(true)
	trip.rescue()
	check(trip.mode() == "rescue" and trip.place().seat == 8, "The rescue starts at %d" % trip.place().seat)
	_play("raft sling anchor water gate")
	check(trip.advance() == "next" and trip.place().seat == 9 and trip.state().fox == "riding", "The rescue does not go on")
	_play("bait basket gate")
	trip.retry()
	check(trip.place().seat == 8, "A lost fox is fetched again from room 8")
	_play("raft sling anchor water gate")
	trip.advance()
	_play("bait basket cage gate")
	trip.advance()
	_play("mill water gate")
	check(trip.data.reunion and not trip.data.finds.has("110") and trip.stars(110) == 0, "The rescue gave more than the family")
	check(trip.advance() == "back" and trip.data.run == run, "The rescue touched the trip")


func _older_saves() -> void:
	# The crocodile from before the campaign.
	_forget()
	Progress.record(13, 3, false)
	trip = Expedition.new()
	trip.open()
	check(trip.place().seat == 1 and trip.data.run.pouch == 25, "The old crocodile save skips rooms")
	check(trip.stars(13) == 1 and trip.stars(101) == 0 and trip.data.before.has("13"), "The old result has %d stars" % trip.stars(13))
	check(Progress.is_open(3) and not Progress.is_open(2) and Progress.best(13) == 3, "The old result was lost")
	# In the middle of a trip there is nothing to give for skipped rooms.
	for seat: int in [2, 5, 6, 8, 10, 11, 20]:
		_forget()
		for before in range(1, seat):
			Progress.record(Campaign.board_at(before), 9)
		Progress.set_current(seat)
		trip = Expedition.new()
		trip.open()
		check(trip.place().seat == seat, "An old save at %d opens at %d" % [seat, trip.place().seat])
		check(trip.data.run.pouch == (25 if seat % 5 == 1 else 0) and trip.vault() == 0, "An old save at %d has %d gold" % [seat, trip.data.run.pouch])
		check(trip.data.stars.size() == seat - 1 and trip.data.stars.values().all(func(count: int) -> bool: return count == 1), "An old save has invented stars")
	# A partial trip banks what was earned.
	_play("stop bait cage lava water scout key partner winch")
	check(trip.data.hauls == [0, 0, 0, 20], "A partial trip banks %s" % [trip.data.hauls])


## Broken files and a full phone.
func _storage() -> void:
	_begin(3)
	_play("lava")
	var before := trip.data.duplicate(true)
	SaveStore.broken = true
	var s := trip.state()
	check(trip.pull(s, "water") == s and trip.unsaved and trip.data == before, "A pull that was not saved happened")
	check(not trip.retry() and trip.data == before, "A debit that was not saved happened")
	SaveStore.broken = false
	check(trip.save_again() and not trip.unsaved, "Saving again fails")
	_play("water gate")
	var won := trip.data.duplicate(true)
	# The newest file is torn: the one before it holds, and paying again pays once.
	_scratch(Expedition.file())
	trip = Expedition.new()
	trip.open()
	check(trip.data.run.pulls == ["lava", "water"] and trip.data.run.pouch == 25, "The spare snapshot was not used")
	trip.pull(trip.state(), "gate")
	check(trip.data == won, "The same win pays differently")
	# Killed between the two renames: only the new and the spare name exist.
	DirAccess.rename_absolute(ProjectSettings.globalize_path(Expedition.file()), ProjectSettings.globalize_path(Expedition.file() + ".new"))
	trip = Expedition.new()
	trip.open()
	check(trip.data == won, "The unnamed snapshot was ignored")
	# Everything new is gone. The old results stay and carry over again.
	for name: String in ["", ".new", ".old"]:
		_scratch(Expedition.file() + name)
	trip = Expedition.new()
	trip.open()
	check(Progress.best(13) == 3 and trip.stars(13) == 1 and trip.place().seat == 4 and Progress.is_open(4), "A broken new save cost old progress")
	# A sound file with a trip that no longer replays keeps everything permanent.
	_begin(8)
	trip.data.stars["110"] = 3
	trip.data.hauls = [120, 0, 0, 0]
	trip.data.run.pulls = ["gate", "nonsense"]
	trip.data.run.pouch = 61
	trip.save_again()
	trip = Expedition.new()
	trip.open()
	check(trip.stars(110) == 3 and trip.vault() == 120 and trip.data.run.pouch == 61 and trip.place().seat == 8 and trip.place().pulls.is_empty(), "A bad trip cost the vault")


## Saves of 0.32.0, in the middle of a room and after it, with a ring of the amber.
func _without_amber() -> void:
	# seat, entry, pulls, status then, pulls now, status now
	for case: Array in [
		[3, "none", ["lava", "pan"], "playing", ["lava"], "playing"],
		[3, "none", ["lava", "pan", "water", "gate"], "won", ["lava", "water", "gate"], "won"],
		[5, "none", ["tray"], "lost", [], "playing"],
		[5, "none", ["stop", "tray", "key"], "playing", ["stop", "key"], "playing"],
		[9, "none", ["bait", "basket"], "playing", ["bait"], "playing"],
		[9, "riding", ["bait", "basket"], "playing", ["bait", "basket"], "playing"],
		[10, "riding", ["cart", "wash", "water", "rocks"], "playing", ["cart", "rocks"], "playing"],
		[10, "none", ["wash", "water", "cart", "rocks", "gate"], "won", ["cart", "rocks", "gate"], "won"],
		[13, "none", ["guard", "key", "fuse", "pouch", "trolley", "gate"], "lost", [], "playing"],
		[18, "none", ["north", "rope", "key"], "lost", [], "playing"],
		[18, "none", ["north", "rope", "catch", "key", "bell"], "playing", ["north", "catch", "key", "bell"], "playing"],
		[20, "none", ["stop", "bait", "cage", "lava", "water", "scout", "key", "parcel"], "playing", ["stop", "bait", "cage", "lava", "water", "scout", "key"], "playing"],
	]:
		for beside: bool in [false, true]:
			_begin(case[0], 31)
			trip.data.stars = {"101": 3, "13": 2}
			trip.data.hauls = [137, 0, 0, 0]
			trip.data.finds = {"14": true}
			var here: Dictionary = trip.data.run
			if beside:
				trip.data.aside = trip._aside("practice", case[0], "none")
				here = trip.data.aside
			here.pulls = case[2]
			here.entry = case[1]
			here.status = case[3]
			here.failures = 1
			here.hint = 1
			if case[3] != "playing":
				here.receipt = {"kind": case[3], "event": "1", "debit": 0, "pouch": 31, "stars": 2, "relic": true, "find": false, "fox": "none", "carry": "none", "gold": 20, "fox_lost": false, "bank": {}}
			trip.save_again()
			var pouch: int = here.pouch
			trip = Expedition.new()
			trip.open()
			var name := "%d %s" % [case[0], case[2]]
			check(trip.data.aside.is_empty() != beside and trip.place().seat == case[0], name + " opens another room")
			check(trip.place().pulls == case[4] and trip.place().status == case[5] and trip.state().status == case[5], "%s became %s %s" % [name, trip.place().pulls, trip.place().status])
			check(trip.place().pouch == pouch and trip.place().failures == 1 and trip.place().hint == 1, name + " cost something")
			check(trip.data.stars == {"101": 3, "13": 2} and trip.vault() == 137 and trip.has_find(14), name + " lost what was won")
			check(case[5] != "won" or trip.place().receipt.stars == 2, name + " lost its receipt")
	# A page of the album that a ring of the amber had opened.
	_begin(5)
	trip.data.album = {
		"14:crusher_passed_stop_slot": {"v": 1, "id": "14:crusher_passed_stop_slot", "board": 14, "entry": "none", "pulls": ["tray"], "variant": "encore", "ending": "crusher_passed_stop_slot", "rules": 1},
		"13:crocodile": {"v": 1, "id": "13:crocodile", "board": 13, "entry": "none", "pulls": ["pan", "gate"], "variant": "quick", "ending": "crocodile", "rules": 1},
	}
	trip.save_again()
	trip = Expedition.new()
	trip.open()
	check(trip.data.album.size() == 2 and trip.data.album.values().all(Album.is_playable), "The album lost a page: %s" % [trip.data.album])
	check(trip.data.album["14:crusher_passed_stop_slot"].variant == "encore" and trip.data.album["13:crocodile"].pulls == ["gate"], "A page of the album changed")


func _scratch(path: String) -> void:
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ_WRITE)
		file.seek(file.get_length() / 2)
		file.store_string("torn")
		file.close()
