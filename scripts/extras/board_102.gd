extends Extras
## Steam Steps: a stone glows deep in the channel. Cold water lifts it to the path.

const DEEP := Vector2(488.0, 1372.0)
const PATH := Vector2(488.0, 1304.0)


func _build() -> void:
	relic = Relic.new(0.72)
	relic.position = DEEP
	relic.modulate = Color(1.0, 0.62, 0.42, 0.0)
	_layer("Treasure").add_child(relic)


func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id == "water":
		await board.wait(1.35)
		board.glide(relic, "position", PATH, 0.7)
		board.glide(relic, "modulate", Color.WHITE, 0.6)
		await board.wait(0.7)
		_glad(PATH)
	elif next.status == "won":
		var miner: Miner = board.get_node("%Miner")
		await _until(func() -> bool: return miner.position.x > PATH.x - 40.0, 9.0)
		await _take(relic, miner)
