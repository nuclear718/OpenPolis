extends RigidBody3D
## The traffic body stays on the street plane. Guidance uses bounded velocities,
## never a transform warp. During a crash, Jolt carries the car away from its lane.

signal struck(body: RigidBody3D, point: Vector3, normal: Vector3, speed: float, player_hit: bool)

const Route := preload("res://game/traffic/routes.gd")
const Damage := preload("res://game/traffic/damage.gd")
const NONE := Vector2i(-1, -1)

var spec: Dictionary
var damage := Damage.new()
var route: Route
var cursor := 0.
var lane: Dictionary
var cruise := 0.
var speed := 0.
var half_length := 0.
var half_width := 0.
var priority := NONE
var bus_stop := NONE
var dwell := 0.
var yielding := 0.
var offset := 0.
var stalled := 0.
var braking := false
var blocked := 0.
var blink := 0
var model: Node3D
var previous := Vector3.ZERO
var _prior := Vector3.ZERO
var _velocity_frame := -1
var _limits: Dictionary
var _target := Vector3.ZERO
var _yaw_rate := 0.
var _contacts := {}
var _dirty := false


func setup(kind: Dictionary, path: Route, start: float, pace: float, limits: Dictionary) -> void:
	spec = kind
	route = path
	cursor = start
	lane = route.sample(cursor)
	half_length = spec.length * .5
	half_width = spec.width * .5
	cruise = pace
	_limits = limits
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	mass = spec.mass_kg
	gravity_scale = 0.
	axis_lock_linear_y = true
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	can_sleep = false
	continuous_cd = true
	max_contacts_reported = 12
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0.
	angular_damp = 0.
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.UP * minf(.94, spec.height * .4)
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = .37
	physics_material_override.bounce = .07
	# Clear the asphalt but meet the bevel of the 14 cm raised pavement.
	_box(Vector3(spec.width, .84, spec.length), Vector3.UP * .50)
	var flat: bool = spec.kind in ["van", "bus"]
	var high: float = spec.height - 1.
	_box(Vector3(spec.width*.88, high, spec.length * (.91 if flat else .51)),
		Vector3(0., .92 + high/2., .15))
	position = lane.position
	rotation.y = atan2(-lane.forward.x, -lane.forward.z)
	speed = minf(cruise, sqrt(8. * maxf(0., lane.to_stop - half_length)))
	_target = lane.forward * speed
	previous = _target
	linear_velocity = _target


func _box(size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var child := CollisionShape3D.new()
	child.position = at
	child.shape = shape
	add_child(child)


func wrecked() -> bool:
	return damage.stage == Damage.Stage.WRECKED


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not wrecked():
		_impacts(state)
	var dt := state.step
	if stalled > 0. or wrecked():
		# Let both the contact impulse and the yaw from an off-centre hit play out.
		state.linear_velocity = state.linear_velocity.move_toward(Vector3.ZERO, 6. * dt)
		state.angular_velocity = state.angular_velocity.limit_length(3.7).move_toward(Vector3.ZERO, 3. * dt)
	else:
		state.linear_velocity = state.linear_velocity.move_toward(_target, 19. * dt)
		state.angular_velocity = Vector3.UP * move_toward(state.angular_velocity.y, _yaw_rate, 8. * dt)
	_prior = previous
	_velocity_frame = Engine.get_physics_frames()
	previous = state.linear_velocity


func _impacts(state: PhysicsDirectBodyState3D) -> void:
	# Collapse a manifold (including roof and sill) to one impact per vehicle.
	var hits := {}
	for i in state.get_contact_count():
		var other := state.get_contact_collider_object(i) as RigidBody3D
		if not other or not (other.collision_layer & 10):
			continue
		var id := other.get_instance_id()
		var hit: Dictionary = hits.get(id, {})
		if hit.is_empty():
			hit = {"other":other, "point":Vector3.ZERO, "normal":Vector3.ZERO, "count":0}
			hits[id] = hit
		hit.point += state.get_contact_local_position(i)
		hit.normal += state.get_contact_local_normal(i)
		hit.count += 1
	for id in _contacts.keys():
		_contacts[id] -= state.step
		if _contacts[id] <= 0.:
			_contacts.erase(id)
	for id in hits:
		var fresh := not _contacts.has(id)
		_contacts[id] = .22
		if not fresh:
			continue
		var hit: Dictionary = hits[id]
		var other: RigidBody3D = hit.other
		var point: Vector3 = hit.point / hit.count
		var normal: Vector3 = hit.normal.normalized()
		var relative: Vector3 = other.approach_velocity() - previous
		var closing := maxf(0., relative.dot(normal))
		var scrape := relative.slide(normal).length()
		var strength := (closing + minf(4., scrape * .18)) * clampf(
			2. * other.mass / (mass + other.mass), .5, 1.45)
		if damage.strike(state.transform.affine_inverse() * point, state.transform.basis.inverse() * normal,
				spec, strength, _limits):
			_dirty = true
			stalled = clampf(.35 + .085 * strength, .42, 3.)
			speed = 0.
			yielding = 0.
			struck.emit(self, point, normal, strength, other.collision_layer == 2)


func approach_velocity() -> Vector3:
	# The other driver's contact callback may run before or after ours.
	return _prior if _velocity_frame == Engine.get_physics_frames() else previous


func locate(dt: float) -> void:
	if _dirty and model:
		model.set_damage(damage.zones, wrecked())
		_dirty = false
	if wrecked():
		priority = NONE
		return
	stalled = maxf(0., stalled - dt)
	yielding = maxf(0., yielding - dt)
	# Progress is actual travel projected onto the route. Braking or being
	# pushed backwards cannot advance an invisible target down the block.
	var along: float = (position - lane.position).dot(lane.forward)
	cursor = fposmod(cursor + clampf(along, -1., 1.), route.length)
	lane = route.sample(cursor)
	if lane.intersection != priority:
		priority = NONE


func guide(dt: float, desired: float, pull_over: float, pulse: bool, near: bool) -> void:
	var disabled := wrecked() or stalled > 0.
	var old := speed
	if disabled:
		speed = 0.
	else:
		var braking_rate := 10. if desired < speed - 2. else 5.
		speed = move_toward(speed, desired, dt * (braking_rate if desired < speed else spec.acceleration))
	braking = disabled or speed < .18 or speed < old - .004
	offset = move_toward(offset, pull_over, dt * 1.25)
	var right: Vector3 = lane.forward.cross(Vector3.UP)
	var error: Vector3 = lane.position + right * offset - position
	var want: Vector3 = lane.forward * speed + right * clampf(error.dot(right)*3., -2., 2.)
	var facing: Vector3 = lane.forward
	if speed > .6:
		facing = (facing + right * clampf(error.dot(right)*.43, -.53, .53)).normalized()
	var angle := (-global_basis.z).signed_angle_to(facing, Vector3.UP)
	_yaw_rate = clampf(angle * 7. + tan(lane.steer) * speed/2.7, -1.6, 1.6)
	_target = want * clampf(1. - absf(angle) * .67, 0., 1.)
	blink = lane.turn if lane.to_stop < 23. else 0
	if disabled or damage.stage == Damage.Stage.CRIPPLED:
		blink = 2
	elif pull_over != 0.:
		blink = int(signf(pull_over))
	if model and near:
		model.advance(dt, linear_velocity.dot(-global_basis.z), lane.steer, braking, blink, pulse)
