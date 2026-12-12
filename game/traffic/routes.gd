extends RefCounted
## A closed right-hand lane in metres. Each approach ends just beyond its
## intersection, so the incoming signal stays authoritative through the turn.

# _road_segment paints its stop bars four metres outside the roadway.
const STOP_MARGIN := 4.5
const WHEELBASE := 2.7 # Nominal wheelbase for the visual steering angle.


class Approach:
	var intersection: Vector2i
	var forward: Vector3
	var turn: int
	var stop: float
	var line: Vector3
	var bend: float
	var radius: float
	var center: Vector3


var length := 0.
var _approaches: Array[Approach] = []
var _ends := PackedFloat64Array()


static func valid(axes: Array, lane_offset: float, corners: Array, road_width := 16.) -> bool:
	if corners.size() < 4 or not is_finite(lane_offset) or not is_finite(road_width):
		return false
	if lane_offset <= 0. or lane_offset >= road_width * .5:
		return false
	for i in axes.size():
		if not (axes[i] is int or axes[i] is float) or not is_finite(axes[i]):
			return false
		if i > 0 and axes[i] - axes[i-1] <= road_width + 2. * STOP_MARGIN:
			return false
	for node in corners:
		if not node is Array or node.size() != 2:
			return false
		for index in node:
			if not (index is int or index is float) or not is_finite(index):
				return false
			if index < 0 or index >= axes.size() or index != floorf(index):
				return false
	for i in corners.size():
		var step := _node(corners[i]) - _node(corners[i-1])
		var next := _node(corners[(i+1) % corners.size()]) - _node(corners[i])
		if step == Vector2i.ZERO or (step.x != 0 and step.y != 0):
			return false
		if step.sign() == -next.sign():
			return false # No immediate U-turns, including at the seam.
	return true


static func _node(pair: Array) -> Vector2i:
	return Vector2i(int(pair[0]), int(pair[1]))


func build(axes: Array, lane_offset: float, corners: Array, road_width := 16.) -> void:
	length = 0.
	_approaches.clear()
	_ends.clear()
	# Expand long straights so every traffic light has its own stop line.
	var nodes: Array[Vector2i] = []
	for i in corners.size():
		var point := _node(corners[i])
		var delta := _node(corners[(i+1) % corners.size()]) - point
		for block in absi(delta.x) + absi(delta.y):
			nodes.append(point + delta.sign() * block)
	var stop_gap := road_width * .5 + STOP_MARGIN
	var tangent := road_width * .5 + 1.6 # Match the centre of each zebra crossing.
	for i in nodes.size():
		var a := nodes[i]
		var b := nodes[(i+1) % nodes.size()]
		var c := nodes[(i+2) % nodes.size()]
		var start := Vector3(axes[a.x], 0, axes[a.y])
		var junction := Vector3(axes[b.x], 0, axes[b.y])
		var incoming := Vector3(b.x-a.x, 0, b.y-a.y)
		var outgoing := Vector3(c.x-b.x, 0, c.y-b.y)
		var right := incoming.cross(Vector3.UP)
		var lane := Approach.new()
		lane.intersection = b
		lane.forward = incoming
		lane.turn = int(outgoing.dot(right))
		lane.stop = length + start.distance_to(junction) - 2. * stop_gap
		lane.line = junction + right * lane_offset - incoming * stop_gap
		length = lane.stop + 2. * stop_gap
		if lane.turn != 0:
			# Trim both tangents and insert a quarter circle. Right turns
			# hug the near curb while left turns sweep over the junction.
			lane.bend = lane.stop + stop_gap - tangent
			lane.radius = tangent - lane.turn * lane_offset
			lane.center = junction + tangent * (outgoing - incoming)
			length += lane.radius * PI * .5 - 2. * tangent
		_approaches.append(lane)
		_ends.append(length)


## Turn is -1 for left, +1 for right, 0 for straight. It is available on
## approach for indicators. Wheel yaw (radians) only changes inside the arc.
func sample(distance: float) -> Dictionary:
	var s := fposmod(distance, length)
	var lane := _approaches[_ends.bsearch(s, false) % _approaches.size()]
	var forward := lane.forward
	var position := lane.line + forward * (s - lane.stop)
	var steer := 0.
	if lane.turn != 0 and s > lane.bend:
		var arc := lane.radius * PI * .5
		var travel := s - lane.bend
		forward = forward.rotated(Vector3.UP, -lane.turn * minf(travel, arc) / lane.radius)
		position = lane.center - forward.cross(Vector3.UP) * lane.turn * lane.radius
		if travel < arc:
			steer = -lane.turn * atan(WHEELBASE / lane.radius)
		else:
			position += forward * (travel - arc)
	return {
		"position": position, "forward": forward, "turn": lane.turn,
		"intersection": lane.intersection, "to_stop": lane.stop - s,
		"north_south": lane.forward.z != 0., "steer": steer
	}
