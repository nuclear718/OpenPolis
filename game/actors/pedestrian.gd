extends CharacterBody3D
## Articulated resident. Root is at the soles, local forward is -Z.

const LOOKS := ["yun", "bo", "sora", "tai"]

var profile: Dictionary
var home: Vector3
var mode := "idle"
var timer := 0.0
var cooldown := 0.0
var escape := Vector3.ZERO
var _body := preload("res://game/actors/resident.gd").new()
var _shape := CollisionShape3D.new()

static func look_for(data: Dictionary) -> int:
	# Reordering NPC records must never swap the casts of two quests.
	var index := LOOKS.find(data.get("appearance", data.id))
	return 1 + (index if index >= 0 else hash(data.id) % LOOKS.size())

func setup(data: Dictionary, origin: Vector3, style: int) -> void:
	profile = data
	name = profile.id
	position = origin
	home = origin
	collision_layer = 4
	# NPCs dodge cars. They must never pin or launch the rigid body.
	collision_mask = (3 if style == 0 else 1) | 8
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

func board(seat: Node3D, driver := false) -> void:
	# Only the display rig moves into the vehicle. Its capsule stays outside the
	# rigid body and is disabled until there is a safe place to disembark.
	if _body.get_parent() != seat:
		_body.reparent(seat, false)
	_body.show()
	hide()
	_shape.set_deferred("disabled", true)
	velocity = Vector3.ZERO
	_body.attention = 0.0
	mode = "seated_driver" if driver else "seated_passenger"
	seated_pose(0.)

func seated_pose(delta: float) -> void:
	_body.animate(0.0, mode, delta)

func disembark(at: Vector3) -> void:
	_body.reparent(self, false)
	global_position = at
	home = at
	_shape.set_deferred("disabled", false)
	mode = "idle"
	_body.animate(0., mode, 0.)
	show()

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
	# Ease into eye contact only once the resident has turned to face the player.
	var facing := -basis.z.dot((focus - position).normalized())
	var greet := mode in ["idle", "follow"] and motion.is_zero_approx() and facing > .82
	var attention := 1.0 - smoothstep(4.0, 9.0, distance) if greet else 0.0
	_body.attention = move_toward(_body.attention, attention, 2.5 * delta)
	step(motion, delta)

func eye_line() -> Vector3:
	# Keep idle head motion inside the shot, independent of the camera.
	return global_position + Vector3.UP * (1.585 * _body.scale.y)

func set_close_view(close: bool) -> void:
	_body.visible = not close
