extends Node3D
## A soft contact patch keeps the tyres grounded on reflective asphalt.
## Allocate particles on impact only, with a short, bounded lifetime.

var _shade: StandardMaterial3D
var _plume: StandardMaterial3D


func _soft_material(shadow_patch: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0., .45, .78, 1.])
	gradient.colors = PackedColorArray([Color(1,1,1,.84),Color(1,1,1,.68),Color(1,1,1,.22),Color(1,1,1,0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1.,.5)
	texture.fill = GradientTexture2D.FILL_SQUARE if shadow_patch else GradientTexture2D.FILL_RADIAL
	mat.albedo_texture = texture
	if shadow_patch:
		mat.albedo_color = Color("071323c2")
	else:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.vertex_color_use_as_albedo = true
		mat.billboard_keep_scale = true
	return mat


func shadow(driver: Node3D, spec: Dictionary) -> void:
	if not _shade:
		_shade = _soft_material(true)
	var patch := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(spec.width*1.44, spec.length*1.19)
	plane.material = _shade
	patch.mesh = plane
	patch.position.y = .028
	patch.layers = 2
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	driver.add_child(patch)


func impact(driver: RigidBody3D, contact: Vector3, normal: Vector3, strength: float) -> void:
	if not is_instance_valid(driver) or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if strength >= 5.:
		var sparks := CPUParticles3D.new()
		sparks.emitting = false
		sparks.amount = clampi(roundi(strength * 1.6), 8, 44)
		sparks.one_shot = true
		sparks.explosiveness = .94
		sparks.lifetime = .34
		sparks.direction = (normal + Vector3.UP).normalized()
		sparks.spread = 84.
		sparks.initial_velocity_min = 1.8
		sparks.initial_velocity_max = 6.6
		sparks.gravity = Vector3.DOWN * 16.
		sparks.particle_flag_align_y = true
		var chip := BoxMesh.new()
		chip.size = Vector3(.012,.091,.012)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(3.,1.3,.23)
		chip.material = glow
		sparks.mesh = chip
		sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sparks)
		sparks.global_position = contact
		sparks.finished.connect(sparks.queue_free)
		sparks.emitting = true
	if not driver.wrecked():
		return
	if not _plume:
		_plume = _soft_material(false)
	var smoke := CPUParticles3D.new()
	smoke.emitting = false
	smoke.amount = 34
	smoke.lifetime = 2.6
	smoke.direction = Vector3.UP
	smoke.initial_velocity_min = .54
	smoke.initial_velocity_max = 1.04
	smoke.spread = 26.
	smoke.gravity = Vector3(.29,.18,.14)
	smoke.scale_amount_min = .62
	smoke.scale_amount_max = 1.07
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.max_value = 3.
	smoke.scale_amount_curve.add_point(Vector2(0.,.32))
	smoke.scale_amount_curve.add_point(Vector2(1.,2.1))
	var tint := Gradient.new()
	tint.offsets = PackedFloat32Array([0.,.17,.64,1.])
	tint.colors = PackedColorArray([Color("36384133"),Color("3c414a91"),Color("73788252"),Color("b1bdc800")])
	smoke.color_ramp = tint
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.material = _plume
	smoke.mesh = quad
	driver.add_child(smoke)
	var rear_engine: bool = driver.spec.kind == "bus"
	smoke.position = Vector3(0.,driver.spec.height*.65,driver.half_length*(.91 if rear_engine else -.69))
	smoke.emitting = true
	get_tree().create_timer(38., false).timeout.connect(func():
		if is_instance_valid(smoke):
			smoke.emitting = false
			smoke.finished.connect(smoke.queue_free)
	)
