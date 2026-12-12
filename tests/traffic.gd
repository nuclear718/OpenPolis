extends SceneTree
## Exercise the manager, actual Jolt bodies and the configured fleet on one block.

const Traffic := preload("res://game/traffic/traffic.gd")
const Car := preload("res://game/vehicle/car.gd")
const NORTH := [[2, 3], [2, 1], [3, 1], [3, 3]]
const EAST := [[1, 2], [3, 2], [3, 3], [1, 3]]
const AWAY := Vector3(190., 0., 190.)

var traffic: Traffic
var player := Car.new()
var people: Array[CharacterBody3D] = []
var horns: Array[float] = []
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func _run() -> void:
	player.freeze = true
	root.add_child(player)
	player.setup(JSON.parse_string(FileAccess.get_file_as_string("res://data/vehicle.json")))
	await _signals()
	await _release_queue()
	await _crossing()
	await _queue()
	await _horn()
	await _bus()
	await _detour()
	print("Traffic management: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _scene(entries: Array, corners := NORTH) -> void:
	if traffic:
		traffic.free()
	horns.clear()
	player.reset_to(AWAY, 0.)
	traffic = Traffic.new()
	root.add_child(traffic)
	var district: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/district.json"))
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/traffic.json"))
	config.routes = [{"corners":corners, "vehicles":entries}]
	traffic.populate(district, config)
	traffic.honk.connect(func(distance): horns.append(distance))


func _ticks(count: int) -> void:
	var dt := 1. / Engine.physics_ticks_per_second
	for i in count:
		await physics_frame
		for person in people:
			person.position += person.velocity * dt
		traffic.advance(dt, player, people, player.position)


func _signals() -> void:
	_scene([["sedan", 68., 36.]], EAST)
	var sedan := traffic.vehicles[0]
	# The first straight goes through the centre without a turn.
	await _ticks(300)
	var stopped := sedan.position
	var gap: float = sedan.lane.to_stop - sedan.half_length
	_check(traffic.east_west == 0 and traffic.north_south == 2, "cross street owns green")
	_check(sedan.braking and sedan.linear_velocity.length() < .1 and absf(gap) < .3,
		"front bumper stops at red")
	await _ticks(450)
	_check(traffic.east_west == 0 and traffic.north_south == 0, "all-red clearance")
	_check(sedan.position.distance_to(stopped) < .1, "holds position through clearance")
	await _ticks(330)
	_check(traffic.east_west == 2 and sedan.position.x > 10. and sedan.speed > 8.,
		"crosses on green")


func _release_queue() -> void:
	# A reversed registration order used to give the second vehicle a
	# reservation it could never use, leaving both stopped at a green light.
	_scene([["van", 45., 34.], ["taxi", 68., 36.]], EAST)
	var rear := traffic.vehicles[0]
	var lead := traffic.vehicles[1]
	await _ticks(760)
	_check(lead.speed < .1 and rear.speed < .1, "two vehicles queued for green")
	await _ticks(400)
	_check(lead.position.x > 10. and rear.position.x > -15., "front of queue goes first")
	_check(lead.damage.wear == 0. and rear.damage.wear == 0., "queue clears without a collision")


func _crossing() -> void:
	_scene([["taxi", 18., 36.]])
	var taxi := traffic.vehicles[0]
	var person := CharacterBody3D.new()
	root.add_child(person)
	people.append(person)
	person.position = taxi.position + Vector3(3., 0., -14.)
	person.velocity = Vector3.LEFT * 2.
	await _ticks(6)
	_check(taxi.braking and person.position.x - taxi.position.x > 2.5,
		"anticipates a pedestrian approaching from outside the lane")
	await _ticks(84)
	person.velocity = Vector3.ZERO
	await _ticks(120)
	var gap := taxi.position.z - person.position.z - taxi.half_length
	_check(taxi.linear_velocity.length() < .1 and gap > .9 and gap < 1.6,
		"waits clear of a pedestrian in the lane")
	person.velocity = Vector3.LEFT * 2.
	await _ticks(220)
	_check(taxi.position.z < person.position.z and taxi.speed > 6., "continues after pedestrian clears")
	people.clear()
	person.queue_free()


func _queue() -> void:
	_scene([["sedan", 25., 36.], ["van", 8., 36.]])
	var lead := traffic.vehicles[0]
	var rear := traffic.vehicles[1]
	player.reset_to(lead.position + Vector3.FORWARD * 24., 0.)
	await _ticks(600)
	var gap := rear.position.z - lead.position.z - lead.half_length - rear.half_length
	_check(lead.speed < .1 and lead.position.z - player.position.z > lead.half_length + 3.,
		"brakes behind player")
	_check(rear.speed < .1 and gap > 1.5 and gap < 2.5, "second driver queues behind first")
	_check(horns.size() == 1 and horns[0] > 4., "blocked driver honks once, with distance")
	_check(lead.damage.wear == 0. and rear.damage.wear == 0., "queue avoids contact")
	player.reset_to(AWAY, 0.)
	await _ticks(240)
	_check(lead.speed > 8. and rear.speed > 6., "queue restarts in order")


func _horn() -> void:
	_scene([["sedan", 18., 36.]])
	var sedan := traffic.vehicles[0]
	var lane_x := sedan.position.x
	player.reset_to(sedan.position + Vector3.BACK * 12., 0.)
	traffic.sound_horn(player)
	await _ticks(12)
	traffic.sound_horn(player)
	_check(horns == [0.] and sedan.yielding > 0., "horn cooldown suppresses repeated honks")
	await _ticks(96)
	_check(sedan.blink == 1 and sedan.position.x > lane_x + 1. and sedan.speed <= 3.1,
		"driver signals, slows and pulls right")
	traffic.sound_horn(player)
	_check(horns.size() == 2, "horn available after cooldown")
	await _ticks(350)
	_check(absf(sedan.position.x - lane_x) < .15 and sedan.speed > 7., "returns to lane after yielding")


func _bus() -> void:
	_scene([["bus", 18., 32.]])
	var bus := traffic.vehicles[0]
	var lane_x := bus.position.x
	await _ticks(315)
	var parked := bus.position
	_check(bus.dwell > 0. and parked.x > lane_x + 1. and bus.linear_velocity.length() < .15,
		"bus pulls to the curb and stops")
	await _ticks(90)
	_check(bus.position.distance_to(parked) < .15, "bus holds through layover")
	await _ticks(280)
	_check(bus.dwell == 0. and bus.speed > 4. and bus.position.z < parked.z - 6.,
		"bus rejoins traffic after a single layover")

func _detour() -> void:
	_scene([["sedan", 8., 35.], ["taxi", 38., 35.]])
	var follower := traffic.vehicles[0]
	var wreck := traffic.vehicles[1]
	wreck.linear_velocity = Vector3.ZERO
	wreck.damage.strike(Vector3.FORWARD*2., Vector3.BACK, wreck.spec, 30., {"total":22., "scuff":1.7})
	wreck.struck.emit(wreck, wreck.position, Vector3.BACK, 30., false)
	var start := wreck.position
	await _ticks(370)
	_check(absf(follower.offset) > 2. and follower.blink == -1, "indicates before passing a disabled taxi")
	_check(follower.position.x > follower.half_width, "stays on correct half of roadway")
	await _ticks(360)
	_check(follower.position.z < start.z - 8. and absf(follower.offset) < .1, "rejoins lane after wreck")
	_check(follower.damage.wear == 0. and wreck.position.is_equal_approx(start), "passes clear of wreck")
