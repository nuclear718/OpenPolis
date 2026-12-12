extends SceneTree
## Exercise the actual rigid body in a controlled Jolt scene. For fast CI:
## godot --headless --path . --fixed-fps 60 --script tests/driving.gd

const Car = preload("res://game/vehicle/car.gd")
var car := Car.new()
var failures := 0
var impact_speed := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	_check(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics", "Jolt selected")
	_box(Vector3(0, -1, 0), Vector3(400, 2, 500))
	_box(Vector3(-60, 4, -40), Vector3(20, 8, 1))
	_ramp()
	root.add_child(car)
	car.setup(JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicle.json")))
	car.impact.connect(func(strength: float) -> void: impact_speed = maxf(impact_speed, strength))
	car.reset_to(Vector3.ZERO, 0)
	await _drive(30, 1, 1, false, false)
	_check(car.speed_kph() < 0.2 and car.global_position.y > 0.5, "Parked on suspension")
	await _drive(150, 1)
	var speed := car.speed_kph()
	_check(speed > 55 and speed < 85 and car.position.z < -18, "Forward acceleration")
	await _drive(75, -1)
	_check(car.speed_kph() < 26 and car.linear_velocity.z < 0, "Braking before reversing")
	await _drive(65, -1)
	_check(car.linear_velocity.z > 3, "Reverse")
	await _drive(55, 1, 0, false, false)
	_check(car.speed_kph() < 0.5, "Unoccupied car stops")

	car.reset_to(Vector3.ZERO, 0)
	await _drive(100, 1)
	await _drive(60, 1, 1)
	_check(car.position.x > 3 and car.global_basis.z.x < -0.4, "Positive steering turns right")
	car.reset_to(Vector3.ZERO, 0)
	await _drive(150, 1)
	await _drive(40, 1, 1, true)
	_check(car.slip_amount() > 0.7 and car.speed_kph() > 35, "Rear tires break loose")
	await _drive(100, 1)
	_check(car.slip_amount() < 0.1 and not car.is_overturned(), "Drift recovers")

	car.reset_to(Vector3(-60, 0, 0), 0)
	impact_speed = 0
	await _drive(220, 1)
	_check(car.position.z > -39 and car.speed_kph() < 8, "No tunneling through wall")
	_check(impact_speed > 10, "Collision signal reports velocity change")

	car.reset_to(Vector3(55, 0, 15), 0)
	await _drive(330, 1)
	_check(car.position.y > 3.5 and car.position.z < -70, "Clears ramp")
	await _drive(130, 1)
	_check(car.position.y < 1 and not car.is_overturned(), "Straight jump lands wheels down")
	car.reset_to(Vector3(51.4, 0, 15), 0)
	await _drive(390, 1)
	_check(car.is_overturned(), "Clipping the ramp edge causes a physical rollover")
	car.reset_to(Vector3(5, 0, 5), PI / 2)
	await _drive(5, 0)
	_check(not car.is_overturned() and car.speed_kph() < 0.5, "Reset recovers from rollover")
	_check(car.position.distance_to(Vector3(5, 0.6, 5)) < 0.1 and car.global_basis.z.x > 0.99,
		"Reset restores position and heading")
	print("Driving tests: %d failures, 2.5 s speed %.1f km/h" % [failures, speed])
	quit(1 if failures else 0)


func _drive(ticks: int, throttle: float, steer := 0.0, brake := false, occupied := true) -> void:
	car.set_command({"occupied": occupied, "throttle": throttle, "steer": steer, "handbrake": brake})
	for i in ticks:
		await physics_frame


func _box(center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_static(center, shape)


func _ramp() -> void:
	var shape := ConvexPolygonShape3D.new()
	var vertices := PackedVector3Array()
	for x in [-3, 3]:
		vertices.append(Vector3(x, -0.1, 6))
		vertices.append(Vector3(x, 0, 6))
		vertices.append(Vector3(x, -0.1, -6))
		vertices.append(Vector3(x, 3, -6))
	shape.points = vertices
	_static(Vector3(55, 0, -60), shape)


func _static(center: Vector3, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	root.add_child(body)
