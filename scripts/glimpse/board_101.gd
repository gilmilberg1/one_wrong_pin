extends RefCounted
## First Light: he walks to the chest.


func tell(g: Glimpse, b: Level101, _pin_id: String) -> void:
	g.walks(b._miner, [b._miner.position, Vector2(b.treasure_x, b.ledge_y)])
