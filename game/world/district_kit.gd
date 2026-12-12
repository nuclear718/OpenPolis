## A local coordinate frame per street, building or facade. Static details share
## meshes and each city block gets its own culling bounds and physics body.
extends RefCounted

const Road := preload("res://game/world/road_material.gd")
const Coastal := preload("res://game/world/coastal_meshes.gd")
const LEAF_RANGE := 143.0
const LEAF_LOD := {"blades": "distant_leaves", "canopy": "distant_canopy"}
const NO_SHADOW := ["trim", "detail", "fixture", "neon", "signal", "flax", "pane", "shop",
	"sea", "paint", "ironwork", "towers", "distant_leaves", "distant_canopy"]
const GI_STATIC := ["wall", "box", "sidewalk", "aluminum", "pane", "shop", "curtain",
	"cladding", "office", "chamfer"]
const Language := preload("res://game/core/language.gd")


class Signboard extends Label3D:
	var captions: Dictionary
	var bounds: Vector2
	var vertical: bool
	var mount: Basis

	func localize(code: String, typeface: Font) -> void:
		var caption := Language.pick(captions, code)
		font = typeface
		# Turn a long Latin wordmark as a unit. CJK glyphs stack upright.
		var rotate_title := vertical and code == "en" and caption.length() > 5
		basis = mount * Basis(Vector3.BACK, -PI*.5) if rotate_title else mount
		text = "\n".join(caption.split("")) if vertical and not rotate_title else caption
		# Fit the actual glyphs, including the space between lines on upright signs.
		var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var rows := text.count("\n") + 1
		var height := font_size + (rows - 1) * font.get_height(font_size)
		var available := Vector2(bounds.y, bounds.x) if rotate_title else bounds
		pixel_size = minf(available.x / maxf(extent.x, 1), available.y / height)


var frame := Transform3D.IDENTITY
var signs: Array[Signboard] = []
var panes: Array[ShaderMaterial] = []
var lenses := ShaderMaterial.new()
var _root: Node3D
var _body: StaticBody3D
var removable := false
var _meshes: Dictionary
var _transforms: Dictionary
var _colors: Dictionary
var _distance := {"trim": 140.0, "detail": 135.0, "flax": 136.0, "fixture": 190.0,
	"blades": LEAF_RANGE, "canopy": LEAF_RANGE}
var _grain: ImageTexture


func _init(root: Node3D, source = null) -> void:
	_root = root
	# Each interior builds independent batches from the district's meshes.
	# Reuse their textures and materials without keeping the builder alive.
	if source != null:
		_meshes = source._meshes.duplicate()
		_grain = source._grain
		lenses = source.lenses
		for key in _meshes:
			_transforms[key] = []
			_colors[key] = []
		return
	# Single seamless texture for weathering, water ripples and trunk bark.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.135
	noise.fractal_octaves = 4
	var texture := noise.get_seamless_image(256, 256)
	texture.generate_mipmaps()
	_grain = ImageTexture.create_from_image(texture)
	var pole := CylinderMesh.new()
	pole.radial_segments = 16
	pole.rings = 0
	var masonry := CylinderMesh.new()
	masonry.top_radius = 0.459
	masonry.radial_segments = 36
	masonry.rings = 0
	var peak := CylinderMesh.new()
	peak.top_radius = 0.0
	peak.radial_segments = 14
	peak.rings = 0
	var canvas := _surface(0.58, 0.02)
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bush := SphereMesh.new()
	bush.radial_segments = 9
	bush.rings = 4
	var plaster := _shader(preload("res://game/world/facade.gdshader"))
	var windows := _shader(preload("res://game/world/storefront.gdshader"))
	var shop := _shader(preload("res://game/world/storefront.gdshader"))
	shop.set_shader_parameter("retail", true)
	panes.assign([windows, shop])
	var greenery := _shader(preload("res://game/world/palms.gdshader"))
	var bark := _shader(preload("res://game/world/palms.gdshader"))
	bark.set_shader_parameter("trunk", true)
	var enamel := _shader(preload("res://game/world/joinery.gdshader"))
	var metal := _shader(preload("res://game/world/joinery.gdshader"))
	metal.set_shader_parameter("aluminum", true)
	var paint := _surface(0.72, 0.06)
	var steel := _surface(0.28, 0.64)
	var strip := _surface(0.27, 0.08)
	strip.emission_enabled = true
	strip.emission = Color("ffe2b5")
	strip.emission_energy_multiplier = 1.35
	var neon := _surface(.42, .08)
	neon.emission_enabled = true
	neon.emission = Color.WHITE
	neon.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	neon.emission_energy_multiplier = 2.15
	lenses.shader = preload("res://game/world/signal.gdshader")
	_add("wall", BoxMesh.new(), plaster)
	_add("pane", QuadMesh.new(), windows)
	_add("shop", QuadMesh.new(), shop)
	_add("aluminum", BoxMesh.new(), metal)
	_add("trim", BoxMesh.new(), steel)
	_add("detail", BoxMesh.new(), paint)
	_add("fixture", BoxMesh.new(), strip)
	_add("neon", BoxMesh.new(), neon)
	_add("signal", pole.duplicate(), lenses)
	_add("box", BoxMesh.new(), enamel)
	_add("pole", pole, steel)
	_add("peak", peak, paint)
	_add("masonry", masonry, _shader(preload("res://game/world/shore.gdshader")))
	_add("sail", Coastal.sail(), canvas)
	_add("hull", Coastal.hull(), canvas)
	_add("basalt", Coastal.basalt(), _shader(preload("res://game/world/shore.gdshader")))
	_add("bush", bush, paint)
	_add("blades", Coastal.frond(), greenery)
	_add("distant_leaves", Coastal.frond_lod(), greenery)
	_add("towers", BoxMesh.new(), _shader(preload("res://game/world/skyline.gdshader")))
	_add("trunk", Coastal.trunk(), bark)
	_add("bough", Coastal.bough(), bark)
	_add("luminaire", Coastal.luminaire(), steel)
	var canopy := _shader(preload("res://game/world/canopy.gdshader"))
	canopy.set_shader_parameter("spray", Coastal.spray())
	_add("canopy", Coastal.canopy(), canopy)
	_add("distant_canopy", Coastal.canopy(true), canopy)
	_add("flax", Coastal.flax(), greenery)
	_add("sea", BoxMesh.new(), _shader(preload("res://game/world/littoral.gdshader")))
	_add("sidewalk", BoxMesh.new(), Road.create("sidewalk", _grain))


func _add(key: String, mesh: Mesh, surface: Material) -> void:
	if mesh is PrimitiveMesh:
		mesh.material = surface
	else:
		mesh.surface_set_material(0, surface)
	_meshes[key] = mesh
	_transforms[key] = []
	_colors[key] = []


func _shader(program: Shader) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = program
	surface.set_shader_parameter("grain", _grain)
	return surface


func _surface(roughness: float, metallic: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = roughness
	paint.metallic = metallic
	return paint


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
		node.name = key
		# Roads and bridges share one batch across multiple blocks. A distance
		# measured from the entire grid's centre would hide nearby lamps.
		if _body.name not in ["Boulevards", "Skywalks"]:
			node.visibility_range_end = _distance.get(key, 0.0)
		if key in ["distant_leaves", "distant_canopy"]:
			node.visibility_range_begin = LEAF_RANGE
		if key in NO_SHADOW:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Thin trim and animated vegetation should not occlude whole GI cells.
		if removable or key not in GI_STATIC:
			node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		_body.add_child(node)
		_transforms[key].clear()
		_colors[key].clear()


func ridgeline(limit: float) -> void:
	var coast := MeshInstance3D.new()
	coast.mesh = Coastal.ridgeline(limit)
	coast.material_override = _shader(preload("res://game/world/shore.gdshader"))
	coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(coast)


func box(p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	stamp("box", p, size, tint, basis)


func stamp(kind: String, p: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	# The built-in cylinder mesh has height 2 and diameter 1.
	if kind == "pole" or kind == "peak" or kind == "signal" or kind == "masonry":
		size.y *= 0.5
	_transforms[kind].append(frame * Transform3D(basis.scaled_local(size), p))
	_colors[kind].append(tint)
	if LEAF_LOD.has(kind):
		_transforms[LEAF_LOD[kind]].append(_transforms[kind].back())
		_colors[LEAF_LOD[kind]].append(tint)


func solid(p: Vector3, size: Vector3, tint: Color) -> void:
	box(p, size, tint)
	var shape := BoxShape3D.new()
	shape.size = size
	collider(p, shape)


func roads(width: float, axes: Array) -> Array[ShaderMaterial]:
	var markings := Road.create("paint", _grain, axes)
	_add("paint", BoxMesh.new(), markings)
	_add("ironwork", QuadMesh.new(), _shader(preload("res://game/world/ironwork.gdshader")))
	var surface := Road.create("asphalt", _grain, axes)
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
	return [surface, markings]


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
	label.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	label.outline_size = 0
	label.modulate = Color("#fff8df")
	label.transform = frame.translated_local(p)
	label.mount = frame.basis
	label.visibility_range_end = 150.0
	_body.add_child(label)
	signs.append(label)
