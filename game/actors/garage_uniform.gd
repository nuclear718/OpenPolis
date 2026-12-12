extends "res://game/actors/wardrobe.gd"
## Short mechanic's jacket with chain-stitched patches following the weave.

const PETROL := Color("107078")
const INDIGO := Color("18313f")
const PIPING := Color("79e3d9")
const THREAD := Color("edecd5")
const ORANGE := Color("fb9b48")


func _init() -> void:
	super(ARTIST, PETROL, SHIRT)
	m.street = false
	jacket = Color("184753")
	_sleeves = INDIGO
	_trim = Color("0d2633")
	pants = Color("27313b")
	skin = Color("b37250")


func _street_top() -> void:
	# Twin yoke panels with a reflective strip and contrasting dry stitching.
	for s: float in [-1., 1.]:
		var panel := []
		for i in 10:
			var row := []
			for j in 17:
				var t := j/16. if s > 0 else 1. - j/16.
				var x := .016 + t*.161
				var y := .381 + .035*t*t + i*.007
				row.append(_surface(s*x, y, .003))
			panel.append(row)
		m.patch(panel, PETROL)
		m.piping(panel[0], .0034, _trim)
		m.piping(panel[1], .0026, PIPING)
		for i in 16:
			m.piping([panel[2][i],panel[2][i].lerp(panel[2][i+1],.58)],.00079,THREAD)
		_patch(.092*s, .25, .108, .084, .005, INDIGO, CLOTH, _trim)
		_patch(.092*s, .32, .111, .026, .011, PETROL, CLOTH, PIPING)
		m.oval(_surface(.091*s,.329,.016),Vector3(.006,.006,.003),GOLD,METAL)
	# Brushed snaps with a narrow stitch down either side of the button placket.
	var placket := []
	for i in 38:
		placket.append(_surface(0., -.022+.0137*i, .007))
	m.band(placket, .016, .002, Vector3.RIGHT, INDIGO)
	for s: float in [-1.,1.]:
		var seam := []
		for p: Vector3 in placket:
			seam.append(p+Vector3(.013*s,0,-.002))
		m.piping(seam, .00098, PETROL)
	for i in 6:
		var at := _surface(0., .034+i*.079,.011)
		m.oval(at,Vector3(.007,.007,.003),Color("bead88"),METAL)
		m.oval(at+Vector3.FORWARD*.002,Vector3(.004,.004,.002),_trim,HIDE)
	_badge(-.09, "APEX")
	_badge(.09, "KAI")
	# A brass pressure gauge and a paint marker clipped into the breast pocket.
	for i in 2:
		var p := _surface(.12 - .016*i, .326, .014)
		var tip := _surface(.12 - .016*i, .39+.012*i, .017)
		m.piping([p,tip],.0055,Color("c9c4b8") if i == 0 else ORANGE, METAL if i == 0 else HIDE)
		m.piping([tip,tip+Vector3.UP*.009],.0063,INDIGO,HIDE)
		m.piping([tip,tip+Vector3.FORWARD*.007,p+Vector3.FORWARD*.008],.0014,GOLD,METAL)


func _collar() -> void:
	# Stand collar with a knitted lining, folded points over the yoke.
	m.profile([Vector4(.482,.116,.09,.012),Vector4(.504,.087,.079,.014),
		Vector4(.538,.076,.071,.014),Vector4(.544,.072,.068,.014),
		Vector4(.545,.067,.064,.014),Vector4(.528,.052,.053,.014)],
		_trim, KNIT, 36)
	for s: float in [-1.,1.]:
		var panel := []
		var fold := []
		for i in 12:
			var t := i/11.
			var row := []
			for j in 10:
				var u := j/9. if s > 0. else 1.-j/9.
				var x := lerpf(.070,lerpf(.015,.11,u), t)+u*.007
				var y := lerpf(.419+.022*u,.484+.019*u,t)
				var point := _surface(x*s,y,.007 + .006*sin(u*PI))
				point.y += .045*t*t*(1.-u)
				row.append(point)
			panel.append(row)
			fold.append(row[0 if s > 0. else 9])
		m.patch(panel,jacket.lightened(.056),CLOTH)
		m.piping(fold,.002, PETROL)
		m.piping(panel[0],.0014, INDIGO)
		m.oval(_surface(.071*s,.441,.014),Vector3(.004,.004,.002),GOLD,METAL)


func _badge(center: float, text: String) -> void:
	# The -Z front is viewed from outside, so the text runs toward local -X.
	const STITCHES := {
		"A":[[0,0, 3,9, 6,0],[1,3, 5,3]], "P":[[0,0, 0,9, 5,9, 6,8, 6,6, 5,5, 0,5]],
		"E":[[6,9, 0,9, 0,0, 6,0],[0,4, 5,4]], "X":[[0,0, 6,9],[0,9, 6,0]],
		"K":[[0,0, 0,9],[0,4, 6,9],[2,5, 6,0]], "I":[[0,0, 6,0],[3,0, 3,9],[0,9, 6,9]]
	}
	var apex := text == "APEX"
	var width := .101 if apex else .081
	var height := .042
	var y := .26
	var border := ORANGE if apex else PIPING
	_patch(center,y,width,height,.011,NIGHT,CLOTH,border)
	for i in text.length():
		for stroke: Array in STITCHES[text[i]]:
			var line := []
			for j in range(0, stroke.size(), 2):
				var offset: float = (i - (text.length()-1)*.5)*.021 + (stroke[j]-3)*.00243
				var x: float = center - offset - stroke[j+1]*.00032
				line.append(_surface(x, y+.012 + stroke[j+1]*.00224, .017))
			m.piping(line,.0017,THREAD)


func arm(upper: Node3D, forearm: Node3D, side: float) -> void:
	super(upper,forearm,side)
	# Cuffed sleeves, woven bands, and an analog watch on his left wrist.
	for i in 2:
		var y := -.138 + i*.018
		m.profile([Vector4(y,.063,.074,.004),Vector4(y+(.006 if i == 0 else .013),.063,.075,.004)],
			ORANGE if i == 0 else PETROL, CLOTH, 36)
	m.bind(upper,"Bands")
	if side < 0.:
		_watch(side)
		m.bind(forearm,"Chronograph")


func _hand(side: float) -> void:
	super(side)
	var nail := skin.lerp(Color("d7aaa0"),.43)
	for i in 4:
		var length: float = [.078,.086,.081,.067][i]
		var z := -.032+.019*i
		var tip := -.342 + absf(i-1.)*.0035 - length
		var edge := Vector3((-.020-.00045*i)*side,tip+.001,z-.004)
		m.oval(edge,Vector3(.002,.008,.005),nail,SKIN,Basis(Vector3.BACK,-.72*side),10,5)
		m.piping([Vector3(.011*side,-.341,z),Vector3(.019*side,-.31,z*.9),
			Vector3(.021*side,-.283,z*.56)],.0017,skin,SKIN,5)
