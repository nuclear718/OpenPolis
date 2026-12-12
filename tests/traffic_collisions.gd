extends SceneTree
## Use real Jolt contacts away from intersection guidance and street furniture.

const Car := preload("res://game/vehicle/car.gd")
const Driver := preload("res://game/traffic/driver.gd")
const Route := preload("res://game/traffic/routes.gd")
const Damage := preload("res://game/traffic/damage.gd")
const Zone := Damage.Zone
const SEDAN := {"kind":"sedan", "width":1.86, "length":4.55, "height":1.49,
	"mass_kg":1280., "acceleration":3.5}
const LIMITS := {"scuff":1.7, "total":22.}

var route := Route.new()
var vehicle: Dictionary
var hits: Array[float] = []
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _run() -> void:
	var road := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(400., 2., 400.)
	collider.shape = shape
	road.add_child(collider)
	road.position.y = -1.
	root.add_child(road)
	vehicle = JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicle.json"))
	route.build([-120., 0., 120.], 3.6, [[1,2], [1,0], [2,0], [2,2]])
	await _strike(Vector3.BACK, 1.5, Damage.Stage.INTACT, [])
	var front := [Zone.FRONT_LEFT, Zone.FRONT_RIGHT]
	await _strike(Vector3.FORWARD, 4., Damage.Stage.SCUFFED, front)
	await _strike(Vector3.BACK, 9., Damage.Stage.DENTED, [Zone.REAR_LEFT, Zone.REAR_RIGHT])
	await _strike(Vector3.LEFT, 17., Damage.Stage.CRIPPLED, [Zone.LEFT])
	await _strike(Vector3.RIGHT, 28., Damage.Stage.WRECKED, [Zone.RIGHT])
	await _strike(Vector3.FORWARD, 9., Damage.Stage.DENTED, [Zone.FRONT_RIGHT], 1.17)
	await _strike(Vector3.BACK, 9., Damage.Stage.DENTED, [Zone.REAR_LEFT], -1.17)
	# A different Jolt callback order must not turn a wreck into a small dent.
	var first := await _strike(Vector3.FORWARD, 28., Damage.Stage.WRECKED, front)
	var second := await _strike(Vector3.FORWARD, 28., Damage.Stage.WRECKED, front, 0., true)
	_check(absf(first - second) < .2, "pre-impact speed independent of body order")
	await _rear_end()
	print("Traffic collisions: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _strike(side: Vector3, speed: float, stage: int, panels: Array,
		offset := 0., reverse_order := false) -> float:
	hits.clear()
	var driver := Driver.new()
	var car := Car.new()
	if not reverse_order:
		root.add_child(car)
	root.add_child(driver)
	# At this point on the circuit the sedan faces east. This exercises
	# conversion from world contacts to the vehicle's own left and right.
	driver.setup(SEDAN, route, 275., 0., LIMITS)
	driver.struck.connect(func(_body, _point, _normal, force, player):
		if player:
			hits.append(force)
	)
	if reverse_order:
		root.add_child(car)
	car.setup(vehicle)
	car.set_command({"occupied":true})
	var start := driver.position
	var outward := driver.global_basis * side
	var edge := driver.half_width if side.x != 0. else driver.half_length
	var gap := edge + 2.075 + minf(speed * .22, 2.)
	car.reset_to(start + outward * gap + driver.global_basis.x * offset, atan2(outward.x, outward.z))
	for i in 4:
		await physics_frame
	car.linear_velocity = -outward * speed
	for i in 40:
		await physics_frame
	var label := "%s, %.1f m/s, offset %.2f" % [side, speed, offset]
	_check(driver.damage.stage == stage, "stage " + label)
	_check(hits.size() == (0 if panels.is_empty() else 1), "single impact per contact " + label)
	for panel in driver.damage.zones.size():
		_check((driver.damage.zones[panel] > .07) == (panel in panels), "zone %d " % panel + label)
	if stage != Damage.Stage.INTACT:
		_check((driver.position - start).dot(-outward) > .1, "sedan pushed on locked plane " + label)
	var before := driver.damage.zones.duplicate()
	car.queue_free()
	for i in 26:
		await physics_frame
		driver.locate(1. / 60.)
		driver.guide(1. / 60., 9., 0., false, false)
	_check(driver.damage.zones == before and driver.damage.stage == stage, "persistent dents " + label)
	if stage == Damage.Stage.WRECKED:
		_check(driver.wrecked() and driver.speed == 0., "wreck cannot accelerate")
	driver.queue_free()
	await physics_frame
	return hits[0] if not hits.is_empty() else 0.


func _rear_end() -> void:
	var lead := Driver.new()
	var follower := Driver.new()
	root.add_child(lead)
	root.add_child(follower)
	lead.setup(SEDAN, route, 40., 0., LIMITS)
	follower.setup(SEDAN, route, 33., 9., LIMITS)
	for i in 42:
		await physics_frame
	_check(lead.damage.stage == Damage.Stage.DENTED and follower.damage.stage == Damage.Stage.DENTED,
		"two NPCs record the same collision")
	_check(lead.damage.zones[Zone.REAR_LEFT] > .3 and follower.damage.zones[Zone.FRONT_LEFT] > .3,
		"opposite bumpers fold")
	lead.queue_free()
	follower.queue_free()
	await physics_frame
