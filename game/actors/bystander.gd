extends CharacterBody3D
## Anonymous pedestrian. The car remains a Jolt rigid body with no pedestrian
## mass in its contact solver. Query its actual chassis and roof shapes instead.

const Footpaths := preload("res://game/world/footpaths.gd")
const Rig := preload("res://game/actors/resident.gd")
const FALL_TIME := .48
const RISE_TIME := 1.35
enum State { WALK, RUN, FALL, DOWN, RISE, LIMP, DEAD }

var state := State.WALK
var health := 100.
var rig := Rig.new()
var start: int
var goal: int
var speed := 0.
var _paths: Footpaths
var _settings: Dictionary
var _random := RandomNumberGenerator.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _lane := 0.
var _stride := 1.
var _time := 0.
var _pose := 0.
var _side := 1.
var _initial_yaw := 0.
var _final_yaw := 0.
var _passing := 0.
var _contact := false
var _struck := false
var _animation_delta := 0.


func setup(paths: Footpaths, config: Dictionary, index: int) -> void:
	name = "Walker%02d" % index
	_settings = config
	_paths = paths
	_random.seed = int(config.seed) * 137 + index * 101
	_stride = _random.randf_range(.84, 1.17)
	_lane = _random.randf_range(.29, .45)
	collision_layer = 4
	collision_mask = 1 | 8
	floor_snap_length = .29
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .3
	capsule.height = 1.76
	shape.position.y = .89
	shape.shape = capsule
	add_child(shape)
	_query.shape = capsule
	_query.collision_mask = 2
	add_child(rig)
	var dye := Color.html(config.colors[index % config.colors.size()])
	rig.build((index*3 + 2) % 5, dye, index)
	rig.scale *= _random.randf_range(.964, 1.032)
	rig.animate(0., "idle", _random.randf_range(.1, 3.))


func place(a: int, b: int, at: Vector3) -> void:
	start = a
	goal = b
	position = at
	velocity = Vector3.ZERO
	var forward := _paths.points[goal] - position
	rotation.y = atan2(-forward.x, -forward.z)
	_contact = false
	_struck = false
	_passing = _lane
	_pace()
	reset_physics_interpolation()


func _pace() -> void:
	if health < 100.:
		state = State.LIMP
		speed = float(_settings.walk_speed) * .55 * _stride
	else:
		state = State.RUN if _random.randf() < _settings.run_chance else State.WALK
		speed = float(_settings.run_speed if state == State.RUN else _settings.walk_speed) * _stride


func _turn() -> void:
	var choices := _paths.links[goal].duplicate()
	choices.erase(start)
	start = goal
	goal = choices[_random.randi_range(0, choices.size()-1)]
	_pace()


func _travel(dt: float, obstacles: Array) -> void:
	var target := _paths.points[goal]
	if (target - position).slide(Vector3.UP).length_squared() < .28:
		_turn()
		target = _paths.points[goal]
	var route := (target - _paths.points[start]).normalized()
	var right := route.cross(Vector3.UP)
	var ahead := (target - position).dot(route)
	# Pick a point a few steps ahead on our side of the pavement. Resume the
	# same route after a knockdown without cutting diagonally across a block.
	var offset := _lane
	for other: Node3D in obstacles:
		if other == self or not other.visible:
			continue
		var gap := other.position - position
		if gap.length_squared() < 6.25 and gap.dot(route) > -.25:
			var across := (other.position-target).dot(right)
			if absf(across-offset) < .64:
				offset = -.72 if across > .0 else .72
	_passing = move_toward(_passing, offset, dt*3.)
	var waypoint := target - route * maxf(0., ahead - 1.35) + right*_passing*smoothstep(.45, 1.85, ahead)
	var direction := (waypoint - position).slide(Vector3.UP).normalized()
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.-exp(-dt*9.))
	var motion := direction * speed
	velocity.x = motion.x
	velocity.z = motion.z


func _overlap(at: Vector3, motion: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	_query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP*.89)
	_query.motion = Vector3.ZERO
	if not space.intersect_shape(_query, 1).is_empty():
		return true
	# A grazing contact can start and finish between two ticks.
	if motion.length_squared() < .04:
		return false
	_query.transform.origin -= motion
	_query.motion = motion
	return space.cast_motion(_query)[0] < 1.


func _hit(strength: float, direction: Vector3, relative: Vector3) -> void:
	var severity := inverse_lerp(_settings.injury_speed, _settings.fatal_speed, strength)
	health = maxf(0., health - lerpf(12., 100., clampf(severity, 0., 1.)))
	state = State.FALL
	# A second distinct contact can interrupt recovery. Never restart a
	# prone person's fall from standing height.
	_time = FALL_TIME * _pose
	if _pose <= 0.:
		_side = -1. if _random.randi() % 2 else 1.
		_initial_yaw = rotation.y
	# Deflect around the nearer corner as the bumper rolls past. A glancing
	# contact needs less lateral travel than a contact near the centre.
	var right := direction.cross(Vector3.UP)
	var offset := relative.dot(right)
	var outward := right if offset >= 0. else -right
	var side_speed := lerpf(6.1, 2.2, smoothstep(.08, 1.35, absf(offset)))
	velocity = direction * minf(strength, 13.) + outward * minf(side_speed, strength*1.2)
	velocity.y = minf(strength*.17, 2.45)
	if _pose <= 0.:
		var fall := direction + outward*.52
		_final_yaw = atan2(fall.x, fall.z) + _random.randf_range(-.26, .26)


func _fallen(dt: float, touching: bool) -> void:
	_time += dt
	match state:
		State.FALL:
			_pose = minf(1., _time / FALL_TIME)
			rotation.y = lerp_angle(_initial_yaw, _final_yaw, smoothstep(0., .84, _pose))
			velocity = velocity.move_toward(Vector3.UP*velocity.y, 16.*dt)
			if _pose >= 1. and is_on_floor() and velocity.slide(Vector3.UP).length() < .05:
				velocity = Vector3.ZERO
				_time = 0.
				state = State.DEAD if health <= 0. else State.DOWN
		State.DOWN:
			if not touching and _time > 1.0 + (100.-health)*.025:
				state = State.RISE
				_time = 0.
		State.RISE:
			_pose = maxf(0., 1. - _time / RISE_TIME)
			if _pose <= 0.:
				_pace()
	rig.fall_pose(_pose, _side, health <= 0., dt)
	if state == State.DEAD:
		# The standing capsule must not block doors or character camera rays.
		collision_layer = 0


func advance(dt: float, car: RigidBody3D, car_step: Vector3, obstacles: Array, distance: float) -> float:
	if state == State.DEAD:
		return 0.
	var touched := false
	var strike := 0.
	if position.distance_squared_to(car.position) < 25.:
		touched = _overlap(position, velocity*dt - car_step)
		if touched and not _struck and state != State.FALL:
			var motion := car.linear_velocity.slide(Vector3.UP)
			var closing := (motion - velocity).dot(motion.normalized())
			if motion.length() >= _settings.injury_speed and closing >= _settings.injury_speed:
				strike = closing
				_struck = true
				_hit(strike, motion.normalized(), position - car.position)
			elif not _contact and state in [State.WALK, State.RUN, State.LIMP]:
				# Give way to a parked car without taking damage from walking into it.
				var back := start
				start = goal
				goal = back
	_contact = touched
	if not touched:
		_struck = false
	if state in [State.FALL, State.DOWN, State.RISE]:
		_fallen(dt, touched)
		if state == State.DEAD:
			return strike
	else:
		_travel(dt, obstacles)
		_animation_delta += dt
		if distance < 30. or _animation_delta >= (.05 if distance < 60. else .10):
			rig.animate(speed, "injured" if state == State.LIMP else "travel", _animation_delta)
			_animation_delta = 0.
	velocity.y = -.5 if is_on_floor() and velocity.y <= 0. else velocity.y - 16.*dt
	move_and_slide()
	return strike
