extends Node3D
## Kai stays behind the counter. The supporting bones use the same -Z forward
## and hip-relative dimensions as the district residents, without a physics body.

const Uniform := preload("res://game/actors/garage_uniform.gd")
const Face := preload("res://game/actors/garage_portrait.gd")
const HEIGHT := .922
const UPPER := .301
const PALM := .33

var _outfit := Uniform.new()
var _portrait := Face.new()
var _hip := Node3D.new()
var _chest := Node3D.new()
var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _clock := 0.
var _speech := 0.
var _attention := 0.


func setup() -> void:
	name = "Kai"
	position = Vector3(-1.25, .015, -10.85)
	rotation.y = PI
	scale = Vector3(1.11, 1.046, 1.07)
	add_child(_hip)
	_hip.add_child(_chest)
	_chest.add_child(_head)
	_head.position = Vector3(0, .553, -.014)
	_head.scale = Vector3(.99, 1.02, 1.0)
	_outfit.waistband(_hip)
	_outfit.torso(_chest)
	_portrait.fit(_head, _outfit.skin)
	for s: float in [-1., 1.]:
		var thigh := _joint(_hip, Vector3(s*.091, 0., 0.))
		var shin := _joint(thigh, Vector3.DOWN*.425)
		var foot := _joint(shin, Vector3.DOWN*.405)
		_outfit.leg(thigh, shin, foot, s)
		thigh.rotation = Vector3(.079, -.09*s, .052*s)
		shin.rotation.x = -.114
		foot.rotation = Vector3(.035, -.08*s, -.052*s)
		var shoulder := _joint(_chest, Vector3(.192*s, .421, .002))
		var elbow := _joint(shoulder, Vector3.DOWN*UPPER)
		_outfit.arm(shoulder, elbow, s)
		_arms.append(shoulder)
		_elbows.append(elbow)
	_hip.position.y = HEIGHT
	advance(0., to_global(Vector3(0., 1.55, -6.)), false, 0)


func _joint(parent: Node3D, offset: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = offset
	return joint


func face_position() -> Vector3:
	return _head.to_global(Vector3(0., .117, -.085))


func advance(dt: float, target: Vector3, speaking: bool, stage: int) -> void:
	visible = stage < 5
	if not visible or target.distance_squared_to(global_position) > 22.*22.:
		return
	_clock += dt
	var direction := to_local(target) - to_local(face_position())
	var greet := (1. - smoothstep(4., 8., direction.length())) * smoothstep(.0, 1., -direction.z)
	_attention = move_toward(_attention, 1. if speaking else greet, dt*2.9)
	_speech = move_toward(_speech, 1. if speaking else 0., dt*4.8)
	var breath := sin(_clock*1.64)
	var rest := 1. - _attention
	var yaw := clampf(atan2(-direction.x, -direction.z), -1.08, 1.08)
	var pitch := clampf(atan2(direction.y, Vector2(direction.x, direction.z).length()), -.39, .26)
	var turn := lerpf(.21*sin(_clock*.68), yaw, _attention)
	_hip.position.x = .011*sin(_clock*.91)
	_chest.rotation = Vector3(-.114 - rest*.082 + .007*breath,
		.22*turn, .017*sin(_clock*1.13))
	var emphasis := .5 + .5*sin(_clock*4.3 + sin(_clock*1.32))
	var nod := _speech * (.062*emphasis + .018*sin(_clock*8.))
	var tilt := lerpf(-.405 + .07*breath, pitch, _attention) - _chest.rotation.x - nod
	_head.rotation = _head.rotation.lerp(Vector3(tilt, .68*turn, .031*breath - .028*_speech),
		1. - exp(-10.*dt))
	var eye := (_head.to_local(target) - Vector3(0., .117, -.085)).normalized()
	var look := Vector2(eye.x, eye.y)*.014
	_portrait.express(_clock, look.limit_length(.0036)*_attention, _speech, _attention, stage)
	# One hand works near the edge of the counter. The other turns palm-up
	# towards the customer, with a pause between conversational beats.
	var sweep := sin(_clock*2.14)
	var gesture := _speech * smoothstep(.12, .81, .5 + .5*sin(_clock*2.31))
	# Compensate for the shoulder moving forward when he turns, so the
	# fingertips of his resting hands stay in contact with the worktop.
	var level := 1.046 + .004*rest
	_reach(0, Vector3(-.196 + .092*rest*sweep, level - .007*turn, -.496), .07)
	_reach(1, Vector3(.177 - .051*rest*sweep + gesture*.055,
		level + .002 + .007*turn + gesture*(.2 + .084*emphasis),
		-.492 + .019*rest*sweep + gesture*.092), gesture)
	for panel in _outfit.m.panels:
		panel.sync_pose()


func _reach(index: int, palm: Vector3, roll: float) -> void:
	var arm := _arms[index]
	var side := -1. if index == 0 else 1.
	var delta := _chest.transform.affine_inverse() * (palm - _hip.position) - arm.position
	var distance := clampf(delta.length(), .14, UPPER+PALM-.001)
	var direction := delta.normalized()
	var outward := Vector3(.65*side, -1., .12).slide(direction).normalized()
	var reach := (UPPER*UPPER + distance*distance - PALM*PALM) / (2.*distance)
	var bend := direction * reach + outward * sqrt(maxf(0., UPPER*UPPER-reach*reach))
	arm.quaternion = Quaternion(Vector3.DOWN, bend.normalized())
	var up := (bend-delta).normalized()
	var right := Vector3.RIGHT.slide(up).normalized().rotated(up, side*(1.1 - 1.92*roll))
	_elbows[index].basis = arm.basis.transposed() * Basis(right, up, right.cross(up))
