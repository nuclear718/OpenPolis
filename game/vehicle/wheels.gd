extends RefCounted
## The outside face is +X. The rim, tire, hub and disc share a rotating mesh.
## All four wheels share one set of geometry and one reflection material.

const Panels = preload("res://game/vehicle/panels.gd")
const FINISH := preload("res://game/vehicle/alloy.gdshader")
const SILVER := Color("f2f1ea")
const GRAPHITE := Color("48505c")
const SHADOW := Color("181f27")
const BRONZE := Color("c89860")
# Finish channels are metal, roughness, clearcoat and alloy shader detail.
const TURNED := Vector4(.93, .19, .30, 1)
const ROTOR := Vector4(.80, .35, .05, 2)
const RUBBER := Vector4(.0, .70, .0, 3)
const BADGE := Vector4(.28, .17, .94, 4)
const CUT := Vector4(.96, .115, .34, 0)
const POWDER := Vector4(.71, .28, .42, 0)

# Radius, fork opening in radians, half-width, axial depth of the face.
const BLADE := [
	Vector4(.061, .19, .018, .113),
	Vector4(.080, .178, .016, .119),
	Vector4(.103, .186, .013, .128),
	Vector4(.145, .222, .011, .139),
	Vector4(.181, .269, .0115, .146),
	Vector4(.207, .32, .014, .145),
	Vector4(.224, .36, .020, .136),
]


static func build(radius: float) -> MeshInstance3D:
	var mesh := Panels.new()
	_tire(mesh, radius)
	_barrel(mesh)
	_disc(mesh)
	_hub(mesh)
	for i in 5:
		var axis := Basis(Vector3.RIGHT, TAU*i/5)
		_blade(mesh, axis, -1.0)
		_blade(mesh, axis, 1.0)
		_lug(mesh, axis.rotated(Vector3.RIGHT, PI/5))
	var lod_start := mesh.index_count()
	_driving_lod(mesh, radius)
	var wheel := mesh.finish(FINISH, lod_start, .006)
	wheel.name = "Alloy"
	return wheel


# Retain the same fork sweep and lip diameters when the small fasteners are
# subpixel. The second index buffer shares the material and the draw call.
static func _driving_lod(mesh: Panels, radius: float) -> void:
	mesh.lathe([Vector2(-.12,.246), Vector2(-.115,.328), Vector2(-.093,radius),
		Vector2(.093,radius), Vector2(.124,.330), Vector2(.139,.281), Vector2(.132,.246)],
		Color("252931"), RUBBER, 36)
	mesh.lathe([Vector2(.132,.249), Vector2(.151,.242), Vector2(.15,.235)],
		SILVER, TURNED, 36)
	mesh.lathe([Vector2(.15,.235), Vector2(.14,.221), Vector2(.13,.217),
		Vector2(-.124,.215), Vector2(-.124,.25)], GRAPHITE, POWDER, 36)
	mesh.lathe([Vector2(.054,.188),Vector2(.054,.092)], Color("93999e"), ROTOR, 32)
	mesh.lathe([Vector2(.054,.092),Vector2(.119,.069),Vector2(.119,.035)],
		GRAPHITE, POWDER, 24)
	mesh.lathe([Vector2(.119,.038),Vector2(.13,.033)], SILVER, CUT, 20)
	mesh.lathe([Vector2(.13,.033),Vector2(.13,0)], Color("10232f"), BADGE, 20)
	for i in 5:
		var axis := Basis(Vector3.RIGHT, TAU*i/5)
		var center := axis.y.rotated(Vector3.RIGHT, PI/5)*.056
		mesh.lathe([Vector2(.118,.011),Vector2(.13,.009),Vector2(.13,.003)],
			SILVER, CUT, 6, center)
		for branch in [-1,1]:
			var rows := []
			for k in [0,2,4,6]:
				var station: Vector4 = BLADE[k]
				var frame := axis.rotated(Vector3.RIGHT, station.y*branch)
				var p := frame * Vector3(station.w, station.x, 0)
				var span := frame.z*station.z
				rows.append(PackedVector3Array([p-span-frame.x*.014, p-span*.7,
					p+span*.7, p+span-frame.x*.014]))
			mesh.loft(rows, axis.x, Color("f3dbb2"), TURNED, {0:SILVER, 2:SILVER})


static func _tire(mesh: Panels, radius: float) -> void:
	mesh.lathe([Vector2(-.119,.243), Vector2(-.126,.306), Vector2(-.115,.334),
		Vector2(-.093,radius), Vector2(.093,radius), Vector2(.11,.344),
		Vector2(.124,.330), Vector2(.132,.315), Vector2(.136,.305), Vector2(.139,.29),
		Vector2(.139,.278),
		Vector2(.137,.261), Vector2(.132,.251), Vector2(.124,.244)],
		Color("252931"), RUBBER, 80)


static func _barrel(mesh: Panels) -> void:
	# Deep powder-coated barrel, stepped bead seat and diamond-cut outer lip.
	mesh.lathe([Vector2(.13,.217), Vector2(.084,.212), Vector2(.078,.215),
		Vector2(-.115,.215), Vector2(-.128,.222), Vector2(-.128,.25)],
		GRAPHITE, POWDER, 72)
	mesh.lathe([Vector2(.132,.249), Vector2(.143,.247), Vector2(.149,.245),
		Vector2(.151,.242), Vector2(.151,.239)], SILVER, CUT, 96)
	mesh.lathe([Vector2(.151,.239), Vector2(.15,.235)], SILVER, TURNED, 96)
	mesh.lathe([Vector2(.15,.235), Vector2(.147,.233), Vector2(.143,.233),
		Vector2(.143,.221)], GRAPHITE, POWDER, 96)
	mesh.lathe([Vector2(.147,.234), Vector2(.147,.232)], BRONZE, TURNED, 96)
	mesh.lathe([Vector2(.143,.221), Vector2(.141,.218), Vector2(.13,.217)],
		SILVER, CUT, 96)
	# Small countersunk fasteners on the graphite ring, clear of the blade tips.
	for i in 30:
		var angle := TAU*i/30
		var p := Vector3(.143,.227,0).rotated(Vector3.RIGHT, angle)
		mesh.lathe([Vector2(0,.004), Vector2(.002,.0033), Vector2(.002,.0018)],
			SILVER, TURNED, 8, p)
		mesh.lathe([Vector2(.002,.0018), Vector2(.002,0)], SHADOW, POWDER, 6, p)
	# Valve stem in the gap between two spoke pairs.
	var seat := Vector3(.115,.215,0).rotated(Vector3.RIGHT, PI/5)
	var stem := Basis(Vector3.RIGHT, PI/5) * Basis(Vector3.BACK, -1.20)
	mesh.lathe([Vector2(-.005,.008), Vector2(.009,.007), Vector2(.009,.004)],
		SHADOW, Panels.TIRE, 10, seat, stem)
	mesh.lathe([Vector2(.009,.004), Vector2(.016,.004), Vector2(.016,.005),
		Vector2(.023,.005), Vector2(.024,.003), Vector2(.024,0)], SILVER, CUT, 10, seat, stem)


static func _blade(mesh: Panels, axis: Basis, branch: float) -> void:
	# Loft a concave fork with a crowned face. Its narrow bevels and darker
	# milled sides catch different parts of the sky as the wheel turns.
	var rows := []
	var previous := PackedVector3Array()
	for station: Vector4 in BLADE:
		var frame := axis.rotated(Vector3.RIGHT, station.y * branch)
		var p := frame * Vector3(station.w, station.x, 0)
		var w := station.z
		var section := PackedVector3Array()
		for point: Vector2 in [Vector2(-.028,-w*.94), Vector2(-.008,-w),
				Vector2(-.002,-w*.82), Vector2(.0,-w*.64), Vector2(.0014,0),
				Vector2(.0,w*.64), Vector2(-.002,w*.82), Vector2(-.008,w),
				Vector2(-.028,w*.94)]:
			section.append(p + frame.x * point.x + frame.z * point.y)
		rows.append(section.slice(2,7))
		if not previous.is_empty():
			for k: int in [0,1,6,7,8]:
				var next := (k+1) % section.size()
				var normal := -frame.x if k == 8 else frame.z * (-1.0 if k < 2 else 1.0)
				var bevel := k == 1 or k == 6
				mesh.face(previous[k], section[k], section[next], previous[next],
					SILVER if bevel else GRAPHITE, normal, CUT if bevel else POWDER)
		previous = section
	mesh.loft(rows, axis.x, Color("f3dbb2"), TURNED, {0:SILVER, 3:SILVER})


static func _hub(mesh: Panels) -> void:
	mesh.lathe([Vector2(.062,.081), Vector2(.102,.081), Vector2(.115,.074),
		Vector2(.119,.063), Vector2(.119,.034)], GRAPHITE, POWDER, 48)
	mesh.lathe([Vector2(.119,.041), Vector2(.126,.037), Vector2(.126,.034)],
		SILVER, CUT, 48)
	mesh.lathe([Vector2(.126,.034), Vector2(.126,.032)], BRONZE, TURNED, 48)
	mesh.lathe([Vector2(.126,.032), Vector2(.129,.029), Vector2(.131,0)],
		Color("10232f"), BADGE, 48)


static func _lug(mesh: Panels, axis: Basis) -> void:
	var center := axis.y * .056
	mesh.lathe([Vector2(.118,.017), Vector2(.122,.015), Vector2(.122,.0133)],
		SILVER, CUT, 16, center)
	mesh.lathe([Vector2(.122,.0133), Vector2(.120,.011), Vector2(.120,.007)],
		SHADOW, Panels.SATIN, 16, center)
	# Six flat sides, glinting chamfers and a recessed drive socket.
	mesh.lathe([Vector2(.12,.0098), Vector2(.129,.0098), Vector2(.131,.0081),
		Vector2(.131,.005), Vector2(.129,.0043)], SILVER, CUT, 6, center, axis)
	mesh.lathe([Vector2(.129,.0043), Vector2(.129,0)], SHADOW, Panels.SATIN, 6, center, axis)


static func _disc(mesh: Panels) -> void:
	mesh.lathe([Vector2(.028,0), Vector2(.028,.19), Vector2(.053,.19),
		Vector2(.054,.186)], GRAPHITE, Panels.ALLOY, 64)
	mesh.lathe([Vector2(.054,.186), Vector2(.054,.105)], Color("93999e"), ROTOR, 64)
	mesh.lathe([Vector2(.054,.105), Vector2(.058,.10), Vector2(.058,.09),
		Vector2(.066,.085), Vector2(.066,0)], GRAPHITE, POWDER, 44)
	for i in 12:
		var p := Vector3(.058,.096,0).rotated(Vector3.RIGHT, TAU*i/12)
		mesh.lathe([Vector2(0,.0045), Vector2(.003,.004), Vector2(.003,0)],
			BRONZE, Panels.ALLOY, 8, p)


static func caliper(paint: Color, material: Material) -> MeshInstance3D:
	# Fixed to the steering knuckle. The disc passes behind this curved housing.
	var mesh := Panels.new()
	var enamel := paint.lerp(Color("aa1614"), .58)
	var rows := []
	for i in 11:
		var t := (i-5)*.092
		var axis := Basis(Vector3.RIGHT,t)
		var taper := smoothstep(.28,.46,absf(t))
		var inner := .119+.018*taper
		var outer := .204-.009*taper
		var row := PackedVector3Array()
		for point: Vector2 in [Vector2(.058,inner), Vector2(.078,inner),
				Vector2(.085,inner+.008), Vector2(.085,outer-.009),
				Vector2(.076,outer), Vector2(.016,outer)]:
			row.append(axis*Vector3(point.x,point.y,0))
		rows.append(row)
	mesh.loft(rows, Vector3.RIGHT, enamel, Panels.ENAMEL)
	for end in [-1,1]:
		var edge: PackedVector3Array = rows[0 if end < 0 else 10]
		mesh.face(edge[0],edge[1],edge[4],edge[5],enamel,Vector3.BACK*end,Panels.ENAMEL)
		mesh.face(edge[1],edge[2],edge[3],edge[4],enamel,Vector3.BACK*end,Panels.ENAMEL)
		var bolt := Vector3(.085,.165,0).rotated(Vector3.RIGHT,.335*end)
		mesh.lathe([Vector2(0,.008), Vector2(.002,.006), Vector2(.002,.0035)],
			GRAPHITE, CUT, 12, bolt)
		mesh.lathe([Vector2(.002,.0035), Vector2(.002,0)], SHADOW, POWDER, 6, bolt)
		for r in [.147,.18]:
			mesh.brace(Vector3(.086,r,.009*end), Vector3(.086,r-.004,.042*end),
				.005,enamel.darkened(.14),Panels.ENAMEL)
	for i in 3:
		mesh.brace(Vector3(.085,.157,.01*i-.015),Vector3(.085,.170,.01*i-.007),
			.004,SILVER,Panels.ALLOY)
	var part := mesh.finish(FINISH)
	part.mesh.surface_set_material(0,material)
	part.name = "Caliper"
	return part
