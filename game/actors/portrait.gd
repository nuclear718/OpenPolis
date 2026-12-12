extends RefCounted
## Local coordinates in metres from the chin. Each face has its own eye line
## so the eyelids, iris and cornea stay aligned as the head turns.

const Cut := preload("res://game/actors/tailor.gd")
const Hair := preload("res://game/actors/hair.gd")
const SkinSurface := preload("res://game/actors/skin.gdshader")
const Cornea := preload("res://game/actors/cornea.gdshader")
const SHAPES := [
	preload("res://assets/portraits/courier.glb"), preload("res://assets/portraits/yun.glb"),
	preload("res://assets/portraits/bo.glb"), preload("res://assets/portraits/sora.glb"),
	preload("res://assets/portraits/tai.glb")
]
const COMPLEXIONS := [
	preload("res://assets/portraits/courier.jpg"), preload("res://assets/portraits/yun.jpg"),
	preload("res://assets/portraits/bo.jpg"), preload("res://assets/portraits/sora.jpg"),
	preload("res://assets/portraits/tai.jpg")
]
const EYE := [
	Vector3(.031, .1170, -.0735), Vector3(.0304, .1138, -.0741),
	Vector3(.0314, .117, -.073), Vector3(.0300, .1114, -.0694),
	Vector3(.0309, .1175, -.0742)
]
const TINT := [
	Vector3(.72,.72,.69), Vector3(.44,.40,.41), Vector3(1.34,1.42,1.47),
	Vector3(.66,.65,.66), Vector3(.38,.35,.33)
]
# Brow height, half thickness, arch and facial hair coverage.
const GROOM := [
	Vector4(.014,.0042,.003,.55), Vector4(.0165,.0027,.0048,0.),
	Vector4(.014,.004,.0025,.98), Vector4(.016,.003,.005,0.),
	Vector4(.014,.0036,.003,.32)
]
const IRIS := [Color("503121"), Color("492d1b"), Color("412519"), Color("465d51"), Color("341f1a")]
const BROW := [Color("2a1a11"), Color("321c16"), Color("170f0e"), Color("562913"), Color("1d1413")]
var _skin := ShaderMaterial.new()
var _eye := ShaderMaterial.new()
var _offset := 0.0


func build(parent: Node3D, style: int, jacket: Color, skin: Color, variant: int = -1) -> void:
	var model: Node3D = SHAPES[style].instantiate()
	model.name = "Portrait"
	parent.add_child(model)
	var face: MeshInstance3D = model.get_child(0)
	_skin.shader = SkinSurface
	_skin.set_shader_parameter("complexion", COMPLEXIONS[style])
	_skin.set_shader_parameter("tint", TINT[style])
	_skin.set_shader_parameter("eye", EYE[style])
	var groom: Vector4 = GROOM[style]
	var brow: Color = BROW[style]
	if variant >= 0:
		# Facial hair varies independently of clothing. Small changes in width
		# preserve the registration of the eyelids and eyes on the same parent.
		groom.w *= [0., .47, 1.][(variant + style) % 3]
		brow = brow.lerp(Hair.street_colour(style, variant), .38)
		parent.scale.x = .95 + .024 * ((style + variant) % 5)
	_skin.set_shader_parameter("groom", groom)
	_skin.set_shader_parameter("neck_tone", skin)
	_skin.set_shader_parameter("brow_tone", brow)
	face.material_override = _skin
	_offset = style * 1.74 + (fposmod(variant * 1.43, 4.8) if variant >= 0 else 0.)
	_eye.shader = Cornea
	_eye.set_shader_parameter("iris", IRIS[style])
	var sphere := SphereMesh.new()
	sphere.radius = .015
	sphere.height = .030
	sphere.radial_segments = 32 if variant < 0 else 16
	sphere.rings = 16 if variant < 0 else 8
	for side in [-1., 1.]:
		var lens := MeshInstance3D.new()
		lens.mesh = sphere
		lens.material_override = _eye
		lens.position = EYE[style] * Vector3(side, 1, 1)
		lens.position.z += .00135
		lens.scale = Vector3(1.045, .95, 1.)
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(lens)
	Hair.new().build(parent, style, jacket, variant)
	if variant < 0 and style in [1, 3]:
		_earrings(parent, style == 1)


func _earrings(parent: Node3D, hoops: bool) -> void:
	var cut := Cut.new()
	var gold := Color("f1bb70")
	for side in [-1., 1.]:
		var lobe := Vector3(side * .076, .070, -.009) if hoops else Vector3(side * .078, .066, -.007)
		cut.oval(lobe, Vector3.ONE*.0034, gold if hoops else Color("e1dfda"), Cut.BRASS)
		if hoops:
			var ring := []
			for i in 33:
				var a := TAU*i/32.
				ring.append(lobe + Vector3(.0055*side*sin(a), .010*(cos(a)-1.), .008*sin(a)))
			cut.piping(ring, .00125, gold, Cut.BRASS, 8)
	cut.bind(parent, "Earrings")


func close_eyes() -> void:
	_skin.set_shader_parameter("blink", 1.)
	_skin.set_shader_parameter("smile", 0.)
	_eye.set_shader_parameter("blink", 1.)


func animate(clock: float, attention: float) -> void:
	var t := fposmod(clock + _offset, 4.81 + .16 * _offset)
	var close := smoothstep(.0, .082, t) - smoothstep(.084, .206, t)
	_skin.set_shader_parameter("blink", close)
	_skin.set_shader_parameter("smile", attention * (.84 + .16 * sin(clock*1.89)))
	_eye.set_shader_parameter("blink", close)
	var glance := sin(clock * .73) * (.0011 - .0007 * attention)
	_eye.set_shader_parameter("focus", Vector2(glance, -.00045 + .00032 * cos(clock * .52)))
