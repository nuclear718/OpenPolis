extends RefCounted
## Apex's service bay. Both walls use local +Z towards the mechanic.
## Permanent obstructions are in Fixtures; loose stock leaves with Merchandise.

const Kit := preload("res://game/world/district_kit.gd")
const Panels := preload("res://game/vehicle/panels.gd")
const Alloy := preload("res://game/vehicle/alloy.gdshader")
const LETTERS := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const STEEL := Color("bac6ce")
const IRON := Color("515f68")
const DARK := Color("253039")
const BLACK := Color("10151a")
const PAINT := Color("087680")
const RED := Color("bc2a28")
const SAFETY := Color("fbb733")
const MINT := Color("40dbb8")
const FACE := Basis(Vector3.RIGHT, PI / 2.)
const AXLE := Basis(Vector3.BACK, PI / 2.)
const LEFT := Transform3D(Basis(Vector3.UP, PI / 2.), Vector3(-6.88, 0., -4.95))
const RIGHT := Transform3D(Basis(Vector3.UP, -PI / 2.), Vector3(6.88, 0., -4.95))
const CART := Transform3D(Basis(Vector3.UP, -.32), Vector3(5.12, 0., -2.43))


static func fixtures(g: Kit) -> void:
	_lift(g)
	g.frame = LEFT
	_rack(g)
	g.frame = RIGHT
	_bench(g)
	_compressor(g)
	g.frame = CART
	_cart(g)
	g.frame = Transform3D.IDENTITY


static func stock(g: Kit) -> void:
	_screen_material(g)
	g.frame = LEFT
	g.stamp("fixture", Vector3(1.84,2.908,.365), Vector3(3.39,.022,.037), Color.WHITE)
	_wheels(g)
	g.frame = RIGHT
	g.stamp("fixture", Vector3(-.767,2.345,.441), Vector3(5.18,.033,.056), Color.WHITE)
	_tools(g)
	g.frame = Transform3D.IDENTITY
	_reception(g)


static func _solid(g: Kit, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	g.collider(at, shape)


static func _label(g: Kit, at: Vector3, text: String, height: float, tint := Color.WHITE) -> void:
	var glyphs := TextMesh.new()
	glyphs.font = LETTERS
	glyphs.font_size = 72
	glyphs.text = text
	glyphs.depth = .001
	glyphs.pixel_size = height/72.
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	glyphs.material = paint
	var label := MeshInstance3D.new()
	label.mesh = glyphs
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end = 28.
	label.transform = g.frame.translated_local(at)
	g._body.add_child(label)


static func _rod(g: Kit, a: Vector3, b: Vector3, diameter: float, color: Color) -> void:
	var turn := Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	g.stamp("pole", (a+b)*.5, Vector3(diameter, a.distance_to(b)+.002, diameter), color, turn)


static func _dial(g: Kit, center: Vector3, r: float) -> void:
	g.stamp("pole", center, Vector3(2.3*r, .048, 2.3*r), STEEL, FACE)
	g.stamp("pole", center+Vector3.BACK*.025, Vector3(2.*r,.007,2.*r), Color("f2ede2"), FACE)
	for j in 13:
		var mark := Basis(Vector3.BACK, (j-6)*.369)
		g.box(center+mark.y*.82*r+Vector3.BACK*.03, Vector3(.002,.22*r,.003), RED if j < 3 else BLACK, mark)
	var needle := Basis(Vector3.BACK, -.78)
	g.box(center+needle.y*.31*r+Vector3.BACK*.033, Vector3(.004, .95*r, .004), RED, needle)


static func _lift(g: Kit) -> void:
	const Z := -4.85
	for side: float in [-1., 1.]:
		g.frame.origin = Vector3(3.53*side, 0, Z)
		_solid(g, Vector3(0,1.8,0), Vector3(.49,3.6,.49))
		_solid(g, Vector3(-.14*side,.112,0), Vector3(.4,.224,3.29))
		g.stamp("aluminum", Vector3(0,.054,0), Vector3(.82,.067,.89), IRON)
		for x: float in [-.337,.337]:
			for z: float in [-.369,0.,.369]:
				var foot := Vector3(x,.094,z)
				g.stamp("pole", foot, Vector3(.079,.013,.079), BLACK)
				g.stamp("pole", foot+Vector3.UP*.019, Vector3(.054,.035,.054), STEEL)
		# Folded channel and inner hydraulic ram with a guide rail on each edge.
		g.box(Vector3(side*.127,1.812,0), Vector3(.181,3.48,.47), PAINT)
		g.box(Vector3(side*.029,1.812,0), Vector3(.024,3.44,.41), BLACK)
		for d: float in [-1.,1.]:
			g.box(Vector3(-side*.067, 1.812, d*.215), Vector3(.26,3.48,.04), PAINT)
			g.stamp("aluminum", Vector3(-side*.186, 1.812,d*.19), Vector3(.042,3.43,.074), STEEL)
			g.box(Vector3(.017*side,.207,d*.281), Vector3(.32,.069,.313), IRON, Basis(Vector3.RIGHT,.79*d))
			# Arms fold longitudinally against the post, clear of the driving lane.
			var p := Vector3(-side*.257,.18,.327*d)
			g.stamp("pole", p, Vector3(.205,.19,.205), IRON)
			g.stamp("pole", p+Vector3.UP*.103, Vector3(.107,.023,.107), STEEL)
			g.box(p+Vector3.BACK*.385*d, Vector3(.18,.143,.808), SAFETY)
			g.stamp("aluminum", p+Vector3.BACK*.809*d, Vector3(.192,.152,.075), IRON)
			g.box(p+Vector3.BACK*1.056*d, Vector3(.135,.103,.505), SAFETY.darkened(.15))
			var pad := p+Vector3.BACK*1.268*d
			for i in 5:
				g.stamp("pole", pad+Vector3.UP*(.046+i*.013), Vector3(.096,.009,.096), STEEL)
			g.stamp("pole", pad+Vector3.UP*.134, Vector3(.198,.052,.198), BLACK)
		_rod(g, Vector3(-.077*side,.12,0), Vector3(-.077*side,1.59,0), .149, IRON)
		_rod(g, Vector3(-.077*side,1.59,0), Vector3(-.077*side,3.32,0), .078, STEEL)
		g.box(Vector3(-.229*side,.485,0), Vector3(.139,.708,.537), PAINT)
		for i in 21:
			g.box(Vector3(.013, .475+i*.138, .238), Vector3(.067,.024,.008), DARK)
		# Safety decals, pressure lines and their retaining straps.
		g.box(Vector3(0,2.241,.243), Vector3(.29,.224,.015), BLACK)
		_label(g, Vector3(0,2.253,.253), "3200 kg", .082, SAFETY)
		for i in 4:
			g.box(Vector3(0,2.531+i*.102,.247), Vector3(.258,.05,.014), SAFETY, Basis(Vector3.BACK,-side*.31))
		for j in 2:
			var line := Vector3(side*.238, .51, .086*j)
			_rod(g, line, line+Vector3.UP*2.921, .028, BLACK)
			for y: float in [.53,1.54,2.53]:
				g.stamp("pole", line+Vector3.UP*y, Vector3(.035,.045,.035), STEEL)
		if side > 0:
			_lift_controls(g)
	g.frame = Transform3D.IDENTITY
	g.box(Vector3(0,3.527,Z), Vector3(7.58,.209,.432), PAINT)
	for h: float in [3.413,3.631]:
		g.stamp("aluminum", Vector3(0,h,Z), Vector3(7.64,.035,.46), IRON)
	_rod(g, Vector3(-3.39,3.312,Z), Vector3(3.39,3.312,Z), .042, SAFETY)
	for x: float in [-3.37,3.37]:
		g.box(Vector3(x,3.35,Z), Vector3(.062,.17,.13), IRON)
	_label(g, Vector3(0,3.535,Z+.223), "A P E X     /     01", .174)


static func _lift_controls(g: Kit) -> void:
	g.box(Vector3(0,1.33,.296), Vector3(.331,.561,.167), DARK)
	g.box(Vector3(0,1.33,.382), Vector3(.289,.517,.012), IRON)
	_dial(g, Vector3(0,1.488,.406), .065)
	for i in 3:
		var key := Vector3((i-1)*.086,1.328,.391)
		g.stamp("pole", key, Vector3(.067,.025,.067), BLACK, FACE)
		g.stamp("pole", key+Vector3.BACK*.018, Vector3(.046,.023,.046), [MINT,STEEL,RED][i], FACE)
	g.stamp("pole", Vector3(0,1.18,.401), Vector3(.149,.025,.149), SAFETY, FACE)
	g.stamp("pole", Vector3(0,1.18,.429), Vector3(.092,.053,.092), RED, FACE)
	for i in 2:
		_rod(g, Vector3(-.086+.172*i,1.056,.296), Vector3(.212,.712,.16-.085*i), .021, BLACK)


static func _rack(g: Kit) -> void:
	_solid(g, Vector3(-1.942,1.358,.437),Vector3(3.25,2.716,.832))
	for x: float in [-3.51,-1.95,-.39]:
		for z: float in [.09,.765]:
			g.stamp("aluminum", Vector3(x,1.39,z), Vector3(.067,2.78,.073), IRON)
			g.box(Vector3(x,.055,z), Vector3(.134,.073,.14), PAINT)
			for j in 12:
				g.box(Vector3(x,.176+.219*j,z+.038), Vector3(.018,.044,.004), BLACK)
		for h: float in [.236,1.09,1.944,2.713]:
			g.box(Vector3(x,h,.435), Vector3(.067,.089,.738), IRON)
	for row in 3:
		var y := .148+row*.842
		for z: float in [.19,.668]:
			g.box(Vector3(-1.95,y,z), Vector3(3.21,.108,.064), SAFETY)
		for x: float in [-2.87,-1.11]:
			g.box(Vector3(x,y,.711), Vector3(.337,.081,.026), DARK)
			for j in 7:
				g.box(Vector3(x-.125+.032*j,y,.727), Vector3(.016+.006*(j%2),.037,.009), STEEL)
	g.box(Vector3(-1.95,2.701,.81), Vector3(3.23,.218,.1), PAINT)
	_label(g, Vector3(-1.95,2.703,.865), "SPORT    /    245   35    R19", .123)
	# Slatwall and wheel spigots. Heavy parts remain when the display is hit.
	_solid(g, Vector3(1.84,.385,.376), Vector3(3.43,.758,.73))
	g.box(Vector3(1.84,.408,.37), Vector3(3.42,.682,.684), DARK)
	g.box(Vector3(1.84,.776,.372), Vector3(3.48,.072,.752), STEEL)
	for i in 4:
		var at := Vector3(.57+i*.847,.412,.721)
		g.box(at, Vector3(.827,.631,.032), IRON)
		g.stamp("trim", at+Vector3(0,.256,.033), Vector3(.404,.018,.045), STEEL)
	for j in 15:
		g.stamp("aluminum", Vector3(1.84,.885+j*.14,.095), Vector3(3.49,.132,.145), DARK)
	for j in 2:
		for i in 4:
			g.stamp("pole", Vector3(.581+i*.839,1.394+j*.888,.316), Vector3(.105,.42,.105), STEEL, FACE)
	g.box(Vector3(1.84,2.972,.228), Vector3(3.52,.108,.406), IRON)


# A single hollow casing, repeated through the kit. Reuse the Sol's tyre
# finish so the grooved tread and the moulded sidewall match the car.
static func _wheels(g: Kit) -> void:
	var casing := Panels.new()
	casing.lathe([Vector2(-.084,.224),Vector2(-.116,.244),Vector2(-.125,.298),
		Vector2(-.113,.343),Vector2(-.089,.355),Vector2(.089,.355),Vector2(.113,.343),
		Vector2(.125,.298),Vector2(.116,.244),Vector2(.084,.224),Vector2(-.084,.224)],
		Color("2e3238"),Vector4(0.,.72,0.,3.),40)
	_register(g, "Tyre", casing)
	for j in 3:
		for i in 10:
			if j == 1 and i in [1,7]:
				continue
			var at := Vector3(-3.263+i*.268+.22*floori(i/5.),.482+j*.842,.432)
			g.stamp("Tyre", at, Vector3.ONE, Color.WHITE)
			if (i+j)%3 == 0:
				var axis := Basis(Vector3.RIGHT,.063*(i-4))
				var tag := at+axis.z*.357
				g.box(tag, Vector3(.143,.122,.009), Color("f4f0db"),axis)
				g.box(tag+axis.y*.036+axis.z*.007, Vector3(.141,.03,.009), SAFETY,axis)
				for k in 7:
					g.box(tag+axis.x*(k-3)*.014+axis.z*.008-axis.y*.019,Vector3(.004+.005*(k%2),.039,.01), BLACK,axis)
	for design in 3:
		var rim := Panels.new()
		var tint: Color = [Color("e1e7e9"),Color("cb9458"),Color("768694")][design]
		rim.lathe([Vector2(-.116,.244),Vector2(.095,.249),Vector2(.125,.247),
			Vector2(.127,.239),Vector2(.12,.225),Vector2(.097,.215),Vector2(-.117,.22)],
			tint,Panels.ALLOY,40)
		rim.lathe([Vector2(.072,.078),Vector2(.124,.066),Vector2(.128,0)],tint,Panels.ALLOY,24)
		rim.lathe([Vector2(.126,.032),Vector2(.137,.029),Vector2(.137,0)],BLACK,Panels.CHROME,18)
		var count: int = [5,7,10][design]
		for i in count:
			var axis := Basis(Vector3.RIGHT,TAU*i/count)
			var spoke := axis*Basis(Vector3.BACK,.092)
			rim.box(axis*Vector3(.111,.137,0), Vector3(.026,.175,.046 if design == 0 else .022), tint, Panels.ALLOY,spoke)
			if design != 1:
				rim.box(axis*Vector3(.11,.16,.028), Vector3(.027,.15,.016), tint, Panels.ALLOY,spoke*Basis(Vector3.RIGHT,.31))
		for i in 5:
			var stud := Vector3(.123,.047,0).rotated(Vector3.RIGHT,TAU*i/5.)
			rim.lathe([Vector2(0,.01),Vector2(.013,.009),Vector2(.015,0)],STEEL,Panels.CHROME,6,stud)
		_register(g, "Rim%d"%design, rim)
	for j in 2:
		for i in 4:
			var p := Vector3(.581+i*.839,1.394+j*.888,.415)
			var axis := Basis(Vector3.UP,-PI/2.)
			g.stamp("Rim%d"%((i+j)%3),p, Vector3.ONE,Color.WHITE,axis)
			if j == 0:
				g.stamp("Tyre",p,Vector3.ONE,Color.WHITE,axis)


static func _register(g: Kit, key: String, panels: Panels) -> void:
	var part := panels.finish(Alloy)
	g._add(key, part.mesh, part.mesh.surface_get_material(0))
	part.free()


static func _bench(g: Kit) -> void:
	_solid(g, Vector3(-.767,.478,.406), Vector3(5.262,.957,.811))
	g.box(Vector3(-.767,.493,.39), Vector3(5.242,.893,.77), BLACK)
	g.stamp("aluminum", Vector3(-.767,.983,.413), Vector3(5.305,.073,.831), STEEL)
	for j in 6:
		_drawers(g, Vector3(-2.945+j*.875,.493,.796),.854,.84, PAINT if j%3 == 0 else DARK)
		var stud := Vector3(-2.945+j*.875,2.698,.261)
		g.box(stud, Vector3(.86,.657,.463), DARK)
		g.box(stud+Vector3.BACK*.243, Vector3(.842,.609,.037), PAINT)
		g.stamp("trim", stud+Vector3(0,-.264,.287), Vector3(.669,.035,.058), STEEL)
	g.box(Vector3(-.767,1.696,.083), Vector3(5.209,1.343,.102), Color("3c474f"))
	for i in 21:
		g.box(Vector3(-.767,1.081+i*.062,.134), Vector3(5.208,.012,.018), BLACK)
	g.box(Vector3(-.767,1.086,.161), Vector3(5.172,.129,.034), IRON)


static func _drawers(g: Kit, center: Vector3, w: float, h: float, paint: Color) -> void:
	var top := h/2.
	for i in 6:
		var depth := h*(.112 if i < 4 else .276)
		var p := center+Vector3.UP*top
		g.box(p-Vector3.UP*depth*.5, Vector3(w,depth-.012,.046),paint)
		g.stamp("trim",p+Vector3(0,-.014,.039),Vector3(w-.029,.021,.052),STEEL)
		g.box(p+Vector3(.113-w/2.,-.05,.026),Vector3(.155,.027,.01), Color("d6dbd6"))
		top -= depth


static func _compressor(g: Kit) -> void:
	# Vertical receiver with motor, cooling fins, regulator and air line reel.
	var tank := Vector3(2.93,.792,.528)
	_solid(g, Vector3(2.93, .955,.528), Vector3(.754,1.909,.805))
	g.stamp("pole",tank, Vector3(.617,1.129,.617),PAINT)
	for s: float in [-1.,1.]:
		g.stamp("bush",tank+Vector3.UP*.561*s, Vector3(.614,.309,.614),PAINT)
		g.stamp("pole",tank+Vector3.UP*.536*s, Vector3(.629,.022,.629),DARK)
		g.box(tank+Vector3(.202*s,-.655,0),Vector3(.108,.247,.441),IRON)
	g.box(tank+Vector3.UP*.718,Vector3(.819,.054,.58),DARK)
	var motor := tank+Vector3(-.133,.915,0)
	g.stamp("pole", motor, Vector3(.283,.458,.283), IRON, AXLE)
	for i in 10:
		g.stamp("pole",motor+Vector3.RIGHT*(i-4.5)*.034,Vector3(.312,.014,.312),BLACK,AXLE)
	for i in 9:
		g.box(motor+Vector3(.371,(i-4)*.04,.024),Vector3(.238,.022,.27),STEEL)
	_dial(g,tank+Vector3(.14,.834,.346),.077)
	_rod(g, tank+Vector3(.15,.833,.32), tank+Vector3(.15,.833,0),.034,SAFETY)
	var reel := Vector3(2.802,2.457,.33)
	g.stamp("pole",reel,Vector3(.814,.264,.814),IRON,FACE)
	var hose := TorusMesh.new()
	hose.inner_radius = .317
	hose.outer_radius = .346
	hose.rings = 36
	hose.ring_segments = 8
	g._add("Hose", hose, g._surface(.55,.04))
	for j in 6:
		var r := 1.-j*.089
		g.stamp("Hose",reel+Vector3.BACK*.146,Vector3(r,1,r),Color("eb7324"),FACE)
	g.stamp("pole",reel+Vector3.BACK*.151,Vector3(.294,.127,.294),DARK,FACE)
	g.stamp("pole",reel+Vector3.BACK*.224,Vector3(.163,.048,.163),STEEL,FACE)
	var tip := reel+Vector3(-.33,-1.093,.144)
	_rod(g, reel+Vector3(-.33,0.,.144), tip, .027, Color("eb7324"))
	_rod(g, tip, tip-Vector3.UP*.127, .054, STEEL)


static func _cart(g: Kit) -> void:
	_solid(g,Vector3(0,.484,0),Vector3(1.09,.967,.58))
	g.box(Vector3(0,.548,0),Vector3(1.09,.766,.566),RED.darkened(.33))
	g.box(Vector3(0,.946,0),Vector3(1.119,.056,.581),DARK)
	_drawers(g, Vector3(0,.542,.302),1.041,.689,RED)
	for s: float in [-1.,1.]:
		for d: float in [-1.,1.]:
			var at := Vector3(s*.461,.087,.195*d)
			g.stamp("pole",at,Vector3(.142,.065,.142),BLACK,AXLE)
			g.stamp("pole",at,Vector3(.07,.076,.07),STEEL,AXLE)
			g.box(at+Vector3.UP*.064,Vector3(.059,.135,.044),IRON)
		_rod(g, Vector3(.534,.866,s*.192),Vector3(.645,.866,s*.192),.03, STEEL)
	_rod(g, Vector3(.645,.866,.192),Vector3(.645,.866,-.192),.037,BLACK)


static func _tools(g: Kit) -> void:
	# Combination spanners, tips and slotted forks in ascending sizes.
	for j in 2:
		for i in 12:
			var head := Vector3(-3.159+i*.134, 2.215-.519*j, .19)
			var r := .022+.00253*i
			var tail := head-Vector3.UP*(.221+.014*i)
			_rod(g, head, tail, r*.55, STEEL)
			_rod(g, head+Vector3.FORWARD*.055,head+Vector3.BACK*.016,.015,IRON)
			g.stamp("pole", head, Vector3(2*r,.016,2*r),STEEL,FACE)
			g.stamp("pole", head,Vector3(1.32*r,.018,1.32*r),BLACK,FACE)
			g.stamp("pole", tail,Vector3(1.61*r,.015,1.61*r),STEEL,FACE)
			for s: float in [-1.,1.]:
				var jaw := tail+Vector3(.69*s,-.46,0)*r
				g.stamp("trim",jaw,Vector3(.384*r,1.399*r,.018),STEEL,Basis(Vector3.BACK,.193*s))
	# Drivers with rubber grips and a pair of socket rails.
	for i in 12:
		var grip := Vector3(-1.414+i*.082,2.089,.212)
		_rod(g, grip-Vector3.UP*(.251+.012*(i%4)), grip,.012,STEEL)
		_rod(g, grip-Vector3.UP*.076,grip+Vector3.UP*.068,.044,RED if i%2 else SAFETY)
		_rod(g, grip-Vector3.UP*.05,grip+Vector3.UP*.059,.048,BLACK)
	for j in 2:
		var rail := Vector3(-.921,1.325+.19*j,.209)
		g.stamp("trim", rail, Vector3(1.032,.03,.084), BLACK)
		for i in 14:
			var bit := rail+Vector3(.07*i-.447,.048,0)
			var width := .029+.002*i
			g.stamp("pole",bit,Vector3(width,.089,width), STEEL)
			g.stamp("pole",bit+Vector3.UP*.045,Vector3(width*.736,.005,width*.736),DARK)
	for i in 5:
		var pivot := Vector3(-.196,1.401+i*.186,.221)
		g.stamp("pole",pivot,Vector3(.061,.037,.061),STEEL,FACE)
		for s: float in [-1.,1.]:
			var start := pivot+Vector3(.065,-s*.014,0)
			_rod(g, pivot+Vector3(-.095,s*.025,0),start,.025,STEEL)
			_rod(g, start,pivot+Vector3(.212,-s*.057,0),.035,RED if i%2 else PAINT)
	# Bottles and aerosol tins grouped on the end of the bench.
	for i in 8:
		var can := Vector3(1.12+(i%4)*.177,1.147,.267+floori(i/4.)*.196)
		g.stamp("pole",can,Vector3(.129,.254,.129),STEEL)
		var color: Color = [RED,PAINT,SAFETY,DARK][i%4]
		g.stamp("pole",can,Vector3(.131,.224,.131),color)
		g.stamp("pole",can+Vector3.UP*.044,Vector3(.132,.032,.132),Color.WHITE)
		g.stamp("pole",can+Vector3.UP*.154,Vector3(.118,.061,.118),BLACK)
	_worktop(g)
	_monitor(g,Vector3(.807,1.78,.246),1.29)
	g.frame = CART
	for i in 4:
		var handle := Vector3((i-1.5)*.179,.997,0)
		var delta := Vector3(.112,0,.123)
		_rod(g, handle-delta,handle+delta,.021,STEEL)
		_rod(g, handle,handle+delta,.039,BLACK if i%2 else RED)
		g.stamp("pole",handle-delta,Vector3(.059,.024,.059),STEEL)


static func _worktop(g: Kit) -> void:
	# Swivel vise with a chrome lead screw, serrated jaws and sliding handle.
	var p := Vector3(-2.82,1.021,.597)
	g.stamp("pole",p+Vector3.UP*.033,Vector3(.234,.066,.234),IRON)
	g.stamp("pole",p+Vector3.UP*.077,Vector3(.17,.057,.17),PAINT)
	g.box(p+Vector3(0,.12,.073),Vector3(.146,.09,.4),PAINT)
	for shift: float in [-.052,.186]:
		g.box(p+Vector3(0,.183,shift),Vector3(.189,.14,.061),PAINT)
		g.stamp("trim",p+Vector3(0,.247,shift),Vector3(.221,.044,.084),STEEL)
	g.stamp("pole",p+Vector3(0,.12,.283),Vector3(.059,.13,.059),STEEL,FACE)
	var screw := p+Vector3(0,.12,.317)
	var handle := Vector3(.101,.09,0)
	_rod(g,screw-handle,screw+handle,.016,STEEL)
	for s: float in [-1.,1.]:
		g.stamp("pole",p+Vector3(.099*s,.043,0),Vector3(.044,.069,.044),STEEL)
		g.stamp("bush",screw+handle*s,Vector3.ONE*.028,STEEL)
	# A line of machined pistons on a mat and a cordless impact driver.
	g.box(Vector3(-1.4,1.024,.554),Vector3(.944,.008,.402),BLACK)
	for i in 4:
		var piston := Vector3(-1.7+i*.191,1.11,.573+.041*sin(i*2.))
		g.stamp("pole",piston,Vector3(.147,.164,.147),STEEL)
		for j in 3:
			g.stamp("pole",piston+Vector3.UP*(.029+j*.018),Vector3(.149,.006,.149),DARK)
		g.stamp("pole",piston-Vector3.UP*.027,Vector3(.051,.151,.051),IRON,FACE)
	var base := Vector3(.513,1.054,.581)
	g.box(base,Vector3(.17,.064,.11),DARK)
	g.box(base+Vector3.UP*.032,Vector3(.161,.024,.107),SAFETY)
	g.box(base+Vector3.UP*.113,Vector3(.071,.187,.072),BLACK,Basis(Vector3.BACK,.167))
	g.stamp("pole",base+Vector3.UP*.213,Vector3(.122,.211,.122),SAFETY,AXLE)
	g.stamp("pole",base+Vector3(-.123,.213,0),Vector3(.074,.073,.074),IRON,AXLE)
	g.stamp("pole",base+Vector3(-.187,.213,0),Vector3(.048,.066,.048),STEEL,AXLE)


static func _reception(g: Kit) -> void:
	# Order pad and ballpoint near the owner. A second screen faces customers.
	g.frame = Transform3D(Basis(Vector3.UP,.164), Vector3(-1.37,1.04,-9.722))
	g.box(Vector3.UP*.011,Vector3(.269,.021,.363), Color("453b2a"))
	g.box(Vector3.UP*.024,Vector3(.238,.008,.31),Color("e5e5df"))
	g.stamp("trim",Vector3(0,.034,-.139),Vector3(.15,.013,.05),STEEL)
	for i in 7:
		g.box(Vector3(0,.029,-.083+i*.024),Vector3(.183,.002,.004),IRON)
	_rod(g, Vector3(.046,.037,.117),Vector3(.118,.037,-.037),.011,PAINT)
	g.frame = Transform3D(Basis(Vector3.UP,-.123),Vector3(.699,1.04,-9.762))
	g.stamp("aluminum",Vector3(0,.019,0),Vector3(.367,.034,.213),IRON)
	g.stamp("aluminum",Vector3(0,.196,-.05),Vector3(.072,.355,.047),DARK)
	_monitor(g,Vector3(0,.382,0),.773)
	g.frame = Transform3D.IDENTITY
	# Color samples and lidded tins on the customer side.
	for i in 3:
		var p := Vector3(1.81+i*.257,1.177,-9.716)
		var tint: Color = [Color("118c88"),SAFETY,RED][i]
		g.stamp("pole",p,Vector3(.215,.273,.215),STEEL)
		g.stamp("pole",p,Vector3(.218,.224,.218),tint)
		g.stamp("pole",p+Vector3.UP*.139,Vector3(.195,.004,.195),tint)
		g.stamp("pole",p-Vector3.UP*.039,Vector3(.22,.035,.22),DARK)
	# Sectioned turbine housing on a rubber mat, with curved vanes.
	var hub := Vector3(-2.96,1.254,-9.75)
	g.box(hub-Vector3.UP*.201,Vector3(.621,.024,.472),DARK)
	g.stamp("pole",hub,Vector3(.394,.256,.394),STEEL,FACE)
	g.stamp("pole",hub,Vector3(.308,.279,.308),IRON,FACE)
	g.stamp("pole",hub,Vector3(.263,.286,.263),BLACK,FACE)
	for i in 12:
		var spin := Basis(Vector3.BACK,TAU*i/12.)
		g.stamp("trim",hub+spin.y*.067+Vector3.BACK*.153,Vector3(.018,.106,.039),STEEL,spin*Basis(Vector3.BACK,.354))
	g.stamp("pole",hub+Vector3.BACK*.167,Vector3(.074,.074,.074),STEEL,FACE)
	_rod(g,hub+Vector3(0,.14,0),hub+Vector3(.265,.14,0),.134,STEEL)
	g.stamp("pole",hub+Vector3(.256,.14,0),Vector3(.177,.036,.177),IRON,AXLE)
	g.stamp("pole",hub+Vector3(.276,.14,0),Vector3(.106,.008,.106),BLACK,AXLE)


# One mipmapped display shared by the bench and reception. Thin subpixel
# lines on geometry shimmer at distance, particularly in the driving view.
static func _screen_material(g: Kit) -> void:
	var screen := Image.create_empty(800,450,false,Image.FORMAT_RGB8)
	screen.fill(Color("0e1926"))
	for j in 7:
		screen.fill_rect(Rect2i(35,76+j*50,565,2),Color("324152"))
	for j in 11:
		screen.fill_rect(Rect2i(36+j*56,76,2,300),Color("324152"))
	for j in 4:
		screen.fill_rect(Rect2i(645,86+j*77,126,43),Color("223346"))
		screen.fill_rect(Rect2i(650,94+j*77,108-j*19,27),SAFETY if j==2 else MINT)
	for i in 560:
		var t := i/559.
		var power := int(362.-282.*sin(t*1.88)+87.*pow(t,9.))
		var torque := int(327.-184.*sin(t*2.58))
		screen.fill_rect(Rect2i(36+i,power,2,6),MINT)
		screen.fill_rect(Rect2i(36+i,torque,2,5),SAFETY)
	screen.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = ImageTexture.create_from_image(screen)
	g._add("Dyno", QuadMesh.new(), material)


static func _monitor(g: Kit, at: Vector3, scale: float) -> void:
	var saved := g.frame
	g.frame = saved * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale),at)
	g.box(Vector3.ZERO,Vector3(.963,.57,.056),BLACK)
	g.stamp("Dyno",Vector3.BACK*.031,Vector3(.917,.516,1),Color.WHITE)
	g.stamp("neon",Vector3(.404,-.272,.03),Vector3(.021,.006,.005),MINT)
	_label(g,Vector3(-.271,.212,.035), "APEX   /   DYNO", .051)
	_label(g,Vector3(-.08,-.207,.035), "2              4              6              8        RPM", .031)
	g.frame = saved
