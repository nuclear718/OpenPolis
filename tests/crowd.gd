extends SceneTree
## Drive the actual Jolt car through a crosswalk, including a miss and a
## second, independent impact. No simulated proximity events or model calls.

const Walker := preload("res://game/actors/bystander.gd")
var checks := 0
var failures := 0
var impacts: Array[bool] = []
var game
var a: int
var b: int


func _initialize() -> void:
	OS.unset_environment("OPENPOLIS_AI_URL")
	OS.unset_environment("OPENPOLIS_AI_MODEL")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _crossing() -> void:
	var graph = game.crowd.paths
	# The first east-west crossing south of the origin.
	for i in graph.points.size():
		var p: Vector3 = graph.points[i]
		if p.x >= 0. or p.z < 0.:
			continue
		for j in graph.links[i]:
			if graph.points[j].x > 0. and graph.is_crossing(i,j):
				a = i
				b = j
				return


func _drive(walker: Walker, speed: float, gap := 0., lift := 0.) -> void:
	var lane: float = game.crowd.paths.points[a].z
	var direction := signf(speed) if speed != 0. else 1.
	game.car.reset_to(Vector3(2.6 + gap, lift, lane + direction*3.3), 0.)
	walker.place(a, b, Vector3(2.6, .01, lane))
	await _ticks(2)
	game.car.linear_velocity = Vector3.FORWARD * speed
	await _ticks(66)


func _run() -> void:
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	await _ticks(12)
	var group = game.crowd
	var initial := {}
	var modes := {}
	for person in group.walkers:
		initial[person] = person.position
		modes[person.state] = true
	_check(modes.has(Walker.State.WALK) and modes.has(Walker.State.RUN), "walkers and runners")
	_check(game.people.size() == 4 and game.snapshot().dots.size() == 4, "only locals get map pins")
	_check(game.closest() == game.people.yun, "no ambient chat targets")
	await _ticks(45)
	for person in group.walkers:
		_check(person.position.distance_to(initial[person]) > .4, "moving " + person.name)
	_crossing()
	_check(a != b, "crosswalk exists")
	# Isolate one crossing from incidental traffic in this fixture.
	var pedestrian: Walker = group.walkers[0]
	var victim: Walker = group.walkers[1]
	for other in group.walkers.slice(2):
		group.walkers.erase(other)
		other.queue_free()
	victim.place(a, b, group.paths.points[a])
	group.impact.connect(func(_speed: float, dead: bool): impacts.append(dead))
	game.car.reset_to(Vector3(3.6, 0., group.paths.points[a].z), 0.)
	pedestrian.place(a, b, Vector3(2., .01, group.paths.points[a].z))
	await _ticks(56)
	_check(impacts.is_empty() and pedestrian.health == 100. and pedestrian.goal == a,
		"walker turns away from parked vehicle without injury")
	await _drive(pedestrian, 19., -2.1)
	_check(impacts.is_empty(), "passing the side of the car does not injure")
	await _drive(pedestrian, 19., 0., 4.8)
	_check(impacts.is_empty(), "car over the crossing is not a hit")
	await _drive(pedestrian, 6.)
	_check(impacts == [false], "exactly one injury from sustained contact")
	_check(pedestrian.health > 0. and pedestrian.health < 100. and pedestrian.state == Walker.State.DOWN,
		"injured and down")
	await _ticks(255)
	_check(pedestrian.state == Walker.State.LIMP and pedestrian.speed < 1.5,
		"survivor gets up and limps")
	await _drive(victim, -21.)
	_check(impacts == [false, true], "reverse impact registered once")
	_check(victim.health == 0. and victim.state == Walker.State.DEAD, "fatal impact")
	_check(victim.rig._head.global_position.y < .32 and victim.rig._hip.global_position.y < .21,
		"body rests on the ground")
	var rest := victim.rig._head.global_transform
	var foot := victim.rig._feet[0].global_transform
	game.perform("recover")
	await _ticks(75)
	_check(victim.visible and victim.rig._head.global_transform == rest and
		victim.rig._feet[0].global_transform == foot, "car reset does not move the body")
	# Driving far enough to recycle the crowd must leave casualties in place.
	game.car.reset_to(Vector3(120.,0.,120.),0.)
	await _ticks(45)
	_check(victim.rig._head.global_transform == rest and victim.visible, "death persists beyond active blocks")
	await _drive(pedestrian, 11.)
	_check(impacts == [false, true, true] and pedestrian.state == Walker.State.DEAD,
		"a separate collision adds to previous injuries")
	_check(game.deliveries.balance == 0 and game.companion == null, "no quest or passenger side effect")
	game.queue_free()
	await process_frame
	await process_frame
	print("Crowd: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
