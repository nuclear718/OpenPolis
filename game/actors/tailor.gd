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
const KNIT := Vector2(.85, -2)

# The animation rig already evaluates the elbow and knee axes. Reuse those
# rotations for the shared fabric panel instead of building a second skeleton.
class JointPanel extends MeshInstance3D:
	var joint: Node3D
	var leg := false

	func sync_pose() -> void:
		material_override.set_shader_parameter("limb_rotation", joint.basis)
		if leg:
			material_override.set_shader_parameter("pelvis_rotation", joint.get_parent().basis.transposed())


var street := false
var panels: Array[JointPanel] = []
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _finish := PackedVector2Array()
var _indices := PackedInt32Array()
var _material := ShaderMaterial.new()


func _init() -> void:
	_material.shader = FINISH


func bind(parent: Node3D, label: String, joint: Node3D = null, hand := 0.) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _finish
	arrays[Mesh.ARRAY_INDEX] = _indices
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node: MeshInstance3D
	if joint:
		var panel := JointPanel.new()
		panel.joint = joint
		panels.append(panel)
		panel.extra_cull_margin = .55
		panel.material_override = _material.duplicate()
		panel.leg = joint.position.y < -.4
		panel.material_override.set_shader_parameter("hand_side", hand)
		if hand == 0.:
			panel.material_override.set_shader_parameter("pivot_y", joint.position.y)
		panel.material_override.set_shader_parameter("limb_rotation", joint.basis)
		node = panel
	else:
		node = MeshInstance3D.new()
		node.material_override = _material
	node.name = label
	node.mesh = model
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
	if street:
		sides = mini(sides, 16)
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
	if street:
		sides = mini(sides, 7)
		rings = mini(rings, 5)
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
	if street:
		sides = mini(sides, 4)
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


# A woven band follows a curved path with a shallow rectangular section.
# Width is projected onto the normal plane of the centreline at each sample.
func band(path: Array, width: float, depth: float, axis: Vector3, tint: Color,
		surface := CLOTH) -> void:
	var base := _points.size()
	var dye := tint.srgb_to_linear()
	for i in path.size():
		var point: Vector3 = path[i]
		var tangent: Vector3 = (path[mini(i+1, path.size()-1)] - path[maxi(i-1, 0)]).normalized()
		var x := axis.slide(tangent).normalized()
		var z := x.cross(tangent)
		for corner in [Vector2(-.83, -1), Vector2(.83, -1), Vector2(1, -.66), Vector2(1, .66),
				Vector2(.83, 1), Vector2(-.83, 1), Vector2(-1, .66), Vector2(-1, -.66)]:
			_vertex(point + x * width * corner.x + z * depth * corner.y, dye, surface)
	_join(base, path.size(), 8)


# A section is (height, half width, half depth, z centre). Positions can
# be queried on this exact cloth surface when placing a pocket or zipper.
static func sample(rows: Array, y: float) -> Vector4:
	var i := 1
	while i < rows.size() - 1 and rows[i].x < y:
		i += 1
	var low: Vector4 = rows[i-1]
	var high: Vector4 = rows[i]
	return low.lerp(high, clampf((y-low.x)/(high.x-low.x), 0., 1.))


static func cloth_point(row: Vector4, angle: float, strength: float, seed: float) -> Vector3:
	var x := sin(angle)
	var z := -cos(angle)
	var y := row.x
	# Long pulls fan out over the rib cage. Shorter transverse folds gather
	# above the belt and on the inside of the elbow.
	var pull := sin(angle*5.0 + y*8.0 + seed) * .32
	var bias := y*58. + 2.8*sin(angle*2. + y*10.) + seed
	var pleat := sin(bias) + .38*sin(2.*bias + .76)
	var drape := .36 + .64*absf(sin(angle*3. + y*13. + seed))
	var fold := pull + drape*pleat
	if y > 0.:
		var waist := smoothstep(.015, .066, y) * (1.-smoothstep(.2, .37, y))
		fold *= (.45 + .55*absf(x)) * (.68+.49*waist)
		var tuck := y*130.0 + 5.*sin(angle*2.+y*12.) + seed
		fold += waist * (.8*sin(tuck) + .39*cos(tuck*2.)) * absf(x)
	else:
		var bend := 1. - smoothstep(.028, .139, absf(y+.297))
		var crease := y*163. + 2.72*sin(angle*2.+y*15.) + seed
		fold *= .69+.22*bend
		fold += bend*(.82*sin(crease) + .34*cos(2.*crease))*(.78-.29*z)
	fold *= strength
	return Vector3(x*(row.y+fold), y, row.w + z*(row.z+fold))


func drape(rows: Array, dye: Color, strength: float, seed: float, sides := 28,
		surface := CLOTH) -> void:
	var base := _points.size()
	var color := dye.srgb_to_linear()
	# Street outfits keep the exact same silhouette rows with fewer subdivisions.
	if street:
		sides = clampi(sides >> 1, 16, 32)
	var spacing := .021 if street else .0085
	var rings := [rows[0]]
	for i in range(1, rows.size()):
		var a: Vector4 = rows[i-1]
		var b: Vector4 = rows[i]
		var count := maxi(1, ceili((b.x-a.x)/spacing))
		for j in range(1, count+1):
			rings.append(a.lerp(b, float(j)/count))
	for row: Vector4 in rings:
		for i in sides:
			var a := TAU * i/sides
			var pos := cloth_point(row, a, strength, seed)
			var inset := pos.x*sin(a) - (pos.z-row.w)*cos(a)
			inset -= row.y*sin(a)*sin(a) + row.z*cos(a)*cos(a)
			var light := 1.0 + clampf(inset*42., -.44, .13)
			_vertex(pos, color * light, surface)
	_join(base, rings.size(), sides)


# Open patch following a curved garment. The panels run from bottom to top.
func patch(rows: Array, tint: Color, surface := CLOTH) -> void:
	var base := _points.size()
	var dye := tint.srgb_to_linear()
	var columns: int = rows[0].size()
	for y in rows.size():
		for x in columns:
			var across: Vector3 = rows[y][mini(x+1, columns-1)] - rows[y][maxi(x-1, 0)]
			var up: Vector3 = rows[mini(y+1, rows.size()-1)][x] - rows[maxi(y-1, 0)][x]
			_vertex(rows[y][x], dye, surface)
			_normals.append(up.cross(across).normalized())
			if x+1 < columns and y+1 < rows.size():
				var a := base + y*columns + x
				var b := a + columns
				_indices.append_array(PackedInt32Array([a, a+1, b, a+1, b+1, b]))
