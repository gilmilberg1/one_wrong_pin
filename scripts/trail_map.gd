class_name TrailMap
extends RefCounted
## Where the trail runs. Every place is a pixel of one of the four paintings, 756 x 1344,
## the lowest place first. TALL, TOPS and CUTS are printed by tools/home/trail.py.

const WIDE := 756.0
const TALL := 5776.0
const TOPS := [4432.0, 3038.0, 1644.0, 250.0]
const CUTS := [5776.0, 4407.0, 3013.0, 1619.0, 0.0]
## Rows that a part shares with its neighbour.
const LAP := 2.0
## The middle of the crocodile in the lake, in the tall picture.
const CROCODILE := Vector2(446, 4050.0)

## The five resting places of every painting, on its ledges.
const COINS := [
	[Vector2(215, 1098), Vector2(590, 908), Vector2(190, 726), Vector2(590, 542), Vector2(225, 382)],
	[Vector2(205, 790), Vector2(640, 625), Vector2(180, 505), Vector2(416, 441), Vector2(610, 365)],
	[Vector2(225, 1096), Vector2(550, 922), Vector2(165, 700), Vector2(540, 556), Vector2(258, 392)],
	[Vector2(270, 1138), Vector2(600, 952), Vector2(190, 776), Vector2(590, 618), Vector2(215, 436)],
]
## On which side of the coin the miner waits, -1 left, 1 right.
const SIDES := [[-1, -1, 1, -1, 1], [1, -1, 1, -1, -1], [1, -1, 1, 1, -1], [-1, -1, 1, -1, 1]]
## The way between them: BENDS[r][0] leads to the first coin of the place, the next ones
## from coin to coin and the last one out of the place.
const BENDS := [
	[
		[Vector2(470, 1335), Vector2(385, 1212), Vector2(320, 1140)],
		[Vector2(345, 1050), Vector2(425, 1005), Vector2(500, 955)],
		[Vector2(548, 845), Vector2(508, 752), Vector2(470, 668), Vector2(400, 640), Vector2(300, 680)],
		[Vector2(235, 640), Vector2(320, 590), Vector2(410, 558), Vector2(478, 512)],
		[Vector2(668, 478), Vector2(640, 412), Vector2(520, 398), Vector2(400, 402), Vector2(318, 374)],
		[Vector2(300, 310), Vector2(368, 222), Vector2(386, 120), Vector2(362, 20)],
	],
	[
		[Vector2(290, 1325), Vector2(218, 1232), Vector2(236, 1134), Vector2(266, 1040), Vector2(316, 940), Vector2(286, 850)],
		[Vector2(336, 745), Vector2(386, 683), Vector2(526, 665)],
		[Vector2(676, 570), Vector2(556, 555), Vector2(356, 595), Vector2(276, 560)],
		[Vector2(126, 450), Vector2(196, 405), Vector2(290, 442)],
		[Vector2(526, 420)],
		[Vector2(626, 270), Vector2(576, 170), Vector2(496, 95), Vector2(440, -10)],
	],
	[
		[Vector2(200, 1330), Vector2(118, 1232), Vector2(134, 1150)],
		[Vector2(320, 1035), Vector2(400, 980), Vector2(470, 935)],
		[Vector2(476, 850), Vector2(385, 800), Vector2(300, 745)],
		[Vector2(262, 668), Vector2(360, 622), Vector2(460, 572)],
		[Vector2(560, 484), Vector2(484, 470), Vector2(404, 436), Vector2(330, 400)],
		[Vector2(300, 342), Vector2(390, 310), Vector2(442, 248), Vector2(430, 146), Vector2(396, 30)],
	],
	[
		[Vector2(352, 1335), Vector2(340, 1262), Vector2(268, 1212)],
		[Vector2(385, 1086), Vector2(466, 1040), Vector2(528, 985)],
		[Vector2(502, 900), Vector2(412, 868), Vector2(334, 828), Vector2(268, 790)],
		[Vector2(240, 722), Vector2(312, 684), Vector2(400, 662), Vector2(490, 640)],
		[Vector2(566, 540), Vector2(492, 466), Vector2(410, 424), Vector2(318, 424)],
		[Vector2(270, 372), Vector2(332, 268), Vector2(366, 170), Vector2(384, 96)],
	],
]


## A place of a painting in the tall picture.
static func spot(region: int, at: Vector2) -> Vector2:
	return at + Vector2(0.0, TOPS[region])


static func coin(seat: int) -> Vector2:
	return spot((seat - 1) / Expedition.ROOMS, COINS[(seat - 1) / Expedition.ROOMS][(seat - 1) % Expedition.ROOMS])


## Which place a row of the tall picture belongs to.
static func region_of(row: float) -> int:
	for i in range(1, CUTS.size()):
		if row >= CUTS[i]:
			return i - 1
	return CUTS.size() - 2


## The whole way as one smooth curve, from the lowest coin up. legs gets how far along it
## every coin lies.
static func way(legs: Array[float]) -> Curve2D:
	var points := PackedVector2Array()
	var stops: Array[int] = []
	for r in BENDS.size():
		for i in BENDS[r].size():
			for bend: Vector2 in BENDS[r][i]:
				points.append(spot(r, bend))
			if i < COINS[r].size():
				stops.append(points.size())
				points.append(spot(r, COINS[r][i]))
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -along, along)
	legs.clear()
	for stop in stops:
		legs.append(curve.get_closest_offset(points[stop]))
	return curve
