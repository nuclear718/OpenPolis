extends RigidBody3D
## Four independent spring contacts on one dynamic chassis. Input comes from
## the simulation owner, so a recorded command stream can drive the same car.

signal impact(strength: float)
signal structure_hit(body: StaticBody3D, point: Vector3, closing: float)

const Coachwork = preload("res://game/vehicle/coachwork.gd")
const GRAVITY := 9.8
const HUBS := [
	Vector3(-0.82, 0, -1.31), Vector3(0.82, 0, -1.31),
	Vector3(-0.82, 0, 1.31), Vector3(0.82, 0, 1.31),
]

var _drive: Dictionary
var _steering: Dictionary
var _suspension: Dictionary
var _engine_scale := 1.0
var _grip_scale := 1.0
var _model := Coachwork.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _occupied := false
var _throttle := 0.0
var _input := 0.0
var _handbrake := false
var _turn := 0.0
var _slide := 0.0
var _slip := 0.0
var _previous_velocity := Vector3.ZERO
var _prior := Vector3.ZERO
var _velocity_frame := -1
var _cooldown := 0.0
var _chassis: CollisionShape3D


func setup(config: Dictionary) -> void:
	mass = config.mass_kg
	_drive = config.drive
	_steering = config.steering
	_suspension = config.suspension
	collision_layer = 2
	collision_mask = 1 | 8
	continuous_cd = true
	can_sleep = false
	max_contacts_reported = 6
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 0.55
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.14, 0)
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.35
	physics_material_override.bounce = 0.14
	_chassis = _box(Vector3(1.89, 0.54, 4.15), Vector3(0, -0.035, 0))
	_box(Vector3(1.49, 0.54, 1.92), Vector3(0, 0.5, 0.27))
	_ray.collision_mask = 1
	add_child(_model)
	_model.build(config, HUBS)


func reflective_surfaces() -> Array[ShaderMaterial]:
	return _model.reflective_surfaces


## Garage parts stay fitted during recovery. Never mutate the shared vehicle spec.
func set_upgrade(item_id: String, enabled: bool) -> void:
	match item_id:
		"turbo":
			_engine_scale = 1.25 if enabled else 1.0
		"grip":
			_grip_scale = 1.2 if enabled else 1.0
		"lagoon":
			_model.set_paint_override(Color("118c88") if enabled else Color.TRANSPARENT)


func _box(size: Vector3, offset: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = offset
	add_child(collider)
	return collider


## A breakable pane must be released before the solver stops the car.
func approaching(body: StaticBody3D, layer: int, dt: float) -> bool:
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = _chassis.shape
	probe.transform = _chassis.global_transform.translated(linear_velocity * dt)
	probe.collision_mask = layer
	probe.margin = .04
	for hit in get_world_3d().direct_space_state.intersect_shape(probe):
		if hit.collider == body:
			return true
	return false


func set_command(command: Dictionary) -> void:
	_occupied = command.get("occupied", false)
	_throttle = clampf(command.get("throttle", 0.0), -1, 1) if _occupied else 0.0
	_input = clampf(command.get("steer", 0.0), -1, 1) if _occupied else 0.0
	_handbrake = _occupied and command.get("handbrake", false)


func driver_seat() -> Node3D:
	return _model.driver_seat


func passenger_seat() -> Node3D:
	return _model.passenger_seat


func reset_to(ground: Vector3, heading: float) -> void:
	var offset := Vector3.UP * float(_suspension.ride_height)
	global_transform = Transform3D(Basis(Vector3.UP, heading), ground + offset)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_previous_velocity = Vector3.ZERO
	_prior = Vector3.ZERO
	_velocity_frame = -1
	_turn = 0.0
	_slide = 0.0
	_slip = 0.0
	_model.stop_tracks()
	reset_physics_interpolation()


func speed_kph() -> float:
	return Vector2(linear_velocity.x, linear_velocity.z).length() * 3.6


func is_overturned() -> bool:
	return global_basis.y.y < 0.35


func slip_amount() -> float:
	return _slip


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _suspension.is_empty():
		return
	var dt := state.step
	var frame := state.transform
	var up := frame.basis.y
	var forward := -frame.basis.z
	var velocity := state.linear_velocity
	var spin := state.angular_velocity
	var speed := velocity.dot(forward)
	var brake := speed * _throttle < -0.7
	_model.braking(brake or _handbrake, speed < -0.5 and _throttle < 0)
	_report_collision(state)
	_turn = move_toward(_turn, _input, dt * _steering.response)
	_slide = move_toward(_slide, 1.0 if _handbrake else 0.0,
		dt * (9.0 if _handbrake else _steering.slide_recovery))
	var lock := deg_to_rad(_steering.lock_degrees)
	var steer: float = -_turn * lock / (1.0 + absf(speed) / _steering.speed_falloff)
	var drive := _acceleration(speed, brake, dt)
	var space := state.get_space_state()
	var slip := 0.0
	var travel: float = _suspension.travel
	var height: float = _suspension.ride_height
	var quarter := mass * 0.25
	var contacts := 0
	for i in HUBS.size():
		var front := i < 2
		var angle := steer if front else 0.0
		var hub: Vector3 = frame * HUBS[i]
		_ray.from = hub + up * travel
		_ray.to = hub - up * (height + travel)
		var hit := space.intersect_ray(_ray)
		var extension := height + travel
		if not hit.is_empty() and up.dot(hit.normal) > 0.5:
			contacts += 1
			var normal: Vector3 = hit.normal
			var point: Vector3 = hit.position
			var offset := point - frame.origin
			extension = (hub - point).dot(up)
			var local_velocity := velocity + spin.cross(offset - frame.basis * center_of_mass)
			# Preload supports a quarter of the static weight at the configured height.
			var spring: float = (height - extension) * _suspension.spring_rate
			var damper: float = -local_velocity.dot(normal) * _suspension.damping
			var load_n := clampf(quarter * GRAVITY + spring + damper, 0, quarter * 75.0)
			var tire := forward.rotated(up, angle).slide(normal).normalized()
			var side := tire.cross(normal)
			var lateral := local_velocity.dot(side)
			var grip: float = _steering.grip * _grip_scale
			if front:
				grip *= lerpf(1.0, 0.78, _slide)
			else:
				grip = lerpf(grip, _steering.slide_grip, _slide)
				slip = maxf(slip, absf(lateral))
			var lateral_accel := clampf(-lateral * _steering.corner_response, -grip, grip)
			var traction := minf(load_n / (quarter * GRAVITY), 1.0)
			var force := normal * load_n
			force += (side * lateral_accel + tire * drive) * quarter * traction
			state.apply_impulse(force * dt, offset)
			if not front:
				_model.track(i - 2, point, absf(lateral) > 2.4 or (_handbrake and absf(speed) > 4))
		elif not front:
			_model.break_track(i - 2)
		_model.wheel(i, extension, angle, 0.0 if _handbrake and not front else speed * dt)
	# Bleed off excess yaw as the rear tires regain grip. The assist is
	# absent in flight, during impacts, and while the handbrake is locked.
	if contacts >= 3 and not _handbrake and _cooldown <= 0:
		var assist: float = _slip * (1.0 - absf(_turn)) * _steering.yaw_assist
		state.angular_velocity -= up * spin.dot(up) * minf(1.0, assist * dt)
	_slip = move_toward(_slip, smoothstep(1.0, 6.0, slip), dt * 5.0)


func _acceleration(speed: float, brake: bool, dt: float) -> float:
	# Clamp friction at zero speed so parking does not alternate direction.
	var stop := -speed / dt
	if _handbrake or not _occupied or brake or is_zero_approx(_throttle):
		var resistance: float = _drive.coast_deceleration
		if brake or not _occupied:
			resistance = _drive.braking
		elif _handbrake:
			resistance = _drive.handbrake_deceleration
		return clampf(stop, -resistance, resistance)
	var limit: float = _drive.top_speed_kph if _throttle > 0 else _drive.reverse_speed_kph
	var ratio := speed * 3.6 / limit
	return _throttle * _drive.acceleration * _engine_scale * (1.0 - ratio * ratio)


func _report_collision(state: PhysicsDirectBodyState3D) -> void:
	_cooldown -= state.step
	var delta_v := (_previous_velocity - state.linear_velocity).length()
	for i in state.get_contact_count():
		var obstacle := state.get_contact_collider_object(i) as StaticBody3D
		var normal := state.get_contact_local_normal(i)
		if obstacle and absf(normal.y) < .5:
			var closing := -_previous_velocity.dot(normal)
			if closing > 1.5:
				structure_hit.emit(obstacle, state.get_contact_local_position(i), closing)
	_prior = _previous_velocity
	_velocity_frame = Engine.get_physics_frames()
	_previous_velocity = state.linear_velocity
	if state.get_contact_count() > 0 and delta_v > 2.5 and _cooldown <= 0:
		impact.emit(delta_v)
		_cooldown = 0.32


func approach_velocity() -> Vector3:
	# Traffic may query us on either side of this tick's Jolt callback.
	return _prior if _velocity_frame == Engine.get_physics_frames() else _previous_velocity
