extends FoxRoom
## The Fork: the family waits behind a blue arch at the end of the lower lane, a
## warm shelter over the upper deck. One tank, three uses: the hot lane, a wash
## over the deck, or a wheel that nobody has seen turning for a long time.

const SPOUT := Vector2(386.0, 698.0)
const WHEEL := Vector2(200.0, 610.0)
const LOWER := Vector2(684.0, 1118.0)
const UPPER := Vector2(470.0, 934.0)
const TUNNEL := Vector2(780.0, 1322.0)
const SHELTER := Vector2(790.0, 912.0)

var _upper: Relic
var _trough: Sprite2D
var _wheel: Sprite2D
var _rosette: Sprite2D
var _span: Sprite2D
var _gem: Sprite2D
var _wash := Stream.new()
var _race := Stream.new()
var _parent: Fox
var _lamp: Sprite2D
var _low: Node2D
var _high: Node2D


func _build() -> void:
	_low = _layer("Treasure")
	_pic(_low, "burrow_blue", TUNNEL, 0.94, Vector2(75, 117), 1.0)
	var glow := Ui.picture(Fx.SOFT, TUNNEL + Vector2(0, -36), 1.0)
	glow.material = Fx._add()
	glow.modulate = Color(0.05, 0.17, 0.32)
	_low.add_child(glow)
	_lamp = _pic(_low, "res://art/fox/lantern_blue.png", TUNNEL + Vector2(-56, -84), 0.42, Vector2(32, 4), 1.0)
	_parent = Fox.new(0.54)
	_parent.position = TUNNEL + Vector2(26, -2)
	_parent.facing = -1.0
	_parent.modulate = Color(0.80, 0.84, 1.0)
	_low.add_child(_parent)
	_gem = _pic(_low, "res://art/expedition/diamond.png", TUNNEL + Vector2(-34, -70), 0.0, Vector2.INF, 1.0)
	_prints(_low, [[Vector2(400, 1110), 0.6], [Vector2(440, 1152), 0.6], [Vector2(472, 1192), 0.7], [Vector2(668, 1190), 1.1]])
	_pic(_low, "wheel", WHEEL, 0.86)
	_wheel = _low.get_child(_low.get_child_count() - 1)
	_rosette = _pic(_low, "rosette", WHEEL, 0.94)
	_high = _layer("Giant")
	_pic(_high, "burrow", SHELTER + Vector2(0, 2), 0.70, Vector2(55, 103))
	_pic(_high, "shelf", SHELTER + Vector2(0, 8), 0.62, Vector2(75, 14))
	_amber(_low, LOWER)
	_upper = _amber(_high, UPPER, false, 0.72)
	_trough = _pic(_high, "trough", SPOUT, 0.72, Vector2(12, 18))
	_trough.rotation = -1.42
	_wash.size = Vector2(26.0, 262.0)
	_wash.position = SPOUT + Vector2(80, 16)
	_high.add_child(_wash)
	_race.size = Vector2(34.0, 62.0)
	_race.position = Vector2(236.0, 512.0)
	_low.add_child(_race)
	_span = _pic(_layer("Steam"), "bridge", Vector2(351, 1196), 0.98, Vector2(4, 9))
	_span.rotation = 0.293
	_span.modulate.a = 0.0
	if board.passenger == "riding":
		_mount()


func loads(pin_id: String) -> Array:
	return ["ExtraGiant"] if pin_id == "wash" else (["ExtraTreasure"] if pin_id == "mill" else [])


func owns(previous: Dictionary, next: Dictionary, pin_id: String) -> bool:
	if pin_id in ["wash", "mill"]:
		return true
	if pin_id == "water":
		return "wash" in previous.open or "mill" in previous.open
	return pin_id == "gate" and "mill" in previous.open and next.reason != "bridge_collapsed"


func play(previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	match pin_id:
		"wash":
			await _set_the_spout()
		"mill":
			await _open_the_rosette()
		"water" when "wash" in previous.open:
			await _wash_the_deck(next.relic == "held")
		"water":
			await _turn_the_wheel()
		"gate":
			await _cross_the_middle(next)


## The trough swings out of the pipe. From now on the tank empties over the deck.
func _set_the_spout() -> void:
	_unpin("wash", 200.0)
	board.create_tween().tween_property(_trough, "rotation", 0.18, 0.42).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await board.wait(0.5)
	board.knock(3.0)
	Fx.sparks(board.get_node("%Front"), SPOUT, Vector2(6, 6), 7, 0.06, 0.45)
	await board.wait(0.5)


## The cracked stone rolls aside. The pipe folds away, the tongue stands up.
func _open_the_rosette() -> void:
	_unpin("mill", 200.0)
	board.create_tween().tween_property(_rosette, "position:x", WHEEL.x - 104.0, 0.7).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	board.create_tween().tween_property(_rosette, "rotation", -2.2, 0.7).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	board.create_tween().tween_property(_rosette, "modulate", Color(0.55, 0.55, 0.6), 0.7)
	Fx.dust(board.get_node("%Front"), WHEEL + Vector2(0, 50), 9, 0.5)
	var pipe: Sprite2D = board.get_node("%Pipe")
	board.create_tween().tween_property(pipe, "scale:x", 0.17, 0.5).set_delay(0.3).set_trans(Tween.TRANS_SINE)
	board.glide(pipe, "modulate", Color(0.5, 0.5, 0.56), 0.5, 0.3)
	board.glide(board.get_node("%Tongue"), "rotation", -1.42, 0.5, 0.35)
	board.glide(board.get_node("%Chain"), "modulate:a", 0.0, 0.3, 0.3)
	await board.wait(0.6)
	board.knock(4.0)
	await board.wait(0.6)


func _empty(seconds := 1.5) -> void:
	board.pin("water").pull(420.0, 0.26)
	board._startle()
	board.create_tween().tween_property(board.get_node("%Water").material, "shader_parameter/level", 0.0, seconds).set_delay(0.12)


## Clean water over the boards. What is loose goes where the cart is, or away.
func _wash_the_deck(caught: bool) -> void:
	_empty()
	board.cue([[0.40, _wash.pour.bind(1.4, 0.16)]])
	await board.wait(0.60)
	var front: Node2D = board.get_node("%Front")
	Fx.spray(front, Vector2(470, 976), Vector2(28, 3), 24, 0.6)
	Fx.steam(front, Vector2(480, 976), Vector2(40, 4), 9, 0.9, Color(0.62, 0.82, 0.95, 0.7), 0.45, 0.4)
	board._giant.feel(Giant.Mood.STARTLED)
	var cart: Node2D = board.get_node("%Cart")
	if caught:
		_upper.reparent(front)
		_toss(_upper, cart.position + Vector2(4, -84), 0.46, 34.0, TAU)
		await board.wait(0.46)
		_upper.reparent(board.get_node("%Load"))
		relic = _upper
		_glad(cart.position + Vector2(4, -84))
	else:
		_upper.reparent(front)
		_toss(_upper, Vector2(436, 1136), 0.62, 14.0, -TAU)
		await board.wait(0.62)
		_upper.dim()
		relic.dim()
	await board.wait(1.0)
	board._giant.feel(Giant.Mood.GRUMPY)
	await board.wait(0.4)


## The old wheel turns, chains run, and a narrow bridge comes up out of the dark.
func _turn_the_wheel() -> void:
	_empty()
	board.cue([[0.16, _race.pour.bind(1.7, 0.10)]])
	board.create_tween().tween_property(_wheel, "rotation", TAU * 2.2, 2.6).set_delay(0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	Fx.spray(board.get_node("%Front"), WHEEL + Vector2(30, -40), Vector2(20, 4), 14, 0.35)
	await board.wait(0.6)
	board.glide(_span, "modulate:a", 1.0, 0.25)
	board.create_tween().tween_property(_span, "position:y", 1048.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for i in 5:
		board.cue([[0.2 + i * 0.22, func() -> void: board.knock(1.6)]])
	await board.wait(1.35)
	board.knock(5.0)
	Fx.dust(board.get_node("%Front"), Vector2(682, 1146), 8, 0.45)
	# Something blue in the arch catches the light.
	board.create_tween().tween_property(_gem, "scale", Vector2.ONE * 0.86, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_glad(_gem.position)
	board.get_node("%Miner").feel(Miner.Mood.RELIEF)
	await board.wait(0.9)
	board.get_node("%Miner").feel(Miner.Mood.CALM)


func _cross_the_middle(next: Dictionary) -> void:
	var miner: Miner = board.get_node("%Miner")
	board._ways[miner] = PackedVector2Array([Vector2(40, 1040), Vector2(345, 1040), Vector2(352, 1048), Vector2(690, 1149), Vector2(716, 1150), Vector2(900, 1150)])
	# In front of the deck on this way, so that he is never lost behind its boards.
	miner.get_parent().z_index = 1
	await board._set_off()
	if next.status == "won":
		miner.walk_to(board.treasure_x)
		follow({}, next, "gate")
		while miner.is_walking():
			await board.wait(0.1)
			board._step_on_the_plank()
		board.ledge_y = 1150.0
		await board._find_treasure()
		return
	miner.walk_to(344.0)
	await miner.arrived
	board._ways.erase(miner)
	miner.feel(Miner.Mood.SHOUT)
	board.ledge_y = 1156.0
	_toss(miner, Vector2(432, 1156), 0.46, 22.0)
	await board.wait(0.46)
	miner.jolt(1.6)
	board.knock(6.0)
	Fx.dust(board.get_node("%Front"), Vector2(432, 1156), 9, 0.55)
	miner.wear_helmet(false)
	board._toss_helmet(miner.position + Vector2(0, -120), 398.0, 60.0)
	board.pin("water").beckon()
	await board._give_up(1.0)


## The ends of the family's story, while he walks to his chest.
func follow(_previous: Dictionary, next: Dictionary, pin_id: String) -> void:
	if pin_id != "gate" or next.status != "won":
		return
	var miner: Miner = board.get_node("%Miner")
	var low: bool = "switch" in next.open or "mill" in next.open
	await _until(func() -> bool: return miner.position.x > (704.0 if low else 690.0), 9.0)
	if low:
		var hand := relic.get_parent() as Node2D
		board.create_tween().tween_property(relic, "position", hand.to_local(miner.global_position) + Vector2(20, -70), 0.26)
		_glad(LOWER)
	if next.diamond:
		_gem.reparent(board.get_node("%Front"))
		_toss(_gem, Vector2(board.treasure_x + 34.0, 1040), 0.8, 60.0)
		_glad(Vector2(board.treasure_x + 34.0, 1040))
	if fox == null:
		return
	if not low:
		_dismount(_high)
		await fox.leap(SHELTER + Vector2(-22, 0), 0.46, 40.0, false)
		await fox.trot(SHELTER + Vector2(4, 0), 0.26)
		fox.facing = -1.0
		fox.joy = 0.6
		return
	_dismount(_low)
	board.glide(fox, "size", 0.38, 0.5)
	_parent.joy = 1.0
	_parent.take(Fox.Pose.STAND)
	await fox.leap(TUNNEL + Vector2(-112, 0), 0.55, 30.0, false)
	await fox.trot(TUNNEL + Vector2(-62, 0), 0.30)
	fox.joy = 1.0
	_parent.take(Fox.Pose.SIT)
	Fx.sparks(board.get_node("%Front"), TUNNEL + Vector2(-10, -80), Vector2(40, 10), 12, 0.3, 0.4).modulate = Color(0.5, 0.8, 1.6)
	await board.wait(0.5)
	# The lantern goes along with the one who brought the cub home.
	_lamp.hide()
	miner.show_keepsake(true)
	_glad(miner.position + Vector2(-40, -60))
