extends Node3D
## The Sol 07. Only the tires, passengers and lamps are separate moving meshes.

const Panels = preload("res://game/vehicle/panels.gd")
const RUBBER := Color("#17212c")
const TRIM := Color("#344656")
const METAL := Color("#b0cbcc")
const RED := Color("#b62739")
const AMBER := Color("#ffb83c")
const RADIUS := 0.35
const TRACK_CAPACITY := 340

var driver: MeshInstance3D
var passenger: MeshInstance3D
var _body := Panels.new()
var _paint: Color
var _ivory: Color
var _wheels: Array[Node3D] = []
var _spin := PackedFloat32Array()
var _stops: MeshInstance3D
var _reverse: MeshInstance3D
var _skids := MultiMesh.new()
var _last := [Vector3.INF, Vector3.INF]
var _cursor := 0


func build(config: Dictionary, hubs: Array) -> void:
	_paint = Color(config.paint)
	_ivory = Color(config.stripe)
	_shell()
	_trim()
	_cabin()
	add_child(_body.finish())
	_glass()
	_lamps()
	driver = _person(-0.39, Color("#176978"))
	passenger = _person(0.39, AMBER)
	_tires(hubs)
	_tracks()


func _shell() -> void:
	# Sections run from nose to tail. Values are half-width, deck height and z.
	var sections := [
		Vector3(0.87, 0.155, -2.08), Vector3(0.94, 0.251, -1.32),
		Vector3(0.94, 0.255, -0.84), Vector3(0.94, 0.28, 1.45),
		Vector3(0.9, 0.263, 2.06)
	]
	for i in range(1, sections.size()):
		var a: Vector3 = sections[i-1]
		var b: Vector3 = sections[i]
		_deck(a, b)
		for sign_x: float in [-1, 1]:
			var right := Vector3.RIGHT * sign_x
			var bottom_a := Vector3(a.x * sign_x, 0.095, a.z)
			var bottom_b := Vector3(b.x * sign_x, 0.095, b.z)
			var shoulder_a := Vector3(a.x * sign_x, a.y-0.055, a.z)
			var shoulder_b := Vector3(b.x * sign_x, b.y-0.055, b.z)
			_body.face(shoulder_a, shoulder_b, bottom_b, bottom_a, _paint, right)
			_body.face(Vector3(0.78*sign_x, a.y, a.z), Vector3(0.78*sign_x, b.y, b.z),
				shoulder_b, shoulder_a, _paint, Vector3.UP)
	for z in [-1.31, 1.31]:
		_body.box(Vector3(0,0.131,z), Vector3(1.69,0.083,0.9), RUBBER)
	_body.box(Vector3(0,-0.085,0), Vector3(1.33,0.46,4.0), RUBBER)
	_body.box(Vector3(0,-0.064,0), Vector3(1.88,0.43,1.71), _paint)
	_body.box(Vector3(0,-0.29,0), Vector3(1.94,0.09,1.72), RUBBER)
	for end: float in [-1, 1]:
		_body.box(Vector3(0,-0.07,1.923*end), Vector3(1.78,0.44,0.31), _paint)
		_body.box(Vector3(0,-0.117,1.995*end), Vector3(1.91,0.093,0.29), RUBBER)
		_body.box(Vector3(0,-0.29,1.93*end), Vector3(1.85,0.065,0.37), TRIM)
		for side: float in [-1, 1]:
			_arch(side, end*1.31)


func _deck(a: Vector3, b: Vector3) -> void:
	var edges := [-0.78, -0.212, -0.025, 0.025, 0.212, 0.78]
	for i in range(1, edges.size()):
		var x0: float = edges[i-1]
		var x1: float = edges[i]
		_body.face(Vector3(x0,a.y,a.z), Vector3(x1,a.y,a.z),
			Vector3(x1,b.y,b.z), Vector3(x0,b.y,b.z), _paint if i%2 else _ivory, Vector3.UP)


func _arch(side: float, z: float) -> void:
	var center := Vector3(side, -0.25, z)
	for i in 8:
		var a := Vector3.BACK.rotated(Vector3.LEFT, PI*i/8)
		var b := Vector3.BACK.rotated(Vector3.LEFT, PI*(i+1)/8)
		var edge := center - Vector3.RIGHT * side * 0.09
		var outward := Vector3.RIGHT * side
		_body.face(center+a*0.423, center+a*0.48, center+b*0.48, center+b*0.423, RUBBER, outward)
		_body.face(center+a*0.48, edge+a*0.5, edge+b*0.5, center+b*0.48, _paint, a+b)
		if i < 2 or i > 5:
			var lip := edge + Vector3.BACK * (0.48 if i < 2 else -0.48)
			_body.face(edge+a*0.5, edge+b*0.5, lip+Vector3.UP*0.36, lip, _paint, outward)
		_body.face(center+a*0.423, edge+a*0.423, edge+b*0.423, center+b*0.423, RUBBER, -a-b)


func _trim() -> void:
	_body.box(Vector3(0,0.036,-2.085), Vector3(1.76,0.189,0.062), RUBBER)
	_body.box(Vector3(0,-0.215,-2.083), Vector3(1.22,0.103,0.052), TRIM)
	_body.box(Vector3(0,0.073,2.074), Vector3(1.77,0.235,0.074), RUBBER)
	_body.box(Vector3(0,0.204,2.044), Vector3(1.78,0.108,0.056), _paint)
	_body.box(Vector3(0,0.379,1.882), Vector3(1.89,0.066,0.238), _paint)
	_body.box(Vector3(0,0.343,1.882), Vector3(1.88,0.021,0.224), RUBBER)
	_body.box(Vector3(0,0.063,2.12), Vector3(0.451,0.134,0.02), _ivory)
	var plate := Label3D.new()
	plate.text = "OP · 07"
	plate.font_size = 80
	plate.pixel_size = 0.00133
	plate.position = Vector3(0,0.063,2.133)
	plate.modulate = RUBBER
	plate.outline_size = 0
	add_child(plate)
	for s: float in [-1, 1]:
		for j in 4:
			_body.box(Vector3(s*0.47,0.253,-1.06-j*0.052), Vector3(0.32,0.01,0.025), TRIM)
		_body.box(Vector3(s*0.94,0.398,-0.68), Vector3(0.245,0.112,0.129), RUBBER)
		_body.box(Vector3(s*0.961,0.407,-0.694), Vector3(0.213,0.098,0.12), _paint)
		_body.box(Vector3(s*0.966,0.397,-0.613), Vector3(0.165,0.067,0.01), METAL)
		var number := Label3D.new()
		number.text = "07"
		number.font_size = 96
		number.pixel_size = 0.00242
		number.position = Vector3(s*0.951,0.018,-0.39)
		number.rotation.y = s * PI / 2
		number.modulate = _ivory
		number.outline_size = 18
		number.outline_modulate = RUBBER
		add_child(number)
		_body.box(Vector3(s*0.947,-0.152,0), Vector3(0.02,0.096,1.69), _ivory)
		_body.box(Vector3(s*0.945,0.1,0.349), Vector3(0.03,0.044,0.187), RUBBER)
		_body.box(Vector3(s*0.62,0.034,-2.122), Vector3(0.384,0.122,0.017), _ivory)
		_body.box(Vector3(s*0.326,0.039,-2.122), Vector3(0.126,0.115,0.017), AMBER)
		_body.box(Vector3(s*0.52,0.319,1.89), Vector3(0.066,0.146,0.127), RUBBER)
		_body.box(Vector3(s*0.91,0.39,1.882), Vector3(0.052,0.115,0.283), _paint)
		_body.box(Vector3(s*0.609,0.067,2.116), Vector3(0.299,0.126,0.02), RED)
		_body.box(Vector3(s*0.811,0.067,2.116), Vector3(0.071,0.126,0.02), AMBER)
		_body.box(Vector3(s*0.398,0.067,2.116), Vector3(0.082,0.126,0.02), METAL)
		_body.box(Vector3(s*0.631,-0.265,2.11), Vector3(0.2,0.1,0.174), METAL)
		_body.box(Vector3(s*0.631,-0.265,2.199), Vector3(0.164,0.069,0.018), RUBBER)
		_body.box(Vector3(s*0.118,0.413,1.882), Vector3(0.187,0.005,0.238), _ivory)


func _cabin() -> void:
	_body.box(Vector3(0,0.751,0.235), Vector3(1.432,0.064,1.062), _paint)
	for s: float in [-1, 1]:
		_body.box(Vector3(s*0.118,0.784,0.235), Vector3(0.187,0.005,1.062), _ivory)
		_body.brace(Vector3(s*0.773,0.242,-0.92), Vector3(s*0.716,0.75,-0.296), 0.067, _paint)
		_body.brace(Vector3(s*0.773,0.255,1.5), Vector3(s*0.716,0.75,0.766), 0.102, _paint)
		_body.brace(Vector3(s*0.776,0.25,0.43), Vector3(s*0.716,0.749,0.436), 0.068, RUBBER)
		_body.brace(Vector3(s*0.77,0.265,-0.89), Vector3(s*0.77,0.282,1.45), 0.041, RUBBER)
		_body.face(Vector3(s*0.787,0.275,1.05), Vector3(s*0.729,0.74,0.64),
			Vector3(s*0.729,0.74,0.78), Vector3(s*0.787,0.275,1.51), _paint, Vector3.RIGHT*s)
		_body.box(Vector3(s*0.39,0.398,0.465), Vector3(0.46,0.38,0.16), TRIM)
		_body.box(Vector3(s*0.39,0.605,0.471), Vector3(0.307,0.15,0.157), RUBBER)
	_body.box(Vector3(0,0.26,0.118), Vector3(1.51,0.055,1.78), RUBBER)
	_body.box(Vector3(-0.39,0.37,-0.292), Vector3(0.294,0.031,0.045), RUBBER)
	_body.box(Vector3(-0.39,0.328,-0.292), Vector3(0.044,0.087,0.04), RUBBER)
	_body.box(Vector3(0,0.277,-0.605), Vector3(1.466,0.108,0.37), TRIM)
	_body.box(Vector3(0,0.282,1.089), Vector3(1.443,0.071,0.74), TRIM)


func _glass() -> void:
	var tint := Color("#28617a")
	for s: float in [-1, 1]:
		_body.face(Vector3(s*0.77,0.25,-0.92), Vector3(s*0.716,0.75,-0.295),
			Vector3(s*0.716,0.75,0.75), Vector3(s*0.77,0.27,1.5), tint, Vector3.RIGHT*s)
	_body.face(Vector3(-0.77,0.25,-0.92), Vector3(0.77,0.25,-0.92),
		Vector3(0.716,0.75,-0.295), Vector3(-0.716,0.75,-0.295), tint, Vector3.UP)
	_body.face(Vector3(-0.77,0.27,1.5), Vector3(0.77,0.27,1.5),
		Vector3(0.716,0.75,0.75), Vector3(-0.716,0.75,0.75), tint, Vector3.UP)
	var pane := _body.finish()
	var glass: StandardMaterial3D = pane.mesh.surface_get_material(0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.64
	glass.roughness = 0.24
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)


func _person(x: float, shirt: Color) -> MeshInstance3D:
	_body.box(Vector3(x,0.297,0.18), Vector3(0.374,0.275,0.225), shirt)
	for arm: float in [-1, 1]:
		var reach := -0.284 if x < 0 else -0.091
		_body.brace(Vector3(x+arm*0.162,0.35,0.13), Vector3(x+arm*0.133,0.331,reach), 0.088, shirt)
		_body.box(Vector3(x+arm*0.133,0.342,reach), Vector3(0.084,0.083,0.106), Color("#dc9263"))
	_body.box(Vector3(x,0.533,0.12), Vector3(0.23,0.221,0.229), Color("#dc9263"))
	_body.box(Vector3(x,0.649,0.127), Vector3(0.255,0.084,0.253), RUBBER)
	_body.box(Vector3(x,0.57,0.209), Vector3(0.249,0.134,0.093), RUBBER)
	_body.box(Vector3(x,0.563,0.002), Vector3(0.234,0.057,0.04), TRIM)
	var person := _body.finish()
	person.hide()
	add_child(person)
	return person


func _lamps() -> void:
	for s: float in [-1, 1]:
		_body.box(Vector3(s*0.609,0.067,2.132), Vector3(0.296,0.122,0.01), Color("#ff321b"))
	_stops = _body.finish()
	for s: float in [-1, 1]:
		_body.box(Vector3(s*0.398,0.067,2.132), Vector3(0.08,0.122,0.01), _ivory)
	_reverse = _body.finish()
	for lights in [_stops, _reverse]:
		var material: StandardMaterial3D = lights.mesh.surface_get_material(0)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lights.hide()
		add_child(lights)


func braking(stop: bool, reverse: bool) -> void:
	_stops.visible = stop
	_reverse.visible = reverse


func _tires(hubs: Array) -> void:
	_body.cylinder(0, 0.281, RADIUS, RUBBER)
	_body.cylinder(0.14, 0.027, 0.242, _ivory)
	_body.cylinder(0.153, 0.015, 0.215, TRIM)
	for i in 6:
		var angle := TAU / 6.0 * i
		var spoke := Basis(Vector3.RIGHT, angle)
		_body.box(spoke * Vector3(0.165,0.121,0), Vector3(0.022,0.192,0.063), _ivory, spoke)
	_body.cylinder(0.172, 0.035, 0.085, _ivory, 8)
	_body.cylinder(0.192, 0.021, 0.047, _paint, 8)
	var tire := _body.finish()
	for point: Vector3 in hubs:
		var pivot := Node3D.new()
		pivot.position = point + Vector3.DOWN * 0.25
		var wheel_mesh: MeshInstance3D = tire if _wheels.is_empty() else tire.duplicate()
		wheel_mesh.rotation.y = PI if point.x < 0 else 0.0
		pivot.add_child(wheel_mesh)
		add_child(pivot)
		_wheels.append(pivot)
		_spin.append(0.0)


func wheel(i: int, extension: float, angle: float, distance: float) -> void:
	var pivot := _wheels[i]
	pivot.position.y = RADIUS - extension
	_spin[i] = wrapf(_spin[i] - distance / RADIUS, -PI, PI)
	pivot.basis = Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, _spin[i])


func _tracks() -> void:
	# Bounded ring buffer in world space. Reuse slots instead of adding nodes.
	var stamp := PlaneMesh.new()
	stamp.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#101b296e")
	stamp.material = material
	_skids.transform_format = MultiMesh.TRANSFORM_3D
	_skids.mesh = stamp
	_skids.instance_count = TRACK_CAPACITY
	_skids.visible_instance_count = 0
	var marks := MultiMeshInstance3D.new()
	marks.multimesh = _skids
	marks.top_level = true
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marks)


func break_track(i: int) -> void:
	_last[i] = Vector3.INF


func stop_tracks() -> void:
	break_track(0)
	break_track(1)


func track(i: int, point: Vector3, sliding: bool) -> void:
	if not sliding:
		break_track(i)
		return
	var previous: Vector3 = _last[i]
	_last[i] = point
	if previous == Vector3.INF:
		return
	var delta := point - previous
	if delta.length() < 0.02 or delta.length() > 2:
		return
	var across := Vector3.UP.cross(delta).normalized()
	if across.is_zero_approx():
		return
	var basis := Basis(across * 0.22, delta.cross(across).normalized(), delta * 1.08)
	var middle := (point + previous) * 0.5 + Vector3.UP * 0.018
	_skids.set_instance_transform(_cursor, Transform3D(basis, middle))
	_cursor = (_cursor + 1) % TRACK_CAPACITY
	_skids.visible_instance_count = mini(TRACK_CAPACITY, _skids.visible_instance_count + 1)
