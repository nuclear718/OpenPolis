extends Camera3D
## All measurements use the garage threshold as the origin. The first three
## views follow the vehicle's actual heading, even when reversing into the bay.

const Store := preload("res://game/world/store.gd")
const Car := preload("res://game/vehicle/car.gd")
enum Shot { FRONT, REAR, WHEEL, BAY, LEFT, RIGHT, OWNER }
const COUNT := Shot.OWNER + 1
const PANEL_WIDTH := 444.
const MARGIN := 32.

var shot := Shot.BAY
var _orbit := Vector2.ZERO
var _orbit_goal := Vector2.ZERO
var _zoom := 1.
var _zoom_goal := 1.
var _shift := 0.
var _optics := CameraAttributesPractical.new()
var _fill := OmniLight3D.new()
var _car_side := 1.
var _focus := Vector3.ZERO


func _ready() -> void:
	near = .045
	far = 1400.
	_fill.light_color = Color("ffefda")
	_fill.omni_range = 2.8
	_fill.light_energy = .37
	_fill.light_specular = .45
	_fill.light_volumetric_fog_energy = 0.
	_fill.position = Vector3(-.6, .29, -.32)
	_fill.hide()
	add_child(_fill)
	_optics.dof_blur_far_enabled = true
	_optics.dof_blur_amount = .09


func select(index: int, parked: bool, local_x: float) -> void:
	shot = clampi(index, Shot.FRONT if parked else Shot.BAY, Shot.OWNER)
	_orbit = Vector2.ZERO
	_orbit_goal = _orbit
	_zoom = 1.
	_zoom_goal = _zoom
	_car_side = -1. if local_x > .3 else 1.


func adjust(delta: Vector2, steps: float) -> void:
	_orbit_goal.x -= delta.x * .005
	if shot > Shot.REAR:
		var sweep := .32 if shot == Shot.OWNER else .65
		_orbit_goal.x = clampf(_orbit_goal.x, -sweep, sweep)
	_orbit_goal.y = clampf(_orbit_goal.y + delta.y * .004, -.45, .7)
	_zoom_goal = clampf(_zoom_goal * pow(.89, steps), .48, 1.24)


func release(chase: Camera3D) -> void:
	_fill.hide()
	if current:
		chase.make_current()


func frame(store: Store, car: Car, face: Vector3, panel: bool, quality: bool, dt: float) -> void:
	var glide := 1. - exp(-19.*dt)
	_orbit = _orbit.lerp(_orbit_goal, glide)
	_zoom = lerpf(_zoom, _zoom_goal, glide)
	var aim := Vector3.ZERO
	var offset := Vector3.ZERO
	var lens := 47.
	var subject := store.to_local(car.global_position)
	var forward := -(store.global_basis.inverse() * car.global_basis.z).slide(Vector3.UP).normalized()
	var right := forward.cross(Vector3.UP)
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
		right = Vector3.RIGHT
	match shot:
		Shot.FRONT, Shot.REAR:
			var sign_z := 1. if shot == Shot.FRONT else -1.
			aim = subject + Vector3.UP * .28
			offset = sign_z * forward * 4.65 + right * _car_side * sign_z * 3.30
			offset.y = 1.04 if shot == Shot.FRONT else .69
		Shot.WHEEL:
			var hub: Vector3 = Car.HUBS[0]
			aim = subject - forward * hub.z + right * _car_side * (absf(hub.x)+.12) - Vector3.UP * .24
			offset = right * _car_side * 1.45 + forward * .80 + Vector3.UP * .20
			lens = 37.
		Shot.BAY:
			aim = Vector3(0., .45, -4.91)
			offset = Vector3(.74, 2.38, 4.67)
			lens = 75.
		Shot.LEFT, Shot.RIGHT:
			var side := -1. if shot == Shot.LEFT else 1.
			aim = Vector3(side * 6.15, 1.48, -5.25)
			offset = Vector3(-side * 3.6, .39, 3.76)
			lens = 51.
		Shot.OWNER:
			if not current or not _fill.visible:
				_focus = face
			_focus = _focus.lerp(face, 1. - exp(-2.5*dt))
			aim = _focus - Vector3.UP * .31
			offset = Vector3(.63, .36, 1.84)
			lens = 37.

	# Constrain the orbit to the room. Shorten its arm before the lift post,
	# glass or a cabinet can come between the lens and the point of interest.
	var angle := clampf(asin(offset.normalized().y) + _orbit.y, -.22, 1.06)
	var radial := offset.slide(Vector3.UP).normalized().rotated(Vector3.UP, _orbit.x)
	var eye := aim + (radial * cos(angle) + Vector3.UP * sin(angle)) * offset.length()
	if shot <= Shot.REAR:
		# Ease through the open doorway near the threshold. Avoid a side-to-side
		# jump when the orbit approaches a wall head on.
		var door := smoothstep(-4.1, -3.5, aim.z) * smoothstep(-2., -.48, eye.z)
		eye.x = lerpf(eye.x, clampf(eye.x, -1.64, 1.64), door)
		eye.z = clampf(eye.z, -8.82, lerpf(-.5, 4.9, door))
		var span := lerpf(2.49, 4.68, smoothstep(1.2, 3.52, absf(eye.z+4.85)))
		eye.x = clampf(eye.x, -span, span)
		var rise := 1. - smoothstep(2.67, 3.94, eye.distance_to(aim))
		eye.y = lerpf(eye.y, 2.96, rise)
	eye = eye.clamp(Vector3(-5.32,.23,-9.52), Vector3(5.32,3.19,4.9 if shot <= Shot.REAR else -.21))
	var target := store.to_global(aim)
	var at := store.to_global(eye)
	if shot != Shot.OWNER:
		var query := PhysicsRayQueryParameters3D.create(target, at, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			at = hit.position + at.direction_to(target)*.19
	var distance := at.distance_to(target)
	if shot <= Shot.REAR:
		lens = clampf(rad_to_deg(2. * atan(2.95 / maxf(distance, 1.))), 43., 83.)
	if not current:
		_shift = float(panel)
		make_current()
	_shift = lerpf(_shift, float(panel), 1. - exp(-15.*dt))
	global_position = at
	look_at(target)
	fov = clampf(lens * _zoom, 14., 87.)
	# Compose for the unobscured section of the window. F2 recentres each shot.
	var height := get_viewport().get_visible_rect().size.y
	var shift := (PANEL_WIDTH + MARGIN) / height
	if shot == Shot.BAY:
		shift *= .83
	rotate_object_local(Vector3.UP, -atan(tan(deg_to_rad(fov*.5)) * shift * _shift))
	_fill.visible = shot == Shot.OWNER
	if quality and shot in [Shot.OWNER, Shot.WHEEL]:
		_optics.dof_blur_far_distance = distance + (.2 if shot == Shot.OWNER else .55)
		_optics.dof_blur_far_transition = 3.35
		attributes = _optics
	else:
		attributes = null
