extends SceneTree
## Check both the route topology and capsule clearance in the built district.

const Content := preload("res://game/core/content.gd")
const District := preload("res://game/world/district.gd")
const Footpaths := preload("res://game/world/footpaths.gd")

var paths := Footpaths.new()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	var config: Dictionary = Content.load_all().district
	_network(config)
	var district := District.new()
	root.add_child(district)
	district.build(config)
	await physics_frame
	await physics_frame
	var sweeps := _clearance(district.get_world_3d().direct_space_state)
	district.queue_free()
	await process_frame

	# A different grid and road width move the stripes. A ramp covers one
	# crossing on the central avenue, leaving seven of the original eight.
	config.axes = [-105., 0., 105.]
	config.road_width = 20.
	config.ramp = {"x": 0., "z": 11.6, "width": 4., "length": 8., "height": 2.}
	_check(_network(config) == 7, "reroute around the blocked crossing")
	var west := paths.points.find(Vector3(-11.6, .14, 11.6))
	var east := paths.points.find(Vector3(11.6, .14, 11.6))
	_check(west >= 0 and east >= 0 and east not in paths.links[west], "ramp clear of foot traffic")
	print("Footpath tests: %d capsule sweeps, %d failures" % [sweeps, failures])
	quit(1 if failures else 0)


func _network(config: Dictionary) -> int:
	paths.build(config)
	var side: int = config.axes.size() - 1
	var inset: float = config.road_width * .5 + 1.6
	for point in paths.points:
		var nearest := Vector2(INF, INF)
		for axis: float in config.axes:
			nearest.x = minf(nearest.x, absf(point.x - axis))
			nearest.y = minf(nearest.y, absf(point.z - axis))
		_check(nearest.distance_to(Vector2.ONE * inset) < .001 and is_equal_approx(point.y, District.PAVEMENT),
			"corner above pavement and aligned with zebra stripes")
	var reached := {}
	var pending := [0]
	var crossings := 0
	while not pending.is_empty():
		var a: int = pending.pop_back()
		if reached.has(a):
			continue
		reached[a] = true
		_check(paths.links[a].size() >= 2, "no dead end at %d" % a)
		for b in paths.links[a]:
			_check(a in paths.links[b] and a != b, "bidirectional link")
			pending.append(b)
			if b > a and paths.is_crossing(a, b):
				crossings += 1
				var span := paths.points[a].distance_to(paths.points[b])
				_check(is_equal_approx(span, config.road_width + 3.2), "zebra crossing span")
	_check(reached.size() == 4 * side * side and reached.size() == paths.points.size(),
		"all corners reachable")
	return crossings


func _clearance(space: PhysicsDirectSpaceState3D) -> int:
	var body := CapsuleShape3D.new()
	body.height = 1.78
	body.radius = .30
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	var sweeps := 0
	for a in paths.points.size():
		for b in paths.links[a]:
			if b <= a:
				continue
			query.motion = paths.points[b] - paths.points[a]
			var side := query.motion.normalized().cross(Vector3.UP)
			for offset: float in [-.4, .4]:
				var start := paths.points[a] + Vector3.UP * .94 + side * offset
				query.transform = Transform3D(Basis.IDENTITY, start)
				_check(space.cast_motion(query)[0] == 1., "blocked path from %d to %d" % [a, b])
				sweeps += 1
	return sweeps
