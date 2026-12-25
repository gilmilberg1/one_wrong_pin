class_name FoxRoom
extends Extras
## What rooms 8, 9 and 10 share: the fox on its way home, the burrow it can always
## go back to, and the place on the miner's pack.

const RIDE_AT := Vector2(-140.0, -148.0)
## The fox on the pack in painted pixels of the miner.
const RIDE_SIZE := 0.95

var fox: Fox
var _riding := false


## A cub at a point of a layer.
func _cub(parent: Node, at: Vector2, pose := Fox.Pose.SIT) -> void:
	fox = Fox.new()
	fox.position = at
	fox.pose = pose
	parent.add_child(fox)


## Sit on the backpack, high enough to see everything.
func _mount() -> void:
	var pack: Node2D = board.get_node("%Miner")._pack
	if fox == null:
		fox = Fox.new()
		pack.add_child(fox)
	else:
		fox.reparent(pack, false)
	pack.move_child(fox, 0)
	fox.size = RIDE_SIZE
	fox.position = RIDE_AT
	fox.rotation = 0.0
	fox.facing = 1.0
	fox.fear = 0.0
	fox.nod = 0.0
	fox._last = fox.position
	fox.take(Fox.Pose.RIDE)
	_riding = true


## Jump from the board onto the pack, wherever the miner is by then.
func _jump_on(seconds := 0.42) -> void:
	var miner: Miner = board.get_node("%Miner")
	var home: Node2D = fox.get_parent()
	var from := fox.position
	fox.take(Fox.Pose.STAND)
	fox.facing = signf(miner.position.x - from.x)
	var hop := board.create_tween()
	hop.tween_method(func(t: float) -> void:
		var to := home.to_local(miner._pack.to_global(RIDE_AT + Vector2(0, 20)))
		fox.position = from.lerp(to, t) - Vector2(0.0, sin(t * PI) * 46.0)
		fox._bend = sin(t * PI) * 0.6, 0.0, 1.0, seconds)
	await hop.finished
	fox._bend = 0.0
	_mount()
	miner.jolt(0.8)
	fox.joy = 1.0


## Leave the pack for a layer of the board, at the same place on the screen.
func _dismount(layer: Node2D) -> void:
	var at := layer.to_local(fox.global_position)
	fox.reparent(layer, false)
	fox.size = Fox.CUB
	fox.position = at + Vector2(0, 26)
	fox._last = fox.position
	_riding = false


## Turn round, trot into the burrow and be safe. Nothing bad ever happens to it.
func _go_home(ledge: Vector2, door: Vector2) -> void:
	fox.fear = 0.6
	await board.wait(0.25)
	if fox.position.distance_to(ledge) > 8.0:
		await fox.leap(ledge, 0.40, 30.0, false)
	fox.fear = 0.0
	await fox.trot(door, 0.45, false)
	board.create_tween().tween_property(fox, "modulate", Color(1.0, 0.8, 0.55, 0.0), 0.35)
	await board.wait(0.35)
	fox.hide()


## The sign of the family: the blue lantern, far away until it is theirs.
func _far_lantern(parent: Node, at: Vector2, size := 0.34) -> void:
	var glow := Ui.picture(Fx.SOFT, at + Vector2(0, 16.0 * size), 0.42)
	glow.material = Fx._add()
	glow.modulate = Color(0.10, 0.34, 0.62)
	parent.add_child(glow)
	_pic(parent, "res://art/fox/lantern_blue.png", at, size, Vector2.INF, 0.8 if Miner.keepsake else 0.62)


## Prints on the stones of the way home. They only give light, so the wall stays
## a wall behind them.
func _prints(parent: Node, places: Array) -> void:
	for place: Array in places:
		var glow := Ui.picture(Fx.SOFT, place[0], 0.17)
		glow.material = Fx._add()
		glow.modulate = Color(0.04, 0.16, 0.32)
		parent.add_child(glow)
		var print_ := _pic(parent, "res://art/expedition/paw.png", place[0], 0.42, Vector2.INF, 0.9)
		print_.rotation = place[1]
		print_.material = Fx._add()
		print_.modulate = Color(0.10, 0.34, 0.58)


## A small paw on the head of a ring that is about the fox.
func _stamp(pin_id: String) -> void:
	var item := board.pin(pin_id)
	var mark := _pic(item, "res://art/expedition/paw.png", Vector2.ZERO, 0.46, Vector2.INF, 1.0)
	mark.rotation = -item.rotation
