extends Node3D
## One set of geometry per body style. Per-car paint, lamps and crush fields
## live on the instances so a dent never mutates a neighbour's panels.

const Shape = preload("res://game/traffic/fleet_shape.gd")
static var _templates := {}
var reflective_surfaces: Array[ShaderMaterial] = []
var _body: MeshInstance3D
var _glass: MeshInstance3D
var _wheels: Array[MeshInstance3D] = []
var _mounts := PackedVector3Array()
var _twist := PackedFloat32Array([0.,0.,0.,0.])
var _radius: float
var _spin := 0.
var _wrecked := false
var _lights := Vector4.ZERO


func _part(mesh: ArrayMesh, label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.layers = 2
	add_child(part)
	return part


func build(spec: Dictionary, color: Color, number: int) -> void:
	var limits := Vector3(spec.width*.5, spec.height, spec.length*.5)
	var key := str(spec.kind, limits)
	if not _templates.has(key):
		_templates[key] = Shape.new().make(spec.kind, limits)
	var model: Dictionary = _templates[key]
	_body = _part(model.body, "Coachwork")
	_glass = _part(model.glass, "Glazing")
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in [_body, _glass]:
		part.set_instance_shader_parameter("limits", limits)
		reflective_surfaces.append(part.mesh.surface_get_material(0))
	_body.set_instance_shader_parameter("paint", color)
	_body.set_instance_shader_parameter("registration", Vector2(1000 + number % 9000, model.plate_y))
	_radius = model.radius
	_spin = fmod(number * 2.4, TAU)
	for axle: float in model.axles:
		for side: float in [-1, 1]:
			var wheel := _part(model.wheel, "Wheel%d" % _wheels.size())
			wheel.position = Vector3(side*(limits.x-_radius*.415),_radius,axle)
			_mounts.append(wheel.position)
			_wheels.append(wheel)
	advance(0., 0., 0., false, 0, false)


func advance(dt: float, speed: float, steer: float, braking: bool, blink: int, pulse: bool) -> void:
	var left := pulse and (blink == -1 or blink == 2 or _wrecked)
	var right := pulse and (blink == 1 or blink == 2 or _wrecked)
	var state := Vector4(float(braking and not _wrecked), float(left), float(right), float(not _wrecked))
	if state != _lights:
		_lights = state
		_body.set_instance_shader_parameter("lights", state)
	_spin = wrapf(_spin - speed*dt/_radius, -PI, PI)
	for i in _wheels.size():
		var side := signf(_mounts[i].x)
		var yaw := (steer if i < 2 else 0.) + side*_twist[i]*.31
		var face := Basis(Vector3.UP, PI) if side < 0. else Basis.IDENTITY
		_wheels[i].basis = Basis(Vector3.UP,yaw) * Basis(Vector3.BACK,side*_twist[i]*.52) \
				* Basis(Vector3.RIGHT,_spin) * face


func set_damage(zones: PackedFloat32Array, wrecked: bool) -> void:
	_wrecked = wrecked
	for part in [_body, _glass]:
		part.set_instance_shader_parameter("forward_flanks",Vector4(zones[0],zones[1],zones[2],zones[3]))
		part.set_instance_shader_parameter("tail",Vector2(zones[4],zones[5]))
	for i in _wheels.size():
		var corner := zones[i if i < 2 else i+2]
		var side := zones[2+i%2]
		_twist[i] = smoothstep(.48,1.,maxf(corner,side*.77))
		var mount := _mounts[i]
		mount.x -= signf(mount.x)*.085*_twist[i]
		mount.z -= signf(mount.z)*.16*_twist[i]
		mount.y -= _twist[i]*.038
		_wheels[i].position = mount
	advance(0., 0., 0., false, 0, false)
