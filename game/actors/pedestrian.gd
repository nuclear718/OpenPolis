extends CharacterBody3D
## Small articulated model. Root is at the soles, local forward is -Z.

var profile: Dictionary
var home: Vector3
var mode := "idle"
var timer := 0.0
var cooldown := 0.0
var escape := Vector3.ZERO
var _body := preload("res://game/actors/resident.gd").new()
var _shape := CollisionShape3D.new()

func setup(data: Dictionary, origin: Vector3, style: int) -> void:
	profile = data
	name = profile.id
	position = origin
	home = origin
	collision_layer = 4
	# NPCs dodge cars. They must never pin or launch the rigid body.
	collision_mask = 3 if style == 0 else 1
	floor_snap_length = 0.28
	wall_min_slide_angle = 0.05
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.78
	_shape.shape = capsule
	_shape.position.y = 0.9
	add_child(_shape)
	add_child(_body)
	_body.build(style, Color.html(data.color))

func board(seated: bool, at := Vector3.ZERO) -> void:
	visible = not seated
	_shape.set_deferred("disabled", seated)
	velocity = Vector3.ZERO
	mode = "seated" if seated else "idle"
	if not seated:
		global_position = at
		home = at

func step(direction: Vector3, delta: float) -> void:
	if not visible:
		return
	var speed := direction.length()
	var factor := 1.0 - exp(-14.0 * delta)
	velocity.x = lerpf(velocity.x, direction.x, factor)
	velocity.z = lerpf(velocity.z, direction.z, factor)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 19.0 * delta
	move_and_slide()
	if speed > .1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), factor)
	_body.animate(Vector2(velocity.x, velocity.z).length(), mode, delta)

func react(action: String, source: Vector3) -> void:
	cooldown = 10.0
	mode = action
	timer = 3.0
	escape = (position - source).slide(Vector3.UP).normalized()
	if escape.is_zero_approx():
		escape = Vector3.RIGHT

func behave(focus: Vector3, delta: float) -> void:
	if not visible:
		return
	timer -= delta
	cooldown -= delta
	var motion := Vector3.ZERO
	var distance := position.distance_to(focus)
	if mode == "follow":
		if distance > 1.8:
			motion = (focus - position).slide(Vector3.UP).normalized() * minf(8.3, distance * 2.4)
	elif timer > 0 and mode == "flee":
		motion = escape * 5.7
	elif timer <= 0:
		mode = "idle"
		if position.distance_to(home) > .65:
			motion = (home - position).slide(Vector3.UP).normalized() * 2.6
	if motion.is_zero_approx() and distance < 13.0:
		rotation.y = lerp_angle(rotation.y, atan2(position.x-focus.x, position.z-focus.z), 5.0*delta)
	step(motion, delta)

func set_close_view(close: bool) -> void:
	_body.visible = not close
