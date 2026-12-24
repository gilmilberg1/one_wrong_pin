class_name Campaign
extends RefCounted
## The order of play. A position is what the player sees, 1 to 20. A board ID is
## what the rules, pin coordinates, scenes and saved results are filed under, and
## never changes. See docs/campaign/README.md.

const ORDER: Array[int] = [101, 102, 13, 15, 14, 106, 17, 108, 109, 110, 111, 112, 113, 114, 115, 16, 117, 118, 119, 120]
## Boards that can be played so far. Later ones join as they are built.
const SCENES := {
	101: "res://scenes/level_101.tscn",
	102: "res://scenes/level_102.tscn",
	13: "res://scenes/level_13.tscn",
	14: "res://scenes/level_14.tscn",
	15: "res://scenes/level_15.tscn",
	17: "res://scenes/level_17.tscn",
	106: "res://scenes/level_106.tscn",
	108: "res://scenes/level_108.tscn",
	109: "res://scenes/level_109.tscn",
	110: "res://scenes/level_110.tscn",
	111: "res://scenes/level_111.tscn",
	112: "res://scenes/level_112.tscn",
	113: "res://scenes/level_113.tscn",
	114: "res://scenes/level_114.tscn",
	115: "res://scenes/level_115.tscn",
	16: "res://scenes/level_16.tscn",
	117: "res://scenes/level_117.tscn",
	118: "res://scenes/level_118.tscn",
	119: "res://scenes/level_119.tscn",
	120: "res://scenes/level_120.tscn",
}


## Board ID at a position, or 0 outside the campaign.
static func board_at(position: int) -> int:
	return ORDER[position - 1] if position >= 1 and position <= ORDER.size() else 0


## Position of a board, or 0 when it is not part of the campaign.
static func position_of(board: int) -> int:
	return ORDER.find(board) + 1


static func is_playable(position: int) -> bool:
	return SCENES.has(board_at(position))


## Last position that can be played without a gap.
static func last_playable() -> int:
	var position := 0
	while is_playable(position + 1):
		position += 1
	return position


## The position after this one, or 0 when nothing playable follows.
static func next(position: int) -> int:
	return position + 1 if is_playable(position + 1) else 0
