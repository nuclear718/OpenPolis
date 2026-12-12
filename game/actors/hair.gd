extends RefCounted
## Groom control points are in millimeters relative to the chin. Strip width,
## strand coordinates and shading use the same units until the vertex upload.

const GROOM := preload("res://game/actors/hair.gdshader")
const Cut := preload("res://game/actors/tailor.gd")
const INK := Color("141822")
const STEEL := Color("b6b9bc")
const CROWN := Vector3(0, 132, 0)
const HAIRLINE := [92.,92.,89.,82.,76.,73.,72.,74.,76.,73.,67.,63.,62.]
enum { COURIER, BARISTA, ARTIST, COACH, HOST }

var _rng := RandomNumberGenerator.new()
var _style: int
var _street := false
var _dye: Color
var _jacket: Color
var _tools := Cut.new()
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _tangents := PackedFloat32Array()
var _uv := PackedVector2Array()
var _kinds := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


static func street_colour(style: int, variant: int) -> Color:
	const SHADES := [Color("271c18"), Color("432b20"), Color("5b3e2c"),
		Color("231f20"), Color("786341"), Color("383331"), Color("442d26")]
	return SHADES[(variant*2 + style*3) % SHADES.size()]


func build(parent: Node3D, style: int, jacket: Color, variant: int = -1) -> void:
	_style = style % 5
	_rng.seed = 307 + _style
	_jacket = jacket
	_dye = [Color("241a14"), Color("30221e"), Color("312b27"),
		Color("60311e"), Color("292522")][_style]
	_street = variant >= 0
	if _street:
		_tools.street = true
		_rng.seed += variant * 179
		_dye = street_colour(style, variant)
		var choices := [BARISTA, COACH, HOST] if style in [BARISTA, COACH] else [ARTIST, HOST, COURIER]
		_style = choices[(style + variant) % choices.size()]
	_scalp()
	match _style:
		BARISTA:
			_chignon()
		ARTIST:
			_curls()
		HOST:
			_sweep(true)
			if not _street:
				_headphones()
		_:
			if _style == COACH:
				_ponytail()
			_cap()
	_flyaways()
	if _style != ARTIST and not (_street and _style == HOST):
		_tools.bind(parent, "Accessories")
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_TANGENT] = _tangents
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_TEX_UV2] = _kinds
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var mat := ShaderMaterial.new()
	mat.shader = GROOM
	mesh.surface_set_material(0, mat)
	var strands := MeshInstance3D.new()
	strands.mesh = mesh
	strands.name = "Hair"
	parent.add_child(strands)


func _push(at: Vector3, n: Vector3, axis: Vector3, tint: Color, uv: Vector2,
		fabric := false) -> void:
	_vertices.append(at * .001)
	_normals.append(n)
	_tangents.append(axis.x)
	_tangents.append(axis.y)
	_tangents.append(axis.z)
	_tangents.append(1.)
	_uv.append(uv)
	_kinds.append(Vector2.RIGHT if fabric else Vector2.ZERO)
	_colors.append(Color(tint.r, tint.g, tint.b))


func _grid(start: int, width: int, length: int, flip := false) -> void:
	for y in length - 1:
		for x in width - 1:
			var a := start + y*width + x
			var b := a + (width if flip else 1)
			var c := a + (1 if flip else width)
			var d := a + width + 1
			_indices.append_array(PackedInt32Array([a, b, c, b, d, c]))


func _curve(keys: Array, steps := 3) -> PackedVector3Array:
	var points := PackedVector3Array()
	if _street:
		steps = mini(steps, 2)
	for i in keys.size()-1:
		var p: Vector3 = keys[i]
		for j in steps:
			points.append(p.cubic_interpolate(keys[i+1], keys[maxi(0,i-1)],
				keys[mini(keys.size()-1,i+2)], float(j)/steps))
	points.append(keys.back())
	return points


# Parallel-transport the strip frame to avoid a visible kink on looping curls.
func _lock(path: PackedVector3Array, radius: float, outward: Vector3,
		bloom := 1., taper := .64, twist := 0.) -> void:
	var base := _vertices.size()
	var shade := _rng.randf_range(.83, 1.17) * bloom
	var offset := _rng.randf_range(0., 370.)
	var right := Vector3.ZERO
	var distance := 0.
	var steps := path.size()
	var columns := (3 if _street else 4) if radius > 2.0 else 2
	for i in steps:
		var t := float(i)/(steps-1)
		var axis := (path[mini(i+1,steps-1)] - path[maxi(i-1,0)]).normalized()
		if i == 0:
			right = outward.cross(axis).normalized()
			if right.is_zero_approx():
				right = Vector3.RIGHT.slide(axis).normalized()
		else:
			distance += path[i].distance_to(path[i-1])
			right = right.slide(axis).normalized().rotated(axis, twist / (steps-1))
		var n := axis.cross(right)
		var r := radius*(.36 + .64*smoothstep(0., .20, t))*(1.-.97*smoothstep(taper,1.,t))
		var tone := _dye * shade * (.88 + .12 * smoothstep(0., .27, t))
		for j in columns:
			var f := 2.*float(j)/(columns-1)-1.
			var at := path[i] + r*(right*f + n*(.35-.35*f*f))
			_push(at, (n + right*f*.60).normalized(), axis, tone, Vector2(offset + f*r, distance))
	_grid(base, columns, steps)


func _hairline(angle: float) -> float:
	var a := absf(wrapf(angle, -PI, PI))
	var wave := sin(angle*18.) + 1.3*sin(angle*43.)
	var temple := 168. + 3.8*sin(angle*6.) + 2.*sin(angle*13.) + wave
	temple -= 22.*smoothstep(.54, 1.01, a)
	temple -= 32.*smoothstep(.95, 1.16, a)*(1.-smoothstep(1.16,1.44,a))
	return lerpf(temple, 56. + 9.*cos(2.*a) + wave, smoothstep(1.62,2.51,a))


func _surface(angle: float, altitude: float, puff: float) -> Vector3:
	var y := sin(altitude)
	var x := sin(angle) * cos(altitude)
	var z := -cos(angle) * cos(altitude)
	var globe := CROWN + Vector3(x*(78.+puff), y*(102.+puff), z*((107. if z < 0. else 97.)+puff))
	# Conform the roots to the temporal line and the nape, then expand into
	# the softer crown. Offsets are sampled in 15 degree intervals.
	var section := minf(11.999,absf(wrapf(angle,-PI,PI))*12./PI)
	var i := floori(section)
	var radius := lerpf(HAIRLINE[i],HAIRLINE[i+1],section-i)
	var lift := maxf(0.,altitude-_root(angle))
	var bias := lerpf(11.,45.,smoothstep(.6,2.9,section*.26))
	var base := Vector3(sin(angle), 0.,-cos(angle)) * (radius-4.+puff+lift*bias)
	base.y = globe.y
	return base.lerp(globe,smoothstep(0.,.23,lift))


func _root(angle: float) -> float:
	return asin((_hairline(angle)-CROWN.y)/102.)


func _scalp() -> void:
	# A continuous shaded underlayer keeps partings opaque in distant views.
	var cut := _style in [HOST, ARTIST, COURIER]
	var rings := 8 if _street else 14
	var sides := 48 if _street else 96
	for j in rings+1:
		var t := float(j)/rings
		for i in sides+1:
			var a := TAU*i/sides
			var phi := lerpf(_root(a), 1.569, t)
			var puff := 2. + smoothstep(0.,.32,t)*(3. if cut else 4.)
			var point := _surface(a,phi,puff)
			var n := (point-CROWN).normalized()
			var tangent := Vector3(-sin(phi)*sin(a),cos(phi),sin(phi)*cos(a))
			var tone := _dye*(.82+.18*t)
			if cut:
				tone = tone.lerp(Color("623a31"), .32*(1.-smoothstep(.0,.25,t)))
			_push(point,n,tangent,tone,Vector2(a*90.,phi*105.))
	_grid(0, sides+1, rings+1)
	var count := 48 if _street else 93
	for i in count:
		var a := TAU * i / count
		var line := _root(a)
		var root := _surface(a,line,2.)
		if _style in [BARISTA,COACH] and cos(a)<.19:
			var tail := Vector3(0, 207 if _style == BARISTA else 151, 106)
			var turn := wrapf(PI-a,-PI,PI)
			var mid := _surface(a+turn*.30,line+.39,_rng.randf_range(7.,13.))
			var arc := _surface(a+turn*.58,line+.71,12.)
			_lock(_curve([root,mid,arc,tail]),6.5,root-CROWN,1.,.74)
		elif cut and cos(a)<.42:
			var q := a + _rng.randf_range(-.065,.065)
			_lock(_curve([root,_surface(a,line+.18,7),_surface(q,line+.49,6)]),
				_rng.randf_range(2.6,4.2),root-CROWN, .92)


func _flyaways() -> void:
	# Thin irregular baby hairs soften the outline where the growth direction
	# changes. Keep these separate from the broad strips that define the mass.
	var has_cap := _style in [COURIER,COACH]
	for i in (31 if _street else 221):
		var a := _rng.randf_range(-PI,PI)
		if has_cap and absf(a)<1.8:
			continue
		var line := _root(a)
		var bend := _rng.randf_range(-.12,.12)
		var root := _surface(a,line+.16,6.)
		var edge := _surface(a+bend,line+.055,_rng.randf_range(5.,9.))
		var tip := _surface(a+2.*bend,line-_rng.randf_range(.05,.18),11.)
		_lock(_curve([root,edge,tip],2), _rng.randf_range(.28,.97),root-CROWN,1.15,.14)
	if _style in [ARTIST,COURIER]:
		return
	# Wisps follow an asymmetric part. Comb one section over the forehead,
	# taper the other into the temple, leave some strands above the brow.
	var side := -1. if _style == HOST else 1.
	for i in (7 if _street else 17):
		var minor := i > (4 if _street else 11)
		var direction := -side if minor else side
		var part := .43 if minor else -.26
		var height := _rng.randf_range(-9.,24.) + (4. if minor else 0.)
		var drift := _rng.randf_range(-.21,.18)
		if has_cap:
			height = -7.
			part = .56 if minor else .31
			if i%3: continue
		for j in (2 if _street else 5):
			var q := _rng.randf_range(-1.,1.)
			var x := part + drift + .06*q
			var y := height + 7.*q
			var loose := _rng.randf_range(0.,5.) + q
			var puff := 1. if has_cap else 5. + loose
			var fringe := _curve([
				_brow(direction*x,193.+y*.25,3.),
				_brow(direction*(x+.07),196.+y*.44,puff+3.),
				_brow(direction*(x+.27),177.+y*.65,puff+1.),
				_brow(direction*(.53+x*.69),158.+y,puff),
				_brow(direction*(.77+x*.42),154.+y,puff-1.),
				_brow(direction*(.95+x*.16+q*.03),153.+y*1.5,puff+2.),
				_brow(direction*(1.10+q*.05),125.+y*1.5,puff+3.)],3)
			_lock(fringe,.44 if j%4 else 1.25,Vector3.FORWARD,1.25,.28,.33*direction)


func _brow(a: float, y: float, puff: float) -> Vector3:
	var radius := 96. - 21.*smoothstep(.3,1.22,absf(a))
	radius -= 18.*pow(clampf((y-144.)/51.,0.,1.),1.93)
	return Vector3(sin(a),0,-cos(a))*(radius+puff)+Vector3.UP*y


func _tendrils() -> void:
	# Looser lengths in front of each ear. The two sides hang differently.
	for s in [-1., 1.]:
		var length := 56 if s < 0 else 23
		for i in (6 if _street else 18):
			var q := _rng.randf_range(-1., 1.)
			var end := length + _rng.randf_range(-8., 24.)
			var line := _curve([Vector3(61*s,187,-65),Vector3((76+4*q)*s,158,-55+q*9),
				Vector3((78+5*q)*s,111,-39+q*5),Vector3((81+6*q)*s,78,-35+q*5),
				Vector3((78+5*q)*s, end, -48+q*11)])
			_lock(line, .33 if i>(3 if _street else 8) else 2.1, Vector3(s,0,-1),1.1,.34,q*1.9)


func _sweep(quiff: bool) -> void:
	# Starting at the roots, comb each lock across the crown. Keep the
	# meridians parallel until beyond the lower forehead to avoid a bald band.
	var count := 62 if _street else 103
	for i in count:
		var a := lerpf(-1.44,1.44,float(i)/(count-1))
		var line := _root(a)
		var f := absf(a)
		var lift := _rng.randf_range(5.,10.) + 1.7*sin(a*9.)
		var wave := -3. + _rng.randf_range(-2.,2.)
		var part := -22. if a<.45 else 5.
		var tilt := _rng.randf_range(-.4,1.4)
		var root := _surface(a, line - _rng.randf_range(.0,.038), 1.)
		var forehead := _surface(a-.09,line+.19,lift*.91)
		var mid := _surface(a-.16,line+.36,lift*1.08)
		var keys := [root,forehead,mid,
			Vector3(70.*sin(a)+wave,222.-f*f*26.+lift,-40.+19.*f*f),
			Vector3(72.*sin(a)+wave,234.-32.*f*f+lift,10.),
			Vector3(54.*sin(a)+wave,216.-f*f*29.+lift,74.),
			Vector3(15.*sin(a),214.,97.)]
		if quiff:
			keys[1] = _surface(a+part*-.004,line+.17,lift*1.08)
			keys[2] = _surface(a+part*-.011,line+.34,lift*1.44)
			keys[3] += Vector3(part*-.5, 2., -2.)
			keys[4] += Vector3(part*-.3, 0., 0.)
			keys[5] = Vector3(60.*sin(a),210.-30.*f*f,83.)
			keys[6] = Vector3(42.*sin(a),151.,79.)
			tilt *= -1.
		_lock(_curve(keys), .42 if i%3==0 else 4.1,root-CROWN,1.07,.65,tilt)


func _chignon() -> void:
	_sweep(false)
	var knot := Vector3(6., 213., 107.)
	var count := 29 if _street else 58
	for i in count:
		var a := i*TAU/count
		var winding := PackedVector3Array()
		for j in 19:
			var u := j / 18.
			var t := u*TAU
			var phi := a + t*.51
			var r := (32.-25.*cos(t)) * (.98+.055*sin(a*14.+t*1.6))
			var loop := Vector3(cos(phi)*r, sin(phi)*r*.91, (u-.5)*25. - 22.*sin(t))
			winding.append(knot + loop.rotated(Vector3.RIGHT,-.51))
		_lock(winding, 6.1 if i%4 else .55, Vector3.RIGHT.rotated(Vector3.BACK,a), 1.05,.88,-a*.48)
	var tie := []
	for i in 33:
		var a := i*PI/16.
		tie.append((knot+Vector3(38*cos(a), 26*sin(a)-20., -16.))* .001)
	_tools.piping(tie, .0045, Color("30534c"), Cut.CLOTH)
	_tendrils()


func _ponytail() -> void:
	var tie := Vector3(0,147,115)
	var count := 36 if _street else 57
	for i in count:
		var a := i*TAU/count
		var spread := Vector3(cos(a),sin(a),0)
		var q := _rng.randf_range(-1.,1.)
		var strand := _curve([tie+spread*10.-Vector3.BACK*20.,tie+spread*10.,tie+Vector3(3,2,24)+spread*25.,
			Vector3(5.,117.,173.) + spread*28., Vector3(-13.,67.,178.+12.*q)+spread*32.,
			Vector3(-8.,8.+14.*q,153.+q*18.)+spread*32.,
			Vector3(27.,-56.+18.*q,149.+q*25.)+spread*34.,Vector3(16.+q*27.,-93.+15.*q,159.+q*26.)])
		_lock(strand, 6.3 if i%4 else .7,spread,1.,.66,q*3.)
	var bind := []
	for i in 25:
		var a := i*PI/12.
		bind.append((tie+Vector3(16*cos(a),16*sin(a),11))* .001)
	_tools.piping(bind,.0055,INK,Cut.CLOTH)
	_tendrils()


func _curls() -> void:
	# Distribute roots on the crown in a spiral, then curl in each local frame.
	var count := 172 if _street else 337
	var steps := 8 if _street else 12
	for i in count:
		var a := i * 2.399963
		var h := lerpf(.08, 1., (i+.25)/count)
		var phi := lerpf(maxf(_root(a),.22),PI*.5,h)
		var root := _surface(a,phi,6.)
		var n := (root-CROWN).normalized()
		var x := Vector3(cos(a), 0., sin(a))
		var y := x.cross(n)
		var path := PackedVector3Array()
		var growth := _rng.randf_range(10.,18.) * (1.+.13*cos(a))
		var width := _rng.randf_range(5.,10.)
		var phase := _rng.randf_range(0.,TAU)
		for j in steps+1:
			var t := float(j)/steps
			var twist := phase + t*TAU*1.27
			var lift := sin(PI*.84*t)*growth
			var bend := x*(t*9. + cos(twist)*width) + y*width*sin(twist)
			path.append(root + n*lift + bend)
		_lock(path, _rng.randf_range(4.7,7.0) if i%5 else .63, n,1.1,.79, 2.1)


func _cup(s: float, at: Vector3, radius: float, depth: float, color: Color,
		surface: Vector2) -> void:
	var frame := Basis(Vector3.BACK,-PI/2.*s)
	_tools.profile([
		Vector4(-depth, .87*radius, .78*radius,0),Vector4(-depth*.84,radius,.915*radius,0),
		Vector4(depth*.45,radius,.915*radius,0),Vector4(depth*.87,.96*radius,.878*radius,0),
		Vector4(depth,.84*radius,.768*radius,0)],color,surface,28,0,1.,at,frame)


func _headphones() -> void:
	# The layered headband joins the padded left and right earcups.
	for i in 5:
		var band := []
		for j in 29:
			var phi := .22 + j*(PI-.44)/28.
			band.append(Vector3(.098*cos(phi),.116+.130*sin(phi),.013+i*.008))
		_tools.piping(band,.006 if i in [0,4] else .009,INK,Cut.LEATHER)
	for s in [-1.,1.]:
		var ear := Vector3(.101*s,.098,.006)
		var metal := Color("75777e")
		_cup(s, ear-Vector3(.012*s,0,0),.056,.012,INK,Cut.LEATHER)
		_cup(s, ear,.055,.006,metal,Cut.BRASS)
		_cup(s, ear+Vector3(.006*s,0,0),.053,.007,INK,Cut.LEATHER)
		_cup(s, ear+Vector3(.012*s,0,0),.044,.006,_jacket.darkened(.18),Cut.BRASS)
		_cup(s, ear+Vector3(.016*s,0,0),.037,.004,metal,Cut.BRASS)
		_cup(s, ear+Vector3(.019*s,0,0),.034,.003,INK,Cut.LEATHER)
		_cup(s, ear+Vector3(.021*s,0,0),.014,.002,_jacket,Cut.BRASS)
		_tools.tab(Vector3(.103*s,.148,.024),Vector3(.006,.021,.013),INK)
		for q in [-1.,1.]:
			_tools.piping([Vector3(.106*s,.153,.024),Vector3(.11*s,.139,.008+.043*q),
				Vector3(.111*s,.103,.008+.049*q)],.0038,metal,Cut.BRASS)
		for j in 28:
			var phi := j * TAU/28.
			_tools.oval(ear+Vector3(.022*s,.027*cos(phi),.024*sin(phi)),
				Vector3(.0005,.0014,.0014),metal,Cut.BRASS,Basis.IDENTITY,6,4)


func _panel(a: float, t: float) -> Vector3:
	var phi := t*1.57
	var pinch := sin(9.*a+1.4*t)*.7 - pow(absf(cos(3.*a)),20.)*1.3
	var r := pow(cos(phi),.73)
	var y := 144. + 13.*cos(a) + 3.*cos(2.*a)
	return Vector3((95.+pinch)*r*sin(a),lerpf(y,259.,pow(sin(phi),1.14)),
		4.-(117.+pinch)*r*cos(a))


func _peak(u: float, v: float) -> Vector3:
	var edge := 1.-pow(absf(u),4.)
	return Vector3(u*(81.+14.*sin(v*PI*.8)),164.-19.*u*u-v*11.,
		lerpf(-94.+43.*u*u,-127.-57.*edge,v))


func _cap() -> void:
	var main := _jacket.darkened(.21)
	var trim := main.lightened(.27)
	var base := _vertices.size()
	for j in 14:
		var t := j/13.
		for i in 73:
			var a := i*TAU/72.
			var n := Vector3(sin(a)*cos(t*1.57),sin(t*1.57),-cos(a)*cos(t*1.57))
			var ink := main.lerp(INK,.08*pow(absf(cos(3.*a)),16.))
			_push(_panel(a,t),n,Vector3(cos(a),0,sin(a)),ink,Vector2.ZERO,true)
	_grid(base,73,14)
	var line := []
	for i in 73:
		line.append(_panel(i*TAU/72.,0.)*.001)
	_tools.piping(line,.002,main.darkened(.14))
	_tools.oval(Vector3(0,.261,.008),Vector3(.009,.0045,.009),main,Cut.CLOTH)
	for i in (0 if _street else 6):
		var phi := i*TAU/6.
		for side in [-1.,1.]:
			line = []
			for j in 15:
				line.append(_panel(phi+side*.027,j*.07)*.001)
			_tools.piping(line,.00068,trim)
		var center := _panel(phi+PI/6.,.49)*.001
		var n := (center-Vector3(0,.14,.008)).normalized()
		line = []
		for j in 13:
			var dir := Vector3.UP.cross(n).normalized().rotated(n,j*TAU/12.)
			line.append(center+dir*.004)
		_tools.piping(line,.001,main.darkened(.46))
	# A curved peak with a contrasting under-visor and concentric stitching.
	for top in [true,false]:
		base = _vertices.size()
		for j in 9:
			var v := j/8.
			for i in 33:
				var u := i/16.-1.
				var point := _peak(u,v)
				var n := Vector3(u*.48,1,-.11).normalized()
				var ink := main if top else INK
				_push(point if top else point-Vector3.UP*3.,n if top else -n,
					Vector3.RIGHT,ink,Vector2.ZERO,true)
		_grid(base,33,9,top)
	for side in [-1.,1.]:
		line = []
		for i in 13:
			line.append((_peak(side,i/12.)-Vector3.UP*1.5)*.001)
		_tools.piping(line,.002,INK)
	for j in (1 if _street else 5):
		line = []
		for i in 41:
			var point := _peak(i/20.-1.,1.-j*.061)
			line.append((point+Vector3.UP*(-1.5 if j==0 else .46))*.001)
		_tools.piping(line,.002 if j==0 else .00056, INK if j==0 else trim)
	if _street:
		return
	# Embroidered open ring across the front panel.
	line = []
	for i in 31:
		var phi := .47+i*.179
		line.append((_panel(.16*cos(phi),.257+.09*sin(phi))+Vector3.FORWARD*2.)*.001)
	_tools.piping(line,.0024,Color("f3e6c7"),Cut.CLOTH)
