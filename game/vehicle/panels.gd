extends RefCounted
## Indexed procedural surfaces for the Sol 07. One material per assembly.
## Finish coordinates are metallic, roughness, clearcoat and a shader-specific channel.

const Finish = preload("res://game/vehicle/finish.gdshader")
const SATIN := Vector4(0.20, 0.46, 0.05, 0)
const ENAMEL := Vector4(0.69, 0.197, 1, 0)
const BLACK := Vector4(0.38, 0.24, 0.70, 0)
const CHROME := Vector4(0.94, 0.15, 0.18, 0)
const ALLOY := Vector4(0.83, 0.31, 0.22, 0)
const TIRE := Vector4(0.0, 0.76, 0.0, 0)

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _uv := PackedVector2Array()
var _coat := PackedVector2Array()


func index_count() -> int:
	return _indices.size()


## An optional second index range supplies a coarser silhouette. Godot chooses
## the range by projected error (metres on the model), including in shadow passes.
func finish(shader: Shader = Finish, lod_start := 0, lod_error := 0.0) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = shader
	var lods := {}
	if lod_start > 0:
		lods[lod_error] = _indices.slice(lod_start)
		_indices.resize(lod_start)
	var attrs := []
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX] = _points
	attrs[Mesh.ARRAY_NORMAL] = _normals
	attrs[Mesh.ARRAY_INDEX] = _indices
	attrs[Mesh.ARRAY_COLOR] = _colors
	attrs[Mesh.ARRAY_TEX_UV] = _uv
	attrs[Mesh.ARRAY_TEX_UV2] = _coat
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, attrs, [], lods)
	mesh.surface_set_material(0, material)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.layers = 2
	_points.clear()
	_normals.clear()
	_indices.clear()
	_colors.clear()
	_uv.clear()
	_coat.clear()
	return part


func _vertex(point: Vector3, normal: Vector3, color: Color, style: Vector4) -> void:
	_points.append(point)
	_normals.append(normal)
	_colors.append(color)
	_uv.append(Vector2(style.x, style.y))
	_coat.append(Vector2(style.z, style.w))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, style: Vector4,
		na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
	var i := _points.size()
	_vertex(a, na, color, style)
	_vertex(b, nb, color, style)
	_vertex(c, nc, color, style)
	_vertex(d, nd, color, style)
	if (c-a).cross(b-a).dot(na+nb+nc+nd) >= 0.0:
		_indices.append_array(PackedInt32Array([i, i+1, i+2, i, i+2, i+3]))
	else:
		_indices.append_array(PackedInt32Array([i, i+3, i+2, i, i+2, i+1]))


func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outside: Vector3,
		style := SATIN) -> void:
	var n := (c - a).cross(b - d).normalized()
	if n.dot(outside) < 0:
		n = -n
	quad(a, b, c, d, color, style, n, n, n, n)


## Smooth normal field over a loft. Optional column colors form continuous livery.
func loft(rows: Array, outside: Vector3, color: Color, style: Vector4, colors := {}) -> void:
	var normals := []
	for j in rows.size():
		var row := PackedVector3Array()
		for i in rows[j].size():
			var du: Vector3 = rows[j][mini(i+1, rows[j].size()-1)] - rows[j][maxi(i-1, 0)]
			var dv: Vector3 = rows[mini(j+1, rows.size()-1)][i] - rows[maxi(j-1, 0)][i]
			var n := du.cross(dv).normalized()
			row.append(-n if n.dot(outside) < 0 else n)
		normals.append(row)
	for j in rows.size()-1:
		var a: PackedVector3Array = rows[j]
		var b: PackedVector3Array = rows[j+1]
		var na: PackedVector3Array = normals[j]
		var nb: PackedVector3Array = normals[j+1]
		for i in a.size()-1:
			quad(a[i], a[i+1], b[i+1], b[i], colors.get(i, color), style,
				na[i], na[i+1], nb[i+1], nb[i])


func box(p: Vector3, size: Vector3, color: Color, style := SATIN, basis := Basis.IDENTITY) -> void:
	var axes := [basis.x * size.x / 2, basis.y * size.y / 2, basis.z * size.z / 2]
	for i in 3:
		var u: Vector3 = axes[(i + 1) % 3]
		var v: Vector3 = axes[(i + 2) % 3]
		for sign_x in [-1, 1]:
			var offset: Vector3 = sign_x * axes[i]
			var center := p + offset
			face(center-u-v, center+u-v, center+u+v, center-u+v, color, offset, style)


func brace(a: Vector3, b: Vector3, width: float, color: Color, style := SATIN) -> void:
	var up := Vector3.BACK if absf((b-a).normalized().y) > 0.98 else Vector3.UP
	box((a+b)*0.5, Vector3(width, width, a.distance_to(b)), color, style, Basis.looking_at(b-a, up))


## Extrusion with rounded corners in local XY, e.g. intake grilles and lamp lenses.
func pill(p: Vector3, size: Vector3, radius: float, color: Color, style := SATIN,
		basis := Basis.IDENTITY) -> void:
	var r := minf(radius, minf(size.x, size.y)*0.495)
	var corners := PackedVector3Array()
	var radial := PackedVector3Array()
	var z := basis.z * size.z * 0.5
	for i in 4:
		var sign_xy := Vector3(1 if i == 0 or i == 3 else -1, 1 if i < 2 else -1, 0)
		var center := p + basis * ((size*0.5 - Vector3.ONE*r)*sign_xy)
		for j in 4:
			var n := basis.x.rotated(basis.z, (i+j/3.0)*PI/2.0)
			corners.append(center+n*r)
			radial.append(n)
	for i in corners.size():
		var k := (i+1)%corners.size()
		var a := corners[i]
		var b := corners[k]
		quad(a-z, b-z, b+z, a+z, color, style, radial[i], radial[k], radial[k], radial[i])
		for sign_z: float in [-1,1]:
			var q := z * sign_z
			var n := basis.z * sign_z
			var index := _points.size()
			_vertex(a+q, n, color, style)
			_vertex(b+q, n, color, style)
			_vertex(p+q, n, color, style)
			_indices.append_array(PackedInt32Array([index, index+1, index+2] if sign_z < 0
				else [index, index+2, index+1]))


## Revolve an ordered (axial position, radius) contour around its local X axis.
func lathe(profile: Array, color: Color, style: Vector4, segments := 32,
		center := Vector3.ZERO, basis := Basis.IDENTITY) -> void:
	for i in segments:
		var a := basis.y.rotated(basis.x, TAU*i/segments)
		var b := basis.y.rotated(basis.x, TAU*(i+1)/segments)
		for j in range(1, profile.size()):
			var p: Vector2 = profile[j-1]
			var q: Vector2 = profile[j]
			var na := (a * (q.x-p.x) - basis.x*(q.y-p.y)).normalized()
			var nb := (b * (q.x-p.x) - basis.x*(q.y-p.y)).normalized()
			var edge_a := center + basis.x*p.x
			var edge_b := center + basis.x*q.x
			quad(edge_a+a*p.y, edge_b+a*q.y, edge_b+b*q.y, edge_a+b*p.y,
				color, style, na, na, nb, nb)
