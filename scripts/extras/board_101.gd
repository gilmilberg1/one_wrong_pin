extends Extras
## First Light: the first amber lies on his way, so the first lesson pays by itself.

const THRESHOLD := Vector2(330.0, 1300.0)


func _build() -> void:
	_amber(_layer("Treasure"), THRESHOLD, true, 0.92)


func follow(_previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	var miner: Miner = board.get_node("%Miner")
	await _until(func() -> bool: return miner.position.x > THRESHOLD.x - 46.0, 9.0)
	await _take(relic, miner)
