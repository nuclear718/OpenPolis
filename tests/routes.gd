extends SceneTree
## The route coordinate measures travelled metres, including inside a turn.

const Route := preload("res://game/traffic/routes.gd")
const AXES := [-240, -120, 0, 120, 240]
const RIGHT_LOOP := [[1,2], [3,2], [3,3], [1,3]]
const LEFT_LOOP := [[1,2], [1,3], [3,3], [3,2]]
var failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func _initialize() -> void:
	_check(Route.valid(AXES, 3.6, JSON.parse_string(JSON.stringify(RIGHT_LOOP))), "JSON indices")
	for invalid in [
		[[1,2], [3,2], [3,3]], # diagonal closing leg
		[[1,2], [3,2], [3,3], [1,3], [1,2]], # duplicate seam
		[[1,2], [3,2], [2,2], [2,3], [1,3]], # U-turn
		[[1,2], [3,2], [3,3], [1,3], [1,1]], # U-turn at seam
		[[1,2], [3,2], [3,3], [0,1]], # diagonal
		[[1,2], [3,2], [3,3], [1,5]], # invalid index
		[[1,2], [3,2], [3.4,3], [1,3]], # fractional index
		[[1,2], [3,2], null, [1,3]]
	]:
		_check(not Route.valid(AXES, 3.6, invalid), "invalid route %s" % [invalid])
	_check(not Route.valid(AXES, 8., RIGHT_LOOP), "lane on curb")
	var route := Route.new()
	route.build(AXES, 3.6, RIGHT_LOOP)
	_check(route.sample(0.).position.is_equal_approx(Vector3(-107.5, 0., 3.6)), "right lane")
	var entry := route.sample(95.)
	_check(entry.intersection == Vector2i(2,2) and entry.turn == 0 and not entry.north_south,
		"intermediate junction on multi-block straight")
	_check(is_zero_approx(entry.to_stop) and route.sample(103.).to_stop < 0., "signed stop line")
	_check(route.sample(121.).intersection == Vector2i(3,2), "next junction after exit")
	_circle(route, 1, 6.)
	route.build(AXES, 3.6, LEFT_LOOP)
	_check(route.sample(0.).position.is_equal_approx(Vector3(-123.6, 0., 12.5)), "southbound lane")
	_check(route.sample(0.).north_south, "north-south signal")
	_circle(route, -1, 13.2)
	route.build([-145., -36., 145.], 4., [[0,0],[2,0],[2,2],[0,2]], 20.)
	_check(route.sample(80.).intersection == Vector2i(1,0) and is_zero_approx(route.sample(80.).to_stop),
		"stop bar on uneven wider grid")
	print("Traffic routes: %d failures" % failures)
	quit(1 if failures else 0)


func _circle(route: Route, sign_turn: int, radius: float) -> void:
	var expected := 720. - 8. * 9.6 + TAU * radius
	_check(is_equal_approx(route.length, expected), "circuit length including corners")
	var previous := route.sample(-.25)
	var turning := false
	var bends := 0
	for i in ceili(route.length * 4.):
		var current := route.sample(i * .25)
		var delta: Vector3 = current.position - previous.position
		if absf(delta.length() - .25) > .001 or delta.normalized().dot(previous.forward) < .999:
			_check(false, "position or tangent discontinuity at %.2f m" % (i * .25))
			return
		if current.steer != 0.:
			if not turning:
				bends += 1
			if current.turn != sign_turn or current.steer * sign_turn >= 0. or current.to_stop >= 0.:
				_check(false, "turn and wheel sign at %.2f m" % (i * .25))
				return
		turning = current.steer != 0.
		previous = current
	_check(bends == 4, "exactly four turning arcs")
	_check(route.sample(route.length).position == route.sample(0.).position, "lap wraps exactly")
