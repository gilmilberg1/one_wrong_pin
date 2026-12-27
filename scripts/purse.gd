class_name Purse
extends Node2D
## The trip at the lower edge: the pouch with its loose gold left of the bulb, and
## five beads on the way to the next vault right of it. It only shows numbers that
## somebody else decided.

const POUCH := preload("res://art/expedition/pouch.png")
const CLASP := preload("res://art/expedition/pouch_clasp.png")
const LIT := preload("res://art/expedition/bead_lit.png")
const DARK := preload("res://art/expedition/bead_dark.png")
const VAULT := preload("res://art/level_14/chest_shut.png")
const POUCH_AT := Vector2(-276.0, 2.0)
const FIRST_BEAD := 122.0
const BEAD_STEP := 45.0

var _shown := 0.0
var _beads: Array[Sprite2D] = []
var _here := 0
var _time := 0.0
var _pouch := Ui.picture(POUCH, POUCH_AT, 0.86)
var _amount := Ui.label("25", 50, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 150.0)
var _risk := Ui.label("", 28, Ui.DIM, HORIZONTAL_ALIGNMENT_LEFT, 170.0)
var _count: Tween
var _vault: Sprite2D
var _beside := Ui.label("PRACTICE", 38, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 320.0)
var _paw := Ui.picture(preload("res://art/expedition/paw.png"))


func _ready() -> void:
	var shade := Ui.picture(preload("res://art/shared/glow_soft.png"), Vector2(-205, 6), 1.0)
	shade.scale = Vector2(1.5, 0.62)
	shade.modulate = Color(0.01, 0.02, 0.04, 0.85)
	add_child(shade)
	var far := shade.duplicate()
	far.position.x = 240.0
	far.scale.x = 1.7
	add_child(far)
	add_child(_pouch)
	_amount.name = "Amount"
	Ui.place(_amount, Vector2(-216, -12))
	Ui.place(_risk, Vector2(-216, 30))
	add_child(_amount)
	add_child(_risk)
	for i in Expedition.ROOMS:
		var bead := Ui.picture(DARK, Vector2(FIRST_BEAD + i * BEAD_STEP, 0.0))
		add_child(bead)
		_beads.append(bead)
	_vault = Ui.picture(VAULT, Vector2(FIRST_BEAD + Expedition.ROOMS * BEAD_STEP + 26.0, -4.0), 0.36)
	add_child(_vault)
	Ui.place(_beside, Vector2(-262, 0))
	add_child(_beside)
	_paw.position = Vector2(-344, -34)
	_paw.scale = Vector2.ONE * 0.62
	add_child(_paw)


func _process(delta: float) -> void:
	_time += delta
	for i in _beads.size():
		_beads[i].scale = Vector2.ONE * (1.0 + 0.12 * sin(_time * 3.0) if i == _here else 0.86)


## Show a session at rest. Beside the trip there is no gold, only what it is.
func show_trip(trip: Expedition) -> void:
	if _count != null:
		_count.kill()
	var scored := trip.mode() == "scored"
	for item: CanvasItem in [_pouch, _amount, _risk, _vault] + _beads:
		item.visible = scored
	_beside.visible = not scored
	# A room that was won is played for its stars, any other one only for practice.
	_beside.text = ("PLAY FOR STARS" if trip.pays_stars() else "PRACTICE") if trip.mode() == "practice" else "FOX RESCUE ONLY"
	_beside.label_settings = Ui._look(38 if _beside.text == "PRACTICE" else 30, Ui.CREAM)
	_paw.visible = trip.has_escort()
	_paw.position = Vector2(-344, -34) if scored else Vector2(-414, 0)
	_pouch.texture = CLASP if trip.wears("clasp") else POUCH
	_amount.modulate = Color.WHITE
	_write(trip.data.run.pouch)
	_light(trip)
	_risk.text = "" if trip.data.run.status != "playing" else ("RISK %d" % trip.at_stake() if trip.at_stake() > 0 else "NO RISK")


## The way to the vault makes room for a button of the outcome.
func hide_way() -> void:
	for item: CanvasItem in [_vault] + _beads:
		item.hide()


func _light(trip: Expedition) -> void:
	_here = (trip.data.run.seat - 1) % Expedition.ROOMS
	var won: bool = trip.data.run.status == "won"
	for i in _beads.size():
		var done: bool = str(Campaign.board_at(trip.data.run.seat - _here + i)) in trip.data.run.credited
		_beads[i].texture = LIT if done or i == _here else DARK
		_beads[i].modulate = Color(1.0, 0.86, 0.62) if i == _here and not won else Color.WHITE


## Count to a new amount. A loss shakes the pouch, a gain lets it hop.
func change(gold: int, trip: Expedition) -> void:
	var from := _shown
	if _count != null:
		_count.kill()
	_count = create_tween()
	_count.tween_method(func(t: float) -> void: _write(roundi(lerpf(from, gold, t))), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	if gold == from:
		_risk.text = ""
		_light(trip)
		return
	var hop := create_tween()
	if gold < from:
		_amount.modulate = Color(1.0, 0.50, 0.42)
		create_tween().tween_property(_amount, "modulate", Color.WHITE, 1.4).set_delay(0.6)
		if not Fx.calm:
			for i in 4:
				hop.tween_property(_pouch, "rotation", 0.12 * (1.0 if i % 2 else -1.0), 0.06)
		hop.tween_property(_pouch, "rotation", 0.0, 0.08)
	elif gold > from:
		hop.tween_property(_pouch, "scale", Vector2(0.94, 0.78), 0.10)
		hop.tween_property(_pouch, "scale", Vector2.ONE * 0.86, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_risk.text = ""
	_light(trip)


## Where a thing that is collected flies to, in the footer.
func mouth() -> Vector2:
	return position + POUCH_AT + Vector2(0, -34)


func _write(gold: int) -> void:
	_shown = gold
	_amount.text = str(gold)
