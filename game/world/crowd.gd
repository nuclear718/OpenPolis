extends Node3D
## A fixed number of fully dressed people. Only healthy walkers beyond the
## active blocks are relocated. Injuries and deaths last for this session.

signal impact(speed: float, fatal: bool)

const Walker := preload("res://game/actors/bystander.gd")
const Footpaths := preload("res://game/world/footpaths.gd")
const RETIRE := 115.
const ARRIVE := 88.

var paths := Footpaths.new()
var walkers: Array[Walker] = []
var _random := RandomNumberGenerator.new()
var _spots: Array[Vector3] = []
var _edges: Array[Vector2i] = []
var _car_position := Vector3.INF
var _next := 0
var _forward: Vector3


func populate(district: Dictionary, settings: Dictionary, focus: Vector3, locals: Array, heading: float) -> void:
	_forward = Vector3.FORWARD.rotated(Vector3.UP, heading)
	paths.build(district)
	_random.seed = int(settings.seed)
	for a in paths.points.size():
		for b in paths.links[a]:
			if a >= b:
				continue
			# One spawn site at each end of a crosswalk, the rest on pavements.
			var count := 2 if paths.is_crossing(a, b) else ceili(paths.points[a].distance_to(paths.points[b])/6.)
			for j in count:
				var p := paths.points[a].lerp(paths.points[b], (j+.5)/count)
				if paths.is_crossing(a, b):
					p.y = .02
				_spots.append(p)
				_edges.append(Vector2i(a,b))
	for i in int(settings.count):
		var walker := Walker.new()
		add_child(walker)
		walker.setup(paths, settings, i)
		walkers.append(walker)
		_spawn(walker, focus, locals, true)


func _spawn(walker: Walker, focus: Vector3, locals: Array, initial: bool) -> void:
	var sites := PackedInt32Array()
	var nearby := PackedInt32Array()
	var prefer_crossing := initial and walkers.size() <= 3
	for i in _spots.size():
		var range_sq := _spots[i].distance_squared_to(focus)
		if range_sq < (36. if initial else 48.*48.) or range_sq > ARRIVE*ARRIVE:
			continue
		var edge := _edges[i]
		var crossing := paths.is_crossing(edge.x, edge.y)
		if not crossing:
			sites.append(i)
		# Spread the first few people around the opening intersection. Use
		# ordinary pavements as a fallback on maps with no crossings.
		if initial and walkers.size() <= 8 and range_sq < 32.*32. and crossing == prefer_crossing:
			if (_spots[i]-focus).dot(_forward) > 0.:
				nearby.append(i)
	_shuffle(sites)
	_shuffle(nearby)
	sites.append_array(nearby)
	while not sites.is_empty():
		var i := sites[-1]
		sites.resize(sites.size()-1)
		var point := _spots[i]
		if not _clear(point, locals):
			continue
		var edge := _edges[i]
		var flip := _random.randi() % 2 == 0
		if paths.is_crossing(edge.x, edge.y):
			flip = point.distance_to(paths.points[edge.y]) < point.distance_to(paths.points[edge.x])
		if flip:
			edge = Vector2i(edge.y,edge.x)
		walker.place(edge.x, edge.y, point)
		walker.show()
		walker.collision_layer = 4
		return
	walker.hide()
	walker.collision_layer = 0


func _shuffle(sites: PackedInt32Array) -> void:
	for n in range(sites.size() - 1, 0, -1):
		var i := _random.randi_range(0, n)
		var temp := sites[i]
		sites[i] = sites[n]
		sites[n] = temp


func _clear(point: Vector3, locals: Array) -> bool:
	for person: Node3D in locals:
		if person.visible and person.position.distance_squared_to(point) < 4.:
			return false
	for walker in walkers:
		if walker.visible and walker.position.distance_squared_to(point) < 25.:
			return false
	return true


func advance(dt: float, car: RigidBody3D, focus: Vector3, locals: Array) -> void:
	if walkers.is_empty():
		return
	var displacement := car.position - _car_position
	_car_position = car.position
	# Returning the vehicle to its spawn is not travel through the intervening streets.
	if not displacement.is_finite() or displacement.length_squared() > 9.:
		displacement = Vector3.ZERO
	_next = (_next + 1) % walkers.size()
	var obstacles := locals + walkers
	for walker in walkers:
		var distance := walker.position.distance_to(focus)
		if walker == walkers[_next] and walker.health >= 100. and (not walker.visible or distance > RETIRE):
			_spawn(walker, focus, locals, false)
		if not walker.visible:
			continue
		var force := walker.advance(dt, car, displacement, obstacles, distance)
		if force > 0.:
			impact.emit(force, walker.health <= 0.)
