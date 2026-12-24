class_name SkinnedSprite
extends MeshInstance2D
## A painted cut-out on a small grid that bends with up to four bones.
## The weights are computed once, the bending itself runs in the vertex shader.

const SHADER := preload("res://shaders/skin.gdshader")
const SLOTS := ["a", "b", "c", "d"]

var skin: ShaderMaterial


## Build the grid. weight_of takes a point in texture pixels and returns the
## four bone weights as a Color. origin is the texture point placed at zero.
func build(image: Texture2D, columns: int, rows: int, origin: Vector2, weight_of: Callable) -> void:
	texture = image
	var size := image.get_size()
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var weights := PackedColorArray()
	var indices := PackedInt32Array()
	for row in rows + 1:
		for column in columns + 1:
			var uv := Vector2(float(column) / columns, float(row) / rows)
			var at := uv * size
			points.append(at - origin)
			uvs.append(uv)
			weights.append(weight_of.call(at))
			if row < rows and column < columns:
				var i := row * (columns + 1) + column
				indices.append_array([i, i + 1, i + columns + 1, i + 1, i + columns + 2, i + columns + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var grid := ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = grid
	skin = ShaderMaterial.new()
	skin.shader = SHADER
	material = skin


## Pose one bone. pivot is in local pixels, the same space as the vertices.
func pose(slot: int, pivot: Vector2, angle: float, move := Vector2.ZERO) -> void:
	skin.set_shader_parameter("bone_" + SLOTS[slot], Vector4(pivot.x, pivot.y, angle, 0.0))
	skin.set_shader_parameter("move_" + SLOTS[slot], move)
