extends SceneTree
## Compare two Sols on the same flat road, built from the very same vehicle data.

const Car := preload("res://game/vehicle/car.gd")
var stock := Car.new()
var tuned := Car.new()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicle.json"))
	var original := config.duplicate(true)
	for car in [stock, tuned]:
		root.add_child(car)
		car.setup(config)
		car.set_command({"occupied":true, "throttle":1.})

	var seat := tuned.driver_seat()
	var passenger := tuned.passenger_seat()
	var materials := tuned.reflective_surfaces().duplicate()
	var enamel: MeshInstance3D = tuned.find_child("Enamel", true, false)
	var colors: PackedColorArray = enamel.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	_check(colors.has(Color(Color(config.paint), 0.)) and colors.has(Color(config.stripe)),
		"body paint is masked separately from the stripes")
	for i in 2:
		tuned.set_upgrade("turbo", true)
		tuned.set_upgrade("lagoon", true)
		tuned.set_upgrade("grip", true)
	_check(is_equal_approx(tuned._acceleration(0., false, .016), original.drive.acceleration * 1.25),
		"turbo adds 25 percent without stacking")
	_check(tuned._acceleration(6., true, .016) == stock._acceleration(6., true, .016),
		"turbo leaves braking alone")
	await _slide()
	_check(tuned.linear_velocity.x < stock.linear_velocity.x - .1, "upgraded tires arrest a slide sooner")
	var tint: Vector4 = enamel.get_instance_shader_parameter("paint_override")
	_check(tint.is_equal_approx(Vector4(17./255., 140./255., 136./255., 1.)), "teal finish survives recovery")
	_check(tuned.driver_seat() == seat and tuned.passenger_seat() == passenger
		and tuned.reflective_surfaces() == materials, "occupants and reflection materials stay attached")
	tuned.set_upgrade("grip", false)
	await _slide()
	_check(absf(tuned.linear_velocity.x - stock.linear_velocity.x) < .05, "tire sale restores handling")
	_check(enamel.get_instance_shader_parameter("paint_override") == tint, "selling tires leaves paint alone")
	tuned.set_upgrade("lagoon", false)
	tint = enamel.get_instance_shader_parameter("paint_override")
	_check(tint.w == 0., "selling paint reveals original colors")
	tuned.set_command({"occupied":true, "throttle":1.})
	_check(tuned._acceleration(0., false, .016) > original.drive.acceleration, "other sales keep turbo")
	tuned.set_upgrade("turbo", false)
	_check(tuned._acceleration(0., false, .016) == original.drive.acceleration, "stock acceleration restored")
	_check(config == original, "shared vehicle data unchanged")
	print("Tuning: %d failures" % failures)
	quit(1 if failures else 0)


func _slide() -> void:
	for car in [stock, tuned]:
		car.reset_to(Vector3(10 if car == tuned else -10, 0, 0), 0)
		car.set_command({"occupied":true})
		car.linear_velocity = Vector3(8, 0, 0)
	for i in 11:
		await physics_frame
