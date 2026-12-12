## Builds one static, walkable district. N is -Z. All distances are in metres.
extends Node3D

const Kit = preload("res://game/world/district_kit.gd")
const Language := preload("res://game/core/language.gd")
const ASPHALT := Color("#55606d")
const PAINT := Color("#f7efdc")
const YELLOW := Color("#ffc14a")
const CURB := Color("#f0e3cf")
const CONCRETE := Color("#cdc7b9")
const METAL := Color("#294454")
const TRIM := Color("#fffaea")
const GLASS := Color("#296478")
const PAVEMENT := 0.14

var _g: Kit
var _rng := RandomNumberGenerator.new()
var _axes: Array
var _half_road: float
var _sidewalk: float
var _signs: Array[Kit.Signboard] = []
var _hotel_sign: Dictionary


func build(config: Dictionary) -> void:
	_axes = config.axes
	_half_road = config.road_width / 2.0
	_sidewalk = config.sidewalk_width
	_hotel_sign = config.hotel_sign
	_g = Kit.new(self)
	_rng.seed = int(config.seed)
	var limit := float(_axes.back()) + _half_road + 2.0
	_roads(limit, config.ramp)
	for block in config.blocks:
		# Editing one block should not reshuffle its neighbours.
		_rng.seed = int(config.seed) + int(block.cell[0]) + int(block.cell[1]) * _axes.size()
		_block(block)
	_rng.seed = int(config.seed)
	_harbour(limit)
	_signs = _g.signs
	_g = null
	set_language("en", Language.font_for("en"))


func set_language(code: String, font: Font) -> void:
	for board in _signs:
		board.localize(code, font)


func _roads(limit: float, ramp: Dictionary) -> void:
	_g.begin("Boulevards")
	_g.asphalt(limit * 2, ASPHALT)
	for axis: float in _axes:
		for i in _axes.size() - 1:
			var a: float = _axes[i]
			var b: float = _axes[i + 1]
			var mid := (a + b) * 0.5
			_g.frame = Transform3D(Basis.IDENTITY, Vector3(axis, 0, mid))
			_road_segment(b - a - 2 * _half_road)
			_g.frame = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(mid, 0, axis))
			_road_segment(b - a - 2 * _half_road)
	_jump(ramp)
	_g.finish()


func _road_segment(length: float) -> void:
	var run := _g.frame
	var shoulder := _half_road - 1.4
	for side in 2:
		_g.frame = run.rotated_local(Vector3.UP, PI * side)
		_g.box(Vector3(shoulder, 0, 0), Vector3(0.14, 0.018, length - 9), PAINT)
		_g.box(Vector3(0.16, 0, 0), Vector3(0.14, 0.018, length - 9), YELLOW)
		var end := -length * 0.5
		# Drain grates sit flush with the gutter, outside the travel lane.
		for i in 4:
			var drain := Vector3(_half_road - 0.48, 0.005, end + (i + 0.5) * length * 0.25)
			_g.box(drain, Vector3(0.63, 0.018, 1.06), METAL)
			for slat in 6:
				var rib := drain + Vector3(0, 0.008, (slat - 2.5) * 0.15)
				_g.box(rib, Vector3(0.59, 0.02, 0.065), Color("#66727c"))
		var count := roundi(_half_road * 2.0)
		for i in count:
			var x := lerpf(-_half_road, _half_road, (i + 0.5) / count)
			_g.box(Vector3(x, 0, end + 1.6), Vector3(0.55, 0.02, 2.7), PAINT)
		_g.box(Vector3(shoulder * 0.5, 0, end + 4), Vector3(shoulder, 0.02, 0.32), PAINT)
		# Direction arrow in each approach lane.
		var center := Vector3(shoulder * 0.52, 0, end + 13)
		_g.box(center, Vector3(0.28, 0.02, 3.6), PAINT)
		for s in [-1, 1]:
			var tilt := Basis(Vector3.UP, s * 0.58)
			_g.box(center + Vector3(s * 0.43, 0, -1.3), Vector3(0.3, 0.022, 1.7), PAINT, tilt)


func _jump(ramp: Dictionary) -> void:
	var w: float = ramp.width
	var h: float = ramp.height
	var l: float = ramp.length
	_g.frame = Transform3D(Basis.IDENTITY, Vector3(ramp.x, 0, ramp.z))
	var hull := ConvexPolygonShape3D.new()
	var vertices := PackedVector3Array()
	for x in [-w * 0.5, w * 0.5]:
		vertices.append(Vector3(x, -0.1, l * 0.5))
		vertices.append(Vector3(x, 0, l * 0.5))
		vertices.append(Vector3(x, -0.1, -l * 0.5))
		vertices.append(Vector3(x, h, -l * 0.5))
	hull.points = vertices
	_g.collider(Vector3.ZERO, hull)
	_g.box(Vector3(0, h * 0.5, -l * 0.5 + 0.1), Vector3(w, h, 0.2), METAL)
	for i in range(-2, 3):
		_g.box(Vector3(i * w * 0.19, h * 0.5, -l * 0.5), Vector3(w * 0.1, h * 0.8, 0.08), YELLOW, Basis(Vector3.BACK, -0.2))
	var slope := Vector2(l, h).length()
	_g.frame = _g.frame.translated_local(Vector3(0, h * 0.5, 0)).rotated_local(Vector3.RIGHT, atan2(h, l))
	_g.box(Vector3(0, -0.23, 0), Vector3(w, 0.46, slope), METAL)
	for s in [-1, 1]:
		_g.box(Vector3(s * (w * 0.5 - 0.2), 0, 0), Vector3(0.25, 0.04, slope), YELLOW)
		for i in 4:
			var p := Vector3(s * w * 0.17, 0, (i - 1.5) * slope * 0.22)
			_g.box(p, Vector3(w * 0.42, 0.047, 0.66), YELLOW, Basis(Vector3.UP, -s * 0.55))


func _block(spec: Dictionary) -> void:
	var x := int(spec.cell[0])
	var z := int(spec.cell[1])
	var center := Vector3((_axes[x] + _axes[x + 1]) * 0.5, 0, (_axes[z] + _axes[z + 1]) * 0.5)
	var local := Transform3D(Basis.IDENTITY, center)
	_g.begin("Block%d%d" % [x, z])
	_g.frame = local
	var extent := Vector2(_axes[x + 1] - _axes[x], _axes[z + 1] - _axes[z]) * 0.5
	extent -= Vector2.ONE * _half_road
	_pavement(extent)
	for corner in 4:
		# Rotate the same local (+X, +Z) corner around the courtyard.
		var edge := extent if corner % 2 == 0 else Vector2(extent.y, extent.x)
		var quadrant := local.rotated_local(Vector3.UP, corner * PI / 2)
		_g.frame = quadrant
		_street(edge)
		var width := _rng.randf_range(0.49, 0.66) * edge.x
		var depth := _rng.randf_range(0.46, 0.65) * edge.y
		var pad := _sidewalk + _rng.randf_range(0.6, 2.5)
		width = minf(width, edge.x - pad - 9.5)
		depth = minf(depth, edge.y - pad - 9.5)
		var location := Vector3(edge.x - pad - width / 2, PAVEMENT, edge.y - pad - depth / 2)
		_g.frame = quadrant.translated_local(location)
		_building(spec, corner, width, depth)
	_g.finish()


func _pavement(extent: Vector2) -> void:
	# A bevel lets a CharacterBody walk onto the raised sidewalk from any angle.
	var shape := ConvexPolygonShape3D.new()
	var vertices := PackedVector3Array()
	for x in [-1, 1]:
		for z in [-1, 1]:
			vertices.append(Vector3(extent.x * x, -0.02, extent.y * z))
			vertices.append(Vector3((extent.x - 0.55) * x, PAVEMENT, (extent.y - 0.55) * z))
	shape.points = vertices
	_g.collider(Vector3.ZERO, shape)
	_g.box(Vector3(0, 0.04, 0), Vector3(2 * extent.x - 1, 0.2, 2 * extent.y - 1), CONCRETE)
	# Palm court at the centre of each block.
	for s in [-1, 1]:
		for t in [-1, 1]:
			var island := Vector3(s * 5.2, PAVEMENT, t * 5.2)
			_g.box(island, Vector3(6.5, 0.036, 6.5), Color("#8aba67"))
			_palm(island, _rng.randf_range(4.6, 7.2))


func _street(edge: Vector2) -> void:
	var length := 2 * edge.x
	var mid := edge.y - _sidewalk * 0.5
	_g.box(Vector3(0, -0.025, edge.y - 0.3), Vector3(length - 0.55, 0.14, 0.64), CURB, Basis(Vector3.RIGHT, 0.26))
	_g.box(Vector3(0, PAVEMENT, edge.y - _sidewalk), Vector3(length - 1.2, 0.017, 0.1), CURB)
	for i in range(1, roundi(length / 3)):
		var x := lerpf(-edge.x, edge.x, i / float(roundi(length / 3)))
		_g.box(Vector3(x, PAVEMENT, mid - 0.3), Vector3(0.042, 0.015, _sidewalk - 0.6), Color("#afa99f"))
	for side in [-1, 1]:
		_g.box(Vector3(side * (edge.x - 2), PAVEMENT, edge.y - 0.81), Vector3(2.6, 0.02, 0.39), YELLOW)
		var tree := Vector3(edge.x * side * 0.39, PAVEMENT, edge.y - _sidewalk + 0.55)
		_g.box(tree, Vector3(1.35, 0.025, 1.35), Color("#879b58"))
		_palm(tree, _rng.randf_range(5.7, 8.6))
		tree.x = edge.x * side * 0.76
		_g.box(tree, Vector3(1.35, 0.025, 1.35), Color("#879b58"))
		_palm(tree, _rng.randf_range(6.2, 8.2))
	_lamp(Vector3(0, PAVEMENT, edge.y - _sidewalk + 0.55), false)
	_lamp(Vector3(edge.x - 4.8, PAVEMENT, edge.y - _sidewalk + 0.55), true)


func _lamp(p: Vector3, has_signal: bool) -> void:
	var pole := Vector3(0.18, 6.4, 0.18)
	_g.solid(p + Vector3.UP * 3.2, pole, METAL)
	_g.box(p + Vector3.UP * 0.4, Vector3(0.3, 0.8, 0.3), METAL)
	_g.box(p + Vector3(0, 6.35, 1.1), Vector3(0.17, 0.14, 2.4), METAL)
	_g.box(p + Vector3(0, 6.3, 2.32), Vector3(0.44, 0.21, 1), METAL)
	_g.box(p + Vector3(0, 6.2, 2.32), Vector3(0.38, 0.1, 0.85), TRIM)
	if has_signal:
		_g.box(p + Vector3(0, 3.7, 0.38), Vector3(0.4, 1.4, 0.54), METAL)
		for i in 3:
			var tint := [Color("#45ead0"), Color("#121d28"), Color("#612e36")]
			_g.stamp("pole", p + Vector3(0, 3.29 + i * 0.4, 0.38), Vector3(0.32, 0.46, 0.32), tint[i], Basis(Vector3.BACK, PI / 2))


func _palm(p: Vector3, height: float) -> void:
	var trunk := CylinderShape3D.new()
	trunk.height = height
	trunk.radius = 0.22
	_g.collider(p + Vector3.UP * height * 0.5, trunk)
	_g.stamp("pole", p + Vector3.UP * height * 0.5, Vector3(0.45, height, 0.45), Color("#956549"))
	for i in 5:
		_g.stamp("pole", p + Vector3.UP * height * (0.15 + 0.18 * i), Vector3(0.49, 0.1, 0.49), Color("#714c3b"))
	var crown := p + Vector3.UP * height
	var phase := _rng.randf_range(0, TAU)
	for i in 9:
		var length := _rng.randf_range(3.1, 4.5)
		var bearing := Basis(Vector3.UP, phase + TAU * i / 9)
		var tilt := 0.36 if i % 2 else -0.21
		var shade := Color("#258560") if i % 2 else Color("#80bc49")
		var base := bearing * Basis(Vector3.RIGHT, tilt - 0.25)
		var tip := bearing * Basis(Vector3.RIGHT, tilt + 0.63)
		var piece := Vector3(0, 0, length * 0.25)
		_g.stamp("frond", crown + base * piece, Vector3(1.24, 0.39, length * 0.54), shade, base)
		_g.stamp("frond", crown + 2 * (base * piece) + tip * piece, Vector3(0.76, 0.24, length * 0.5), shade, tip)


func _building(spec: Dictionary, corner: int, width: float, depth: float) -> void:
	var site := _g.frame
	var floors := int(spec.floors[corner])
	var height := 4.8 + 3.4 * (floors - 1)
	var wall := Color(spec.wall).darkened(_rng.randf_range(0, 0.09))
	var accent := Color(spec.accent)
	var flagship := int(spec.corner) == corner
	_g.solid(Vector3.UP * height / 2, Vector3(width, height, depth), wall)
	_g.box(Vector3.UP * height, Vector3(width + 0.85, 0.32, depth + 0.85), TRIM)
	_g.box(Vector3.UP * (height + 0.29), Vector3(width, 0.36, depth), accent)
	_g.box(Vector3.UP * (height + 0.48), Vector3(width - 1, 0.14, depth - 1), CONCRETE)
	_g.box(Vector3(-3, height + 1, 2), Vector3(5, 1.8, 3), wall)
	for i in 3:
		_g.box(Vector3(i * 2.6, height + 0.92, -3), Vector3(2, 0.95, 2), METAL)
		_g.stamp("pole", Vector3(i * 2.6, height + 1.42, -3), Vector3(1.45, 0.09, 1.45), CONCRETE)
	for face in 4:
		var span := width if face % 2 == 0 else depth
		var offset := depth if face % 2 == 0 else width
		_g.frame = site.rotated_local(Vector3.UP, PI / 2 * face).translated_local(Vector3.BACK * offset / 2)
		var title: Dictionary = spec.sign if flagship and face < 2 else {}
		_shop(span, title, accent, spec.style == "market")
		if face < 2:
			for side in [-1, 1]:
				_planter(Vector3(side * span * 0.32, 0, 0.78), accent)
		_windows(span, floors, spec.style, accent)
		if flagship and spec.style == "hotel" and face < 2 and floors >= 5:
			var sign_x := (span * 0.5 - 2.0) * (1 if face == 0 else -1)
			_g.box(Vector3(sign_x, height - 6, 1.25), Vector3(3, 14, 0.8), accent)
			_g.signboard(_hotel_sign, Vector3(sign_x, height - 6, 1.7), Vector2(2.5, 12.8), true)


func _planter(p: Vector3, accent: Color) -> void:
	_g.solid(p + Vector3.UP * 0.32, Vector3(3.6, 0.64, 0.84), CURB)
	_g.box(p + Vector3.UP * 0.51, Vector3(3.63, 0.115, 0.87), accent)
	for i in 4:
		var bush := p + Vector3((i - 1.5) * 0.86, 0.77, 0)
		var tint := Color("#4b9158") if i % 2 else Color("#8bbd55")
		_g.stamp("bush", bush, Vector3(1.24, 0.89, 1.04), tint)


func _shop(span: float, title: Dictionary, accent: Color, striped: bool) -> void:
	var panels := roundi(span / 2.8)
	var step := (span - 1) / panels
	for i in panels:
		var x := (i - (panels - 1) * 0.5) * step
		var tint := GLASS.lightened(_rng.randf_range(0.01, 0.16))
		_g.box(Vector3(x, 1.76, 0), Vector3(step - 0.13, 2.97, 0.22), tint)
		_g.box(Vector3(x, 2.65, 0.11), Vector3(step, 0.11, 0.09), METAL)
		_g.box(Vector3(x, 1.27, 0.11), Vector3(step - 0.16, 0.09, 0.03), tint.lightened(0.48))
		if i % 3 != 0:
			_g.box(Vector3(x, 2.29, 0.11), Vector3(step - 0.13, 0.61, 0.03), tint.lightened(0.24))
	_g.box(Vector3(0, 1.31, 0.12), Vector3(2.65, 2.62, 0.15), METAL)
	for s in [-1, 1]:
		_g.box(Vector3(s * 0.62, 1.35, 0.19), Vector3(1.16, 2.25, 0.1), GLASS)
		_g.box(Vector3(s * 0.18, 1.2, 0.24), Vector3(0.06, 0.56, 0.08), TRIM)
	_g.box(Vector3(0, 3.96, 0.13), Vector3(span + 0.6, 1.38, 0.45), accent)
	if not title.is_empty():
		_g.signboard(title, Vector3(0, 3.95, 0.4), Vector2(span - 0.6, 1.28))
	if striped:
		var awning := BoxShape3D.new()
		awning.size = Vector3(span - .8, .82, 1.96)
		_g.collider(Vector3(0, 3.03, .98), awning)
		var stripe_width := (span - 0.8) / (panels * 3)
		for i in panels * 3:
			var x := (i - (panels * 3 - 1) * 0.5) * stripe_width
			var tint := TRIM if i % 2 == 0 else accent
			_g.box(Vector3(x, 3.03, 0.96), Vector3(stripe_width, 0.16, 1.92), tint, Basis(Vector3.RIGHT, 0.25))
			_g.box(Vector3(x, 2.74, 1.86), Vector3(stripe_width, 0.25, 0.13), tint)
	else:
		_g.box(Vector3(0, 3.25, 0.74), Vector3(span + 1.8, 0.21, 1.5), TRIM)


func _windows(span: float, floors: int, style: String, accent: Color) -> void:
	var count := roundi(span / 4.2)
	var step := (span - 1.8) / count
	var is_glass := style == "studio"
	for row in range(1, floors):
		var y := 3.0 + 3.4 * row
		for i in count:
			var x := (i - (count - 1) * 0.5) * step
			var size := Vector3(step - 0.17, 2.99, 0.24) if is_glass else Vector3(step * 0.76, 2.11, 0.26)
			var tint := GLASS.lightened(_rng.randf_range(0.0, 0.27))
			if _rng.randf() < 0.11:
				tint = Color("#f8d499")
			_g.box(Vector3(x, y, 0), size, tint)
			_g.box(Vector3(x, y, 0.13), Vector3(0.105, size.y, 0.08), METAL)
			if style == "flats" and i % 2 == 0:
				_g.box(Vector3(x, y - 1.09, 0.62), Vector3(step * 0.93, 0.26, 1.29), TRIM)
				_g.box(Vector3(x, y - 0.69, 1.21), Vector3(step * 0.93, 0.63, 0.16), accent)
		if style == "hotel":
			_g.box(Vector3(0, y - 1.29, 0.54), Vector3(span + 2.2, 0.25, 1.16), TRIM)
			_g.box(Vector3(0, y - 0.98, 1.05), Vector3(span + 2.1, 0.36, 0.16), accent)
		elif is_glass:
			_g.box(Vector3(0, y + 1.52, 0.1), Vector3(span, 0.24, 0.46), accent)


func _harbour(limit: float) -> void:
	_g.begin("Harbour")
	var ocean := 2 * (limit + 900)
	_g.box(Vector3(0, -2.1, 0), Vector3(ocean, 1, ocean), Color("#2aa6b9"))
	for side in 4:
		_g.frame = Transform3D(Basis(Vector3.UP, PI / 2 * side), Vector3.ZERO)
		var rim := limit - 0.26
		var barrier := BoxShape3D.new()
		barrier.size = Vector3(limit * 2, 1.5, 0.52)
		_g.collider(Vector3(0, 0.75, rim), barrier)
		_g.box(Vector3(0, 0.26, rim), Vector3(limit * 2, 0.52, 0.52), Color("#9caebb"))
		_g.box(Vector3(0, 1.4, rim), Vector3(limit * 2, 0.2, 0.31), TRIM)
		_g.box(Vector3(0, 0.94, rim), Vector3(limit * 2, 0.08, 0.16), METAL)
		var posts := floori(limit / 4)
		for i in range(-posts, posts + 1):
			_g.box(Vector3(i * 4, 0.93, rim), Vector3(0.26, 0.96, 0.4), METAL)
			_g.box(Vector3(i * 4, 1.2, rim - 0.08), Vector3(0.28, 0.15, 0.31), YELLOW)
		for i in 155:
			var p := Vector3(_rng.randf_range(-500, 500), -1.61, _rng.randf_range(limit, limit + 350))
			_g.box(p, Vector3(_rng.randf_range(2, 12), 0.14, 1.3), Color("#81dada"))
		for i in 18:
			var x := _rng.randf_range(-530, 530)
			var z := _rng.randf_range(300, 590)
			var height := _rng.randf_range(62, 152)
			var tint := Color("#6f89a4") if z > 420 else Color("#498489")
			var slope := Basis.IDENTITY
			slope.y.x = _rng.randf_range(-0.65, 0.65)
			_g.stamp("peak", Vector3(x, -7, limit + z), Vector3(610, height * 2, 420), tint, slope)
		for i in range(-3, 4):
			if i != 0:
				_sailboat(Vector3(i * 91, -1.45, limit + _rng.randf_range(45, 130)))
	_lighthouse(Vector3(0, 0, -limit - 32))
	_g.finish()


func _sailboat(p: Vector3) -> void:
	_g.box(p, Vector3(12, 1.85, 4), TRIM)
	_g.box(p + Vector3.UP * 8, Vector3(0.26, 16, 0.26), METAL)
	_g.stamp("frond", p + Vector3(-2.6, 8, 0), Vector3(5, 13, 0.5), TRIM)
	_g.stamp("frond", p + Vector3(2.8, 6, 0), Vector3(5.5, 9, 0.5), Color("#ff9351"))


func _lighthouse(p: Vector3) -> void:
	_g.frame = Transform3D(Basis.IDENTITY, p)
	var red := Color("#f34b3a")
	_g.stamp("pole", Vector3.ZERO, Vector3(34, 6, 34), Color("#6e7d83"))
	for i in 26:
		var angle := Basis(Vector3.UP, i * TAU / 26)
		var rock := angle * Vector3(0, 0, _rng.randf_range(15, 19))
		var tilt := angle.rotated(Vector3.RIGHT, _rng.randf_range(0.0, 0.6))
		_g.box(rock, Vector3(5.5, _rng.randf_range(3.5, 7), 5), METAL.lightened(_rng.randf_range(0.05, 0.33)), tilt)
	for i in 5:
		var w := 10.5 - 0.85 * i
		_g.stamp("pole", Vector3.UP * (i * 5.9 + 5.7), Vector3(w, 6, w), TRIM if i % 2 == 0 else red)
		_g.box(Vector3(0, i * 5.9 + 5.7, w * 0.5 - 0.26), Vector3(1.3, 2.8, 0.78), METAL)
	_g.stamp("pole", Vector3.UP * 32.7, Vector3(11, 1.2, 11), METAL)
	_g.stamp("pole", Vector3.UP * 35.2, Vector3(5.65, 4, 5.65), YELLOW)
	for i in 8:
		var turn := Basis(Vector3.UP, TAU * i / 8)
		_g.box(turn * Vector3(0, 35.2, 2.8), Vector3(0.36, 4, 0.36), METAL, turn)
		_g.box(turn * Vector3(0, 33.96, 5.4), Vector3(0.15, 1.4, 0.15), METAL, turn)
		var rail := turn.rotated(Vector3.UP, PI / 8)
		_g.box(rail * Vector3(0, 34.62, 5), Vector3(4.3, 0.18, 0.18), METAL, rail)
	_g.stamp("peak", Vector3.UP * 39.2, Vector3(8, 4, 8), red)
	_g.stamp("pole", Vector3.UP * 42.5, Vector3(0.35, 5, 0.35), METAL)
