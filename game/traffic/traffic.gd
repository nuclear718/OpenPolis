extends Node3D
## Common clock and intersection ownership. Individual drivers follow the actual
## lane tangent, with a second braking envelope for moving road users.

signal crash(stage: int, strength: float)
signal honk(distance: float)

const Driver := preload("res://game/traffic/driver.gd")
const Route := preload("res://game/traffic/routes.gd")
const Fleet := preload("res://game/traffic/fleet.gd")
const Effects := preload("res://game/traffic/effects.gd")

var vehicles: Array[Driver] = []
var surfaces: Array[ShaderMaterial] = []
var north_south := 2
var east_west := 0
var elapsed := 0.
var _phases: Dictionary
var _margin := 0.
var _centre := 0.
var _curb := 0.
var _wrecks: Array[Driver] = []
var _junctions := {}
var _traffic: Array[RigidBody3D] = []
var _horn_cooldown := 0.
var _effects := Effects.new()
var _audio := preload("res://game/traffic/traffic_audio.gd").new()


func populate(grid: Dictionary, config: Dictionary) -> void:
	_phases = config.signals
	_centre = config.lane_offset
	_curb = grid.road_width * .5 - _centre
	_margin = clampf(_curb - 1.55, 0., 1.65)
	add_child(_effects)
	add_child(_audio)
	var counts := {}
	for circuit in config.routes:
		var path := Route.new()
		path.build(grid.axes, config.lane_offset, circuit.corners, grid.road_width)
		for entry in circuit.vehicles:
			var kind: String = entry[0]
			var spec: Dictionary = config.models[kind].duplicate()
			spec.kind = kind
			var index: int = counts.get(kind, 0)
			counts[kind] = index + 1
			var driver := Driver.new()
			driver.name = "%s%02d" % [kind.capitalize(), index]
			driver.setup(spec, path, entry[1], entry[2]/3.6, config.impact)
			add_child(driver)
			vehicles.append(driver)
			_traffic.append(driver)
			var visual := Fleet.new()
			driver.model = visual
			driver.add_child(visual)
			visual.build(spec, Color.html(spec.colors[index % spec.colors.size()]), vehicles.size())
			for surface in visual.reflective_surfaces:
				if surface not in surfaces:
					surfaces.append(surface)
			_effects.shadow(driver, spec)
			driver.struck.connect(_on_hit)


func _on_hit(body: Driver, point: Vector3, normal: Vector3, force: float, player_hit: bool) -> void:
	if body.wrecked():
		_wrecks.append(body)
	_effects.impact.call_deferred(body, point, normal, force)
	if player_hit:
		crash.emit(body.damage.stage, force)


func _phase(t: float) -> int:
	if t < _phases.green:
		return 2
	if t < _phases.green + _phases.amber:
		return 1
	return 0


func advance(dt: float, car: RigidBody3D, people: Array, focus: Vector3) -> void:
	elapsed += dt
	_horn_cooldown = maxf(0., _horn_cooldown - dt)
	var half: float = _phases.green + _phases.amber + _phases.clearance
	var phase := fposmod(elapsed, half * 2.)
	north_south = _phase(phase)
	east_west = _phase(fposmod(phase + half, 2. * half))
	var pulse := fmod(elapsed, .8) < .40
	_traffic.append(car)
	_junctions.clear()
	for driver in vehicles:
		driver.locate(dt)
		if driver.wrecked():
			continue
		var approach := driver.lane
		var light := north_south if approach.north_south else east_west
		var distance: float = approach.to_stop - driver.half_length
		# Rank by physical distance before issuing commands. A van queued
		# behind a smaller car must never reserve the junction ahead of it.
		var committed := distance < -.15 or (driver.priority != Driver.NONE and distance < .2 and driver.speed > .5)
		var go := (light == 2 and distance < 7.) or (light == 1 and distance < driver.speed*driver.speed/11.)
		driver.priority = Driver.NONE
		if not committed and (not go or driver.stalled > 0.):
			continue
		var owner: Driver = _junctions.get(approach.intersection)
		if not owner or approach.to_stop < owner.lane.to_stop:
			_junctions[approach.intersection] = driver
	for driver in vehicles:
		var close := driver.position.distance_squared_to(focus) < 170. * 170.
		if driver.wrecked() or driver.stalled > 0.:
			driver.guide(dt, 0., 0., pulse, close)
			continue
		var lane := driver.lane
		var desired := driver.cruise * (1. - .71 * driver.damage.wear)
		var gap: float = lane.to_stop - driver.half_length
		if lane.turn != 0:
			var bend := 4.1 if lane.turn > 0 else 6.
			desired = minf(desired, sqrt(bend*bend + 7. * maxf(0.,gap)))
		# A driver committed to the crossing must be allowed to finish a
		# turn after the lights change. The next queue waits behind the bar.
		if _junctions.get(lane.intersection) == driver:
			driver.priority = lane.intersection
		elif gap < 43. and lane.to_stop > 0.:
			var signal_state := north_south if lane.north_south else east_west
			if signal_state != 2 or _junctions.has(lane.intersection):
				desired = _limit(desired, gap)
		var shoulder := 0.
		if driver.yielding > 0. and gap > 16.:
			shoulder = _margin
			desired = minf(desired, 3.)
		# Bus layovers on alternating straight sections.
		if driver.spec.kind == "bus":
			var stop: Vector2i = lane.intersection
			if (stop.x + stop.y) % 2 == 0 and driver.bus_stop != stop and lane.to_stop > 32.:
				var to_bay: float = lane.to_stop - 44.
				desired = _limit(desired, to_bay)
				if to_bay < 16.:
					shoulder = _margin
				if to_bay < .25 and driver.speed < .25:
					driver.bus_stop = stop
					driver.dwell = 3.5
			if driver.dwell > 0.:
				driver.dwell = maxf(0., driver.dwell - dt)
				shoulder = _margin
				desired = 0.
		if not _wrecks.is_empty() and lane.to_stop > 0.:
			var pass_offset := _detour(driver)
			if pass_offset != 0.:
				shoulder = pass_offset
				desired = minf(desired, 4.2)
		desired = _obstacles(driver, car, people, desired, dt, focus)
		driver.guide(dt, desired, shoulder, pulse, close)
	_traffic.pop_back()
	_audio.advance(dt, vehicles, focus)


func stop_all() -> void:
	_audio.stop_all()


# Look for a way around a disabled car on a straight, staying between the
# centre line and the curb. The regular following rule still brakes until
# the moving vehicle's actual footprint has cleared the obstruction.
func _detour(driver: Driver) -> float:
	var forward: Vector3 = driver.lane.forward
	var right := forward.cross(Vector3.UP)
	var clearance := driver.half_width + .18
	var left := 0.
	var outer := 0.
	for wreck in _wrecks:
		var delta: Vector3 = wreck.position - driver.lane.position
		var distance := forward.dot(delta)
		if distance > 24. or distance > driver.lane.to_stop:
			continue
		var along := absf(forward.dot(wreck.global_basis.z))
		var across := absf(forward.dot(wreck.global_basis.x))
		var length := wreck.half_length*along + wreck.half_width*across
		if distance < -length - driver.half_length - 1.:
			continue
		var reach := wreck.half_width*along + wreck.half_length*across + driver.half_width + .6
		var side := right.dot(delta)
		if absf(side) < reach:
			left = minf(left, side - reach)
			outer = maxf(outer, side + reach)
	if outer + clearance <= _curb and (outer < -left or clearance - left > _centre):
		return outer
	return left if clearance - left <= _centre else 0.


func _limit(speed: float, clear: float) -> float:
	# Constant deceleration envelope with a short linear tail for exact stops.
	return minf(speed, minf(sqrt(maxf(0., 7.6 * clear)), maxf(0., 3. * clear)))


func _obstacles(driver: Driver, car: RigidBody3D, people: Array, desired: float, dt: float, focus: Vector3) -> float:
	var forward: Vector3 = driver.lane.forward
	var right := forward.cross(Vector3.UP)
	var half := driver.half_width
	var tail := driver.half_length
	var reach := 12. + tail + driver.speed * driver.speed / 7.
	var limit := desired
	# Project oriented footprints into this lane. Ignore cars passing above
	# the roof during a jump. Wrecks continue to occupy their actual footprint.
	for other in _traffic:
		if other == driver or other.position.y > driver.spec.height + .30:
			continue
		var delta := other.position - driver.position
		if delta.length_squared() > reach * reach:
			continue
		var ahead := forward.dot(delta)
		if ahead <= 0.:
			continue
		var length := 2.13 if other == car else float(other.half_length)
		var width := .96 if other == car else float(other.half_width)
		var parallel := absf(forward.dot(other.global_basis.z))
		var across := absf(forward.dot(other.global_basis.x))
		if absf(right.dot(delta)) > half + width*parallel + length*across + .38:
			continue
		var gap := ahead - tail - length*parallel - width*across
		var leader := maxf(0., other.linear_velocity.dot(forward))
		var follow := maxf(0., (gap - 2.0) * .92 + leader * .50)
		limit = minf(limit, _limit(follow, gap - 1.65 + leader*leader/10.))
		if other == car and gap < 6. and leader < .6 and driver.speed < .65:
			driver.blocked += dt
			if driver.blocked >= 2.4:
				honk.emit(driver.position.distance_to(focus))
				driver.blocked = -5.
	if driver.position.distance_squared_to(car.position) > 225.:
		driver.blocked = 0.
	for person: CharacterBody3D in people:
		if not person.visible or person.collision_layer == 0:
			continue
		var delta := person.position - driver.position
		if delta.length_squared() > reach * reach:
			continue
		var ahead := delta.dot(forward)
		if ahead < 0.:
			continue
		var gap := ahead - tail
		var lateral := delta.dot(right)
		var predicted := lateral + person.velocity.dot(right) * clampf(gap / maxf(driver.speed, 3.), 0., 2.)
		if absf(lateral) < half + .8 or absf(predicted) < half + .85 or signf(lateral) != signf(predicted):
			limit = _limit(limit, gap - 1.25)
	return limit


func sound_horn(car: RigidBody3D) -> void:
	if _horn_cooldown > 0.:
		return
	_horn_cooldown = .55
	honk.emit(0.)
	var facing := -car.global_basis.z
	for driver in vehicles:
		var delta := driver.position - car.position
		if delta.dot(facing) > 0. and delta.length_squared() < 32.*32. and absf(delta.dot(car.global_basis.x)) < 3.6:
			if driver.lane.forward.dot(facing) > .74 and not driver.wrecked():
				driver.yielding = 3.4
