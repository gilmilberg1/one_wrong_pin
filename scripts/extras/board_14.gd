extends Extras
## One Tooth Left: whoever lets the key fall may notice a loose rivet on the press.
## Its hum shakes a stone loose in the wall, and a brass tray can catch that.

const HINGE := Vector2(546.0, 866.0)
const UP := -1.50
const OUT := 0.06
## Where the stone lies in the open tray.
const SEAT := Vector2(598.0, 852.0)
const NICHE := Vector2(566.0, 712.0)
const RIVET := Vector2(188.0, 905.0)
const DARK := Color(0.16, 0.20, 0.27)

var _tray: Sprite2D
var _thread: Cord
var _gem: Sprite2D
var _sign: Sprite2D
var _rivet: Sprite2D
var _hum := 0.0


func _build() -> void:
	var back := _layer("Treasure")
	_sign = _pic(back, "sign_fork", Vector2(508, 706), 0.62)
	_gem = _pic(back, "res://art/expedition/diamond.png", NICHE, 0.62)
	_gem.modulate = DARK
	_thread = _cord(back, NICHE + Vector2(0, -40), NICHE + Vector2(0, -16), false, 0.6)
	_tray = _pic(_layer("Steam"), "tray", HINGE, 0.94, Vector2(10, 14))
	_tray.rotation = UP
	_rivet = _pic(board.get_node("%Press"), "sign_fork", RIVET, 0.46)
	_rivet.modulate = Color(0.95, 0.80, 0.52)


func _process(delta: float) -> void:
	if board == null:
		return
	# A loose rivet hums once the press is held.
	var near: bool = board.state.status == "playing" and Rules.available(board.state, "echo")
	_hum = move_toward(_hum, 1.0 if near else 0.0, delta * 2.0)
	_rivet.rotation = sin(board._clock * 43.0) * 0.10 * _hum * (0.5 + 0.5 * sin(board._clock * 2.1))
	_sign.self_modulate = Color.WHITE.lerp(Color(1.5, 1.6, 1.8), _hum * (0.5 + 0.5 * sin(board._clock * 2.1)))
	_thread.ends(NICHE + Vector2(0, -40), _gem.position + Vector2(0, -14) if _gem.position.y < NICHE.y + 50.0 else NICHE + Vector2(0, -30))


func loads(pin_id: String) -> Array:
	return ["ExtraSteam"] if pin_id == "tray" else (["Machine/Press"] if pin_id == "echo" else [])


func play(_previous: Dictionary, _next: Dictionary, pin_id: String) -> void:
	if pin_id == "echo":
		await _strike()
		return
	_unpin("tray")
	_open()
	await board.wait(0.6)
	_gem.position = NICHE + Vector2(0, 22)
	_toss(_gem, SEAT, 0.26, 0.0)
	await board.wait(0.26)
	_glad(SEAT)
	_sway(_tray, 0.06)
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.HAPPY)
	await board.wait(0.8)
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.CALM)


func _open() -> void:
	board.create_tween().tween_property(_tray, "rotation", OUT, 0.40).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The whole press rings like a fork, and the wall answers.
func _strike() -> void:
	_unpin("echo", 200.0)
	await board.wait(0.15)
	board._shudder = 4.0
	board.knock(4.0)
	Fx.sparks(board.get_node("%Front"), Vector2(215, 905), Vector2(4, 14), 9, 0.08, 0.5)
	await board.wait(0.35)
	_sway(_sign, 0.12, 1.0)
	Fx.dust(board.get_node("%Front"), NICHE, 6, 0.3)
	board.glide(_gem, "modulate", Color.WHITE, 0.4)
	_fall(_gem, NICHE + Vector2(0, 22), 0.24, 3.0)
	await board.wait(0.3)
	_sway(_gem, 0.5, 1.6)
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.RELIEF)
	await board.wait(0.9)
	(board.get_node("%Miner") as Miner).feel(Miner.Mood.CALM)
