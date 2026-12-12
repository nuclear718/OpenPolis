extends Camera3D
## Independent camera heading keeps the horizon stable during a rollover.

var yaw := 0.0
var _zoom := 0.0
var _pitch := 0.0
var _look_time := 0.0
var _shake := 0.0
var _ground := 0.0
var _jolt_phase := 0.0

func _ready() -> void:
	current = true
	near = .08
	far = 1400.0
	fov = 62

func orbit(relative: Vector2) -> void:
	yaw -= relative.x * .005
	_pitch = clampf(_pitch + relative.y * .004, -.30, .77)
	_look_time = 1.4

func zoom(steps: float) -> void:
	_zoom = clampf(_zoom + .2 * steps, 0.0, 1.0)
	_look_time = 1.4

func bump(strength: float) -> void:
	_shake = minf(.26, strength * .012)

func snap(target: Vector3, heading: float) -> void:
	_ground = target.y
	yaw = heading
	_zoom = 0.0
	_pitch = 0.0
	_shake = 0.0
	_look_time = 0.0

func follow(target: Vector3, heading: float, speed: float, driving: bool, rear: bool, dt: float) -> void:
	_look_time -= dt
	# Hold a parked composition until the driver pulls away or zooms out.
	if speed > 3.0 or not driving:
		_zoom = 0.0
	if driving and _look_time < 0.0 and _zoom == 0.0:
		yaw = lerp_angle(yaw, heading, 1.0 - exp(-5.0 * dt))
		_pitch = lerpf(_pitch, 0.0, 1.0 - exp(-4.0 * dt))
	var rush := smoothstep(12.0, 135.0, speed)
	var lens := lerpf(57.0 + 13.0 * rush, 31.0, _zoom) if driving else 65.0
	fov = lerpf(fov, lens, 1.0 - exp(-6.0 * dt))
	var detail := clampf((57.0 - fov) / 26.0, 0.0, 1.0) if driving else 0.0
	_ground = lerpf(_ground, target.y, 1.0 - exp(-10.0 * dt))
	var aim := Vector3(target.x, _ground + (lerpf(1.15, .47, detail) if driving else 1.33), target.z)
	var back := Vector3.BACK.rotated(Vector3.UP, yaw + (PI if rear else 0.0))
	if not driving:
		aim += back.cross(Vector3.DOWN) * .56
	var arm := 6.85 + rush if driving else 4.1
	var angle := (lerpf(.142, .205, rush) if driving else .163) + _pitch
	var offset := (back * cos(angle) + Vector3.UP * sin(angle)) * arm
	# Keep the lens in front of buildings instead of clipping through the facade.
	var query := PhysicsRayQueryParameters3D.create(aim, aim + offset, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		offset = offset.normalized() * maxf(.24, aim.distance_to(hit.position) - .24)
	_jolt_phase += dt * 54.0
	var shake := Vector3(sin(_jolt_phase), cos(_jolt_phase * 1.5), 0.0) * _shake
	_shake = move_toward(_shake, 0.0, .65 * dt)
	global_position = aim + offset + shake
	look_at(aim - back * (1.75 * (1.0 - detail) if driving else .6))
