extends RefCounted
## Four corners per block, clockwise from the northwest. Adjacent pavements
## meet only via painted crossings. The seafront has no pavement beyond it.

const District := preload("res://game/world/district.gd")
const CROSSWALK_INSET := 1.6 # Centre of the stripes in District._road_segment.
enum { NW, NE, SE, SW }

var points := PackedVector3Array()
var links: Array[PackedInt32Array] = []


func build(district: Dictionary) -> void:
	points.clear()
	links.clear()
	var axes: Array = district.axes
	var side := axes.size() - 1
	# Street furniture lines the inner edge. The stripe centre leaves room
	# on both sides even at the minimum supported sidewalk width of 3.5 m.
	var inset: float = district.road_width * .5 + CROSSWALK_INSET
	var ramp: Dictionary = district.ramp
	var size := Vector2(ramp.width, ramp.length)
	var jump := Rect2(Vector2(ramp.x, ramp.z) - size * .5, size).grow(.7)
	for z in side:
		var north: float = axes[z] + inset
		var south: float = axes[z + 1] - inset
		for x in side:
			var west: float = axes[x] + inset
			var east: float = axes[x + 1] - inset
			var first := points.size()
			points.append(Vector3(west, District.PAVEMENT, north))
			points.append(Vector3(east, District.PAVEMENT, north))
			points.append(Vector3(east, District.PAVEMENT, south))
			points.append(Vector3(west, District.PAVEMENT, south))
			for i in 4:
				links.append(PackedInt32Array([first + (i + 1) % 4, first + (i + 3) % 4]))
			if x > 0:
				_cross(first + NW, first - 4 + NE, jump)
				_cross(first + SW, first - 4 + SE, jump)
			if z > 0:
				_cross(first + NW, first - 4 * side + SW, jump)
				_cross(first + NE, first - 4 * side + SE, jump)


func _cross(a: int, b: int, jump: Rect2) -> void:
	# A custom district can move its ramp onto a crossing.
	var start := Vector2(points[a].x, points[a].z)
	var end := Vector2(points[b].x, points[b].z)
	if jump.intersects(Rect2(start, end - start).abs(), true):
		return
	links[a].append(b)
	links[b].append(a)


func is_crossing(a: int, b: int) -> bool:
	# The two low bits select a corner, the remaining bits identify its block.
	return (a >> 2) != (b >> 2) and b in links[a]
