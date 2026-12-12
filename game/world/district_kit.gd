## A local coordinate frame per street, building or facade. Static details share
## meshes and each city block gets its own culling bounds and physics body.
extends RefCounted

const Language := preload("res://game/core/language.gd")


class Signboard extends Label3D:
	var captions: Dictionary
	var bounds: Vector2
	var vertical: bool

	func localize(code: String, typeface: Font) -> void:
		var caption := Language.pick(captions, code)
		font = typeface
		text = "\n".join(caption.split("")) if vertical else caption
		# Fit the actual glyphs, including the space between lines on upright signs.
		var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var rows := text.count("\n") + 1
		var height := font_size + (rows - 1) * font.get_height(font_size)
		pixel_size = minf(bounds.x / maxf(extent.x, 1), bounds.y / height)


var frame := Transform3D.IDENTITY
var signs: Array[Signboard] = []
var _root: Node3D
var _body: StaticBody3D
var _meshes: Dictionary
var _transforms: Dictionary
var _colors: Dictionary


func _init(root: Node3D) -> void:
	_root = root
	var pole := CylinderMesh.new()
	pole.radial_segments = 8
	pole.rings = 0
	var peak := CylinderMesh.new()
	peak.top_radius = 0.0
	peak.radial_segments = 7
	peak.rings = 0
	var frond := PrismMesh.new()
	frond.size = Vector3.ONE
	var bush := SphereMesh.new()
	bush.radial_segments = 7
	bush.rings = 3
	_meshes = { "box": BoxMesh.new(), "pole": pole, "peak": peak, "frond": frond, "bush": bush }
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.88
	for key in _meshes:
		_meshes[key].material = paint
		_transforms[key] = []
		_colors[key] = []


func begin(title: String) -> void:
	frame = Transform3D.IDENTITY
	_body = StaticBody3D.new()
	_body.name = title
	_root.add_child(_body)


func finish() -> void:
	for key in _meshes:
		var count: int = _transforms[key].size()
		if count == 0:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _meshes[key]
		batch.instance_count = count
		for i in count:
			batch.set_instance_transform(i, _transforms[key][i])
			batch.set_instance_color(i, _colors[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		_body.add_child(node)
		_transforms[key].clear()
		_colors[key].clear()


func box(p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	stamp("box", p, size, tint, basis)


func stamp(kind: String, p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	# The built-in cylinder mesh has height 2 and diameter 1.
	if kind == "pole" or kind == "peak":
		size.y *= 0.5
	_transforms[kind].append(frame * Transform3D(basis.scaled_local(size), p))
	_colors[kind].append(tint)


func solid(p: Vector3, size: Vector3, tint: Color) -> void:
	box(p, size, tint)
	var shape := BoxShape3D.new()
	shape.size = size
	collider(p, shape)


func asphalt(width: float, tint: Color) -> void:
	# One seamless, mipmapped noise tile. No external art or per-frame updates.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.37
	noise.fractal_octaves = 2
	var grain := noise.get_seamless_image(256, 256).get_data()
	for i in grain.size():
		grain[i] = 167 + (grain[i] >> 2)
	var tile := Image.create_from_data(256, 256, false, Image.FORMAT_L8, grain)
	tile.generate_mipmaps()
	var surface := StandardMaterial3D.new()
	surface.albedo_color = tint
	surface.albedo_texture = ImageTexture.create_from_image(tile)
	surface.uv1_scale = Vector3(width / 7, width / 7, 1)
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	surface.roughness = 0.92
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 1, width)
	mesh.material = surface
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.position = Vector3.DOWN * 0.5
	_body.add_child(ground)
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collider(ground.position, shape)


func collider(p: Vector3, shape: Shape3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = frame.translated_local(p)
	_body.add_child(node)


func signboard(captions: Dictionary, p: Vector3, bounds: Vector2, vertical := false) -> void:
	var label := Signboard.new()
	label.captions = captions
	label.bounds = bounds
	label.vertical = vertical
	label.font_size = 88
	label.outline_size = 0
	label.modulate = Color("#fff8df")
	label.transform = frame.translated_local(p)
	label.visibility_range_end = 150.0
	_body.add_child(label)
	signs.append(label)
