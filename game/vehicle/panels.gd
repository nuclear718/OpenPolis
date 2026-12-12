extends RefCounted
## Flat-shaded parts sharing one material per moving assembly.

var _mesh := SurfaceTool.new()


func _init() -> void:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish() -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.58
	_mesh.set_material(material)
	_mesh.index()
	var part := MeshInstance3D.new()
	part.mesh = _mesh.commit()
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	return part


func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outside: Vector3) -> void:
	# Godot's front faces wind clockwise as seen from outside the panel.
	var n := (c - a).cross(b - a).normalized()
	var flip := n.dot(outside) < 0
	_mesh.set_normal(-n if flip else n)
	_mesh.set_color(color)
	for vertex in ([a, d, c, a, c, b] if flip else [a, b, c, a, c, d]):
		_mesh.add_vertex(vertex)


func box(p: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var axes := [basis.x * size.x / 2, basis.y * size.y / 2, basis.z * size.z / 2]
	for i in 3:
		var u: Vector3 = axes[(i + 1) % 3]
		var v: Vector3 = axes[(i + 2) % 3]
		for sign_x in [-1, 1]:
			var offset: Vector3 = sign_x * axes[i]
			var center := p + offset
			face(center-u-v, center+u-v, center+u+v, center-u+v, color, offset)


func brace(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	box((a+b)/2, Vector3(width, width, a.distance_to(b)), color, Basis.looking_at(b-a, Vector3.UP))


func cylinder(x: float, width: float, radius: float, color: Color, segments := 16) -> void:
	var near := Vector3.RIGHT * (x - width * 0.5)
	var far := Vector3.RIGHT * (x + width * 0.5)
	for i in segments:
		var a := Vector3.UP.rotated(Vector3.RIGHT, i * TAU / segments) * radius
		var b := Vector3.UP.rotated(Vector3.RIGHT, (i+1) * TAU / segments) * radius
		face(near+a, far+a, far+b, near+b, color, a+b)
		for side in [near, far]:
			_mesh.set_normal(Vector3.RIGHT if side == far else Vector3.LEFT)
			_mesh.set_color(color)
			_mesh.add_vertex(side)
			_mesh.add_vertex(side + (b if side == far else a))
			_mesh.add_vertex(side + (a if side == far else b))
