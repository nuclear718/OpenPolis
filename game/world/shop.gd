## One 14 × 12 m shopfront. The local origin is the doorstep, +Z faces the
## street. District supplies the shell and handles breakable window collision.
extends Node3D

const Kit := preload("res://game/world/district_kit.gd")
const Goods := preload("res://game/world/shop_goods.gd")
const Venues := preload("res://game/world/shop_venues.gd")
const Garage := preload("res://game/world/garage_room.gd")
const Equipment := preload("res://game/world/garage_equipment.gd")
const CREAM := Color("fff1ce")
const INK := Color("1d3442")
const OAK := Color("b77040")
const BRASS := Color("eca548")
const CANOPY := Color("46505a")
const BRONZE := Color("b48a60")
const GLASS := Color("b5f7ff")
const FACE := Basis(Vector3.RIGHT, PI / 2)

var door_half := .8
var _g: Kit
var _kind: String
var _paint: Color
var _sign: Kit.Signboard
var _fascia: Node3D
var _lights: Node3D
var _windows: Node3D
var _cracks: Node3D
var _shards: Node3D
var _awning: Node3D
var _wreckage: Node3D
var _stock: Node3D
var _spill: Node3D
var _ruin: Node3D
var _stage := 0
var _music: Node3D


func setup(profile: Dictionary, accent: Color, kit: Kit = null) -> void:
	_kind = profile.id
	_paint = accent
	door_half = 2.45 if _kind == "garage" else .8
	_g = Kit.new(self, kit)
	_g.begin("Fixtures")
	if _kind == "garage":
		Garage.fixtures(_g)
		Equipment.fixtures(_g)
	else:
		_room()
		_counter()
	_g.finish()

	# Group each removable part into batches once. Hits only switch visibility
	# and move the sign, never rebuild meshes in the physics tick.
	_g.removable = true
	_fascia = _batch("Sign")
	_g.box(Vector3.ZERO, Vector3(13.96, 1.38, .42), _paint.darkened(.31))
	for y: float in [-.60, .60]:
		_g.stamp("aluminum", Vector3(0, y, .22), Vector3(13.82, .042, .04), BRONZE)
	for s: float in [-1., 1.]:
		emblem(_g, Vector3(5.7*s, 0, .25), .78)
		_g.box(Vector3(4.74*s, 0, .23), Vector3(.028, .86, .025), CREAM)
	_g.signboard(profile.name, Vector3(0, 0, .244), Vector2(8.9, .84))
	_sign = _g.signs[0]
	_g.finish()

	_windows = _batch("Glazing")
	_glazing()
	_g.finish()
	_awning = _batch("Canopy")
	_canopy()
	_g.finish()
	_lights = _batch("Lighting")
	_lighting()
	_g.finish()
	_stock = _batch("Merchandise")
	_goods(profile.items)
	_g.finish()
	if _kind == "bar":
		_music = _batch("NowPlaying")
		Venues.music(_g)
		_g.finish()
		set_music(false)
	_damage_layers()
	_g = null
	set_damage(0)


func set_music(enabled: bool) -> void:
	if _music:
		_music.visible = enabled and _stage < 5


func _batch(title: String) -> Node3D:
	_g.begin(title)
	return get_child(-1) as Node3D


func set_language(code: String, font: Font) -> void:
	_sign.localize(code, font)


func set_damage(stage: int) -> void:
	if _stage < 2 and stage >= 2 and is_inside_tree() and DisplayServer.get_name() != "headless":
		_burst()
	_stage = stage
	_windows.visible = stage < 2
	_cracks.visible = stage == 1
	_shards.visible = stage >= 2
	_awning.visible = stage < 3
	_wreckage.visible = stage >= 3
	_stock.visible = stage < 4
	_spill.visible = stage >= 4
	_lights.visible = stage < 5
	_ruin.visible = stage >= 5
	if stage >= 5:
		set_music(false)
	# The left fixing pulls out first. The sign hangs from its right
	# bracket, leaving the middle clear for people and cars.
	_fascia.position = Vector3(0, 3.96, .2)
	_fascia.rotation.z = 0.
	if stage >= 4:
		var drop := 1.07 if stage == 5 else .42
		_fascia.position += Vector3(0, -drop, .32)
		_fascia.rotation.z = asin(drop / 7.)


func _room() -> void:
	# Porcelain floor, inset brass guide and slatted service wall.
	var ceiling := CREAM
	if _kind == "bar":
		Venues.bar(_g)
		ceiling = Venues.PLUM
	_g.box(Vector3(0, .004, -6), Vector3(14, .012, 12), INK)
	for i in 14:
		for j in 12:
			var tint := CREAM.darkened(.16 + .055 * ((i + j) % 2))
			if _kind == "workshop":
				tint = tint.darkened(.30)
			elif _kind == "bar":
				tint = Venues.PLUM.lightened(.075) if (i+j)%2 else Venues.DARK
			_g.stamp("detail", Vector3(i - 6.5, .011, -j - .5), Vector3(.991, .008, .991), tint)
	_g.box(Vector3(0, 2.1, -11.94), Vector3(14, 4.2, .1), _paint.darkened(.33))
	_g.box(Vector3(0, 4.15, -6), Vector3(14, .09, 12), ceiling)
	_g.stamp("aluminum", Vector3(0, 4.67, .31), Vector3(14, .10, .32), INK)
	_g.box(Vector3(0, 3.66, -.06), Vector3(14, 1.1, .12), INK)
	_g.box(Vector3(6.61, 4.34, .19), Vector3(.26, .31, .36), INK)
	for j in 6:
		_g.box(Vector3(0, 4.04, -j*2 - .48), Vector3(14, .14, .12), INK)
	for side: float in [-1., 1.]:
		_g.box(Vector3(6.96*side, 2.1, -6), Vector3(.08, 4.2, 12), ceiling)
		_g.box(Vector3(6.88*side, 1.6, 0), Vector3(.24, 3.2, .38), INK)
		if _kind != "bar":
			_g.stamp("detail", Vector3(.83*side, .018, -4.52), Vector3(.055, .005, 9.04), BRASS)
		_service_wall(side)
		# Low cabinets remain solid even when the display stock is scattered.
		for j in 3:
			var at := Vector3(6.26*side, .49, -2.9 - j*2.85)
			_g.solid(at, Vector3(1.25, .98, 2.74), INK)
			_g.box(at + Vector3.UP*.5, Vector3(1.3, .08, 2.76), OAK)
			for k in 3:
				var drawer := at + Vector3(-.634*side, (k-1)*.27, 0)
				_g.box(drawer, Vector3(.03, .24, 2.62), _paint)
				_g.stamp("trim", drawer - Vector3.RIGHT*.035*side, Vector3(.043, .043, .88), BRASS)
	emblem(_g, Vector3(0, 2.33, -11.76), 1.58)


func _service_wall(side: float) -> void:
	match _kind:
		"cafe":
			for i in 28:
				_g.box(Vector3((2.04+i*.18)*side, 2., -11.8), Vector3(.1, 3.92, .15), OAK)
		"market":
			for row in 11:
				for i in 8:
					var color := CREAM.darkened(.17 if (row+i)%2 else .08)
					var tile := Vector3((2.22+i*.62)*side, .18+row*.36, -11.81)
					_g.box(tile, Vector3(.606, .348, .077), _paint if row == 7 else color)
		"workshop":
			_g.stamp("aluminum", Vector3(4.49*side, 2., -11.81), Vector3(4.98, 4., .1), INK)
			for i in 16:
				var x := side*(2.155+i*.31)
				_g.stamp("aluminum", Vector3(x, 2., -11.72), Vector3(.055, 3.96, .09), INK)
				for j in 2:
					var square := Vector3(x, 2.4+j*.31, -11.64)
					_g.box(square, Vector3(.31, .31, .086), INK if (i+j)%2 else CREAM)


func _counter() -> void:
	var center := Vector3(0, .5, -9.8)
	_g.solid(center, Vector3(7.6, 1., 1.1), INK)
	if _kind == "workshop":
		for i in 12:
			var panel := center + Vector3((i-5.5)*.623, .04, .565)
			_g.stamp("aluminum", panel, Vector3(.604, .84, .06), INK)
			_g.box(panel+Vector3(0, -.258, .04), Vector3(.46, .064, .04), _paint, Basis(Vector3.BACK, .45))
	else:
		for i in 54:
			_g.box(center + Vector3((i-26.5)*.14, .035, .565), Vector3(.11, .84, .06), Venues.PLUM if _kind == "bar" else OAK)
	_g.box(center + Vector3.UP*.52, Vector3(7.76, .105, 1.19), Venues.DARK if _kind == "bar" else CREAM)
	for s: float in [-1., 1.]:
		_g.box(center + Vector3(2.09*s, 0, .62), Vector3(2.86, .046, .03), BRASS)
	emblem(_g, center + Vector3.BACK*.635, .61)
	# A contactless reader angled towards the customer.
	_g.box(Vector3(0, 1.19, -9.55), Vector3(.13, .24, .13), INK)
	var tilt := Basis(Vector3.RIGHT, -.32)
	var terminal := Vector3(0, 1.35, -9.55)
	_g.box(terminal, Vector3(.61, .39, .09), INK, tilt)
	_g.stamp("detail", terminal + tilt.z*.052, Vector3(.54, .32, .01), Color("20bbaa"), tilt)
	for i in 3:
		var row := terminal + tilt*Vector3(-.056, .083-i*.076, .063)
		_g.stamp("detail", row, Vector3(.29, .025, .01), CREAM, tilt)
		_g.stamp("detail", row + Vector3.RIGHT*.24, Vector3(.056, .046, .01), BRASS, tilt)


## The exterior direction panels reuse the same brand as the fascia and counter.
func emblem(kit: Kit, p: Vector3, scale_factor: float) -> void:
	var previous := kit.frame
	kit.frame = previous * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), p)
	kit.stamp("pole", Vector3.ZERO, Vector3(1.26, .09, 1.26), BRASS, FACE)
	kit.stamp("pole", Vector3.BACK*.052, Vector3(1.17, .05, 1.17), INK, FACE)
	match _kind:
		"cafe":
			kit.stamp("pole", Vector3(.25, -.014, .093), Vector3(.29, .05, .29), CREAM, FACE)
			kit.stamp("pole", Vector3(.25, -.014, .127), Vector3(.17, .03, .17), INK, FACE)
			kit.box(Vector3(-.045, -.04, .14), Vector3(.56, .37, .04), CREAM)
			kit.box(Vector3(0, -.30, .10), Vector3(.75, .047, .045), BRASS)
			for i in 3:
				kit.box(Vector3(-.18+i*.14, .29, .10), Vector3(.044, .16, .03), CREAM, Basis(Vector3.BACK, -.25))
		"market":
			for x: float in [-.11, .11]:
				kit.stamp("pole", Vector3(x, -.08, .10), Vector3(.54, .045, .54), Color("f57839"), FACE)
			kit.box(Vector3(.09, .29, .12), Vector3(.26, .11, .04), Color("93cf61"), Basis(Vector3.BACK, .44))
		"workshop":
			kit.stamp("pole", Vector3.BACK*.11, Vector3(.89, .07, .89), CREAM, FACE)
			kit.stamp("pole", Vector3.BACK*.16, Vector3(.77, .05, .77), INK, FACE)
			for i in 5:
				var turn := Basis(Vector3.BACK, TAU * i / 5)
				kit.box(Vector3.BACK*.20 + turn.y*.19, Vector3(.097, .42, .032), CREAM, turn)
			kit.stamp("pole", Vector3.BACK*.24, Vector3(.19, .03, .19), BRASS, FACE)
		"garage", "bar":
			Venues.emblem(kit, _kind == "garage")
		_:
			Goods.emblem(kit, _kind)
	kit.frame = previous


func _glazing() -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(.37, .47, .53, .17)
	material.roughness = .076
	material.metallic_specular = .81
	var pane := QuadMesh.new()
	pane.material = material
	var width := 6.8 - door_half
	var center := door_half + width * .5
	var panels := 2 if _kind == "garage" else 3
	pane.size = Vector2(width, 3.13)
	for side: float in [-1., 1.]:
		var window := MeshInstance3D.new()
		window.mesh = pane
		window.position = Vector3(center*side, 1.565, .015)
		window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_windows.add_child(window)
		for i in panels:
			var x := (door_half+.045+i*width/panels)*side
			_g.box(Vector3(x, 1.575, 0), Vector3(.09, 3.15, .18), INK)
			_g.stamp("trim", Vector3(x, 1.575, .098), Vector3(.023, 3.15, .02), BRASS)
		for y: float in [.08, 2.79]:
			_g.box(Vector3(center*side, y, .054), Vector3(width, .11, .15), INK)
		for y: float in [1.14, 1.21]:
			_g.stamp("detail", Vector3(center*side, y, .024), Vector3(width, .025, .012), CREAM)


func _canopy() -> void:
	if _kind in ["garage", "bar"]:
		# A shallow loading hood keeps the chase camera clear of the bay door.
		var tint := Venues.CYAN if _kind == "garage" else Venues.PINK
		_g.box(Vector3(0, 3.23, .66), Vector3(13.89, .25, 1.34), Venues.DARK)
		_g.stamp("neon", Vector3(0, 3.23, 1.34), Vector3(13.81, .054, .042), tint)
		for i in 31:
			var x := (i-15)*.437
			if _kind == "bar":
				_g.stamp("fixture", Vector3(x, 3.096, 1.16), Vector3(.113, .093, .113), CREAM)
			elif absf(x) > door_half:
				_g.box(Vector3(x, 3.23, 1.38), Vector3(.139, .277, .05), BRASS, Basis(Vector3.BACK, -signf(x)*.55))
		return
	# Folded canopy modules slope down towards a brass gutter. They belong
	# to the removable assembly, including its recessed downlights.
	var slope := Basis(Vector3.RIGHT, .16)
	for i in 14:
		var x := (i - 6.5) * .98
		_g.stamp("aluminum", Vector3(x, 3.16, .73), Vector3(.963, .13, 1.44), CANOPY, slope)
		_g.stamp("trim", Vector3(x - .48, 3.08, .73), Vector3(.055, .083, 1.44), BRONZE, slope)
		if i % 2:
			_g.stamp("fixture", Vector3(x, 3.03, 1.), Vector3(.33, .034, .084), CREAM, slope)
	_g.stamp("aluminum", Vector3(0, 3.02, 1.435), Vector3(13.83, .206, .083), CANOPY)
	_g.stamp("aluminum", Vector3(0, 3.09, 1.48), Vector3(13.81, .045, .036), BRONZE)
	_g.box(Vector3(0, 3, 1.48), Vector3(3.36, .101, .034), _paint)


func _lamps(z: float) -> void:
	for x: float in [-3.25, 0., 3.25]:
		if _kind == "workshop":
			_g.box(Vector3(x, 3.81, z), Vector3(3.17, .18, .42), INK)
			for delta: float in [-.106, .106]:
				_g.stamp("fixture", Vector3(x, 3.69, z+delta), Vector3(2.86, .064, .086), CREAM)
			continue
		_g.stamp("pole", Vector3(x, 3.67, z), Vector3(.034, .86, .034), INK)
		_g.stamp("peak", Vector3(x, 3.26, z), Vector3(.74, .34, .74), _paint)
		_g.stamp("pole", Vector3(x, 3.1, z), Vector3(.76, .06, .76), BRASS)
		_g.stamp("fixture", Vector3(x, 3.065, z), Vector3(.51, .055, .51), CREAM)


func _lighting() -> void:
	if _kind == "garage":
		Garage.lighting(_g)
		return
	var special := _kind == "bar"
	if special:
		Venues.lights(_g)
	for z: float in [-2., -5.6, -8.7]:
		if not special:
			_lamps(z)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 2.94, z)
		lamp.omni_range = 6.8
		lamp.omni_attenuation = 1.1
		lamp.light_energy = 2.7
		lamp.light_color = Color("dce8ff") if _kind == "workshop" else Color("ffdb9a")
		if _kind == "bar":
			lamp.light_color = Venues.CYAN if z == -5.6 else Venues.PINK
			lamp.light_energy = 5.
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 36.
		lamp.distance_fade_length = 14.
		_lights.add_child(lamp)


func _goods(items: Array) -> void:
	if _kind == "garage":
		Equipment.stock(_g)
		return
	if _kind == "bar":
		Venues.back_bar(_g)
	elif Goods.SHELVES.has(_kind):
		Goods.room(_g, _kind)
	for side: float in [-1., 1.]:
		# Side racks and front-facing stock on the service counter.
		for i in 3:
			var z := -2.9 - i*2.85
			for end: float in [-1., 1.]:
				_g.box(Vector3(6.72*side, 1.88, z+end*1.29), Vector3(.12, 1.74, .12), INK)
			for tier in 2:
				var y := 1.03+tier*.91
				var surface := Venues.DARK if _kind == "bar" else OAK
				_g.box(Vector3(6.24*side, y+.84, z), Vector3(1.16, .07, 2.7), surface)
				for j in 3:
					_product(Vector3(6.25*side, y, z+(j-1)*.86), (i+j+tier)%3, side)
		_product(Vector3(side*3.12, 1.074, -9.8), 1, 0.)
		for j in items.size():
			_sample(Vector3(side*(.84+j*.78), 1.074, -9.78), items[j].id)


func _sample(p: Vector3, item: String) -> void:
	# Display one of each trading item on each side of the payment terminal.
	_g.stamp("pole", p + Vector3.UP*.031, Vector3(.64, .062, .64), INK)
	p.y += .062
	match item:
		"towel":
			for i in 3:
				var at := p + Vector3.UP*(.055+i*.112)
				_g.box(at, Vector3(.51, .11, .36), _paint if i%2 == 0 else CREAM)
				_g.box(at+Vector3.RIGHT*.17, Vector3(.038, .115, .363), BRASS)
		"mug":
			_g.stamp("pole", p + Vector3.UP*.18, Vector3(.35, .36, .35), _paint)
			_g.stamp("pole", p + Vector3.UP*.36, Vector3(.29, .004, .29), INK)
			for y: float in [.08, .29]:
				_g.box(p+Vector3(.239, y, 0), Vector3(.17, .043, .046), _paint)
			_g.box(p+Vector3(.302, .188, 0), Vector3(.043, .23, .046), _paint)
		"beans":
			_g.box(p+Vector3.UP*.22, Vector3(.39, .44, .27), OAK)
			_g.box(p+Vector3.UP*.473, Vector3(.4, .066, .1), INK)
			_g.box(p+Vector3.UP*.223, Vector3(.399, .15, .28), CREAM)
			_g.stamp("pole", p+Vector3(0, .21, .14), Vector3(.097, .02, .097), _paint, FACE)
		"brew", "wax", "salt":
			var height := .38 if item == "brew" else .27
			var width := .24 if item == "brew" else .36
			var color: Color = {"brew":Color("76472c"), "wax":INK, "salt":CREAM}[item]
			_g.stamp("pole", p+Vector3.UP*height*.5, Vector3(width, height, width), color)
			_g.stamp("pole", p+Vector3.UP*height*.49, Vector3(width+.01, .14, width+.01), _paint)
			if item == "brew":
				width *= .63
				_g.stamp("pole", p+Vector3.UP*.42, Vector3(width, .11, width), color)
				height += .09
			_g.stamp("pole", p+Vector3.UP*(height+.023), Vector3(width+.018, .06, width+.018), BRASS)
		"fizz", "lime":
			Venues.sample(_g, item, p)
		_:
			Goods.sample(_g, item, p)


func _product(p: Vector3, variant: int, side: float) -> void:
	var color: Color = [_paint, BRASS, Color("46b8a1")][variant]
	match _kind:
		"cafe":
			# Foil coffee bags, folded tops, paper labels and lidded takeaway cups.
			for i in 2:
				var bag := p + Vector3(-.16, .215, (i-.5)*.30)
				_g.box(bag, Vector3(.26, .43, .27), color)
				_g.box(bag + Vector3.UP*.24, Vector3(.26, .068, .08), INK)
				_g.box(bag + Vector3.UP*.016, Vector3(.269, .14, .279), CREAM)
			var cup := p + Vector3(.18, .14, .12)
			_g.stamp("pole", cup, Vector3(.19, .28, .19), CREAM)
			_g.stamp("pole", cup, Vector3(.195, .12, .195), OAK)
			_g.stamp("pole", cup + Vector3.UP*.15, Vector3(.215, .043, .215), INK)
		"market":
			var fruit: Color = [Color("ef492b"), Color("fcc137"), Color("93bd43")][variant]
			var crate := p + Vector3.UP*.086
			_g.box(crate, Vector3(.73, .172, .73), OAK)
			_g.box(crate, Vector3(.74, .043, .74), BRASS)
			for i in 9:
				var at := p + Vector3((i%3-1)*.218, .229, (floori(i/3.)-1)*.218)
				_g.stamp("bush", at, Vector3(.212, .226, .212), fruit.darkened(i%2*.12))
				_g.stamp("detail", at+Vector3.UP*.115, Vector3(.087, .037, .031), Color("476d31"), Basis(Vector3.BACK, .42))
			_g.stamp("bush", p+Vector3.UP*.392, Vector3(.21, .22, .21), fruit)
		"workshop":
			var axis := Basis(Vector3.UP, -side*PI*.5)
			var center := p + Vector3.UP*.36
			_g.stamp("pole", center, Vector3(.72, .27, .72), Color("19202d"), axis*FACE)
			_g.stamp("pole", center, Vector3(.49, .29, .49), color, axis*FACE)
			_g.stamp("pole", center, Vector3(.43, .31, .43), INK, axis*FACE)
			for i in 5+variant:
				var spoke := axis * Basis(Vector3.BACK, TAU*i/(5+variant))
				_g.stamp("aluminum", center+spoke.y*.107+axis.z*.159, Vector3(.053, .21, .025), CREAM, spoke)
			_g.stamp("pole", center, Vector3(.13, .37, .13), color, axis*FACE)
		"bar":
			for i in 3:
				Venues.bottle(_g, p+Vector3(.24*(i-1), 0, .21*(i-1)), variant+i)
		_:
			Goods.product(_g, _kind, p, variant, side)


func _damage_layers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 478
	_cracks = _batch("CrackedGlass")
	for side: float in [-1., 1.]:
		var center := Vector3((door_half+1.05)*side, 1.16+.21*side, .041)
		var previous := Vector3.ZERO
		for i in 14:
			var dir := Vector3.UP.rotated(Vector3.BACK, (i+rng.randf_range(-.28, .28))*TAU/14.)
			var bend := center + dir*rng.randf_range(.12, .36)
			var end := center + dir*rng.randf_range(.64, 1.02)
			end.x += rng.randf_range(-.12, .12)
			var mid := bend.lerp(end, .54) + Vector3.RIGHT*rng.randf_range(-.11, .11)
			_crack(center, bend, .023)
			_crack(bend, mid, .014)
			_crack(mid, end, .011)
			_crack(mid, mid + dir.rotated(Vector3.BACK, .66)*.23, .008)
			if i > 0 and i%3 != 0:
				_crack(previous, bend, .01)
			previous = bend
	_g.finish()

	_shards = _batch("BrokenWindows")
	for i in 140:
		var w := rng.randf_range(.055, .32)
		var roll := rng.randf_range(-.24, .24)
		var at := Vector3(rng.randf_range(-6.72, 6.72), 0., rng.randf_range(-3.75, 1.15))
		at.y = (.023 if at.z < 0. else .008) + absf(roll)*w*.245
		var axis := Basis(Vector3.UP, rng.randf_range(0., TAU)) * Basis(Vector3.RIGHT, roll)
		_g.stamp("trim", at, Vector3(w, .015, w*.49), GLASS.lerp(CREAM, rng.randf()), axis)
	for side: float in [-1., 1.]:
		var panels := 2 if _kind == "garage" else 3
		for i in panels:
			_g.stamp("aluminum", Vector3((door_half+.2+2*i)*side, .075, -1.67),
					Vector3(.085, .111, 3.05), INK, Basis(Vector3.UP, .33*side))
	_g.finish()

	_wreckage = _batch("TornCanopy")
	for side: float in [-1., 1.]:
		var broken_panel := INK if _kind in ["garage", "bar"] else CANOPY
		for j in 8:
			var tilt := Basis(Vector3.BACK, side * rng.randf_range(.15, .73))
			var pos := Vector3(side * (3.9+.35*j), .38 + .11*j, .1)
			_g.stamp("aluminum", pos, Vector3(.53, .10, 1.42),
				BRONZE if j % 4 == 0 else broken_panel, tilt * Basis(Vector3.RIGHT, .45))
		_g.stamp("aluminum", Vector3(4.33*side, .62, .54), Vector3(4.61, .08, .09), INK, Basis(Vector3.BACK, .26*side))
		_g.stamp("aluminum", Vector3(6.63*side, .62, .49), Vector3(.09, 1.3, .09), INK, Basis(Vector3.BACK, .21*side))
	_g.finish()

	_spill = _batch("ScatteredStock")
	for side: float in [-1., 1.]:
		if _kind == "garage":
			Garage.scattered(_g, side, rng)
			continue
		for j in 6:
			var pos := Vector3(side*rng.randf_range(2.35, 4.51), .15, -1.6-j*1.48)
			var turn := Basis(Vector3.UP, rng.randf_range(-.88, .88))
			_g.box(pos, Vector3(1.16, .083, 2.7), OAK, turn*Basis(Vector3.BACK, .23))
			_g.box(pos+Vector3.UP*.12, Vector3(.11, .12, 1.72), INK, turn)
		for j in 16:
			var pos := Vector3(side*rng.randf_range(.71, 4.92), .21, rng.randf_range(-9., -.59))
			var tone: Color = [_paint, CREAM, BRASS][j%3]
			var axis := Basis(Vector3.UP, rng.randf_range(0., TAU))
			match _kind:
				"market":
					_g.stamp("bush", pos-Vector3.UP*.059, Vector3(.28, .3, .28), tone)
				"workshop":
					_g.stamp("pole", pos, Vector3(.71, .26, .71), INK, axis)
					_g.stamp("pole", pos, Vector3(.44, .29, .44), tone, axis)
				_:
					_g.box(pos, Vector3(.29, .32, .43), tone, axis)
	_g.finish()

	_ruin = _batch("Closed")
	for side: float in [-1., 1.]:
		_g.box(Vector3(5.64*side, 1.53, -.43), Vector3(.21, 3.41, .22), INK, Basis(Vector3.BACK, -side*.48))
		_g.box(Vector3(.03*side, 2.32, -10.91), Vector3(4., .31, .1), Color("d5301b"), Basis(Vector3.BACK, side*.71))
		for j in 12:
			var at := Vector3(side*rng.randf_range(1.98, 4.63), .24, rng.randf_range(-2.72, .19))
			_g.box(at, Vector3(.64, .32, .47), Color("71695e"), Basis.from_euler(Vector3(.34, j*.86, .22)))
	_g.finish()


func _crack(a: Vector3, b: Vector3, width: float) -> void:
	var along := b-a
	_g.stamp("detail", (a+b)*.5, Vector3(along.length(), width, .012), GLASS, Basis(Vector3.BACK, atan2(along.y, along.x)))


func _burst() -> void:
	# Cosmetic particles have no rigid bodies and cannot block the doorway.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = GLASS
	glass.roughness = .13
	glass.metallic = .39
	var sliver := PrismMesh.new()
	sliver.left_to_right = .29
	sliver.size = Vector3(.15, .087, .012)
	sliver.material = glass
	var pieces := CPUParticles3D.new()
	pieces.emitting = false
	pieces.one_shot = true
	pieces.amount = 116
	pieces.mesh = sliver
	pieces.lifetime = .73
	pieces.explosiveness = .97
	pieces.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pieces.emission_box_extents = Vector3(6.45, 1.19, .04)
	pieces.position = Vector3.UP*1.45
	pieces.direction = Vector3.FORWARD
	pieces.spread = 47.
	pieces.initial_velocity_min = 2.
	pieces.initial_velocity_max = 9.
	pieces.angle_max = 360.
	pieces.scale_amount_min = .46
	pieces.angular_velocity_max = 540.
	pieces.angular_velocity_min = -540.
	pieces.gravity = Vector3.DOWN*18.
	pieces.finished.connect(pieces.queue_free)
	add_child(pieces)
	pieces.emitting = true
