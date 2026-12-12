extends RefCounted
## Fixed structure and practical lighting for the APEX tuning bay.
## All coordinates in metres relative to the street threshold.

const Kit := preload("res://game/world/district_kit.gd")
const SURFACE := preload("res://game/world/garage_surface.gdshader")
const FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const BLACK := Color("171d21")
const IRON := Color("465056")
const STEEL := Color("9eacaf")
const PAPER := Color("edf1ed")
const TEAL := Color("03858a")
const MINT := Color("55e3cb")
const SAFETY := Color("f6ab30")
const AXIS := Basis(Vector3.RIGHT, PI * .5)


static func fixtures(g: Kit) -> void:
	# District supplies the solid building around this interior.
	_skin(g, Vector3(0, .015, -6), Vector2(14, 12), AXIS.inverse(), true, false)
	_skin(g, Vector3(0, 2.1, -11.91), Vector2(14, 4.2), Basis.IDENTITY, false, true)
	g.box(Vector3(0, 4.15, -6), Vector3(14, .09, 12), IRON)
	g.box(Vector3(0, 3.66, -.06), Vector3(14, 1.1, .12), BLACK)
	g.stamp("aluminum", Vector3(0, 4.67, .31), Vector3(14, .10, .32), IRON)
	for side: float in [-1., 1.]:
		_skin(g, Vector3(6.91*side, 2.1, -6), Vector2(12, 4.2), Basis(Vector3.UP, -side*PI*.5), false, false)
		g.box(Vector3(6.88*side, 1.6, 0), Vector3(.24, 3.2, .38), IRON)
		g.stamp("aluminum", Vector3(6.87*side, .11, -6), Vector3(.09, .22, 11.8), IRON)
		_drain(g, side*2.18)
	_ceiling(g)
	_reception(g)
	_back_wall(g)


static func _skin(g: Kit, p: Vector3, size: Vector2, turn: Basis, slab: bool, rear: bool) -> void:
	var panel := QuadMesh.new()
	panel.size = size
	var material := g._shader(SURFACE)
	material.set_shader_parameter("slab", slab)
	material.set_shader_parameter("rear", rear)
	panel.material = material
	var surface := MeshInstance3D.new()
	surface.mesh = panel
	surface.transform = Transform3D(turn, p)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g._body.add_child(surface)


static func _drain(g: Kit, x: float) -> void:
	g.stamp("detail", Vector3(x, .018, -4.28), Vector3(.225, .005, 7.44), BLACK)
	for edge: float in [-.106, .106]:
		g.stamp("trim", Vector3(x+edge, .021, -4.28), Vector3(.017, .009, 7.45), STEEL)
	for i in 12:
		var z := -.56 - i*.62
		g.stamp("trim", Vector3(x, .02, z), Vector3(.208, .01, .044), IRON)
		for j in 10:
			g.stamp("trim", Vector3(x, .021, z - .036 - .061*j), Vector3(.2, .008, .024), STEEL)


static func _ceiling(g: Kit) -> void:
	# Ribbed deck, open-web joists and suspended ductwork.
	for i in 43:
		g.stamp("trim", Vector3((i-21)*.32, 4.084, -6), Vector3(.064, .058, 11.9), BLACK)
	for z: float in [-.67, -4.19, -8.65, -11.48]:
		for y: float in [3.774, 4.041]:
			g.stamp("aluminum", Vector3(0, y, z), Vector3(13.91, .072, .146), IRON)
		for i in 24:
			var turn := Basis(Vector3.BACK, .46 if i%2 else -.46)
			g.stamp("trim", Vector3((i-11.5)*.57, 3.91, z), Vector3(.63, .056, .062), STEEL, turn)
	for side: float in [-1., 1.]:
		var duct := Vector3(side*5.99, 3.46, -6)
		g.stamp("pole", duct, Vector3(.49, 11.79, .49), STEEL, AXIS)
		for i in 28:
			g.stamp("pole", duct+Vector3.BACK*(i-13.5)*.42, Vector3(.50, .018, .50), IRON, AXIS)
		for i in 5:
			var ring := duct+Vector3.BACK*(i-2)*2.44
			g.stamp("pole", ring, Vector3(.526, .068, .526), BLACK, AXIS)
			g.stamp("trim", ring+Vector3.UP*.44, Vector3(.054, .42, .054), STEEL)
		for i in 3:
			var x := side*(3.24+i*.14)
			var paint := Color("bc5226") if i==0 else STEEL
			g.stamp("pole", Vector3(x, 3.67, -6), Vector3(.076, 11.87, .076), paint, AXIS)
			for j in 5:
				g.stamp("pole", Vector3(x, 3.67, -1.-j*2.38), Vector3(.096, .082, .096), BLACK, AXIS)
		for x: float in [1.59, 4.64]:
			for z: float in [-2.39, -6.9]:
				_housing(g, Vector3(x*side, 3.54, z), Basis.IDENTITY)
		_housing(g, Vector3(1.91*side, 3.54, -9.64), Basis(Vector3.UP, PI*.5))


static func _housing(g: Kit, p: Vector3, turn: Basis) -> void:
	for side: float in [-1., 1.]:
		g.stamp("trim", p+turn.z*1.18*side+Vector3.UP*.28, Vector3(.017, .56, .017), STEEL)
	g.stamp("aluminum", p, Vector3(.45, .112, 3.12), IRON, turn)
	g.stamp("detail", p-Vector3.UP*.058, Vector3(.41, .013, 3.02), BLACK, turn)


static func _reception(g: Kit) -> void:
	# Recessed toe-kick and modular powder-coated fronts. The worktop is
	# 1.04 m high, shared by the permanent desk and the loose desktop stock.
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(7.6, 1.04, 1.10)
	g.collider(Vector3(0, .52, -9.8), bounds)
	g.box(Vector3(0, .097, -9.8), Vector3(7.31, .19, .89), BLACK)
	g.box(Vector3(0, .56, -9.8), Vector3(7.48, .81, .996), BLACK)
	g.stamp("aluminum", Vector3(0, .946, -9.8), Vector3(7.56, .067, 1.08), STEEL)
	g.box(Vector3(0, 1.007, -9.8), Vector3(7.60, .066, 1.10), Color("485157"))
	for i in 10:
		var x := (i-4.5)*.745
		g.stamp("aluminum", Vector3(x, .53, -9.285), Vector3(.733, .70, .043), IRON)
		for s: float in [-1., 1.]:
			for y: float in [.235, .825]:
				g.stamp("pole", Vector3(x+s*.31, y, -9.262), Vector3(.018, .009, .018), STEEL, AXIS)
		if i in [4, 5]:
			continue
		for j in 9:
			g.stamp("trim", Vector3(x+(j-4)*.06, .568, -9.261), Vector3(.027, .39, .012), BLACK)
	g.box(Vector3(0, .27, -9.255), Vector3(7.47, .048, .022), TEAL)
	_word(g, "S E R V I C E", Vector3(0, .54, -9.243), .246, PAPER)
	for i in 3:
		g.stamp("aluminum", Vector3(-.81-i*.112, .546, -9.251), Vector3(.067, .19, .02), SAFETY, Basis(Vector3.BACK, -.48))


static func _word(g: Kit, title: String, p: Vector3, height: float, ink: Color) -> void:
	var letters := TextMesh.new()
	letters.font = FONT
	letters.font_size = 96
	letters.pixel_size = height/96.
	letters.text = title
	letters.depth = height*.052
	var finish := StandardMaterial3D.new()
	finish.albedo_color = ink
	finish.metallic = .16
	finish.roughness = .42
	letters.material = finish
	var sign := MeshInstance3D.new()
	sign.mesh = letters
	sign.position = p
	sign.visibility_range_end = 38.
	g._body.add_child(sign)


static func _back_wall(g: Kit) -> void:
	g.stamp("aluminum", Vector3(0, .114, -11.86), Vector3(13.81, .22, .084), IRON)
	_word(g, "APEX", Vector3(-.18, 2.72, -11.79), 1.23, PAPER)
	_word(g, "M O T O R S P O R T", Vector3(-.18, 2.08, -11.824), .272, PAPER)
	for i in 3:
		var p := Vector3(-1.65-i*.224, 2.72, -11.79)
		g.box(p, Vector3(.133, .90, .054), SAFETY if i==0 else TEAL, Basis(Vector3.BACK, -.275))
	# Slotted service panels and a dedicated bay marker.
	for s: float in [-1., 1.]:
		g.stamp("aluminum", Vector3(s*4.06, 1.86, -11.86), Vector3(.115, 3.69, .105), IRON)
		for i in 11:
			g.stamp("trim", Vector3((2.97+.083*i)*s, 1.9, -11.862), Vector3(.039, 3.27, .075), IRON)
	g.box(Vector3(5.39, 1.89, -11.798), Vector3(1.88, 3.19, .113), TEAL)
	_word(g, "B A Y", Vector3(5.39, 2.92, -11.706), .32, PAPER)
	_word(g, "01", Vector3(5.39, 2.07, -11.692), 1.60, PAPER)
	for i in 7:
		g.box(Vector3(4.785+i*.2, .79, -11.726), Vector3(.098, .36, .017), BLACK, Basis(Vector3.BACK, -.49))
	# Steel staff door with kick plate, narrow vision panel and closer.
	g.box(Vector3(-5.43, 1.27, -11.812), Vector3(1.52, 2.54, .194), BLACK)
	g.stamp("aluminum", Vector3(-5.43, 1.216, -11.699), Vector3(1.32, 2.426, .059), IRON)
	g.stamp("aluminum", Vector3(-5.43, .173, -11.663), Vector3(1.27, .28, .015), STEEL)
	g.box(Vector3(-5.05, 1.683, -11.655), Vector3(.32, .91, .028), BLACK)
	g.stamp("trim", Vector3(-5.05, 1.683, -11.631), Vector3(.239, .844, .021), Color("47767c"))
	g.stamp("aluminum", Vector3(-5.43, .995, -11.62), Vector3(1.12, .081, .131), STEEL)
	g.box(Vector3(-5.841, 2.309, -11.60), Vector3(.365, .09, .135), BLACK)
	g.box(Vector3(-5.43, 2.82, -11.807), Vector3(.802, .33, .16), TEAL)
	_word(g, "STAFF", Vector3(-5.43, 2.82, -11.70), .262, PAPER)


static func lighting(g: Kit) -> void:
	for key in ["garage_led", "garage_strip"]:
		var led := g._surface(.43, .03)
		led.emission_enabled = true
		led.emission = Color("def2ff") if key == "garage_led" else MINT
		led.emission_energy_multiplier = 3.65 if key == "garage_led" else 2.35
		g._add(key, BoxMesh.new(), led)
	for side: float in [-1., 1.]:
		for x: float in [1.59, 4.64]:
			for z: float in [-2.39, -6.9]:
				for offset: float in [-.103, .103]:
					g.stamp("garage_led", Vector3(x*side+offset, 3.47, z), Vector3(.101, .03, 2.92), Color("e3f5ff"))
		for offset: float in [-.103, .103]:
			g.stamp("fixture", Vector3(1.91*side, 3.47, -9.64+offset), Vector3(2.92, .03, .101), PAPER)
		g.stamp("garage_strip", Vector3(4.06*side, 1.91, -11.795), Vector3(.043, 3.31, .023), MINT)
		_fill(g, Vector3(side*4.83, 2.83, -4.52), Color("d4edff"), 3., 5.45)
	g.stamp("garage_strip", Vector3(0, .90, -9.245), Vector3(7.49, .019, .011), MINT)
	_fill(g, Vector3(.88, 2.75, -9.42), Color("fff1dd"), 3., 5.8)
	_spot(g, Vector3(-1.59, 3.38, -2.39), Vector3(.31, .41, -4.71), Color("fff3dd"), 6.75)
	_spot(g, Vector3(1.59, 3.38, -6.9), Vector3(-.38, .69, -4.61), Color("d1e7ff"), 6.24)
	_spot(g, Vector3(-2.46, 3.38, -9.48), Vector3(-1.15, 1.56, -10.8), Color("ffefe3"), 3.3)


static func _fill(g: Kit, at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var fill := OmniLight3D.new()
	fill.omni_range = reach
	fill.omni_attenuation = 1.15
	_lamp(g, fill, at, tint, energy)


static func _spot(g: Kit, at: Vector3, aim: Vector3, tint: Color, energy: float) -> void:
	var key := SpotLight3D.new()
	key.basis = Basis.looking_at((aim-at).normalized(), Vector3.UP)
	key.spot_angle = 55.
	key.spot_range = 7.7
	key.spot_attenuation = .99
	key.shadow_enabled = true
	key.shadow_bias = .037
	key.shadow_normal_bias = .65
	key.shadow_blur = 1.8
	_lamp(g, key, at, tint, energy)


static func _lamp(g: Kit, lamp: Light3D, at: Vector3, tint: Color, energy: float) -> void:
	lamp.position = at
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.light_volumetric_fog_energy = .12
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 18.
	lamp.distance_fade_shadow = 12.
	lamp.distance_fade_length = 9.
	g._body.add_child(lamp)


static func scattered(g: Kit, side: float, rng: RandomNumberGenerator) -> void:
	# Empty metal drawers and contents of the wheel rack after a major hit.
	for i in 4:
		var at := Vector3(side*rng.randf_range(2.12, 4.78), .033, -2.16-i*1.94)
		var turn := Basis(Vector3.UP, rng.randf_range(-1., 1.))
		g.stamp("aluminum", at, Vector3(1.08, .035, .59), IRON, turn)
		for s: float in [-1., 1.]:
			g.stamp("aluminum", at+turn*Vector3(.53*s, .083, 0), Vector3(.021, .17, .59), STEEL, turn)
			g.box(at+turn*Vector3(0, .083, s*.29), Vector3(1.09, .17, .032), TEAL, turn)
		g.stamp("trim", at+turn*Vector3(0, .11, .32), Vector3(.78, .033, .054), STEEL, turn)
	for i in 6:
		var x := rng.randf_range(1.37, 2.04) if i%2 else rng.randf_range(2.77, 4.56)
		var hub := Vector3(side*x, .14, -1.36-i*1.34)
		g.stamp("pole", hub, Vector3(.718, .24, .718), BLACK)
		g.stamp("pole", hub, Vector3(.499, .25, .499), STEEL)
		g.stamp("pole", hub, Vector3(.46, .255, .46), BLACK)
		g.stamp("pole", hub, Vector3(.11, .288, .11), STEEL)
		for j in 6:
			var turn := Basis(Vector3.UP, TAU*j/6.+i)
			var p := hub+turn*Vector3(0, .135, .129)
			g.stamp("trim", p, Vector3(.058, .022, .223), IRON if i%2 else STEEL, turn)
	for i in 13:
		var can := Vector3(side*rng.randf_range(.71, 4.43), .083, rng.randf_range(-9., -.59))
		var turn := Basis(Vector3.UP, rng.randf_range(0., TAU))*AXIS
		var paint: Color = [TEAL, SAFETY, Color("bc2a28")][i%3]
		g.stamp("pole", can, Vector3(.133, .253, .133), paint, turn)
		g.stamp("pole", can, Vector3(.136, .042, .136), PAPER, turn)
		g.stamp("pole", can+turn.y*.14, Vector3(.116, .057, .116), BLACK, turn)
