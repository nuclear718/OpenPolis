extends RefCounted
## One indexed mesh per moving body part. Rings run from bottom to top.
## A row holds height, half width, half depth and the offset along local Z.

const FINISH := preload("res://game/actors/finishes.gdshader")
const CLOTH := Vector2(.81, -1)
const SKIN := Vector2(.56, 0)
const LEATHER := Vector2(.43, 0)
const BRASS := Vector2(.28, .86)
const GLASS := Vector2(.14, .48)
const HAIR := Vector2(.45, .04)

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _finish := PackedVector2Array()
var _indices := PackedInt32Array()
var _material := ShaderMaterial.new()


func _init() -> void:
	_material.shader = FINISH


func bind(parent: Node3D, label: String) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _finish
	arrays[Mesh.ARRAY_INDEX] = _indices
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = model
	node.material_override = _material
	parent.add_child(node)
	_points = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_finish = PackedVector2Array()
	_indices = PackedInt32Array()


func _vertex(at: Vector3, tint: Color, surface: Vector2) -> void:
	_points.append(at)
	_colors.append(tint)
	_finish.append(surface)


func _join(base: int, rings: int, sides: int) -> void:
	for row in rings:
		var index := base + row * sides
		for i in sides:
			var u := index + i
			var v := index + (i + 1) % sides
			var prev := index + (i - 1 + sides) % sides
			var tangent := _points[v] - _points[prev]
			var low := u - sides if row > 0 else u
			var high := u + sides if row < rings - 1 else u
			_normals.append((_points[high] - _points[low]).cross(tangent).normalized())
			if row == rings - 1:
				continue
			_indices.append_array(PackedInt32Array([u, v, u+sides, v, v+sides, u+sides]))
	# End fans are small, usually hidden inside overlapping layers.
	for i in range(1, sides - 1):
		var top := base + (rings-1)*sides
		_indices.append_array(PackedInt32Array([base, base+i+1, base+i, top, top+i, top+i+1]))


func profile(rows: Array, tint: Color, surface := CLOTH, sides := 14, crease := 0.0,
		exponent := 1.0, at := Vector3.ZERO, basis := Basis.IDENTITY) -> void:
	var base := _points.size()
	var color := tint.srgb_to_linear()
	for row: Vector4 in rows:
		for i in sides:
			var angle := i * TAU / sides
			var x := sin(angle)
			var z := -cos(angle)
			x = signf(x)*pow(absf(x), exponent)
			z = signf(z)*pow(absf(z), exponent)
			# Slightly spiral the garment folds and vary their valleys across each ring.
			var valley := sin(angle*5 + row.x*6) * cos(23*row.x + angle*2)
			var radius := 1 + crease * valley
			var point := Vector3(x * row.y * radius, row.x, row.w + z * row.z * radius)
			_vertex(at + basis * point, color * (1.0 + valley * crease * 2), surface)
	_join(base, rows.size(), sides)


func oval(at: Vector3, radii: Vector3, tint: Color, surface := SKIN,
		basis := Basis.IDENTITY, sides := 10, rings := 6) -> void:
	var rows := []
	for i in rings:
		var angle := lerpf(-1.47, 1.47, float(i)/(rings-1))
		rows.append(Vector4(radii.y*sin(angle), radii.x*cos(angle), radii.z*cos(angle), 0))
	profile(rows, tint, surface, sides, 0, 1, at, basis)


func tab(at: Vector3, radii: Vector3, tint: Color, surface := LEATHER, basis := Basis.IDENTITY) -> void:
	var edge := minf(radii.y*.28, .006)
	profile([
		Vector4(-radii.y, radii.x*.92, radii.z*.84, 0),
		Vector4(-radii.y+edge, radii.x, radii.z, 0),
		Vector4(radii.y-edge, radii.x, radii.z, 0),
		Vector4(radii.y, radii.x*.92, radii.z*.84, 0)
	], tint, surface, 12, 0, .29, at, basis)


func piping(path: Array, radius: float, tint: Color, surface := CLOTH, sides := 6) -> void:
	var base := _points.size()
	var color := tint.srgb_to_linear()
	var x := Vector3.RIGHT
	for i in path.size():
		var point: Vector3 = path[i]
		var direction: Vector3 = (path[mini(i+1, path.size()-1)]-path[maxi(0, i-1)]).normalized()
		if absf(direction.dot(x)) > .97:
			x = Vector3.UP if absf(direction.y) < .97 else Vector3.FORWARD
		x = x.slide(direction).normalized()
		var z := x.cross(direction)
		for k in sides:
			var angle := k * TAU / sides
			_vertex(point + (x*sin(angle) - z*cos(angle)) * radius, color, surface)
	_join(base, path.size(), sides)
