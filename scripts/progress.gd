class_name Progress
extends RefCounted
## Finished levels and fewest pulls, kept on the phone in user://.

static var path := "user://progress.cfg"


## Store a finished run. Returns the fewest pulls so far for that level.
static func record(level: int, pulls: int) -> int:
	var file := ConfigFile.new()
	file.load(path)
	var best := mini(pulls, int(file.get_value("best_pulls", str(level), pulls)))
	file.set_value("best_pulls", str(level), best)
	file.save(path)
	return best


## Fewest pulls for a level, or 0 when it was never finished.
static func best(level: int) -> int:
	var file := ConfigFile.new()
	file.load(path)
	return int(file.get_value("best_pulls", str(level), 0))
