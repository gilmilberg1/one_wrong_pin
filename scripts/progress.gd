class_name Progress
extends RefCounted
## Finished levels and fewest pulls, kept on the phone in user://.
## Results are filed under the board ID, so changing the order of play never
## moves a result to another puzzle. Only the place in the campaign is a position.

static var path := "user://progress.cfg"


## Store a finished run. Returns the fewest pulls so far for that board.
## Practice passes opens = false: it may improve a best run, never open a level.
static func record(board: int, pulls: int, opens := true) -> int:
	var file := _open()
	var best := mini(pulls, int(file.get_value("best_pulls", str(board), pulls)))
	file.set_value("best_pulls", str(board), best)
	var position := Campaign.position_of(board)
	if opens and position > 0 and position < Campaign.ORDER.size():
		file.set_value("campaign", "reached", maxi(reached(), position + 1))
	file.save(path)
	return best


## Fewest pulls for a board, or 0 when it was never finished.
static func best(board: int) -> int:
	return int(_open().get_value("best_pulls", str(board), 0))


## Furthest position opened by winning, 1 on a fresh phone. A crocodile board
## finished before there was a campaign keeps its result and skips nothing.
static func reached() -> int:
	return int(_open().get_value("campaign", "reached", 1))


## Position the player was last at, where the next start opens.
static func current() -> int:
	return clampi(int(_open().get_value("campaign", "current", 1)), 1, Campaign.last_playable())


static func set_current(position: int) -> void:
	var file := _open()
	if int(file.get_value("campaign", "current", 0)) != position:
		file.set_value("campaign", "current", position)
		file.save(path)


## A position may be picked when it was reached, or its board finished earlier.
static func is_open(position: int) -> bool:
	return Campaign.is_playable(position) and (position <= reached() or best(Campaign.board_at(position)) > 0)


## A setting of the player, off until it is switched on.
static func option(name: String) -> bool:
	return bool(_open().get_value("options", name, false))


static func set_option(name: String, on: bool) -> void:
	var file := _open()
	file.set_value("options", name, on)
	file.save(path)


static func _open() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(path)
	return file
