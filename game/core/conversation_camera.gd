extends Camera3D
## A separate lens keeps the player's orbit, zoom and driving view intact.

const Person := preload("res://game/actors/pedestrian.gd")
var _bounce := OmniLight3D.new()
var _optics := CameraAttributesPractical.new()


func _ready() -> void:
	near = .045
	far = 1400.
	fov = 27.
	_optics.dof_blur_far_transition = 6.0
	_optics.dof_blur_amount = .088
	# A soft, short-range sky bounce keeps the sockets readable under awnings.
	_bounce.visible = false
	_bounce.position = Vector3(-.42, .31, -.19)
	_bounce.omni_range = 2.4
	_bounce.light_color = Color("fff6ec")
	_bounce.light_energy = .59
	_bounce.light_specular = .34
	_bounce.light_volumetric_fog_energy = 0.
	add_child(_bounce)


func frame(person: Person, quality: bool, chase: Camera3D) -> void:
	if not person or not person.visible:
		_bounce.hide()
		if current:
			chase.make_current()
		return

	# Aim from just off the speaker's eye line. Test both shoulders before
	# switching cameras so a wall or a parked car cannot fill the frame.
	var origin := person.eye_line()
	var aim := origin + Vector3.DOWN * .108
	for side in [1., -1.]:
		var eye := origin + person.global_basis * Vector3(side*.354, .015, -1.23)
		var query := PhysicsRayQueryParameters3D.create(aim, eye, 7, [person.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		global_position = eye
		look_at(aim)
		if quality and not attributes:
			_optics.dof_blur_far_enabled = true
			_optics.dof_blur_far_distance = 1.56
			attributes = _optics
		elif not quality and attributes:
			attributes = null
		_bounce.show()
		if not current:
			make_current()
		return
	_bounce.hide()
	if current:
		chase.make_current()
