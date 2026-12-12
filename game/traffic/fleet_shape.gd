extends RefCounted
## All four traffic silhouettes share a strip-built body, wheel wells and
## a glazed cabin. Coordinates are relative to the road under the vehicle.

const Panels = preload("res://game/vehicle/panels.gd")
const Paint := Vector4(.53, .227, 1., 8.)
const Glass := Vector4(.16, .12, .81, 0.)
const Led := Vector4(.24,.16,.57,2.3)
const Brake := Vector4(.24,.22,.44,-1.)
const Turn := Vector4(.24,.24,.48,-2.)
const BLACK := Color("121922")
const MAT := Color("2a333b")
const CHROME := Color("dedfd9")
const ICE := Color("e7fbff")
const RUBBER := Color("171b20")
const INK := Color("161c28")
const SIGNAL := Color("ff8f18")
const TRIM := Color("6d7988")
const BODY_SHADER := preload("res://game/traffic/fleet_body.gdshader")
const GLASS_SHADER := preload("res://game/traffic/fleet_glass.gdshader")

var _shell := Panels.new()
var _panes := Panels.new()
var _w: float
var _h: float
var _l: float
var _r: float
var _axles: Array[float]
var _bus: bool
var _van: bool
var _taxi: bool
var _base: float
var _belt: float
var _top: float
var _screen: Vector2
var _lid: Vector2


func _finish(panels: Panels, shader: Shader) -> ArrayMesh:
	var part := panels.finish(shader)
	var mesh := part.mesh as ArrayMesh
	part.free()
	return mesh


func make(kind: String, size: Vector3) -> Dictionary:
	_bus = kind == "bus"
	_van = kind == "van"
	_taxi = kind == "taxi"
	_w = size.x
	_h = size.y
	_l = size.z
	_r = .469 if _bus else (.366 if _van else .334)
	_axles = [-.60*_l, .586*_l]
	if _bus:
		_axles = [-.528*_l, .571*_l]
	elif _van:
		_axles = [-.633*_l, .624*_l]
	_base = .216 if _van or _bus else .17
	_belt = _h * (.40 if _bus else (.51 if _van else .63))
	_top = _h - (.24 if _taxi else (.205 if _bus else .084))
	_screen = Vector2(-.534,.743)*_l
	_lid = Vector2(-.206,.384)*_l
	if _taxi:
		_screen = Vector2(-.562,.796)*_l
		_lid = Vector2(-.243,.48)*_l
	if _van:
		_screen = Vector2(-.819,.985)*_l
		_lid = Vector2(-.613,.958)*_l
	if _bus:
		_screen = Vector2(-.982,.988)*_l
		_lid = Vector2(-.93,.978)*_l
	_basement()
	_cabin()
	_cockpit()
	_fascia(-1.)
	_fascia(1.)
	return {"body":_finish(_shell, BODY_SHADER), "glass":_finish(_panes, GLASS_SHADER),
		"wheel":_wheel(), "radius":_r, "axles":_axles, "plate_y":_base+.173}


func _width(z: float) -> float:
	var shoulder := 1.-smoothstep(.04, .69, absf(z-_nearest(z)))
	return _w - (.023 if _bus else .035) * (1.-shoulder) \
			- .088*pow(smoothstep(.82,1.,absf(z)/_l),2.)


func _nearest(z: float) -> float:
	return _axles[0] if z < 0. else _axles[1]


func _deck(z: float) -> float:
	var arc := smoothstep(.61, 1., -z/_l)
	return _belt - (.061 if _bus else .135)*arc + .036*smoothstep(.28,.79,z/_l)


func _side(side: float, y: float, z: float) -> Vector3:
	var t := clampf((_deck(z)-y)/(_deck(z)-_base),0.,1.)
	var flare := .021*sin(t*TAU) - .05*t*t - .064*pow(1.-t,6.)
	return Vector3(side*(_width(z)+flare),y,z)


func _basement() -> void:
	var radius := _r+.067
	var stations := {}
	var count := ceili(_l*13.)
	for i in count+1:
		var z := lerpf(-_l+.046,_l-.046,float(i)/count)
		if absf(_nearest(z)-z) > radius+.012:
			stations[z] = _base
	for z: float in _axles:
		for s: float in [-1.,1.]:
			stations[z+s*(radius+.003)] = _base
		for i in 19:
			var a := -PI/2.+i*PI/18.
			stations[z+sin(a)*radius] = _r+cos(a)*radius
	var cuts := stations.keys()
	cuts.sort()
	for s: float in [-1.,1.]:
		var side := []
		var deck := []
		var direction := Vector3.RIGHT*s
		for z: float in cuts:
			var arc := _deck(z)
			var row := PackedVector3Array()
			for f: float in [0.,.065,.165,.32,.5,.72,.9,1.]:
				row.append(_side(s,lerpf(arc,stations[z],f),z))
			side.append(row)
			var top := PackedVector3Array()
			for f: float in [0.,.24,.42,.59,.71,.82,.9,.967,1.]:
				top.append(Vector3(row[0].x*f,arc+.048*(1.-f*f)+.017*smoothstep(.58,.76,f)*(1.-smoothstep(.76,.985,f)),z))
			deck.append(top)
		_shell.loft(side,direction,Color.WHITE,Paint)
		_shell.loft(deck,Vector3.UP,Color.WHITE,Paint)
		for z: float in _axles:
			_arch(s,z,radius)
		_side_detail(s)
	_shell.box(Vector3(0,_base+.053,0),Vector3(2.*_w-.5,.16,2.*_l-.19),RUBBER,Panels.TIRE)


func _arch(s: float, z: float, radius: float) -> void:
	var lip := []
	var liner := []
	for i in range(-1,20):
		var a := -PI/2.+clampi(i,0,18)*PI/18.
		var delta := Vector3(0,cos(a),sin(a))
		var loc := Vector3(0,_r if i >= 0 and i<=18 else _base,z) + delta*radius
		var base := _side(s,loc.y,loc.z)
		var edge := Vector3((_w+.012)*s,loc.y,loc.z)
		var inward := Vector3((_w-.39)*s,loc.y,loc.z)
		lip.append(PackedVector3Array([base + delta*.04,edge + delta*.021,edge,edge-delta*.016]))
		liner.append(PackedVector3Array([edge,inward,Vector3(inward.x,.16,inward.z)]))
	_shell.loft(lip,Vector3.RIGHT*s,Color.WHITE,Paint)
	_shell.loft(liner,Vector3.DOWN+Vector3.RIGHT*s,RUBBER,Panels.TIRE)


func _stripe(s: float, z1: float, z2: float, y: float, width: float,
		color: Color, style := Panels.SATIN) -> void:
	var count := ceili((z2-z1)/.15)
	var rows := []
	for i in count+1:
		var z := lerpf(z1,z2,float(i)/count)
		var offset := Vector3(s*.012,0,0)
		rows.append(PackedVector3Array([_side(s,y,z)+offset,_side(s,y+width,z)+offset]))
	_shell.loft(rows,Vector3.RIGHT*s,color,style)


func _side_detail(s: float) -> void:
	var a := _axles[0]+_r+.083
	var b := _axles[1]-_r-.083
	_stripe(s,a,b,_base+.005,.064,BLACK)
	_stripe(s,a,b,_base+.066,.02,CHROME,Panels.CHROME)
	var trim := _belt-.135
	if _taxi:
		for i in 19:
			var z := -.82+i*.091
			_stripe(s,z,z+.091,trim-.095+float(i%2)*.091,.091,BLACK)
	if _bus:
		_stripe(s,-_l+.068,_l-.068,_belt-.107,.069,ICE)
		_stripe(s,a,b,_base+.11,.22,ICE)
		_stripe(s,a,b,_base+.345,.049,SIGNAL)
	if _van:
		_stripe(s,a,b,_base+.2,.103,BLACK)
		_stripe(s,.1,b,_belt-.216,.029,TRIM)
	var seam := [a,.05,b]
	if _bus:
		seam = [a,-.09,1.15,b]
	elif _van:
		seam = [a,-.55,-.43,b]
	for z: float in seam:
		var start := _side(s,_base+.086,z)
		for i in range(1,8):
			var y := lerpf(_base+.086,_deck(z),i/7.)
			var edge := _side(s,y,z)
			var gap := Vector3(s*.005,0,0)
			_shell.brace(start+gap, edge+gap, .012, INK)
			start = edge
	if not _bus:
		for z: float in ([-.71,-.256] if _van else [-.101,b-.147]):
			var at := _side(s,trim+.017,z) + Vector3(s*.016,0,0)
			_shell.box(at,Vector3(.046,.05,.18),BLACK,Panels.BLACK)
			_shell.box(at+Vector3(.022*s,.012,.0),Vector3(.028,.027,.154),CHROME,Panels.CHROME)
	if not (_van or _bus):
		# Character crease under the glass and a chrome door accent.
		_stripe(s,a+.073,b-.012,_base+.142,.015,TRIM,Panels.CHROME)
		var edge := Vector3.ZERO
		for i in 12:
			var pos := lerpf(_screen.x+.012,-_l+.073,i/11.)
			var p := Vector3(s*(_width(pos)-.064)*.653,_deck(pos)+.035,pos)
			if i>0:
				_shell.brace(edge,p,.011,INK)
			edge = p
	var z := _screen.x+(.43 if not _bus else .29)
	var mirror := Vector3((_w+.099)*s,_belt+.156,z)
	_shell.brace(Vector3((_w-.14)*s,_belt+.057,z),mirror,.046,INK)
	var mount := Basis(Vector3.UP,.19*s)
	var shape := Vector3(.205,.118,.129) if not _bus else Vector3(.18,.356,.122)
	_shell.pill(mirror,shape,.046,INK if _bus else Color.WHITE,Panels.BLACK if _bus else Paint,mount)
	_shell.pill(mirror+mount.z*.068,shape*Vector3(.88,.87,.12),.03,TRIM,Panels.CHROME,mount)


func _edge(s: float, end: int, t: float) -> Vector3:
	var z := lerpf(_screen[end], _lid[end], t)
	var width := lerpf(_w*.91, _w*(.92 if _bus else (.852 if _van else .721)),t) + .026*sin(t*PI)
	var y := lerpf(_deck(_screen[end])-.016,_top,t)
	if _van or _bus:
		width -= lerpf(.045,.035,t)*smoothstep(.82,1.,absf(z)/_l)
	return Vector3(s*width,y,z)


func _screen_point(end: int, x: float, t: float) -> Vector3:
	var p := _edge(x,end,t)
	var dome := 1.-x*x
	p.y += dome * lerpf(.024,.039,t)
	p.z += (-1. if end==0 else 1.) * dome * (.014+.038*sin(PI*t))
	return p


func _wall(s: float, t: float, at: float) -> Vector3:
	var p := _edge(s,0,t).lerp(_edge(s,1,t),at)
	p.x += sin(PI*t)*.016*s
	return p


func _piece(s: float, x0: float, x1: float, y0: float, y1: float, color: Color, style: Vector4) -> void:
	var strips := []
	var cols := maxi(1,ceili((x1-x0)*_l*9.))
	for i in 6:
		var layer := PackedVector3Array()
		for j in cols+1:
			layer.append(_wall(s,lerpf(y0,y1,i/5.),lerpf(x0,x1,float(j)/cols)))
		strips.append(layer)
	var dest := _panes if style==Glass else _shell
	dest.loft(strips,Vector3.RIGHT*s,color,style)


func _cabin() -> void:
	var roof := []
	for i in 15:
		var row := PackedVector3Array()
		for j in 17:
			var x := (j-8)/8.
			var p := _screen_point(0,x,1.).lerp(_screen_point(1,x,1.),i/14.)
			p.y += .036*sin(i*PI/14.)*(1.-x*x)
			row.append(p)
		roof.append(row)
	_shell.loft(roof,Vector3.UP,Color.WHITE,Paint)
	for end in 2:
		var sign_z := -1. if end==0 else 1.
		var solid := _van and end==1
		var strips := []
		for i in 9:
			var row := PackedVector3Array()
			for j in 17:
				row.append(_screen_point(end,(j-8)/8.,i/8.))
			strips.append(row)
		var dest := _shell if solid else _panes
		dest.loft(strips,Vector3.BACK*sign_z,Color.WHITE,Paint if solid else Glass)
		for y: float in [0.,1.]:
			for i in 8:
				var x := (i-4.)*.25
				_shell.brace(_screen_point(end,x,y),_screen_point(end,x+.25,y),
						.045 if y==0. else .07, BLACK if y==0. else Color.WHITE,Panels.BLACK if y==0. else Paint)
		if solid:
			for j in 8:
				var edge := Vector3.BACK*.007
				_shell.brace(_screen_point(1,0.,j*.125)+edge,_screen_point(1,0.,(j+1)*.125)+edge,.016,BLACK)
			for s: float in [-1.,1.]:
				for t: float in [.15,.78]:
					var p := _screen_point(1,s*.91,t)
					_shell.box(p,Vector3(.13,.051,.055),TRIM,Panels.ALLOY)
				var light := _screen_point(1,s*.901,.236)
				_shell.pill(light,Vector3(.093,.392,.078),.035,INK)
				_shell.pill(light+Vector3.BACK*.039,Vector3(.075,.342,.019),.028,Color("cb2219"),Brake)
		for s: float in [-1.,1.]:
			_shell.brace(_edge(s,end,0.),_edge(s,end,1.),.095,Color.WHITE,Paint)
	for s: float in [-1.,1.]:
		_wall_detail(s)
	if _taxi:
		_sign()
	if _bus:
		_bus_sign()
		_shell.pill(Vector3(0,_h-.11,.39),Vector3(_w*1.5,.21,_l*.87),.082,CHROME)
		for i in 6:
			_shell.box(Vector3(0,_h-.085,.13*i-.37),Vector3(1.35,.17,.067),TRIM)


func _wall_detail(s: float) -> void:
	var tint := Color("233645")
	if _van:
		_piece(s,.02,.295,.077,.90,tint,Glass)
		_piece(s,.295,1.,.077,.90,Color.WHITE,Paint)
		_piece(s,0.,1.,.90,1.,Color.WHITE,Paint)
		_piece(s,0.,.02,.077,.90,Color.WHITE,Paint)
		for f: float in [.295,.34,.90]:
			for i in 6:
				var a := _wall(s,i/6.,f) + Vector3(.009*s,0,0)
				var b := _wall(s,(i+1)/6.,f) + Vector3(.009*s,0,0)
				_shell.brace(a,b,.021,BLACK,Panels.BLACK)
		for y: float in [.194,.803]:
			_shell.brace(_wall(s,y,.345)+Vector3(s*.014,0,0),_wall(s,y,.896)+Vector3(s*.014,0,0),
					.041,Color.WHITE,Paint)
		for z: float in [-.21, .48, 1.17]:
			var a := _wall(s,.34,.57+z*.067)
			var b := _wall(s,.67,.61+z*.067)
			_shell.brace(a+Vector3(s*.022,0,0),b+Vector3(s*.022,0,0),
					.111,SIGNAL if z<0 else INK)
	elif _bus:
		_piece(s,0.,1.,.077,.89,tint,Glass)
		_piece(s,0.,1.,.89,1.,BLACK,Panels.BLACK)
		for i in 8:
			var f := (i+1)/9.
			_shell.brace(_wall(s,.05,f),_wall(s,1.,f),.091,BLACK,Panels.BLACK)
		if s>0:
			for z: float in [-.8*_l,.13*_l]:
				var p := Vector3(_w+.022,_belt+.08,z)
				# Recessed split doors with glass above the sill.
				for a: float in [-.245,.245]:
					_shell.box(p+Vector3(0,-.53,a),Vector3(.051,1.06,.482),INK,Panels.BLACK)
					_shell.box(p+Vector3(.031,-.58,a),Vector3(.013,.669,.413),MAT,Panels.SATIN)
					_shell.box(p+Vector3(.031,-.93,a),Vector3(.019,.063,.426),CHROME,Panels.ALLOY)
					_shell.box(p+Vector3(.038,-.166,a),Vector3(.022,.036,.418),SIGNAL)
					_shell.box(p+Vector3(0,.49,a),Vector3(.044,1.0,.035),SIGNAL)
					_panes.box(p+Vector3(.019,.49,a),Vector3(.012,.932,.452),tint,Glass)
				for a: float in [-.49,0,.49]:
					_shell.box(p+Vector3(.03,.491,a),Vector3(.034,1.04,.055),BLACK)
				_shell.box(p+Vector3(.0,.998,0),Vector3(.084,.092,1.04),BLACK)
	else:
		_piece(s,0.,.482,.077,1.,tint,Glass)
		_piece(s,.482,.52,.077,1.,BLACK,Panels.BLACK)
		_piece(s,.52,.858,.077,1.,tint,Glass)
		_piece(s,.858,1.,.077,1.,Color.WHITE,Paint)
		_shell.brace(_wall(s,.077,.854),_wall(s,1.,.854),.042,BLACK,Panels.BLACK)
	_piece(s,0.,1.,0.,.077,BLACK,Panels.BLACK)
	_shell.brace(_edge(s,0,1.),_edge(s,1,1.),.063,Color.WHITE,Paint)
	_shell.brace(_wall(s,.035,0.), _wall(s,.035,1.), .038,CHROME,Panels.CHROME)


func _sign() -> void:
	var p := Vector3(0,_h-.096,-.071)
	_shell.pill(p,Vector3(.565,.176,.255),.053,BLACK,Panels.BLACK)
	for s: float in [-1.,1.]:
		var at := p+Vector3(0,0,.126*s)
		_shell.pill(at,Vector3(.483,.136,.021),.026,Color("ffcb49"),Vector4(.18,.28,.26,.46))
		for segment: Vector4 in [
				Vector4(-.179,.044,-.091,.044),Vector4(-.135,.044,-.135,-.045),
				Vector4(-.082,-.045,-.046,.044),Vector4(-.046,.044,-.009,-.045),
				Vector4(-.069,-.008,-.025,-.008),Vector4(.026,.044,.1,-.045),
				Vector4(.026,-.045,.1,.044),Vector4(.15,-.045,.15,.044)]:
			_shell.brace(at+Vector3(s*segment.x,segment.y,s*.014),
					at+Vector3(s*segment.z,segment.w,s*.014),.017,INK)


func _cockpit() -> void:
	var seat_z := _screen.x+(.962 if _bus else (1.038 if _van else 1.064))
	var seat_y := _belt+(.40 if _bus else (.25 if _van else .082))
	_shell.box(Vector3(0,_belt+.013,_screen.x+.16),Vector3(_w*1.64,.124,.28),MAT,Panels.TIRE)
	for s: float in [-1.,1.]:
		if _bus and s>0.:
			continue
		var x := s*_w*.433
		_shell.pill(Vector3(x,seat_y,seat_z+.16),Vector3(.445,.36,.153),.093,MAT,Panels.TIRE)
		_shell.pill(Vector3(x,seat_y+.21,seat_z+.155),Vector3(.254,.18,.143),.06,BLACK)
	var driver := Vector3(-_w*.433,seat_y,seat_z)
	_driver(driver)
	if _bus:
		for i in 6:
			for s: float in [-1.,1.]:
				var seat := Vector3(s*.764,_belt+.161,-1.9+float(i))
				_shell.pill(seat,Vector3(.471,.57,.14),.087,MAT)
				if i%3 == int(s+1):
					_person(seat+Vector3(0,.127,-.184),i)
		for z: float in [-1.2,1.3,3.38]:
			_shell.brace(Vector3(-.535,_belt,z),Vector3(-.535,_top,z),.036,SIGNAL)
		_shell.box(Vector3(0,_top-.07,_lid.x+.114),Vector3(2.*_w-.27,.33,.105),INK)


# Low-cost seated figures share the opaque draw. Rings follow the top
# of the shoulders, jaw and temple to read through tinted windows.
func _ovoid(center: Vector3, size: Vector3, color: Color) -> void:
	var rows := []
	for j in 6:
		var phi := lerpf(-1.555,1.555,j/5.)
		var layer := PackedVector3Array()
		for i in 11:
			var a := i*TAU/10.
			layer.append(center+size*Vector3(cos(phi)*sin(a),sin(phi),cos(phi)*cos(a)))
		rows.append(layer)
	for j in 5:
		for k in 10:
			var p: Vector3 = rows[j][k]
			var q: Vector3 = rows[j+1][k]
			var a: Vector3 = rows[j+1][k+1]
			var b: Vector3 = rows[j][k+1]
			_shell.quad(p,q,a,b,color,Panels.TIRE, ((p-center)/size).normalized(), ((q-center)/size).normalized(),
					((a-center)/size).normalized(), ((b-center)/size).normalized())


func _person(at: Vector3, variant: int) -> void:
	var shade: Color = [Color("d9a573"),Color("995d42"),Color("c48057")][variant%3]
	var shirt: Color = [Color("38627a"),Color("a76934"),Color("993447"),Color("c8b79e")][variant%4]
	var head := at+Vector3(0,.203,-.04)
	_ovoid(at-Vector3.UP*.073,Vector3(.234,.191,.128),shirt)
	_ovoid(at+Vector3.UP*.092,Vector3(.061,.086,.062),shade)
	_ovoid(head,Vector3(.096,.125,.105),shade)
	_ovoid(head+Vector3(0,.051,.016),Vector3(.11,.105,.114),INK)
	_ovoid(head+Vector3(0,.011,.069),Vector3(.095,.103,.058),INK)
	_ovoid(head+Vector3(0,-.014,-.1),Vector3(.018,.03,.022),shade)
	_shell.brace(head+Vector3(-.038,-.049,-.094),head+Vector3(.038,-.049,-.094),.008,Color("762b1a"))
	for s: float in [-1.,1.]:
		_ovoid(head+Vector3(s*.091,-.018,.005),Vector3(.017,.039,.024),shade)
		_ovoid(head+Vector3(s*.046,.013,-.096),Vector3(.049,.032,.022),BLACK)
		_shell.brace(head+Vector3(.04*s,.014,-.111),head+Vector3(.107*s,.014,0),.011,BLACK)
	_shell.brace(head+Vector3(-.04,.014,-.111),head+Vector3(.04,.014,-.111),.009,BLACK)


func _driver(at: Vector3) -> void:
	_person(at,1 if _van else (2 if _bus else 0))
	var wheel := at+Vector3(0.,-.067,-.377)
	_shell.lathe([Vector2(-.012,.149),Vector2(-.014,.169),Vector2(.014,.17),Vector2(.014,.145),
		Vector2(-.012,.149)],BLACK,Panels.BLACK,22,wheel,Basis(Vector3.UP,-PI/2)*Basis(Vector3.BACK,.34))
	_shell.pill(wheel,Vector3(.153,.108,.059),.043,BLACK)
	for s: float in [-1.,1.]:
		var shoulder := at+Vector3(s*.177,-.036,.0)
		var elbow := at+Vector3(s*.198,-.152,-.16)
		var hand := wheel+Vector3(s*.147,.048,-.012)
		_shell.brace(shoulder,elbow,.098,Color("42526a"))
		_shell.brace(elbow,hand,.072,Color("42526a"))
		_ovoid(hand,Vector3(.043,.061,.051),Color("b57c5b"))
		_shell.brace(wheel,hand,.035,INK)


func _bus_sign() -> void:
	# Route 03, made from individual amber LED segments behind a visor.
	var p := _screen_point(0,0,.869) + Vector3.FORWARD*.016
	_shell.pill(p,Vector3(_w*1.73,.366,.088),.035,INK)
	for d in 2:
		var c := p+Vector3(-.706-d*.19,0,-.049)
		for y: float in [-.111,.111,0.]:
			if y==0. and d==0: continue
			_shell.box(c+Vector3.UP*y,Vector3(.113,.022,.012),SIGNAL,Led)
		for s: float in [-1.,1.]:
			if d==1 and s>0: continue
			_shell.box(c+Vector3.RIGHT*.067*s,Vector3(.022,.224,.012),SIGNAL,Led)
	_shell.box(p+Vector3(.231,0,-.048),Vector3(1.214,.016,.012),SIGNAL,Led)
	for i in 5:
		_shell.box(p+Vector3(-.39+i*.304,0,-.052),Vector3(.079,.081,.012),SIGNAL,Led)
	for s: float in [-1.,1.]:
		var pivot := _screen_point(0,.44*s,.035)+Vector3.FORWARD*.031
		var tip := _screen_point(0,.44*s-.187,.122)+Vector3.FORWARD*.031
		_shell.brace(pivot,tip,.022,BLACK)
		_shell.brace(tip+Vector3(.338,-.043,0),tip+Vector3(-.338,.043,0),.026,INK)
		_shell.pill(p+Vector3(_w*s*.916,.131,.012),Vector3(.08,.042,.038),.011,SIGNAL,Led)


func _fascia(end: float) -> void:
	var face := _l-.046
	var z := face*end
	var top := _deck(z)
	var frame := _side(1.,top,z).x
	var rows := []
	for j in 7:
		var row := PackedVector3Array()
		var y := lerpf(_base,top,j/6.)
		for i in 21:
			var f := (i-10)/10.
			var edge := _side(1.,y,z)
			row.append(Vector3(edge.x*f,y+float(j)/6.*.048*(1.-f*f),z))
		rows.append(row)
	_shell.loft(rows,Vector3.BACK*end,Color.WHITE,Paint)
	var lower := _base+.139
	var bumper := end*(face+.014)
	if _van and end>0:
		_shell.box(Vector3(0,_belt*.66,z+.013),Vector3(.016,_belt*.654,.02),INK)
		_shell.box(Vector3(.137,_belt-.153,z+.025),Vector3(.193,.065,.035),INK)
	if _bus:
		_shell.pill(Vector3(0,.69,z+end*.013),Vector3(1.32,.26,.032),.048,INK)
		for i in 5:
			_shell.box(Vector3(0,.603+.043*i,z+end*.033),Vector3(1.23,.012,.022),TRIM,Panels.ALLOY)
		for s: float in [-1.,1.]:
			_shell.pill(Vector3(.816*s,.637,z+.019*end),Vector3(.21,.178,.047),.042,MAT)
			_shell.pill(Vector3(.816*s,.637,z+.046*end),Vector3(.169,.071,.012),.017,
					ICE if end<0 else Color("f02e23"),Led if end<0 else Brake)
	elif _van:
		for s: float in [-1.,1.]:
			for y: float in [.49,.565,.64]:
				_shell.box(Vector3(.557*s,y,z+end*.012),Vector3(.363,.041,.027),INK)
	elif end>0:
		_shell.pill(Vector3(0,top+.033,z),Vector3(1.646,.052,.172),.02,
			Color.WHITE if _taxi else MAT,Paint if _taxi else Panels.BLACK)
		for s: float in [-1.,1.]:
			_shell.pill(Vector3(.553*s,.152,z),Vector3(.164,.064,.164),.028,CHROME,Panels.CHROME)
			_shell.pill(Vector3(.553*s,.152,z+.082),Vector3(.134,.043,.026),.019,INK)
	_shell.pill(Vector3(0,lower,bumper),Vector3(1.99*frame,.194,.079),.067,
			MAT if _bus or _van else Color.WHITE, Panels.SATIN if _van or _bus else Paint)
	_shell.pill(Vector3(0,_base+.043,bumper),Vector3(1.93*frame,.087,.099),.039,BLACK)
	if end < 0.:
		_shell.pill(Vector3(0,lower,bumper+end*.044),Vector3(frame*1.363,.161,.018),.05,BLACK)
		_shell.pill(Vector3(0,top-.182,z+end*.012),Vector3(.902*frame,.222,.037),.055,BLACK,Panels.BLACK)
		for i in 4:
			_shell.box(Vector3(0,top-.24+i*.046,z+end*.035),Vector3(.793*frame,.012,.016),TRIM,Panels.ALLOY)
	else:
		_shell.box(Vector3(0,top-.064,z+end*.029),Vector3(1.31*frame,.025,.036),CHROME,Panels.CHROME)
	_shell.pill(Vector3(0,top-.16,z+end*.047),Vector3(.116,.076,.026),.035,CHROME,Panels.CHROME)
	var plate := Vector3(0,lower+.034,bumper+end*.067)
	_shell.pill(plate,Vector3(.348,.125,.024),.016,INK,Panels.BLACK)
	_shell.box(plate+Vector3(0,0,end*.013),Vector3(.316,.1,.012),ICE,Vector4(.02,.31,.012,6.))
	for s: float in [-1.,1.]:
		var lamp := Vector3(s*frame*.737,top-.161,z+end*.019)
		_shell.pill(lamp,Vector3(.498*frame,.192,.045),.041,BLACK,Panels.BLACK)
		_shell.pill(lamp+Vector3(-s*.024,.002,end*.025),Vector3(.397*frame,.138,.02),.027,
				TRIM if end<0 else Color("a2161b"),Glass)
		if end < 0:
			if _bus or _van:
				_shell.pill(lamp+Vector3(-s*.025,.023,-.045),Vector3(.318*frame,.047,.016),.012,ICE,Led)
			else:
				for k in 2:
					_shell.pill(lamp+Vector3(s*(.042-.124*k),.014,end*.04),Vector3(.084,.081,.016),.036,ICE,Led)
		for k in (1 if end<0 else 2):
			_shell.pill(lamp+Vector3(-s*.021,-.043+k*.08,end*.047),Vector3(.362*frame,.023,.018),.01,
					ICE if end<0 else Color("f02e23"),Led if end<0 else Brake)
		_shell.box(lamp+Vector3(.193*s*frame,0,end*.024),Vector3(.052,.121,.021),SIGNAL,Turn)
		if end < 0.:
			_shell.box(Vector3(.814*s*frame,lower,bumper-.044),Vector3(.14,.027,.019),ICE,Led)
		else:
			_shell.box(Vector3(.82*s*frame,lower,bumper+.044),Vector3(.129,.037,.012),Color("cb1419"),Brake)


func _wheel() -> ArrayMesh:
	var wheel := Panels.new()
	var r := _r
	var lip := r*.328
	var hub := r*(.515 if _bus or _van else .656)
	wheel.lathe([Vector2(-lip,0),Vector2(-lip,r*.86),Vector2(-lip*.82,r*.978),
		Vector2(-lip*.59,r),Vector2(lip*.59,r),Vector2(lip*.82,r*.978),
		Vector2(lip,r*.86),Vector2(lip,hub*.91)], RUBBER,Panels.TIRE,32)
	wheel.lathe([Vector2(lip,hub),Vector2(lip*1.06,hub*.99),Vector2(lip*1.05,hub*.924),
		Vector2(lip*.69,hub*.87),Vector2(lip*.69,0)], INK,Panels.BLACK,28)
	wheel.lathe([Vector2(lip,hub),Vector2(lip*1.08,hub*.988),
		Vector2(lip*1.08,hub*.911)],CHROME,Panels.CHROME,32)
	wheel.lathe([Vector2(lip*.83,hub*.77),Vector2(lip*.84,0)],TRIM,Panels.ALLOY,24)
	for i in 8:
		var axis := Basis(Vector3.RIGHT,TAU*i/8.)
		for s: float in [-1.,1.]:
			var a := axis*Vector3(lip*1.083,hub*.193,.006*s)
			var b := axis*Vector3(lip*1.035,hub*.94,hub*.164*s)
			wheel.brace(a,b,.022,CHROME,Panels.ALLOY)
		wheel.box(axis*Vector3(lip*.962,hub*.43,0.),Vector3(.031,hub*.583,.032),TRIM,Panels.ALLOY,axis)
		for j in 3:
			var hole := axis*Vector3(lip*.88,hub*.63,0.).rotated(Vector3.RIGHT,j*PI/12.)
			wheel.box(hole,Vector3(.008,.012,.012),INK)
		wheel.box(axis*Vector3(lip*1.18,hub*.223,0.),Vector3(.024,.016,.016),TRIM,Panels.CHROME,axis)
	wheel.lathe([Vector2(lip*.81,hub*.32),Vector2(lip*1.16,hub*.29),
		Vector2(lip*1.16,0)],CHROME,Panels.ALLOY,16)
	wheel.lathe([Vector2(lip*1.17,hub*.15),Vector2(lip*1.19,0)],BLACK,Panels.BLACK,16)
	return _finish(wheel, Panels.Finish)
