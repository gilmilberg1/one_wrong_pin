class_name Diner
extends Crocodile
## The crocodile of board 13 when it has an audience. He takes himself for a fine
## gentleman with a fine taste, and nothing ever goes the way he planned. Same
## painted parts as the crocodile, plus a mouth somebody can stand in, a helmet he
## may keep, and numbers for his face that rest at neutral.

const LIP := preload("res://art/clown/lip.png")
const HELMET := preload("res://art/shared/miner/helmet.png")
## Where somebody in his mouth stands, in texture pixels.
const TONGUE := Vector2(112.0, 186.0)

## Overrule the mood while they are set.
var gaze := Vector2.INF
var lid := -1.0
## Size of the eyeball and of the pupil.
var eye := 1.0
var pupil := 1.0
## Squashed flat like dough, 0 to 1.
var flat := 0.0
## Green in the face, 0 to 1.
var queasy := 0.0
## Fat cheeks and belly while something wants out, 0 to 1.
var puffed := 0.0
## Light of a lamp that shines between his teeth, 0 to 1.
var lit := 0.0
## The painted eyelid looks bored, not angry.
var bored := 0.0

## Seen from far away, or from close by.
var shrink := 1.0
## Where somebody sits on his neck, so that both faces can be seen.
var crown := Node2D.new()

var mouth := Node2D.new()
var helmet := Sprite2D.new()
var _lip := SkinnedSprite.new()
var _glow := Sprite2D.new()


func _ready() -> void:
	super()
	mouth.name = "Mouth"
	add_child(mouth)
	move_child(mouth, _lower.get_index() + 1)
	_lip.build(LIP, 36, 20, GROUND, _lower_weight)
	add_child(_lip)
	move_child(_lip, mouth.get_index() + 1)
	_glow.texture = preload("res://art/shared/glow_soft.png")
	_glow.material = Fx._add()
	_glow.scale = Vector2(0.62, 0.42)
	add_child(_glow)
	move_child(_glow, mouth.get_index())
	crown.name = "Crown"
	add_child(crown)
	helmet.texture = HELMET
	helmet.region_enabled = true
	helmet.region_rect = Rect2(60, 8, 160, 158)
	helmet.scale = Vector2(-0.70, 0.70)
	helmet.material = ShaderMaterial.new()
	helmet.material.shader = preload("res://shaders/actor.gdshader")
	helmet.hide()
	add_child(helmet)


func _pose(closed: float) -> void:
	super(closed)
	for slot: String in SkinnedSprite.SLOTS:
		for key: String in ["bone_", "move_"]:
			_lip.skin.set_shader_parameter(key + slot, _lower.skin.get_shader_parameter(key + slot))
	var ill := Color(1, 1, 1).lerp(Color(0.72, 1.0, 0.42), queasy) * (1.0 - shadow)
	for part: SkinnedSprite in [_lower, _lip, _upper]:
		part.skin.set_shader_parameter("tint", Color(ill.r, ill.g, ill.b, 1.0))
	_lip.skin.set_shader_parameter("light", _lower.skin.get_shader_parameter("light"))
	scale = Vector2(scale.x * (1.0 + flat * 0.26 + puffed * 0.08), scale.y * (1.0 - flat * 0.60 + puffed * 0.16))
	scale *= shrink
	var nod := head_turn + sin(_time * 2.2) * 0.006
	var move := head_move + Vector2(0.0, sin(_time * 2.2) * 1.4)
	# Whoever stands on the tongue goes where the head goes.
	mouth.position = _carry(TONGUE, Color(0, 1, 0), 0.0, nod, move, 0.0)
	mouth.rotation = nod
	_glow.position = mouth.position + Vector2(0, -46)
	_glow.modulate = Color(1.0, 0.72, 0.30) * lit
	var turn := closed * SHUT
	crown.position = _carry(Vector2(292.0, 92.0), Color(0, 0.4, 0), turn, nod, move, closed)
	helmet.position = _carry(Vector2(206.0, 44.0), Color(1, 1, 0), turn, nod, move, closed)
	helmet.rotation = turn * 0.85 + nod + 0.42


func _place_eye(turn: float, nod: float, move: Vector2) -> void:
	super(turn, nod, move)
	if gaze != Vector2.INF:
		_eye.put("pupil", gaze)
	if lid >= 0.0:
		_eye.put("lid", clampf(maxf(lid, _blink), 0.0, 1.0))
	if bored > 0.0:
		_eye.put("lid_slope", 0.0)
	if eye != 1.0:
		_eye.swell(eye)
	if pupil != 1.0:
		_eye.put("pupil_radius", 3.3 * pupil)
		_eye.put("iris_radius", 6.0 * lerpf(1.0, pupil, 0.6))


## Put the miner's helmet on his head, or take it away.
func wear(on: bool) -> void:
	helmet.visible = on


func shine(on: bool) -> void:
	helmet.material.set_shader_parameter("lamp", 1.0 if on else 0.0)
