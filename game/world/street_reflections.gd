extends RefCounted
## A compact reflection scene shared by vehicles, glazing and asphalt. The GPU traces
## nearby building envelopes, including geometry behind the camera.

const LIMIT := 12 # Keep in sync with street_ray.gdshaderinc.
const RANGE := 74.0
const UPDATE_DISTANCE := 5.0
var enabled := false
var boxes: Array[AABB] = []
var _colors := PackedVector4Array()
var _origin := Vector3.INF
var _surfaces: Array[ShaderMaterial] = []


# The fourth channel stores the podium height when it carries a tower.
# Keep one ray candidate per address, regardless of its number of storeys.
func add(box: AABB, accent: Color, extension := 0.) -> void:
	var tint := accent.srgb_to_linear()
	_colors.append(Vector4(tint.r, tint.g, tint.b, box.size.y if extension > 0. else 0.))
	box.size.y += extension
	boxes.append(box)


func attach(surfaces: Array[ShaderMaterial], sun: Vector3) -> void:
	_surfaces = surfaces
	_origin = Vector3.INF
	for surface in surfaces:
		surface.set_shader_parameter("sun_direction", sun.normalized())


func set_enabled(value: bool, at: Vector3) -> void:
	enabled = value
	if enabled:
		_origin = Vector3.INF
		follow(at)
	else:
		for surface in _surfaces:
			surface.set_shader_parameter("building_count", 0)


func follow(at: Vector3) -> void:
	if not enabled or _surfaces.is_empty() or at.distance_squared_to(_origin) < UPDATE_DISTANCE * UPDATE_DISTANCE:
		return
	_origin = at
	var nearby: Array[int] = []
	var distances := PackedFloat32Array()
	for i in boxes.size():
		var box := boxes[i]
		var distance := at.distance_squared_to(at.clamp(box.position, box.end))
		if distance >= RANGE * RANGE:
			continue
		var slot := distances.bsearch(distance)
		if slot >= LIMIT:
			continue
		distances.insert(slot, distance)
		nearby.insert(slot, i)
	var count := mini(nearby.size(), LIMIT)
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	var accents := PackedVector4Array()
	lower.resize(LIMIT)
	upper.resize(LIMIT)
	accents.resize(LIMIT)
	for slot in count:
		var i := nearby[slot]
		lower[slot] = boxes[i].position
		upper[slot] = boxes[i].end
		accents[slot] = _colors[i]
	for surface in _surfaces:
		surface.set_shader_parameter("building_count", count)
		surface.set_shader_parameter("corner_min", lower)
		surface.set_shader_parameter("corner_max", upper)
		surface.set_shader_parameter("fascia", accents)
