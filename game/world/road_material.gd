extends RefCounted
## World-space mapping keeps aggregate and repair seams aligned across road markings.

const SURFACE := preload("res://game/world/road.gdshader")
const ASPHALT := {
	"base": preload("res://assets/surfaces/asphalt_02_diff_2k.jpg"),
	"normal_gl": preload("res://assets/surfaces/asphalt_02_nor_gl_2k.jpg"),
	"arm": preload("res://assets/surfaces/asphalt_02_arm_1k.jpg")
}
const CONCRETE := {
	"base": preload("res://assets/surfaces/concrete_floor_02_diff_1k.jpg"),
	"normal_gl": preload("res://assets/surfaces/concrete_floor_02_nor_gl_1k.jpg"),
	"arm": preload("res://assets/surfaces/concrete_floor_02_arm_1k.jpg")
}


static func create(kind: String, noise: Texture2D, axes: Array = []) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	var maps := CONCRETE if kind == "sidewalk" else ASPHALT
	for key in maps:
		mat.set_shader_parameter(key, maps[key])
	mat.set_shader_parameter("grain", noise)
	mat.set_shader_parameter("paving", kind == "sidewalk")
	mat.set_shader_parameter("marking", kind == "paint")
	if not axes.is_empty():
		var grid := PackedFloat32Array(axes)
		mat.set_shader_parameter("axis_count", mini(grid.size(), 17))
		grid.resize(17)
		mat.set_shader_parameter("axes", grid)
	return mat
