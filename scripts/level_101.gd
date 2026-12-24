class_name Level101
extends CaveBoard
## First Light. One ring, one pull, nothing that can go wrong. The ring pulses
## once by itself, so the first tap needs no words.

@onready var _moon: Sprite2D = %Moon


func _ready() -> void:
	super()
	cue([[1.0, _invite]])


func _process(delta: float) -> void:
	super(delta)
	_moon.modulate = Color.WHITE * (0.80 + 0.14 * sin(_clock * 0.7) + 0.06 * sin(_clock * 1.9))


func _invite() -> void:
	if not pin("gate").pulled:
		pin("gate").beckon()


func _play(_previous: Dictionary, _next: Dictionary, _pin_id: String) -> void:
	_lift_gate(0.32)
	_miner.feel(Miner.Mood.ALARM)
	_miner.jolt(0.5)
	await wait(0.34)
	knock(3.0)
	Fx.dust(_steam, Vector2(pin("gate").home().x, gate_slot_y + 14.0), 7, 0.5)
	_miner.feel(Miner.Mood.CALM)
	_miner.hop(1, 26.0)
	await wait(0.46)
	_miner.walk_to(treasure_x)
	await _miner.arrived
	await _find_treasure()
