class_name Stopwatch
extends RefCounted
## What the player really waits for: from touch to the first change on the screen, and
## from Retry to a board that may be touched. Shown in the small print, and written to
## a file on this phone only while somebody compares the two versions of level 3.

const FILE := "user://timing.csv"

var _touch_at := 0
var _answer := -1.0
var _retry_at := 0
var _retry := -1.0
var _slowest := 0.0
var _last := 0


func touched() -> void:
	_touch_at = Time.get_ticks_usec()


## Called at the top of every frame. The frame that follows a touch shows its answer.
func look(board: Board) -> void:
	var now := Time.get_ticks_usec()
	if _touch_at > 0:
		_answer = (now - _touch_at) / 1000.0
		_touch_at = 0
	if board != null and board.busy and _last > 0:
		_slowest = maxf(_slowest, (now - _last) / 1000.0)
	_last = now


func asked() -> void:
	_retry_at = Time.get_ticks_usec()


func retried() -> void:
	if _retry_at > 0:
		_retry = (Time.get_ticks_usec() - _retry_at) / 1000.0
		_retry_at = 0


func follow(board: Board) -> void:
	_slowest = 0.0
	board.settled.connect(_write.bind(board))


func report() -> String:
	if _answer < 0.0:
		return ""
	return "\nTOUCH %d MS" % roundi(_answer) + (" · RETRY %d MS" % roundi(_retry) if _retry >= 0.0 else "")


func _write(board: Board) -> void:
	if not Progress.option("timing"):
		return
	var file := FileAccess.open(FILE, FileAccess.READ_WRITE if FileAccess.file_exists(FILE) else FileAccess.WRITE)
	if file == null or file.get_length() > 200000:
		return
	if file.get_length() == 0:
		file.store_line("board,version,ending,touch_ms,slowest_frame_ms,retry_ms")
	file.seek_end()
	file.store_line("%d,%s,%s,%.1f,%.1f,%.1f" % [board.level, "enhanced" if Show.enhanced else "original", board.state.status if board.state.status != "lost" else board.state.reason, _answer, _slowest, _retry])
	_slowest = 0.0
