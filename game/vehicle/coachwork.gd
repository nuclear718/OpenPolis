extends Node3D
## The Sol 07. Dimensions are local to the rigid body's spring and wheel mounts.
## Positive Z is the tail. Every car surface is on visual layer 2, excluded from headlight and contact decals.

const Panels = preload("res://game/vehicle/panels.gd")
const Wheels = preload("res://game/vehicle/wheels.gd")
const RUBBER := Color("#11161b")
const TRIM := Color("#28313c")
const NICKEL := Color("#d2dadb")
const AMBER := Color("#ff9e2d")
const RED := Color("#b50d16")
const TAIL := Color("#ff2c10")
const ICE := Color("#e2faff")
const WINDOW := Color("#182d38")
const GLINT := Vector4(0.35, 0.14, 0.56, 0)
const LED := Vector4(0.11, 0.24, 0.36, 3.2)
const BRAKE := Vector4(0.12, 0.23, 0.4, -1)
const REVERSE := Vector4(0.75, 0.14, 0.7, -2)
const RADIUS := 0.35
const TRACK_CAPACITY := 340
const ARCH_RADIUS := 0.434
const AXLE := 1.31
const SILL := -0.347
const BAND := [0.0, 0.020, 0.161, 0.174, 0.186]

var driver: MeshInstance3D
var passenger: MeshInstance3D
var reflective_surfaces: Array[ShaderMaterial] = []
var _body := Panels.new()
var _glass := Panels.new()
var _car_mesh: MeshInstance3D
var _paint: Color
var _ivory: Color
var _wheels: Array[Node3D] = []
var _rims: Array[MeshInstance3D] = []
var _spin := PackedFloat32Array()
var _stop_lamps: Array[OmniLight3D] = []
var _braking := false
var _reversing := false
var _skids := MultiMesh.new()
var _last := [Vector3.INF, Vector3.INF]
var _cursor := 0


func build(config: Dictionary, hubs: Array) -> void:
	_paint = Color(config.paint)
	_ivory = Color(config.stripe)
	_shell()
	_canopy()
	_cockpit()
	_tail()
	_nose()
	_car_mesh = _body.finish()
	_car_mesh.name = "Enamel"
	add_child(_car_mesh)
	reflective_surfaces.append(_car_mesh.mesh.surface_get_material(0))
	_glazing()
	driver = _person(-0.384, Color("#247c81"))
	passenger = _person(0.384, AMBER)
	_tires(hubs)
	_tracks()
	_contact_shadow()


func _width(z: float) -> float:
	var wheel := 1.0 - smoothstep(0.04, 0.83, absf(absf(z) - AXLE))
	return 0.906 + 0.074*wheel - 0.082*pow(smoothstep(1.77, 2.12, absf(z)), 2.5)


func _height(z: float) -> float:
	return (0.243 + 0.048*smoothstep(-0.8, 1.73, z) - 0.084*pow(smoothstep(0.9,2.1,-z), 2)
		- 0.021*smoothstep(1.99,2.098,absf(z)))


func _bonnet(z: float, factor: float, s: float) -> Vector3:
	var bulge := 1.0 - smoothstep(0.0, 0.79, absf(absf(z)-AXLE))
	var lift := smoothstep(0.51,0.80,factor)*(0.016+0.065*bulge)
	lift -= 0.010*factor*factor + 0.082*pow(smoothstep(0.82,1.028,factor),2)
	return Vector3(_width(z)*factor*s, _height(z)+lift, z)


func _side(z: float, y: float, s: float) -> Vector3:
	var shoulder := _bonnet(z, 1.0, s).y
	var f := clampf((shoulder-y)/(shoulder-SILL), 0, 1)
	var flute := 0.023 * sin(PI*f*1.4) * (1.0 - smoothstep(0.48,1.10,absf(z)))
	return Vector3(s*(_width(z)+flute-0.047*f*f), y, z)


func _shell() -> void:
	var stations := [-2.079, -2.066, -2.044, -2.005, -1.957, -1.889, -1.81]
	var cut := {}
	for axle: float in [-AXLE, AXLE]:
		stations.append(axle-ARCH_RADIUS-0.012)
		for i in 25:
			var angle := -PI/2 + i*PI/24
			var z := axle + ARCH_RADIUS*sin(angle)
			cut[z] = -0.25 + ARCH_RADIUS*cos(angle)
			stations.append(z)
		stations.append(axle+ARCH_RADIUS+0.012)
		if axle < 0:
			for i in range(-7,8):
				stations.append(i*0.11)
	stations.append_array([1.82, 1.92, 1.996, 2.031, 2.055, 2.069, 2.079])
	var sections := BAND + [0.33,0.46,0.54,0.63,0.72,0.79,0.845,0.90,0.947,0.977,0.993,1.0]
	for s: float in [-1,1]:
		var deck := []
		var flanks := []
		for z: float in stations:
			var crown := PackedVector3Array()
			for f in sections:
				crown.append(_bonnet(z, f, s))
			deck.append(crown)
			var flank := PackedVector3Array()
			var top := crown[-1].y
			for f in [0.0,0.075,0.195,0.38,0.57,0.72,0.86,1.0]:
				var y := lerpf(top, cut.get(z,SILL), f)
				flank.append(_side(z,y,s))
			flanks.append(flank)
		_body.loft(deck, Vector3.UP+Vector3.RIGHT*s, _paint, Panels.ENAMEL, {1:_ivory, 3:_ivory})
		_body.loft(flanks, Vector3.RIGHT*s, _paint, Panels.ENAMEL)
		_arch(s, -AXLE)
		_arch(s, AXLE)
		_doors(s)
		for z in [-2.079, 2.079]:
			for i in sections.size()-1:
				var a := _bonnet(z,sections[i],s)
				var b := _bonnet(z,sections[i+1],s)
				_body.face(a,b,Vector3(b.x*0.946,SILL,z),Vector3(a.x*0.946,SILL,z),
					_paint,Vector3.BACK*z,Panels.ENAMEL)
	_body.box(Vector3(0,-0.158,0), Vector3(1.286,0.396,3.998), RUBBER, Panels.TIRE)
	_body.box(Vector3(0,-0.235,0), Vector3(1.748,0.212,1.69), RUBBER, Panels.TIRE)


func _arch(s: float, axle: float) -> void:
	var lip := []
	var well := []
	var last := Vector3.ZERO
	for i in range(-1,26):
		var angle := -PI/2+clampi(i,0,24)*PI/24
		var extra := -0.099 if i < 0 or i > 24 else 0.0
		var radial := Vector3(0,cos(angle),sin(angle))
		var edge := Vector3(0,-0.25+extra,axle)+radial*ARCH_RADIUS
		var base := _side(edge.z,edge.y,s)
		var x := s*(0.986+0.015*cos(angle))
		var inner := Vector3(x,edge.y,edge.z)-radial*0.025
		# The tapered lip covers the opening. A black return seals the wheel tub.
		lip.append(PackedVector3Array([base+radial*0.033-Vector3.RIGHT*s*0.006,
			base+Vector3.RIGHT*s*0.006+radial*0.017,Vector3(x,edge.y,edge.z),inner]))
		var inset := Vector3(0.595*s,inner.y,inner.z)
		well.append(PackedVector3Array([inner,inset]))
		if i >= 0:
			_body.face(last,inset,Vector3(inset.x,-0.36,inset.z),Vector3(last.x,-0.36,last.z),
				RUBBER, Vector3.RIGHT*s, Panels.TIRE)
		last = inset
	_body.loft(lip, Vector3.RIGHT*s, _paint, Panels.ENAMEL, {2:TRIM})
	_body.loft(well, Vector3.DOWN, RUBBER, Panels.TIRE)


func _doors(s: float) -> void:
	var outward := Basis(Vector3.UP, s*PI/2)
	var seam := [Vector2(-0.774,0.20),Vector2(-0.79,0.065),Vector2(-0.752,-0.165),
		Vector2(-0.69,-0.253),Vector2(-0.62,-0.264),Vector2(0.39,-0.264),
		Vector2(0.46,-0.227),Vector2(0.525,-0.05),Vector2(0.56,0.223)]
	for i in seam.size()-1:
		var a: Vector2 = seam[i]
		var b: Vector2 = seam[i+1]
		# Follow the changing normal of the fender between door break points.
		var last := _side(a.x,a.y,s) + Vector3.RIGHT*s*0.005
		for j in 6:
			var at := a.lerp(b, float(j+1)/6.0)
			var next := _side(at.x,at.y,s) + Vector3.RIGHT*s*0.005
			_body.brace(last,next,0.007,RUBBER)
			last = next
	_body.pill(Vector3(s*0.943,0.117,0.37),Vector3(0.17,0.036,0.025),0.016,RUBBER,Panels.BLACK,outward)
	_body.pill(Vector3(s*0.959,0.121,0.37),Vector3(0.13,0.014,0.012),0.006,NICKEL,Panels.CHROME,outward)
	_body.pill(Vector3(s*0.925,-0.323,0),Vector3(1.721,0.096,0.102),0.041,TRIM,Panels.BLACK,outward)
	_body.pill(Vector3(s*0.96,-0.369,0),Vector3(1.786,0.034,0.089),0.016,RUBBER,Panels.ALLOY,outward)
	for i in 20:
		var z := -0.842+i*0.0842
		for y: float in [-0.251, -0.169]:
			var high := y + (0.071 if y < -0.2 else 0.011)
			var offset := Vector3.RIGHT*s*0.0055
			_body.face(_side(z,y,s)+offset, _side(z+0.0842,y,s)+offset,
				_side(z+0.0842,high,s)+offset, _side(z,high,s)+offset,
				_ivory,Vector3.RIGHT*s,Panels.ENAMEL)
	var number := Label3D.new()
	number.text = "07"
	number.font = preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
	number.font_size = 96
	number.pixel_size = 0.00314
	number.position = Vector3(s*0.939,0.022,-0.274)
	number.rotation.y = s * PI / 2
	number.modulate = _ivory
	number.outline_size = 11
	number.outline_modulate = RUBBER
	number.layers = 2
	number.shaded = true
	add_child(number)
	_body.brace(Vector3(s*0.778,0.303,-0.643),Vector3(s*0.961,0.389,-0.616),0.054,TRIM,Panels.BLACK)
	_body.pill(Vector3(s*0.99,0.407,-0.639),Vector3(0.228,0.113,0.108),0.048,_paint,Panels.ENAMEL)
	_body.pill(Vector3(s*0.99,0.404,-0.58),Vector3(0.221,0.106,0.017),0.047,RUBBER,Panels.BLACK)
	_body.pill(Vector3(s*0.99,0.404,-0.568),Vector3(0.199,0.082,0.012),0.037,NICKEL,Panels.CHROME)
	_body.pill(Vector3(s*0.99,0.394,-0.696),Vector3(0.16,0.012,0.009),0.005,AMBER,GLINT)


func _screen(side: float, width: float, t: float, end: float) -> Vector3:
	var z0 := -0.958 if end < 0 else 1.519
	var z1 := -0.23 if end < 0 else 0.734
	var z := lerpf(z0,z1,t) + end*(1-width*width)*lerpf(0.072,0.056,t)
	var x := width*side*lerpf(0.813,0.638,t)
	var y := lerpf(0.244 if end < 0 else 0.305,0.722,t)
	y += (1.0-width*width)*lerpf(0.012,0.046,t)+sin(PI*t)*0.017
	return Vector3(x,y,z)


func _canopy() -> void:
	for s: float in [-1,1]:
		var roof := []
		for i in 9:
			var t := i/8.0
			var row := PackedVector3Array()
			for x: float in BAND+[0.308,0.432,0.51,0.583,0.616,0.639]:
				var f := x/0.639
				var p := _screen(s,f,1,-1).lerp(_screen(s,f,1,1),t)
				p.y += sin(t*PI)*0.028+0.015*(1.0-pow(f,12))
				row.append(p)
			roof.append(row)
		_body.loft(roof,Vector3.UP,_paint,Panels.ENAMEL,{1:_ivory,3:_ivory,9:TRIM})
		for end: float in [-1,1]:
			var screen := []
			for j in 9:
				var row := PackedVector3Array()
				for i in 9:
					row.append(_screen(s,i/8.0,j/8.0,end))
				screen.append(row)
			_glass.loft(screen,Vector3.UP+Vector3.BACK*end,WINDOW,GLINT)
			for i in 8:
				var t := i/8.0
				_body.brace(_screen(s,t,0,end),_screen(s,t+0.125,0,end),0.039,RUBBER,Panels.BLACK)
				_body.brace(_screen(s,t,1,end),_screen(s,t+0.125,1,end),0.049,_paint,Panels.ENAMEL)
				_body.brace(_screen(s,1,t,end),_screen(s,1,t+0.125,end),0.066 if end < 0 else 0.094,_paint,Panels.ENAMEL)
		var side := []
		var pillar := []
		var last := Vector3.ZERO
		for j in 9:
			var t := j/8.0
			var a := _screen(s,1,t,-1)
			var b := _screen(s,1,t,1)
			var edge := b-Vector3.BACK*lerpf(0.468,0.088,t)
			var post := a.lerp(b,0.568)
			var mid := a.lerp(edge,0.68)+Vector3.RIGHT*s*sin(t*PI)*0.015
			side.append(PackedVector3Array([a,mid,edge]))
			pillar.append(PackedVector3Array([edge,b]))
			if j > 0:
				_body.brace(last,post,0.064,TRIM,Panels.BLACK)
			last = post
			if j == 0 or j == 8:
				_body.brace(a,b,0.048,RUBBER,Panels.BLACK)
		_glass.loft(side,Vector3.RIGHT*s,WINDOW,GLINT)
		_body.loft(pillar,Vector3.RIGHT*s,_paint,Panels.ENAMEL)
		# Fine horizontal demister wires sit against the inner rear glass.
		for j in 10:
			var t := 0.08+j*0.071
			for i in 5:
				_body.brace(_screen(s,i*0.2,t,1),_screen(s,(i+1)*0.2,t,1),0.0028,TRIM)


func _glazing() -> void:
	var pane := _glass.finish()
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/vehicle/glass.gdshader")
	reflective_surfaces.append(material)
	pane.mesh.surface_set_material(0,material)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.name = "SolarGlass"
	add_child(pane)


func _cockpit() -> void:
	_body.box(Vector3(0,0.239,0.164),Vector3(1.55,0.085,1.92),RUBBER,Panels.TIRE)
	_body.pill(Vector3(0,0.278,-0.542),Vector3(1.48,0.119,0.48),0.049,TRIM,Panels.TIRE)
	_body.pill(Vector3(0,0.294,0.882),Vector3(1.435,0.079,0.507),0.038,RUBBER,Panels.TIRE)
	_body.pill(Vector3(0,0.649,-0.302),Vector3(0.228,0.062,0.033),0.024,TRIM,Panels.BLACK)
	_body.brace(Vector3(0,0.657,-0.306),Vector3(0,0.711,-0.286),0.016,RUBBER)
	for s: float in [-1,1]:
		var x := s*0.384
		_body.pill(Vector3(x,0.371,0.377),Vector3(0.453,0.351,0.123),0.105,TRIM,Panels.TIRE)
		_body.pill(Vector3(x,0.567,0.405),Vector3(0.245,0.198,0.139),0.058,RUBBER,Panels.TIRE)
		_body.pill(Vector3(x,0.575,0.479),Vector3(0.141,0.033,0.012),0.013,TRIM,Panels.BLACK)
		_body.brace(Vector3(s*0.537,0.325,0.445),Vector3(s*0.227,0.499,0.445),0.036,_paint)
		_body.brace(Vector3(s*0.71,0.325,0.99),Vector3(s*0.51,0.662,0.636),0.033,TRIM,Panels.ALLOY)
	var wheel_axis := Basis(Vector3.UP,-PI/2)*Basis(Vector3.BACK,0.23)
	_body.lathe([Vector2(-0.017,0.135),Vector2(-0.012,0.151),Vector2(0.012,0.151),
		Vector2(0.017,0.135),Vector2(0.008,0.123)],RUBBER,Panels.TIRE,20,Vector3(-0.384,0.396,-0.264),wheel_axis)
	_body.box(Vector3(-0.384,0.382,-0.264),Vector3(0.261,0.038,0.027),TRIM,Panels.ALLOY)


func _person(x: float, shirt: Color) -> MeshInstance3D:
	var skin := Color("#c98557")
	_body.pill(Vector3(x,0.323,0.172),Vector3(0.368,0.241,0.19),0.08,shirt,Panels.TIRE)
	for arm: float in [-1, 1]:
		var reach := -0.267 if x < 0 else -0.091
		_body.brace(Vector3(x+arm*0.164,0.368,0.127),Vector3(x+arm*0.135,0.366,reach),0.073,shirt)
		_body.pill(Vector3(x+arm*0.135,0.368,reach),Vector3(0.068,0.078,0.076),0.032,skin)
	_body.pill(Vector3(x,0.514,0.114),Vector3(0.184,0.239,0.201),0.085,skin,Panels.TIRE)
	_body.pill(Vector3(x,0.604,0.148),Vector3(0.202,0.127,0.214),0.063,RUBBER,Panels.TIRE)
	_body.pill(Vector3(x,0.549,0.208),Vector3(0.196,0.191,0.115),0.076,RUBBER,Panels.TIRE)
	_body.pill(Vector3(x,0.532,0.007),Vector3(0.18,0.048,0.033),0.016,TRIM,Panels.BLACK)
	var person := _body.finish()
	person.hide()
	add_child(person)
	return person


func _tail() -> void:
	# Reflected red spill on the road, independent of the lens emission.
	for side: float in [-1., 1.]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * .59, -.07, 2.22)
		lamp.omni_range = 1.62
		lamp.omni_attenuation = .85
		lamp.light_color = Color("ff3618")
		lamp.light_energy = .28
		lamp.light_cull_mask = 1
		add_child(lamp)
		_stop_lamps.append(lamp)
	# Beltline, recessed lamp housing and low two-post aerofoil.
	_body.pill(Vector3(0,0.063,2.061),Vector3(1.777,0.263,0.105),0.082,TRIM,Panels.BLACK)
	_body.pill(Vector3(0,0.068,2.071),Vector3(1.744,0.229,0.107),0.066,RUBBER,GLINT)
	_body.pill(Vector3(0,-0.111,2.053),Vector3(1.809,0.133,0.135),0.053,_paint,Panels.ENAMEL)
	_body.pill(Vector3(0,-0.252,2.033),Vector3(1.832,0.232,0.181),0.087,TRIM,Panels.BLACK)
	_body.pill(Vector3(0,-0.324,2.065),Vector3(1.765,0.122,0.139),0.053,RUBBER,Panels.SATIN)
	_body.pill(Vector3(0,0.064,2.128),Vector3(0.495,0.161,0.019),0.022,NICKEL,Panels.CHROME)
	_body.pill(Vector3(0,0.064,2.138),Vector3(0.477,0.145,0.012),0.016,_ivory)
	var plate := Label3D.new()
	plate.text = "OP · 07"
	plate.font = preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
	plate.font_size = 82
	plate.pixel_size = 0.00162
	plate.position = Vector3(0,0.063,2.147)
	plate.modulate = RUBBER
	plate.outline_size = 0
	plate.layers = 2
	plate.shaded = true
	add_child(plate)
	var tilt := Basis(Vector3.RIGHT,-0.112)
	_body.pill(Vector3(0,0.419,1.933),Vector3(1.869,0.048,0.194),0.023,_paint,Panels.ENAMEL,tilt)
	_body.pill(Vector3(0,0.397,1.938),Vector3(1.875,0.023,0.201),0.011,RUBBER,Panels.BLACK,tilt)
	_body.pill(Vector3(0,0.379,1.988),Vector3(0.448,0.025,0.062),0.012,TAIL,BRAKE)
	_body.pill(Vector3(0,-0.179,2.127),Vector3(1.167,0.045,0.016),0.019,RUBBER)
	for i in 18:
		_body.box(Vector3(-0.53+i*0.062,-0.179,2.134),Vector3(0.009,0.042,0.006),TRIM,Panels.ALLOY)
	for s: float in [-1,1]:
		for j in 2:
			_body.box(Vector3(s*(0.168+j*0.191),-0.326,2.072),Vector3(0.018,0.15,0.202),TRIM,Panels.BLACK)
			var mouth := Vector3(s*(0.594+j*0.147),-0.281,2.078)
			var axis := Basis(Vector3.UP,-PI/2)
			_body.lathe([Vector2(-0.07,0.068),Vector2(0.084,0.068),Vector2(0.098,0.064),
				Vector2(0.098,0.054),Vector2(0.079,0.051)],NICKEL,Panels.CHROME,24,mouth,axis)
			_body.lathe([Vector2(0.080,0.051),Vector2(0.049,0.051),Vector2(0.049,0.0)],
				RUBBER,Panels.TIRE,24,mouth,axis)
			_body.box(Vector3(s*0.206,0.11-j*0.087,2.146),Vector3(0.012,0.012,0.008),TRIM,Panels.ALLOY)
		_body.pill(Vector3(s*0.581,0.077,2.129),Vector3(0.538,0.158,0.017),0.046,RED,GLINT)
		_body.pill(Vector3(s*0.582,0.078,2.140),Vector3(0.519,0.139,0.014),0.038,TAIL,LED)
		_body.pill(Vector3(s*0.584,0.077,2.149),Vector3(0.482,0.103,0.013),0.023,Color("49090f"),GLINT)
		_body.pill(Vector3(s*0.785,0.077,2.157),Vector3(0.062,0.078,0.012),0.012,AMBER,GLINT)
		_body.pill(Vector3(s*0.385,0.077,2.157),Vector3(0.062,0.078,0.012),0.012,Color("93a7b6"),REVERSE)
		for j in 7:
			var lean := Basis(Vector3.BACK,-0.21*s)
			_body.box(Vector3(s*(0.442+j*0.048),0.078,2.159),Vector3(0.032,0.081,0.012),TAIL,BRAKE,lean)
		_body.box(Vector3(s*0.547,0.347,1.914),Vector3(0.046,0.124,0.097),TRIM,Panels.BLACK)
		_body.pill(Vector3(s*0.905,0.423,1.925),Vector3(0.268,0.081,0.048),0.036,_paint,Panels.ENAMEL,
			Basis(Vector3.UP,s*PI/2))
		_body.box(Vector3(s*0.09,0.444,1.933),Vector3(0.141,0.004,0.193),_ivory,Panels.ENAMEL,tilt)


func _nose() -> void:
	_body.pill(Vector3(0,0.009,-2.065),Vector3(1.736,0.204,0.104),0.072,RUBBER,Panels.BLACK)
	_body.pill(Vector3(0,-0.158,-2.042),Vector3(1.781,0.192,0.147),0.062,_paint,Panels.ENAMEL)
	_body.pill(Vector3(0,-0.227,-2.096),Vector3(0.972,0.19,0.083),0.051,TRIM,Panels.ALLOY)
	_body.pill(Vector3(0,-0.228,-2.111),Vector3(0.936,0.168,0.074),0.042,RUBBER)
	for i in 4:
		_body.box(Vector3(0,-0.174-i*0.037,-2.15),Vector3(0.882,0.01,0.018),TRIM,Panels.ALLOY)
	_body.pill(Vector3(0,-0.345,-2.012),Vector3(1.875,0.079,0.318),0.032,TRIM,Panels.BLACK)
	_body.pill(Vector3(0,-0.378,-2.161),Vector3(1.86,0.012,0.042),0.005,_paint,Panels.ENAMEL)
	for s: float in [-1,1]:
		_body.pill(Vector3(s*0.66,-0.223,-2.086),Vector3(0.286,0.133,0.085),0.036,RUBBER)
		_body.pill(Vector3(s*0.661,-0.232,-2.132),Vector3(0.175,0.018,0.012),0.008,ICE,LED)
		_body.pill(Vector3(s*0.543,0.012,-2.111),Vector3(0.535,0.152,0.04),0.036,TRIM,GLINT)
		_body.pill(Vector3(s*0.543,0.071,-2.14),Vector3(0.49,0.014,0.016),0.006,ICE,LED)
		_body.pill(Vector3(s*0.763,-0.01,-2.141),Vector3(0.034,0.082,0.011),0.011,AMBER,LED)
		for j in 2:
			var position_lens := Vector3(s*(0.424+0.172*j),-0.006,-2.128)
			var axis := Basis(Vector3.UP,PI/2)
			_body.lathe([Vector2(-0.01,0.063),Vector2(0.016,0.056),Vector2(0.017,0.044)],
				NICKEL,Panels.CHROME,18,position_lens,axis)
			_body.lathe([Vector2(0.012,0.043),Vector2(0.024,0.034),Vector2(0.031,0)],
				ICE,LED,18,position_lens,axis)
		for j in 5:
			var a := _bonnet(-1.27+j*0.061,0.362,s)
			var b := _bonnet(-1.27+j*0.061,0.59,s)
			_body.brace(a,b,0.024,TRIM,Panels.BLACK)
		var beam := SpotLight3D.new()
		beam.position = Vector3(s*0.532,0.02,-2.174)
		beam.rotation_degrees = Vector3(-8,-2*s,0)
		beam.spot_range = 13.0
		beam.spot_angle = 26
		beam.spot_angle_attenuation = 0.81
		beam.light_color = ICE
		beam.light_energy = 1.1
		beam.spot_attenuation = 0.62
		beam.light_cull_mask = 1
		add_child(beam)


func braking(stop: bool, reverse: bool) -> void:
	if stop != _braking:
		_braking = stop
		for lamp in _stop_lamps:
			lamp.light_energy = 4.5 if stop else .28
		_car_mesh.set_instance_shader_parameter("braking", 1.0 if stop else 0.0)
	if reverse != _reversing:
		_reversing = reverse
		_car_mesh.set_instance_shader_parameter("reversing", 1.0 if reverse else 0.0)


func _tires(hubs: Array) -> void:
	var tire := Wheels.build(RADIUS)
	var material := tire.mesh.surface_get_material(0) as ShaderMaterial
	reflective_surfaces.append(material)
	var brake := Wheels.caliper(_paint, material)
	for point: Vector3 in hubs:
		var pivot := Node3D.new()
		pivot.position = point + Vector3.DOWN * 0.25
		var rim: MeshInstance3D = tire if _wheels.is_empty() else tire.duplicate()
		var caliper: MeshInstance3D = brake if _wheels.is_empty() else brake.duplicate()
		rim.basis = Basis(Vector3.UP, PI) if point.x < 0 else Basis.IDENTITY
		# Both calipers on an axle sit towards the centre of the car.
		caliper.basis = Basis(Vector3.RIGHT, -signf(point.z)*PI/2) * rim.basis
		pivot.add_child(rim)
		pivot.add_child(caliper)
		add_child(pivot)
		_wheels.append(pivot)
		_rims.append(rim)
		_spin.append(0.0)


func wheel(i: int, extension: float, angle: float, distance: float) -> void:
	var pivot := _wheels[i]
	pivot.position.y = RADIUS - extension
	pivot.basis = Basis(Vector3.UP, angle)
	_spin[i] = wrapf(_spin[i] - distance / RADIUS, -PI, PI)
	var face := Basis(Vector3.UP, PI) if pivot.position.x < 0 else Basis.IDENTITY
	_rims[i].basis = Basis(Vector3.RIGHT, _spin[i]) * face


func _contact_shadow() -> void:
	# Project only onto scenery, never the car. Depth and normal fades lift the
	# contact patch away as the chassis leaves a jump or rolls onto its side.
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	var patch := Image.create(96,192,false,Image.FORMAT_RGBA8)
	var extent := Vector3(3.1,1.03,5.68)
	for j in 192:
		var z := absf((j+0.5)/192.0-0.5)*extent.z
		for i in 96:
			var x := absf((i+0.5)/96.0-0.5)*extent.x
			var edge := Vector2(maxf(x-0.59,0),maxf(z-1.56,0)).length()
			var tire := Vector2((x-0.82)*1.24,z-AXLE).length()
			var occlusion := maxf(0.88*(1.0-smoothstep(0.08,0.858,edge)),
				1.0-smoothstep(0.15,0.407,tire))
			patch.set_pixel(i,j,Color(0.018,0.021,0.033,occlusion))
	patch.generate_mipmaps()
	var contact := Decal.new()
	contact.name = "ChassisOcclusion"
	contact.size = extent
	contact.position.y = -0.62
	contact.cull_mask = 1
	contact.layers = 2
	contact.normal_fade = 0.79
	contact.lower_fade = 1.7
	contact.upper_fade = 1.7
	contact.texture_albedo = ImageTexture.create_from_image(patch)
	# Occlusion also suppresses the sky reflection beneath the undertray.
	var damp := Image.create(8,8,false,Image.FORMAT_RGB8)
	damp.fill(Color(0.24,0.91,0.04))
	damp.generate_mipmaps()
	contact.texture_orm = ImageTexture.create_from_image(damp)
	add_child(contact)


func _tracks() -> void:
	# Bounded ring buffer in world space. Reuse slots instead of adding nodes.
	var stamp := PlaneMesh.new()
	stamp.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#101b296e")
	stamp.material = material
	_skids.transform_format = MultiMesh.TRANSFORM_3D
	_skids.mesh = stamp
	_skids.instance_count = TRACK_CAPACITY
	_skids.visible_instance_count = 0
	var marks := MultiMeshInstance3D.new()
	marks.multimesh = _skids
	marks.top_level = true
	marks.layers = 2
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marks)


func break_track(i: int) -> void:
	_last[i] = Vector3.INF


func stop_tracks() -> void:
	break_track(0)
	break_track(1)


func track(i: int, point: Vector3, sliding: bool) -> void:
	if not sliding:
		break_track(i)
		return
	var previous: Vector3 = _last[i]
	_last[i] = point
	if previous == Vector3.INF:
		return
	var delta := point - previous
	if delta.length() < 0.02 or delta.length() > 2:
		return
	var across := Vector3.UP.cross(delta).normalized()
	if across.is_zero_approx():
		return
	var basis := Basis(across * 0.22, delta.cross(across).normalized(), delta * 1.08)
	var middle := (point + previous) * 0.5 + Vector3.UP * 0.018
	_skids.set_instance_transform(_cursor, Transform3D(basis, middle))
	_cursor = (_cursor + 1) % TRACK_CAPACITY
	_skids.visible_instance_count = mini(TRACK_CAPACITY, _skids.visible_instance_count + 1)
