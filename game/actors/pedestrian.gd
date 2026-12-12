extends CharacterBody3D
## Small articulated model. Root is at the soles, local forward is -Z.

var profile: Dictionary
var home: Vector3
var mode := "idle"
var timer := 0.0
var cooldown := 0.0
var escape := Vector3.ZERO
var _body := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _phase := 0.0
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
	var jacket := Color.html(data.color)
	var skin: Color = [Color("c07a4d"), Color("e4aa76"), Color("8f503d"), Color("f1bc90")][style % 4]
	var dark := Color("18263b")
	var cream := Color("fff2d8")
	var hair := Color("3b2428") if style % 2 else dark
	var pants := Color("244658") if style % 2 else Color("233252")
	_piece(_body, Vector3(0,1.07,0), Vector3(.48,.58,.31), jacket)
	_piece(_body, Vector3(0,.85,0), Vector3(.49,.075,.33), jacket.darkened(.3))
	_piece(_body, Vector3(0,1.35,0), Vector3(.28,.09,.26), cream)
	_piece(_body, Vector3(0,1.55,-.018), Vector3(.36,.365,.34), skin)
	_piece(_body, Vector3(0,1.732,0), Vector3(.40,.13,.385), hair)
	_piece(_body, Vector3(0,1.592,.13), Vector3(.39,.22,.10), hair)
	if style % 3 == 0:
		_piece(_body, Vector3(0,1.78,-.025), Vector3(.41,.11,.39), jacket)
		_piece(_body, Vector3(0,1.724,-.22), Vector3(.39,.042,.18), jacket.darkened(.23))
	elif style % 3 == 1:
		_piece(_body, Vector3(0,1.60,.24), Vector3(.21,.34,.20), hair)
		_piece(_body, Vector3(0,1.36,.27), Vector3(.15,.22,.15), hair)
	else:
		_piece(_body, Vector3(0,1.815,.02), Vector3(.34,.09,.34), hair)
		_piece(_body, Vector3(0,1.56,-.20), Vector3(.38,.105,.04), dark)
	# Messenger bag with contrast flap.
	_piece(_body, Vector3(0,1.14,.21), Vector3(.34,.36,.17), dark)
	_piece(_body, Vector3(0,1.21,.30), Vector3(.35,.13,.035), cream)
	_piece(_body, Vector3(0,1.155,.324), Vector3(.06,.09,.028), jacket)
	for side in [-1, 1]:
		_piece(_body, Vector3(.086*side,1.57,-.19), Vector3(.042,.06,.025), dark)
		_piece(_body, Vector3(.15*side,1.22,-.16), Vector3(.05,.31,.025), dark)
		var arm := _joint(Vector3(.31*side,1.29,0))
		_piece(arm, Vector3(0,-.135,0), Vector3(.15,.31,.23), jacket)
		_piece(arm, Vector3(0,-.31,0), Vector3(.16,.05,.225), cream)
		_piece(arm, Vector3(0,-.47,0), Vector3(.13,.27,.165), skin)
		_arms.append(arm)
		var leg := _joint(Vector3(.125*side,.81,0))
		_piece(leg, Vector3(0,-.34,0), Vector3(.21,.69,.24), pants)
		_piece(leg, Vector3(0,-.71,-.04), Vector3(.215,.12,.33), cream)
		_piece(leg, Vector3(0,-.78,-.04), Vector3(.225,.055,.35), dark)
		_legs.append(leg)
	_phase = style * 1.8

func _joint(at: Vector3) -> Node3D:
	var joint := Node3D.new()
	_body.add_child(joint)
	joint.position = at
	return joint

func _piece(parent: Node3D, at: Vector3, extent: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = extent
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	part.mesh = box
	part.position = at
	parent.add_child(part)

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
	_phase += delta * (2.0 + speed * 1.75)
	var stride := minf(1.0, speed / 6.0)
	var swing := sin(_phase) * stride * .8
	_body.position.y = absf(cos(_phase)) * (.014 + .085 * stride)
	_body.rotation.x = -.14 * stride
	for i in 2:
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, swing, factor)
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, -swing, factor)
		swing = -swing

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
	if mode == "report":
		_arms[1].rotation.x = 2.65

func set_close_view(close: bool) -> void:
	_body.visible = not close
