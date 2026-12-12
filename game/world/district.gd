## Builds one static, walkable district. N is -Z. All distances are in metres.
extends Node3D

const Kit = preload("res://game/world/district_kit.gd")
const Urban := preload("res://game/world/urban_form.gd")
const Store := preload("res://game/world/store.gd")
const Language := preload("res://game/core/language.gd")
const PAINT := Color("#f7efdc")
const YELLOW := Color("#ffc14a")
const CURB := Color("#f0e3cf")
const CONCRETE := Color("#cdc7b9")
const METAL := Color("#294454")
const TRIM := Color("#fffaea")
const GLASS := Color("#296478")
const PAVEMENT := 0.14
const SIGNAL_CHANNELS := [Color.RED, Color.GREEN, Color.BLUE]

var road_surfaces: Array[ShaderMaterial] = []
var pane_surfaces: Array[ShaderMaterial] = []
var shops: Array[Store] = []
var _tenants := {}
var reflections := preload("res://game/world/street_reflections.gd").new()
var _g: Kit
var _rng := RandomNumberGenerator.new()
var _axes: Array
var _half_road: float
var _sidewalk: float
var _signs: Array[Kit.Signboard] = []
var _hotel_sign: Dictionary
var _lenses: ShaderMaterial
var _phase := Vector2i(2, 0)


func build(config: Dictionary, tenants: Array = []) -> void:
	for profile in tenants:
		_tenants[Vector3i(profile.cell[0], profile.cell[1], profile.corner)] = profile
	_axes = config.axes
	_half_road = config.road_width / 2.0
	_sidewalk = config.sidewalk_width
	_hotel_sign = config.hotel_sign
	_g = Kit.new(self)
	Urban.install(_g)
	_lenses = _g.lenses
	_lenses.set_shader_parameter("phase", _phase)
	_rng.seed = int(config.seed)
	var limit := float(_axes.back()) + _half_road + 2.0
	_roads(limit, config.ramp)
	var towers := {}
	for block in config.blocks:
		# Editing one block should not reshuffle its neighbours.
		_rng.seed = int(config.seed) + int(block.cell[0]) + int(block.cell[1]) * _axes.size()
		_block(block, towers)
	Urban.bridges(_g, towers, config.ramp)
	_rng.seed = int(config.seed)
	_harbour(limit)
	_signs = _g.signs
	pane_surfaces = _g.panes
	_g = null
	set_language("en", Language.font_for("en"))


func set_language(code: String, font: Font) -> void:
	for board in _signs:
		board.localize(code, font)
	for store in shops:
		store.interior.set_language(code, font)


## 0 red, 1 amber, 2 green. Every block shares one material and timing source.
func set_signals(north_south: int, east_west: int) -> void:
	var next := Vector2i(north_south, east_west)
	if next != _phase:
		_phase = next
		if _lenses:
			_lenses.set_shader_parameter("phase", next)


func _roads(limit: float, ramp: Dictionary) -> void:
	_g.begin("Boulevards")
	road_surfaces = _g.roads(limit * 2, _axes)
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
		_g.stamp("paint", Vector3(shoulder, 0, 0), Vector3(0.14, 0.018, length - 9), PAINT)
		_g.stamp("paint", Vector3(0.16, 0, 0), Vector3(0.14, 0.018, length - 9), YELLOW)
		var end := -length * 0.5
		# The kerb stripe stops short of the crossing. Recessed delineators
		# interrupt it at regular intervals on both sides of the road.
		var edge := _half_road - .21
		for offset: float in [5.4, 8.2, 11.0, 13.8, 16.6]:
			_g.stamp("paint", Vector3(edge, .002, end + offset), Vector3(.115, .019, 2.35), Color("c65a40"))
		for j in 8:
			var at := Vector3(shoulder + .16, .017, lerpf(end+6.4, -end-6.4, (j+.5)/8.))
			_g.stamp("aluminum", at, Vector3(.126, .034, .215), Color("8e9190"))
			_g.box(at + Vector3.UP * .012, Vector3(.084, .028, .135), YELLOW)
		var cover := Vector3(shoulder - .87, .005, end + 6.45)
		_g.stamp("ironwork", cover, Vector3.ONE, Color.WHITE, Basis(Vector3.RIGHT, -PI*.5))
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
			_g.stamp("paint", Vector3(x, 0, end + 1.6), Vector3(0.55, 0.02, 2.7), PAINT)
		_g.stamp("paint", Vector3(shoulder * 0.5, 0, end + 4), Vector3(shoulder, 0.02, 0.32), PAINT)
		# Direction arrow in each approach lane.
		var center := Vector3(shoulder * 0.52, 0, end + 13)
		_g.stamp("paint", center, Vector3(0.28, 0.02, 3.6), PAINT)
		for s in [-1, 1]:
			var tilt := Basis(Vector3.UP, s * 0.58)
			_g.stamp("paint", center + Vector3(s * 0.43, 0, -1.3), Vector3(0.3, 0.022, 1.7), PAINT, tilt)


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
	_g.stamp("aluminum", Vector3(0, -.23, 0), Vector3(w, .46, slope), Color("525d65"))
	for i in 8:
		var section := Vector3(0, .004, (i - 3.5) * slope / 8.)
		_g.stamp("aluminum", section, Vector3(w - .85, .015, slope / 8. - .034), Color("495565"))
		for side: float in [-1., 1.]:
			_g.stamp("fixture", section + Vector3.RIGHT * side * (w*.5-.41), Vector3(.061,.05,.68), TRIM)
	for s in [-1, 1]:
		_g.box(Vector3(s * (w * 0.5 - 0.2), 0, 0), Vector3(0.25, 0.04, slope), YELLOW)
		for i in 4:
			var p := Vector3(s * w * 0.17, 0, (i - 1.5) * slope * 0.22)
			_g.box(p, Vector3(w * 0.42, 0.047, 0.66), YELLOW, Basis(Vector3.UP, -s * 0.55))


func _block(spec: Dictionary, towers: Dictionary) -> void:
	var x := int(spec.cell[0])
	var z := int(spec.cell[1])
	var center := Vector3((_axes[x] + _axes[x + 1]) * 0.5, 0, (_axes[z] + _axes[z + 1]) * 0.5)
	var local := Transform3D(Basis.IDENTITY, center)
	_g.begin("Block%d%d" % [x, z])
	_g.frame = local
	var extent := Vector2(_axes[x + 1] - _axes[x], _axes[z + 1] - _axes[z]) * 0.5
	extent -= Vector2.ONE * _half_road
	_pavement(extent)
	var last := _axes.size() - 2
	var waterfront := [z == last, x == last, z == 0, x == 0]
	for corner in 4:
		# Rotate the same local (+X, +Z) corner around the courtyard.
		var edge := extent if corner % 2 == 0 else Vector2(extent.y, extent.x)
		var quadrant := local.rotated_local(Vector3.UP, corner * PI / 2)
		_g.frame = quadrant
		var tenant: Dictionary = _tenants.get(Vector3i(x, z, corner), {})
		_street(edge, corner, waterfront, not tenant.is_empty())
		var width := _rng.randf_range(0.49, 0.66) * edge.x
		var depth := _rng.randf_range(0.46, 0.65) * edge.y
		var pad := _sidewalk + _rng.randf_range(0.6, 2.5)
		width = minf(width, edge.x - pad - 9.5)
		depth = minf(depth, edge.y - pad - 9.5)
		if not tenant.is_empty():
			width = maxf(width, Store.WIDTH + 2.)
			depth = maxf(depth, Store.DEPTH + 1.)
		var location := Vector3(edge.x - pad - width / 2, PAVEMENT, edge.y - pad - depth / 2)
		_g.frame = quadrant.translated_local(location)
		var upper := int(spec.tower_floors[corner]) if spec.has("tower_floors") else 0
		var podium := _building(spec, corner, width, depth, tenant, upper > 0)
		var rise := Urban.DECK + Urban.FLOOR * upper if upper > 0 else 0.
		reflections.add(podium, Color(tenant.get("accent", spec.accent)), rise)
		if upper > 0:
			var envelope := podium
			envelope.size.y += rise
			towers[Vector3i(x, z, corner)] = {"bounds": envelope, "sign": spec.sign}
			_g.frame = quadrant.translated_local(location)
			_g.frame.origin.y = podium.end.y
			Urban.tower(_g, width, depth, upper, (x + 2*z + corner) % 3)
		if corner == int(spec.corner) and spec.style != "hotel":
			_g.frame = quadrant.translated_local(location)
			Urban.blade(_g, width, depth, spec.sign, Color(spec.accent))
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
	_g.stamp("sidewalk", Vector3(0, 0.04, 0), Vector3(2 * extent.x - 1, 0.2, 2 * extent.y - 1), CONCRETE)
	# Small groves grow in the sheltered court inside each block.
	for s in [-1, 1]:
		for t in [-1, 1]:
			var island := Vector3(s * 5.2, PAVEMENT, t * 5.2)
			_tree(island, _rng.randf_range(4.6, 7.2), s == t)


func _street(edge: Vector2, corner: int, waterfront: Array, entrance: bool) -> void:
	var length := 2 * edge.x
	_g.stamp("sidewalk", Vector3(0, -0.025, edge.y - 0.3), Vector3(length - 1.1, 0.14, 0.64), CURB, Basis(Vector3.RIGHT, 0.26))
	_g.stamp("sidewalk", Vector3(edge.x - 0.29, -0.031, edge.y - 0.29), Vector3(0.59, 0.18, 0.59), CURB)
	_g.stamp("sidewalk", Vector3(0, PAVEMENT, edge.y - _sidewalk), Vector3(length - 1.2, 0.017, 0.1), CURB)
	# Directional tactile ribs follow the same 1.6 m inset as the footpath.
	var guide := Vector3(0, PAVEMENT, edge.y - 1.6)
	_g.stamp("detail", guide, Vector3(length - 3.6, .011, .286), Color("ad946c"))
	for lane in range(-1, 2):
		_g.stamp("detail", guide + Vector3(0, .007, lane * .075), Vector3(length - 3.6, .007, .032), Color("d8c598"))
	for side in [-1, 1]:
		var tiles := Vector3(side * (edge.x - 2.39), PAVEMENT, edge.y - 0.85)
		_g.box(tiles, Vector3(2.6, 0.02, 0.44), Color("d59533"))
		for i in 24:
			_g.stamp("detail", tiles + Vector3((i - 11.5) * 0.106, 0.012, 0), Vector3(0.056, 0.014, 0.33), YELLOW)
		var tree := Vector3(edge.x * side * 0.39, PAVEMENT, edge.y - _sidewalk + 0.55)
		_tree(tree, _rng.randf_range(5.7, 8.6), waterfront[corner])
		tree.x = edge.x * side * 0.76
		_tree(tree, _rng.randf_range(6.2, 8.2), waterfront[corner])
	_promenade(edge, entrance)
	# Each street end gets an overhead signal. At a dead end face back
	# towards the district instead of out to sea.
	var base := Vector3(0, PAVEMENT, edge.y - _sidewalk + 0.55)
	_lamp(base)
	_lamp(base + Vector3.RIGHT * (edge.x - 4.8), -1 if waterfront[(corner + 1) % 4] else 1)
	if waterfront[corner]:
		# No block across the street to provide the opposite approach.
		_lamp(base + Vector3.LEFT * (edge.x - _sidewalk - 1.), 1 if waterfront[(corner + 3) % 4] else -1)


func _lamp(p: Vector3, repeater_side := 0) -> void:
	# Roll-formed steel columns with a flared foot and curved brackets.
	var column := CylinderShape3D.new()
	column.height = 6.5
	column.radius = 0.12
	_g.collider(p + Vector3.UP * 3.25, column)
	var steel := Color("626e74")
	_g.stamp("pole", p + Vector3.UP * 2.82, Vector3(.202, 5.64, .202), steel)
	_g.stamp("pole", p + Vector3.UP * .536, Vector3(.31, 1.072, .31), METAL)
	for h: float in [.08, .92, 1.05, 5.61]:
		_g.stamp("pole", p + Vector3.UP * h, Vector3(.334, .074, .334), BRONZE if h == .92 else steel)
	_g.stamp("aluminum", p + Vector3(0, 3.31, -.103), Vector3(.057, 4.45, .047), BRONZE)
	_g.stamp("luminaire", p, Vector3.ONE, steel)
	# Twin inset strips sit just below the underside of the housing.
	for side: float in [-1., 1.]:
		_g.stamp("fixture", p + Vector3(side * .084, 6.984, 3.13), Vector3(.071, .029, 1.12), TRIM)
		_g.stamp("trim", p + Vector3(side * .209, 7.066, 3.14), Vector3(.047, .038, .97), BRONZE)
	if repeater_side == 0:
		return
	_g.stamp("aluminum", p + Vector3(0, 3.88, 0.31), Vector3(0.34, 1.45, 0.15), steel)
	var head := p + Vector3(0, 3.88, .54)
	_g.stamp("aluminum", head, Vector3(.51, 1.45, .49), METAL)
	_g.stamp("trim", head + Vector3.BACK * .247, Vector3(.235, 1.39, .025), GUNMETAL)
	for side: float in [-1., 1.]:
		_g.stamp("trim", head + Vector3.UP * .711 * side, Vector3(.506, .038, .51), BRONZE)
		_signal_face(head + Vector3.RIGHT * .255 * side, side)
	# Pedestrian button and a contrast band.
	_g.stamp("detail", p + Vector3(0, 1.24, 0.14), Vector3(0.19, 0.3, 0.13), Color("ffbd46"))
	_g.stamp("trim", p + Vector3(0, 1.24, 0.22), Vector3(0.11, 0.1, 0.03), METAL)

	# Suspend a repeater above the right-hand lane on the far side of the
	# crossing. This keeps the correct head in the driver's field of view.
	var reach := _sidewalk - .55 + _half_road * (1. - .45 * repeater_side)
	var beam := p + Vector3(0, 6.38, reach * .5)
	_g.stamp("pole", beam, Vector3(.14, reach + .23, .14), steel, Basis(Vector3.RIGHT, PI * .5))
	var brace := Vector2(.66, reach * .45)
	_g.stamp("pole", p + Vector3(0, 6.05, brace.y * .5), Vector3(.115, brace.length(), .115), steel, Basis(Vector3.RIGHT, brace.angle()))
	# Sleeve at the arm joint and a weather cap over the signal body.
	_g.stamp("aluminum", beam + Vector3.BACK * (reach * -.05), Vector3(.183, .169, .31), BRONZE)
	var overhead := p + Vector3(0, 5.61, reach)
	_g.stamp("aluminum", overhead + Vector3.UP * .754, Vector3(.34, .085, .63), BRONZE)
	_g.stamp("aluminum", overhead, Vector3(.27, 1.45, .50), METAL)
	_g.stamp("trim", overhead, Vector3(.06, 1.61, .66), Color("222a32"))
	_signal_face(overhead + Vector3.RIGHT * (.135 * repeater_side), repeater_side)


func _signal_face(center: Vector3, side: float) -> void:
	var turn := Basis(Vector3.BACK, PI / 2 * side)
	var out := Vector3.RIGHT * side
	# One-hot colours encode the three lenses in the shared signal shader.
	for i in 3:
		var lens := center + Vector3.UP * (.46 - i * .46)
		_g.stamp("pole", lens, Vector3(.39, .08, .39), Color("161d21"), turn)
		_g.stamp("pole", lens + out * .038, Vector3(.348, .047, .348), Color("536170"), turn)
		_g.stamp("signal", lens + out * .055, Vector3(.314, .035, .314), SIGNAL_CHANNELS[i], turn)
		for segment in range(-2, 3):
			var visor := Basis(Vector3.RIGHT, segment * .545)
			var at := lens + out * .136 + visor.y * .194
			_g.stamp("trim", at, Vector3(.26, .025, .115), Color("192832"), visor)


func _tree(p: Vector3, height: float, palm: bool) -> void:
	# Recessed planting beds stay flush with the pedestrian path.
	_g.stamp("aluminum", p, Vector3(2.84, .075, 1.26), Color("987556"))
	_g.box(p + Vector3.UP * .023, Vector3(2.74, .045, 1.16), Color("43372b"))
	for side: float in [-1., 1.]:
		_g.stamp("trim", p + Vector3(0, .047, side * .51), Vector3(2.73, .036, .086), METAL)
		for i in 4:
			_g.stamp("detail", p + Vector3(side * (1.01 + i * .098), .05, 0), Vector3(.048, .013, 1.), METAL)
	var trunk := CylinderShape3D.new()
	trunk.height = height
	trunk.radius = 0.22
	_g.collider(p + Vector3.UP * height * 0.5, trunk)
	var phase := _rng.randf_range(0, TAU)
	var spin := Basis(Vector3.UP, phase)
	var bark := Color("887461").darkened(_rng.randf_range(0, 0.25))
	var crown := p + Vector3.UP * height + spin.x * .774
	if palm:
		_g.stamp("trunk", p, Vector3(.43, height, .43), bark, spin)
		_g.stamp("bush", crown - Vector3.UP * .16, Vector3(.67, .75, .67), Color("736443"))
	else:
		# Train the crown away from shop windows, with room beneath the forks.
		var tilt := Basis(Vector3.RIGHT, .082) * spin.scaled(Vector3(1, 1, .69))
		var size := Vector3(height / 7., maxf(.93, height / 8.), height / 7.)
		var foliage := Color("3f7044").lerp(Color("749138"), .5 + .43 * sin(phase))
		_g.stamp("bough", p, size, bark, tilt)
		_g.stamp("canopy", p, size, foliage, tilt)

	# Both species use the same random stream so tree choice cannot move shops.
	for i in 15:
		var length := _rng.randf_range(2.85, 4.25)
		var jitter := _rng.randf_range(-.16, .18)
		var shade := Color("376b43").lerp(Color("93a93e"), _rng.randf())
		var bearing := Basis(Vector3.UP, phase + i * 2.39996)
		if i % 3 == 0:
			var tuft := p + Vector3((i - 6) * .145, .04, (.34 if i == 6 else .13) + jitter)
			_g.stamp("flax", tuft, Vector3(.68, length * .16, .6), shade, bearing)
		if palm:
			var angle := jitter + lerpf(-.88, .79, i / 14.)
			if i > 12:
				shade = shade.lerp(Color("9a7632"), .58)
			var basis := bearing * Basis(Vector3.RIGHT, angle)
			_g.stamp("blades", crown, Vector3.ONE * length, shade, basis)


func _promenade(edge: Vector2, entrance: bool) -> void:
	# A hooded litter bin and a slatted seat share the same bronze trim.
	# Keep their footprints on the building side of the walking line.
	var p := Vector3(edge.x * .16, PAVEMENT, edge.y - _sidewalk + .34)
	_g.stamp("pole", p + Vector3.UP * .435, Vector3(.61, .84, .61), METAL)
	for h: float in [.08, .84]:
		_g.stamp("pole", p + Vector3.UP * h, Vector3(.643, .054, .643), BRONZE)
	_g.stamp("pole", p + Vector3.UP * .861, Vector3(.55, .022, .55), RECESS)
	for side: float in [-1., 1.]:
		_g.stamp("trim", p + Vector3(side * .274, .96, 0), Vector3(.055, .24, .13), BRONZE)
	_g.stamp("pole", p + Vector3.UP * 1.09, Vector3(.655, .075, .655), GUNMETAL)
	_g.stamp("detail", p + Vector3(0, .636, .304), Vector3(.15, .065, .011), Color("6ebcac"))
	p.x = -edge.x * .18
	_g.stamp("aluminum", p + Vector3.UP * .392, Vector3(2.28, .084, .52), GUNMETAL)
	for i in 5:
		var wood := Color("83523a").lerp(Color("b77954"), .5 + .45 * sin(2.4 * i))
		_g.box(p + Vector3(0, .46, -.23 + i * .121), Vector3(2.29, .056, .106), wood)
		if i < 3:
			_g.box(p + Vector3(0, .575 + i * .121, -.237 - i * .021),
					Vector3(2.29, .106, .055), wood, Basis(Vector3.RIGHT, -.17))
	for side: float in [-1., 1.]:
		var foot := p + Vector3.RIGHT * side * .91
		_g.stamp("aluminum", foot + Vector3.UP * .198, Vector3(.10, .41, .42), GUNMETAL, Basis(Vector3.BACK, side * .31))
		_g.stamp("trim", foot + Vector3.UP * .029, Vector3(.35, .058, .49), GUNMETAL)
		var arm := p + Vector3.RIGHT * side * 1.13
		_g.stamp("trim", arm + Vector3(0, .63, -.306), Vector3(.062, .48, .049), GUNMETAL, Basis(Vector3.RIGHT, -.17))
		_g.stamp("trim", arm + Vector3(0, .55, .204), Vector3(.06, .23, .051), GUNMETAL)
		_g.stamp("aluminum", arm + Vector3(0, .65, -.026), Vector3(.083, .05, .536), BRONZE)
	var bench := BoxShape3D.new()
	bench.size = Vector3(2.35, 0.83, 0.61)
	_g.collider(p + Vector3.UP * 0.415, bench)
	p.x = edge.x * (0.33 if entrance else 0.58)
	_g.stamp("pole", p + Vector3.UP * 0.38, Vector3(0.31, 0.76, 0.31), Color("cc4338"))
	_g.stamp("pole", p + Vector3.UP * 0.72, Vector3(0.39, 0.095, 0.39), Color("d85745"))
	_g.stamp("bush", p + Vector3.UP * 0.75, Vector3(0.33, 0.22, 0.33), Color("e95b3f"))
	_g.stamp("pole", p + Vector3.UP * 0.52, Vector3(0.19, 0.64, 0.19), Color("b65435"), Basis(Vector3.BACK, PI / 2))
	_g.stamp("pole", p + Vector3.UP * 0.10, Vector3(0.366, 0.09, 0.366), METAL)


const GUNMETAL := Color("46505a")
const BRONZE := Color("b48a60")
const SATIN := Color("b5b9b6")
const RECESS := Color("212b33")


func _building(spec: Dictionary, corner: int, width: float, depth: float, tenant: Dictionary, tower: bool) -> AABB:
	var site := _g.frame
	var floors := int(spec.floors[corner])
	var height := 4.8 + 3.4 * (floors - 1)
	var wall := Color("b8b7b1").lerp(Color(spec.wall), .18).darkened(_rng.randf_range(0, 0.09))
	var accent := Color(tenant.get("accent", spec.accent))
	var flagship := int(spec.corner) == corner
	var shell := AABB(Vector3(-width * 0.5, 0, -depth * 0.5), Vector3(width, height, depth))
	var store: Store
	if tenant.is_empty():
		_wall(shell.get_center(), shell.size, wall)
	else:
		# Cut the room out of both the mesh and the physics envelope.
		var rear := depth - Store.DEPTH
		var wing := (width - Store.WIDTH) / 2.
		var mid := (depth - Store.DEPTH) / 2.
		_wall(Vector3(0, height/2, -Store.DEPTH/2), Vector3(width, height, rear), wall)
		_wall(Vector3(0, (height+Store.HEIGHT)/2, mid), Vector3(Store.WIDTH, height-Store.HEIGHT, Store.DEPTH), wall)
		for side in [-1., 1.]:
			_wall(Vector3(side*(width-wing)/2, height/2, mid), Vector3(wing, height, Store.DEPTH), wall)
		store = Store.new()
		store.transform = site.translated_local(Vector3.BACK * depth/2)
		add_child(store)
		store.setup(tenant, accent, _g)
		shops.append(store)
	_g.stamp("aluminum", Vector3.UP * height, Vector3(width + 1.2, .34, depth + 1.2), GUNMETAL)
	_g.stamp("aluminum", Vector3.UP * (height + .17), Vector3(width + 1.25, .085, depth + 1.25), SATIN)
	_g.box(Vector3.UP * (height + 0.29), Vector3(width, 0.36, depth), RECESS)
	_g.stamp("wall", Vector3.UP * (height + .48), Vector3(width - 1, .14, depth - 1), Color("9b9b90"))
	if not tower:
		_g.stamp("wall", Vector3(-3, height + 1, 2), Vector3(5, 1.8, 3), wall)
		_g.stamp("aluminum", Vector3(-3, height + 1.96, 2), Vector3(5.32, .17, 3.15), SATIN)
		for i in 3:
			var unit := Vector3(i * 2.6, height + .99, -3)
			_g.stamp("aluminum", unit, Vector3(2, .92, 2), SATIN)
			_g.stamp("pole", unit + Vector3.UP * .48, Vector3(1.45, .09, 1.45), RECESS)
			for j in 6:
				_g.stamp("trim", unit + Vector3(0, .56, 0), Vector3(1.44, .048, .036), SATIN, Basis(Vector3.UP, PI*j/6))
			for j in 4:
				_g.stamp("trim", unit + Vector3(0, .2 - j*.14, 1.), Vector3(1.7, .068, .038), GUNMETAL)
	for face in 4:
		var span := width if face % 2 == 0 else depth
		var offset := depth if face % 2 == 0 else width
		_g.frame = site.rotated_local(Vector3.UP, PI / 2 * face).translated_local(Vector3.BACK * offset / 2)
		var title: Dictionary = spec.sign if flagship and face < 2 else {}
		var entrance := face == 0 and not tenant.is_empty()
		if entrance:
			_front_trim(span, accent, store)
		else:
			var side_display: bool = face == 1 and not tenant.is_empty() and spec.style == "market"
			_shop(span, title, accent, spec.style, side_display)
		if face < 2:
			for side in [-1, 1]:
				if not entrance or span >= Store.WIDTH + 8.:
					_planter(Vector3(side * ((span+Store.WIDTH)/4 if entrance else span*.32), 0, .78), accent)
		_windows(span, floors, spec.style)
		if flagship and spec.style == "hotel" and face < 2 and floors >= 5:
			_hotel_blade(span, face, accent)
	return site * shell


func _hotel_blade(span: float, face: int, accent: Color) -> void:
	# Stagger the two blades along their respective streets so they don't
	# crowd the same corner when seen from the junction.
	var previous := _g.frame
	var side := 1. if face == 0 else -1.
	var p := Vector3(span * .5 - 2.1, 11.4, 2.46)
	for y: float in [-4.64, .0, 4.64]:
		_g.stamp("aluminum", p + Vector3(0, y, -1.65), Vector3(.24, .28, 1.68), GUNMETAL)
	_g.frame = previous.translated_local(p).rotated_local(Vector3.UP, side * PI * .5)
	_g.stamp("aluminum", Vector3.ZERO, Vector3(2.22, 11.2, .46), BRONZE)
	_g.box(Vector3.ZERO, Vector3(2.06, 11., .54), accent.darkened(.29))
	_g.box(Vector3.ZERO, Vector3(2.085, 9.86, .56), RECESS)
	for i in 5:
		_g.stamp("aluminum", Vector3((i - 2) * .36, 0, -.288), Vector3(.095, 9.74, .085), GUNMETAL)
	for side_y: float in [-1., 1.]:
		_g.stamp("fixture", Vector3(0, 4.91 * side_y, .286), Vector3(1.92, .037, .04), TRIM)
	_g.signboard(_hotel_sign, Vector3(0, 0, .31), Vector2(1.72, 9.26), true)
	_g.frame = previous


func _wall(center: Vector3, size: Vector3, color: Color) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_g.collider(center, shape)
	_g.stamp("wall", center, size, color)


func _front_trim(span: float, accent: Color, store: Store) -> void:
	var wing := (span - Store.WIDTH) * .5
	for side: float in [-1., 1.]:
		var x: float = (span - wing) * .5 * side
		_g.stamp("aluminum", Vector3(x, 3.96, .13), Vector3(wing, 1.38, .45), GUNMETAL)
		_g.stamp("aluminum", Vector3(x, 4.67, .31), Vector3(wing, .10, .32), SATIN)
		_g.box(Vector3(x, 3.48, .36), Vector3(wing, .18, .06), accent)
		_g.stamp("fixture", Vector3(x, 3.25, .22), Vector3(wing, .045, .08), TRIM)
		_g.box(Vector3(x, 1.6, .04), Vector3(wing, 3.2, .12), RECESS)
		var blades := maxi(1, roundi(wing / .32))
		for i in blades:
			var fin: float = side * (Store.WIDTH*.5 + (i + .5) * wing / blades)
			_g.stamp("aluminum", Vector3(fin, 1.6, .19), Vector3(.09, 3.2, .24),
				BRONZE if i % 5 < 3 else SATIN, Basis(Vector3.UP, side * .47))
		if wing >= 3.2:
			# Point back to the actual open doorway, clear of the display glass.
			var panel := Vector3(side * (span * .5 - 1.46), 2.01, .36)
			_g.stamp("aluminum", panel, Vector3(1.87, 2.47, .12), BRONZE)
			_g.box(panel + Vector3.BACK * .06, Vector3(1.76, 2.38, .045), accent)
			_g.stamp("fixture", panel + Vector3(0, 1.16, .088), Vector3(1.71, .046, .032), TRIM)
			store.interior.emblem(_g, panel + Vector3(0, .29, .115), 1.13)
			_chevrons(panel + Vector3(0, -.72, .093), side)


func _chevrons(p: Vector3, side: float) -> void:
	for i in range(-1, 2):
		for y: float in [-1., 1.]:
			_g.stamp("fixture", p + Vector3(i * .37, y * .105, 0), Vector3(.32, .077, .037),
				TRIM, Basis(Vector3.BACK, side * y * PI * .25))


func _planter(p: Vector3, accent: Color) -> void:
	_wall(p + Vector3.UP * 0.31, Vector3(3.6, 0.62, 0.84), Color("a8aaa4"))
	_g.stamp("aluminum", p + Vector3.UP * .54, Vector3(3.63, .09, .87), BRONZE.lerp(accent, .18))
	_g.stamp("aluminum", p + Vector3.UP * .075, Vector3(3.61, .15, .86), GUNMETAL)
	_g.stamp("detail", p + Vector3.UP * 0.63, Vector3(3.49, 0.034, 0.76), Color("3f2d23"))
	_g.stamp("canopy", p + Vector3.UP * .025, Vector3(.57, .125, .145), Color("638345"))
	for i in 5:
		var bush := p + Vector3((i - 2) * .7, .62, .124 * cos(i * PI))
		var color := Color("4e803f").lerp(Color("acc558"), _rng.randf())
		_g.stamp("flax", bush, Vector3(1.06, _rng.randf_range(0.74, 1.32), 0.96), color, Basis(Vector3.UP, i * 1.6))


func _shop(span: float, title: Dictionary, accent: Color, style: String, side_display: bool) -> void:
	var panels := roundi(span / 2.6)
	# Alpha selects merchandising, a lobby counter, artwork or Venetian blinds.
	var glass := Color(GLASS, {"market": 0.12, "hotel": 0.36, "studio": 0.62, "flats": 0.87}[style])
	var step := (span - 0.9) / panels
	_g.stamp("aluminum", Vector3(0, 1.78, 0.068), Vector3(span - 0.5, 3.4, 0.15), RECESS)
	_g.box(Vector3(0, 0.11, 0.29), Vector3(span - 0.24, 0.22, 0.61), Color("a5a59f"))
	for i in panels:
		var x := (i - (panels - 1) * 0.5) * step
		_g.stamp("shop", Vector3(x, 1.76, 0.165), Vector3(step - 0.11, 3.02, 1.0), glass)
		_g.stamp("aluminum", Vector3(x, 2.68, 0.223), Vector3(step, 0.079, 0.09), GUNMETAL)
		_g.stamp("trim", Vector3(x, 1.27, 0.218), Vector3(step - 0.16, 0.032, 0.027), TRIM)
		_g.stamp("trim", Vector3(x, 1.34, 0.218), Vector3(step - 0.16, 0.018, 0.027), TRIM)
		_g.stamp("trim", Vector3(x + step * 0.5, 1.76, 0.20), Vector3(0.105, 3.07, 0.17), GUNMETAL)
		if i % 3 == 0:
			_g.box(Vector3(x - step * 0.5, 1.77, 0.12), Vector3(0.26, 3.54, 0.44), Color("d5cbbd"))
	# From the other street the real entrance is around the left corner.
	# Keep this face a window display instead of drawing a second door.
	if side_display:
		_chevrons(Vector3(-span * .37, 3.98, .493), 1.)
	else:
		_g.stamp("aluminum", Vector3(0, 1.31, 0.286), Vector3(2.65, 2.62, 0.16), RECESS)
	for side: float in [-1.0, 1.0]:
		if not side_display:
			_g.stamp("shop", Vector3(side * 0.62, 1.35, 0.38), Vector3(1.16, 2.25, 1.0), glass)
			_g.stamp("trim", Vector3(side * 0.18, 1.2, 0.47), Vector3(0.05, 0.73, 0.052), TRIM)
			_g.stamp("trim", Vector3(side * 0.62, 0.26, 0.40), Vector3(1.16, 0.17, 0.02), Color("8d908c"))
		_g.box(Vector3(side * (span * 0.5 - 0.19), 1.81, 0.15), Vector3(0.44, 3.62, 0.49), Color("cabfae"))
	# Each tenancy occupies a recessed tray inside the continuous metal cornice.
	var named := not title.is_empty()
	var tray := accent.darkened(.26) if named else RECESS.lerp(accent, .18)
	_g.stamp("aluminum", Vector3(0, 3.96, .13), Vector3(span + .6, 1.38, .45), GUNMETAL)
	_g.stamp("aluminum", Vector3(0, 4.67, .32), Vector3(span + .7, .1, .34), SATIN)
	var width := minf(span - 4., 13.) if named else span * .45
	_g.box(Vector3(0, 3.96, .359), Vector3(width, 1.24, .086), tray)
	for side: float in [-1., 1.]:
		var end := (span + .6 - width) * .5
		_g.stamp("aluminum", Vector3((width + end) * .5 * side, 3.96, .39), Vector3(end, 1.24, .075), RECESS)
		_g.stamp("aluminum", Vector3(width * .5 * side, 3.96, .434), Vector3(.075, 1.27, .14), BRONZE)
		_g.box(Vector3((span * .5 - .42) * side, 3.96, .438), Vector3(.94, 1.235, .06), tray)
		for i in 4:
			var x := (width * .5 + .32 + i * .17) * side
			_g.stamp("trim", Vector3(x, 3.96, .45), Vector3(.066, 1.2, .088), BRONZE)
	if named:
		_g.signboard(title, Vector3(0, 3.98, .45), Vector2(width - .5, 1.07))
	_marquee(span, panels, style == "market", accent)


func _marquee(span: float, panels: int, market: bool, accent: Color) -> void:
	# Folded sunshade cassettes and a recessed linear luminaire. Market bays
	# retain their deeper, lower awning and its existing collision envelope.
	if market:
		var awning := BoxShape3D.new()
		awning.size = Vector3(span - .8, .82, 1.96)
		_g.collider(Vector3(0, 3.03, .98), awning)
	var width := span - .8 if market else span
	var reach := 1.91 if market else 1.48
	var high := 3.23 if market else 3.19
	var fall := .39 if market else .06
	var slope := Basis(Vector3.RIGHT, atan2(fall, reach))
	var step := width / panels
	var tip := Vector3(0, high - fall, reach)
	_g.stamp("aluminum", tip, Vector3(width, .265, .098), GUNMETAL)
	_g.stamp("aluminum", tip + Vector3(0, .076, .05), Vector3(width, .065, .035), BRONZE)
	_g.stamp("fixture", tip + Vector3(0, -.132, -.033), Vector3(width - .32, .034, .042), TRIM)
	for i in panels:
		var x := (i - (panels - 1) * .5) * step
		var center := Vector3(x, high - fall * .5, reach * .5)
		_g.stamp("aluminum", center, Vector3(step - .017, .146, Vector2(reach, fall).length()), GUNMETAL, slope)
		_g.stamp("trim", center + Vector3(-step * .5, -.086, 0), Vector3(.057, .117, reach), SATIN, slope)
		if i % 3 == 0:
			_g.box(tip + Vector3(x, -.026, .053), Vector3(step - .04, .102, .027), accent)
		_g.stamp("fixture", center + slope * Vector3(0, -.08, .21), Vector3(.39, .027, .1), TRIM, slope)


func _windows(span: float, floors: int, style: String) -> void:
	if floors <= 1:
		return
	var count := roundi(span / 4.0)
	var step := (span - 1.55) / count
	var glass := style == "studio"
	var terrace := style == "hotel"
	var width := step - .12 if glass else step * .88
	var height := 3.04 if glass else 2.63
	var run := 3.4 * (floors - 1)
	for side: float in [-1., 1.]:
		var edge := Vector3(side * (span * .5 - .19), 4.8 + run * .5, .146)
		_g.stamp("aluminum", edge, Vector3(.52, run, .35), GUNMETAL)
		_g.stamp("aluminum", edge + Vector3(side * .12, 0, .186), Vector3(.095, run, .052), SATIN)
	for row in range(1, floors):
		var y := 3.0 + 3.4 * row
		for i in count:
			var x := (i - (count - 1) * .5) * step
			var tint := GLASS.lightened(_rng.randf_range(.0, .19))
			_g.stamp("aluminum", Vector3(x, y, .04), Vector3(width + .12, height + .22, .16), RECESS)
			_g.stamp("pane", Vector3(x, y, .143), Vector3(width, height, 1.), tint)
			_g.stamp("aluminum", Vector3(x, y, .19), Vector3(.07, height, .11), GUNMETAL)
			_g.stamp("trim", Vector3(x, y + height * .32, .19), Vector3(width, .056, .11), GUNMETAL)
			if glass:
				_g.stamp("aluminum", Vector3(x + step * .5, y, .23), Vector3(.126, 3.35, .39), SATIN)
			elif terrace:
				_g.stamp("aluminum", Vector3(x + step * .5, y, .50), Vector3(.13, 3.1, 1.16), GUNMETAL)
				_g.stamp("fixture", Vector3(x, y + 1.68, .85), Vector3(.26, .075, .13), TRIM)
			elif style == "flats" and i % 2 == 0:
				_balcony(Vector3(x, y - 1.4, 0), step * .96, BRONZE)
			else:
				# Small banks of pivoting bronze fins give the street a varied
				# silhouette without obscuring an entire glazed facade.
				var side := 1. if (i + row) % 2 else -1.
				var shade := Basis(Vector3.UP, .52 * side)
				for j in 3:
					var fin := Vector3(x + side * (width * .5 - j * .23), y, .47)
					_g.stamp("aluminum", fin, Vector3(.076, 2.98, .58), BRONZE, shade)
		if terrace:
			var lip := SATIN if row % 3 == 1 else GUNMETAL
			_balcony(Vector3(0, y - 1.41, 0), span, lip)
			_round_corner(Vector3(span * .5, y - 1.41, 0), lip)
		elif glass:
			_g.stamp("aluminum", Vector3(0, y + 1.57, .11), Vector3(span, .24, .54), GUNMETAL)
			# Exposed V braces between paired storeys.
			for side: float in [-1., 1.]:
				var direction := side if row % 2 else -side
				var at := Vector3(span * .293 * side, y + .04, .52)
				var tilt := Basis(Vector3.BACK, atan2(step, 3.4) * direction)
				_g.stamp("aluminum", at, Vector3(.34, Vector2(step, 3.4).length(), .32), SATIN, tilt)
				_g.stamp("trim", at + Vector3.BACK * .163, Vector3(.13, Vector2(step, 3.4).length(), .021), GUNMETAL, tilt)
		else:
			_g.stamp("aluminum", Vector3(0, y + 1.54, .37), Vector3(span, .21, .88), GUNMETAL)
			_g.stamp("aluminum", Vector3(0, y - 1.41, .25), Vector3(span, .165, .59), SATIN)


func _balcony(p: Vector3, width: float, lip: Color) -> void:
	_g.box(p + Vector3(0, 0, .54), Vector3(width, .26, 1.38), RECESS)
	_g.stamp("aluminum", p + Vector3(0, .035, 1.22), Vector3(width, .34, .12), lip)
	for h: float in [.43, .68, .93]:
		_g.stamp("trim", p + Vector3(0, h, 1.15), Vector3(width, .042, .044), GUNMETAL)
	_g.stamp("aluminum", p + Vector3(0, 1.07, 1.15), Vector3(width, .073, .091), BRONZE)
	var posts := maxi(2, roundi(width / 1.45))
	for i in posts + 1:
		var x := lerpf(.07 - width * .5, width * .5 - .07, float(i) / posts)
		_g.stamp("trim", p + Vector3(x, .58, 1.15), Vector3(.06, .95, .055), GUNMETAL)


func _round_corner(p: Vector3, lip: Color) -> void:
	# A quarter turn meets the next elevation at the same radius and height.
	_g.stamp("pole", p, Vector3(2.42, .24, 2.42), RECESS)
	for i in 4:
		var turn := Basis(Vector3.UP, (i + .5) * PI / 8.)
		_g.stamp("aluminum", p + turn.z * 1.22 + Vector3.UP * .035, Vector3(.51, .34, .12), lip, turn)
		_g.stamp("aluminum", p + turn.z * 1.15 + Vector3.UP * 1.07, Vector3(.48, .073, .091), BRONZE, turn)
		for h: float in [.43, .68, .93]:
			_g.stamp("trim", p + turn.z * 1.15 + Vector3.UP * h, Vector3(.47, .042, .044), GUNMETAL, turn)


func _harbour(limit: float) -> void:
	_g.begin("Harbour")
	var ocean := 2 * (limit + 900)
	_g.stamp("sea", Vector3(0, -2.1, 0), Vector3(ocean, 1, ocean), Color.WHITE)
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
		# Offset each skyline so the marina and lighthouse stay visible between towers.
		var headland := _g.frame
		var shift := 94.0 if side % 2 == 0 else 6.0
		_skyline(headland, Vector3(-188 + shift, 0, limit + 193), side != 0)
		_skyline(headland, Vector3(189 - shift * 0.65, 0, limit + 237), side == 0)
		_g.frame = headland
		for i in range(-3, 4):
			if i != 0:
				_sailboat(Vector3(i * 91, -1.45, limit + _rng.randf_range(45, 130)))
	_g.ridgeline(limit)
	_lighthouse(Vector3(0, 0, -limit - 32))
	_g.finish()


func _skyline(bay: Transform3D, center: Vector3, high_rise: bool) -> void:
	_g.frame = bay.translated_local(center)
	var coast := _g.frame
	_g.box(Vector3.ZERO, Vector3(215, 5.5, 122), Color("65727a"))
	_g.box(Vector3(0, 2.8, -59), Vector3(216, 0.95, 6), Color("b0aa93"))
	for i in range(-8, 9):
		_g.box(Vector3(i * 13.0, 0.8, -61.3), Vector3(1.2, 4.75, 1.2), METAL)
		_g.box(Vector3(i * 13.0, 5.2, -56.0), Vector3(10.0, 4.8, 9.0), Color("959591"))
		_g.box(Vector3(i * 13.0, 7.73, -56.0), Vector3(10.65, 0.2, 9.35), TRIM)
		_g.box(Vector3(i * 13.0, 5.36, -60.61), Vector3(8.7, 2.34, 0.48), METAL)
	for row in 2:
		for i in range(-3, 4):
			if _rng.randf() > 0.95 and abs(i) < 3:
				continue
			var x := i * 29.0 + _rng.randf_range(-3, 3)
			var z := row * 52.0 - 26.0 + _rng.randf_range(-6, 6)
			var limit := 116.0 if high_rise else 57.0
			var h := _rng.randf_range(26.0, limit) * (1.2 - 0.15 * absf(i))
			if i == 2 and row == 1 and high_rise:
				h = 117.0
			if i == -3 and row == 0 and not high_rise:
				h = 82.0
			if i == -2 and row == 1 and not high_rise:
				h = 93.0
			var w := _rng.randf_range(16.0, 26.0)
			var d := _rng.randf_range(22.0, 32.0)
			_g.frame = coast.translated_local(Vector3(x, 2.5, z))
			var base := Color("435c6c").lerp(Color("c3b9ab"), _rng.randf())
			if (i + row) % 3 == 0:
				_g.stamp("curtain", Vector3.UP * h * .5, Vector3(w, h, d), base)
				for j in 4:
					_g.stamp("cladding", Vector3.UP * h * ((j+1) * .25), Vector3(w+.82, 1.2, d+.82), SATIN)
				_g.stamp("cladding", Vector3.UP * (h + 2.), Vector3(w*.78, 3.4, d*.79), GUNMETAL)
				continue
			_g.stamp("towers", Vector3.UP * h * 0.5, Vector3(w, h, d), base)
			_g.stamp("towers", Vector3(3, h * 0.4, 3), Vector3(w * 0.93, h * 0.8, d * 1.03), base.darkened(0.16))
			_g.box(Vector3.UP * h, Vector3(w + 0.78, 1.38, d + 0.78), TRIM)
			_g.box(Vector3.UP * (h + 1.6), Vector3(w * 0.7, 2.7, d * 0.6), base)
			if h > 83:
				_g.stamp("towers", Vector3.UP * (h + 5), Vector3(w * 0.74, 10, d * 0.68), base)
				_g.box(Vector3.UP * (h + 10), Vector3(w * 0.79, 1.0, d * 0.73), TRIM)
				_g.box(Vector3.UP * (h + 16), Vector3(0.62, 14, 0.62), METAL)


func _sailboat(p: Vector3) -> void:
	var bay := _g.frame
	_g.frame = bay.translated_local(p).rotated_local(Vector3.UP, _rng.randf_range(-0.59, 0.59))
	var canvas := TRIM.lerp(Color("da7336"), _rng.randf())
	_g.stamp("hull", Vector3.ZERO, Vector3(13, 1.88, 4.15), TRIM)
	_g.box(Vector3(-1, 1.04, 0), Vector3(4, 0.62, 2.5), TRIM)
	_g.box(Vector3(-1, 1.17, 0), Vector3(3.66, 0.17, 2.55), GLASS)
	_g.stamp("pole", Vector3(0, 8, 0), Vector3(0.145, 16, 0.145), METAL)
	_g.box(Vector3(-2.71, 2.2, 0), Vector3(5.65, 0.09, 0.12), METAL)
	_g.stamp("sail", Vector3(-0.13, 2.26, 0), Vector3(5.5, 13, 1.5), TRIM, Basis(Vector3.UP, PI))
	_g.stamp("sail", Vector3(0.19, 1.75, 0), Vector3(6, 11, 2.6), canvas)
	_g.frame = bay


func _lighthouse(p: Vector3) -> void:
	_g.frame = Transform3D(Basis.IDENTITY, p)
	var red := Color("ce392b")
	var bone := Color("eee2d1")
	_g.stamp("masonry", Vector3.ZERO, Vector3(34, 6, 34), Color("81786f"))
	for i in 68:
		var angle := Basis(Vector3.UP, i * 2.39996)
		var rock := angle * Vector3(0, 0, _rng.randf_range(15, 21))
		var tilt := angle.rotated(Vector3.RIGHT, _rng.randf_range(-0.55, 0.6))
		var scale := _rng.randf_range(4.7, 7.4)
		var shade := Color("4f4741").lerp(Color("817e74"), _rng.randf())
		_g.stamp("basalt", rock, Vector3(scale, _rng.randf_range(4.5, 8), scale), shade, tilt)
	_g.stamp("masonry", Vector3.UP * 3.35, Vector3(12.6, 1.9, 12.6), METAL)
	for i in 5:
		var w := 10.5 * pow(0.918, i)
		var y := i * 5.9 + 5.7
		_g.stamp("masonry", Vector3.UP * y, Vector3(w, 6, w), bone if i % 2 == 0 else red)
		_g.stamp("pole", Vector3.UP * (y + 2.85), Vector3(w * 0.94, 0.14, w * 0.94), bone)
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			var window := Vector3(0, y, w * 0.48)
			_g.box(turn * window, Vector3(1.27, 2.71, 0.42), bone, turn)
			_g.box(turn * (window + Vector3.BACK * 0.21), Vector3(1.04, 2.5, 0.13), METAL, turn)
			_g.box(turn * (window + Vector3.BACK * 0.29), Vector3(0.062, 2.5, 0.08), bone, turn)
			_g.box(turn * (window + Vector3(0, 0.32, 0.29)), Vector3(1.01, 0.08, 0.08), bone, turn)
			_g.box(turn * (window + Vector3(0, -1.35, 0.09)), Vector3(1.56, 0.18, 0.63), bone, turn)
	_g.stamp("pole", Vector3.UP * 32.1, Vector3(9.0, 0.72, 9.0), bone)
	_g.stamp("pole", Vector3.UP * 32.7, Vector3(11, 0.67, 11), METAL)
	_g.stamp("pole", Vector3.UP * 33.26, Vector3(6.9, 0.62, 6.9), red)
	_g.stamp("pole", Vector3.UP * 35.2, Vector3(5.65, 4, 5.65), YELLOW)
	_g.stamp("fixture", Vector3.UP * 35.2, Vector3(5.2, 3.9, 5.2), TRIM)
	_g.stamp("pole", Vector3.UP * 37.18, Vector3(7.7, 0.37, 7.7), METAL)
	for i in 16:
		var turn := Basis(Vector3.UP, TAU * i / 16)
		if i % 2 == 0:
			_g.box(turn * Vector3(0, 35.2, 2.96), Vector3(0.21, 4, 0.21), METAL, turn)
		_g.box(turn * Vector3(0, 33.8, 5.34), Vector3(0.11, 1.63, 0.11), METAL, turn)
		var rail := turn.rotated(Vector3.UP, PI / 16)
		for h: float in [33.81, 34.56]:
			_g.box(rail * Vector3(0, h, 5.25), Vector3(2.15, 0.115, 0.115), METAL, rail)
	_g.stamp("peak", Vector3.UP * 39.2, Vector3(8, 4, 8), red)
	_g.stamp("pole", Vector3.UP * 42.5, Vector3(0.2, 5, 0.2), METAL)
