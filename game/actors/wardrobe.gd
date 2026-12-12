extends RefCounted
## Body coordinates use the hips as the origin and -Z as the front.
## The outerwear, cuffs and any decorative panels move with the same joints.

const Cut := preload("res://game/actors/tailor.gd")
const INK := Color("202433")
const DENIM := Color("303f52")
const SOLE := Color("dfdaca")
const GOLD := Color("d9a559")
const OXIDE := Color("75432c")
const NIGHT := Color("14161b")
const SKIN := Cut.SKIN
const HIDE := Cut.LEATHER
const METAL := Cut.BRASS
const LENS := Cut.GLASS
const CLOTH := Cut.CLOTH
const KNIT := Cut.KNIT

enum { COURIER, BARISTA, ARTIST, COACH, HOST }
enum { TEE, TRACK, SHIRT, VARSITY }
const TROUSERS := [DENIM, Color("343739"), Color("867459"), Color("46524c"),
	Color("303341"), Color("50637a"), Color("51413e")]
var _outfit := -1
var _sleeves: Color
var _leather: Color
var m := Cut.new()
var style: int
var jacket: Color
var skin: Color
var pants: Color
var slim: bool
var _shirt: Array
var _trim: Color


func _init(index: int, color: Color, variant: int = -1) -> void:
	style = index % 5
	slim = style in [BARISTA, COACH]
	jacket = color.lerp(Color("635e56"), .24).darkened(.14)
	skin = [Color("b57851"), Color("9e6e56"), Color("955a40"), Color("bc8a68"), Color("a26850")][style]
	pants = [INK, DENIM, Color("594738"), Color("352d39"), Color("2f3745")][style]
	_trim = jacket.darkened(.32)
	_sleeves = jacket
	_leather = OXIDE if style == BARISTA else SOLE
	if variant >= 0:
		_outfit = variant % 4
		m.street = true
		pants = TROUSERS[(style*2 + variant) % TROUSERS.size()]
		_leather = [SOLE, NIGHT, OXIDE][(style + 2*variant) % 3]
		if _outfit == VARSITY:
			_sleeves = SOLE.lerp(jacket, .16)


func waistband(parent: Node3D) -> void:
	m.drape([
		Vector4(-.101, .117, .085, .01), Vector4(-.072, .153, .108, .015),
		Vector4(-.047, .168, .117, .014), Vector4(-.026, .168, .116, .012),
		Vector4(.002, .166, .113, .008), Vector4(.048, .151, .094, .003)
	], pants, .0024, 0.)
	m.bind(parent, "Waist")


func torso(parent: Node3D) -> void:
	var waist := .132 if slim else .153
	var chest := .157 if slim else .18
	var shoulder := .193 if slim else .216
	_shirt = [
		Vector4(-.025, .181, .136, .008), Vector4(-.012, .18, .135, .008),
		Vector4(.008, .175, .13, .006), Vector4(.025, .173, .126, .004),
		Vector4(.04, .174, .129, .005), Vector4(.048, .177, .135, .003),
		Vector4(.06, .177, .134, -.002), Vector4(.077, .169, .122, .003),
		Vector4(.09, waist+.023, .121, -.002), Vector4(.105, waist+.021, .12, 0),
		Vector4(.122, waist+.012, .117, -.001), Vector4(.136, waist+.011, .112, 0),
		Vector4(.144, waist+.012, .113, 0), Vector4(.158, waist+.01, .113, -.004),
		Vector4(.166, waist+.006, .111, -.003), Vector4(.183, waist+.007, .108, -.002),
		Vector4(.195, waist+.003, .107, -.003), Vector4(.214, waist+.006, .108, -.004),
		Vector4(.234, waist+.01, .11, -.007), Vector4(.256, chest-.012, .112, -.009),
		Vector4(.276, chest-.008, .119, -.011), Vector4(.297, chest, .127, -.013),
		Vector4(.319, chest+.005, .133, -.013), Vector4(.343, chest+.009, .136, -.012),
		Vector4(.368, chest+.011, .134, -.009), Vector4(.388, chest+.012, .129, -.005),
		Vector4(.412, shoulder-.02, .121, .001), Vector4(.429, shoulder-.009, .116, .004),
		Vector4(.45, shoulder, .109, .007), Vector4(.469, shoulder-.003, .104, .01),
		Vector4(.481, shoulder-.012, .097, .012), Vector4(.49, shoulder-.034, .092, .011),
		Vector4(.502, .129, .081, .015), Vector4(.51, .105, .073, .015),
		Vector4(.518, .079, .067, .012), Vector4(.523, .06, .059, .011)
	]
	var loose := _outfit in [TEE, SHIRT]
	if loose:
		# Keep the hem clear of the hip as the knee rises during a sprint.
		_shirt[0] = Vector4(-.023, .191, .144, .005)
		_shirt.push_front(Vector4(-.034, .193, .145, .005))
	m.drape(_shirt, jacket, .0055, style, 56)
	# The ribbed hem glides over the waistband as the torso twists.
	if not loose and (_outfit >= 0 or style != BARISTA):
		m.profile([Vector4(-.028, .186, .141, .008), Vector4(-.024, .19, .144, .008),
			Vector4(.008, .19, .144, .006), Vector4(.016, .184, .139, .005)],
			_trim, KNIT, 38, .008, .78)
	var width := 1. if slim else 1.11
	m.profile([Vector4(.469, .08, .07, .012), Vector4(.493, .074, .068, .013),
		Vector4(.517, .055, .053, .014), Vector4(.543, .046*width, .048, .014),
		Vector4(.564, .044*width, .047, .014), Vector4(.586, .044*width, .047, .014),
		Vector4(.61, .044*width, .047, .014), Vector4(.631, .041, .044, .014)
	], skin, SKIN, 32)
	if _outfit >= 0:
		_street_top()
	elif style == BARISTA:
		_apron()
	else:
		_zipper()
		if style == ARTIST:
			_camera()
		elif style == COURIER:
			_rucksack()
	_collar()
	_yoke()
	m.bind(parent, "Outerwear")


func _street_top() -> void:
	# The four cuts share the moving torso but have their own fastenings,
	# sleeves and necklines. Keep all job-specific props with their owners.
	if _outfit == TRACK:
		_zipper()
	elif _outfit == TEE:
		_patch(.084, .29, .083, .094, .004, jacket.darkened(.08), CLOTH, _trim)
	else:
		var line := []
		var first := -.031 if _outfit == SHIRT else .013
		for i in 32:
			line.append(_surface(0., lerpf(first, .497, i/31.), .006))
		m.band(line, .014, .002, Vector3.RIGHT, jacket.darkened(.09))
		var snaps := _outfit == VARSITY
		for i in 6:
			var at := _surface(0., .057 + i*.081, .01)
			var r := .008 if snaps else .005
			m.oval(at, Vector3(r,r,.0035), GOLD if snaps else SOLE, METAL if snaps else HIDE)
		if snaps:
			for side in [-1., 1.]:
				var welt := []
				for i in 9:
					welt.append(_surface(side*(.077+i*.007), .08+i*.016, .006))
				m.band(welt, .009, .003, Vector3.RIGHT, _sleeves, HIDE)
		else:
			for side in [-1., 1.]:
				_patch(.093*side, .279, .095, .1, .004, jacket.darkened(.06), CLOTH, _trim)
				_patch(.093*side, .355, .101, .03, .009, jacket.lightened(.05), CLOTH, _trim)


func _yoke() -> void:
	# Shoulder seams and back yoke. The running stitch follows the cloth.
	for side in [-1., 1.]:
		var seam := []
		for i in 17:
			var t := i/16.
			var h := .34 + .146*t
			var x := (.145 if slim else .168) + .009*sin(PI*t)
			seam.append(_surface(side*x, h, .00135))
		m.piping(seam, .0021, jacket.darkened(.17))
		var back := []
		for i in 22:
			var x := (.163 if slim else .186)*i/21.
			back.append(_surface(side*x, .38+.034*(i/21.), .003, true))
		m.piping(back, .002, _trim)
		if _outfit >= 0:
			continue
		for i in 21:
			m.piping([back[i]+Vector3.UP*.004,
				back[i].lerp(back[i+1], .62)+Vector3.UP*.004], .00084, jacket.lightened(.26), CLOTH, 4)


func _surface(x: float, y: float, lift: float, back := false) -> Vector3:
	var row := Cut.sample(_shirt, y)
	var a := asin(clampf(x/row.y, -.99, .99))
	if back:
		a = PI - a
	var pos := Cut.cloth_point(row, a, .0055, style)
	pos.z += lift if back else -lift
	return pos


func _patch(x: float, y: float, width: float, height: float, depth: float,
		dye: Color, surface: Vector2, stitch: Color) -> void:
	var rows := []
	var edge_left := []
	var edge_right := []
	for i in 9:
		var v := i/8.
		var line := []
		for j in 13:
			var u := j/12.
			var h := y + v*height + absf(2.*u-1.)*.005
			line.append(_surface(x+(u-.5)*width, h, depth+.004*sin(u*PI)*sin(v*PI)))
		rows.append(line)
		edge_left.append(line[0])
		edge_right.append(line[12])
	m.patch(rows, dye, surface)
	for edge in [edge_left, rows[0], edge_right, rows[8]]:
		m.piping(edge, .0011, stitch, surface)


func _collar() -> void:
	# Follow the slope from the nape to the base of the throat.
	var crew_neck := _outfit != TRACK if _outfit >= 0 else style in [BARISTA, ARTIST]
	if crew_neck:
		# The turned edge folds back into the neck opening.
		m.profile([Vector4(-.022, .107, .093, 0), Vector4(-.011, .094, .089, 0),
			Vector4(.001, .084, .08, 0), Vector4(.019, .068, .067, 0),
			Vector4(.024, .064, .063, 0), Vector4(.024, .059, .058, 0),
			Vector4(.009, .05, .049, 0)], _trim, KNIT, 40, .008, 1.,
			Vector3(0,.511,.012), Basis(Vector3.RIGHT, -.23))
		var welt := []
		for i in 41:
			var a := TAU*i/40.
			var point := Vector3(.068*sin(a),.019,-.067*cos(a))
			welt.append(Vector3(0,.511,.012)+point.rotated(Vector3.RIGHT,-.23))
		m.piping(welt, .0019, jacket.lightened(.13), KNIT)
		if _outfit in [TEE, VARSITY]:
			return
		# Pressed lapels. Mirrored patches have reversed winding.
		for s in [-1., 1.]:
			var rows := []
			for i in 9:
				var t := i/8.
				var left := lerpf(.087, .025, t)
				var right := lerpf(.087, .104, t)
				var line := []
				for j in 7:
					var f := j/6. if s > 0 else 1.-j/6.
					var x := lerpf(left, right+.002, f)
					var y := lerpf(.408, .488+.009*f, t)
					line.append(_surface(x*s, y, .002+.001*t+.002*sin(f*PI)))
				rows.append(line)
			m.patch(rows, jacket.lightened(.11), CLOTH)
			var seam := []
			for line in rows:
				seam.append(line[0 if s > 0 else 6])
			m.piping(seam, .0014, jacket.lightened(.24))
	else:
		# Folded high neck of a windbreaker.
		m.profile([Vector4(.468, .098, .11, -.003), Vector4(.483, .102, .103, -.003),
			Vector4(.503, .094, .095, .003), Vector4(.524, .089, .089, .007),
			Vector4(.53, .086, .085, .007), Vector4(.533, .08, .079, .009),
			Vector4(.532, .062, .061, .012), Vector4(.529, .044, .045, .013)],
			_trim, KNIT, 36, .018)


func _zipper() -> void:
	var short_zip := style == ARTIST and _outfit < 0
	var tape := []
	var teeth := []
	for i in 39:
		var y := -.02 + i*.0136
		var base := _surface(0, y, .005)
		if y < .014:
			base.z = -.142
		if y > .418:
			# Keep the zip tangent to the chest where it meets the collar.
			if short_zip:
				base.z = lerpf(-.126, -.083, smoothstep(.418, .503, y))
			elif y < .468:
				base.z = lerpf(-.126, -.118, (y-.418)/.05)
			else:
				base.z = lerpf(-.118, -.085, (y-.468)/.061)
		tape.append(base)
		teeth.append(base+Vector3.FORWARD*.004)
	if not short_zip:
		tape.append(Vector3(0, .529, -.081))
		teeth.append(Vector3(0, .529, -.085))
	m.band(tape, .011, .0025, Vector3.RIGHT, _trim)
	m.piping(teeth, .0021, Color("5c5b58"), METAL)
	for i in range(2, teeth.size()-1, 3 if _outfit == TRACK else 1):
		for k in 2:
			var pt: Vector3 = teeth[i].lerp(teeth[i+1], k*.5)
			m.piping([pt+Vector3(-.0028,0,0),pt+Vector3(.0028,.001,0)],
				.0012,Color("aba599"),METAL,4)
	for s in [-1., 1.]:
		var seam := []
		for pt: Vector3 in tape:
			seam.append(pt+Vector3(s*.008, 0, -.0018))
		m.piping(seam, .0009, jacket.lightened(.16))
	var slide := _surface(0, .419, .014)
	m.tab(slide, Vector3(.006, .007, .004), NIGHT, METAL)
	m.tab(slide+Vector3(.002, -.016, -.009), Vector3(.004, .012, .0025), GOLD, METAL,
		Basis(Vector3.RIGHT, .54))
	for s in [-1., 1.]:
		var welt := []
		for i in 10:
			welt.append(_surface(s*(.086+i*.0045), .065+i*.013, .005))
		m.band(welt, .009, .003, Vector3.RIGHT, _trim)
		for i in welt.size():
			welt[i] += Vector3.FORWARD*.003
		m.piping(welt, .0029, INK)
		m.tab(welt[6]+Vector3.FORWARD*.004, Vector3(.004, .012, .003), GOLD, METAL)
	if short_zip or _outfit == TRACK:
		return
	for s in [-1., 1.]:
		var trim := []
		for i in 12:
			var x := lerpf(.156 if slim else .179, .053, i/11.)
			trim.append(_surface(x*s, .37+i*.0107, .004))
		m.piping(trim, .0026, SOLE)
	_patch(.085, .319, .062, .031, .007, INK, HIDE, _trim)
	for i in 3:
		var x := .069+i*.013
		m.piping([_surface(x, .33, .014), _surface(x+.009, .342, .014)], .0021, SOLE)


func _strap(path: Array, width: float, dye: Color) -> void:
	m.band(path, width, .0036, Vector3.RIGHT, dye, HIDE)
	for s in [-1.,1.]:
		var thread := []
		for i in path.size():
			var tangent: Vector3 = (path[mini(i+1, path.size()-1)]-path[maxi(0, i-1)]).normalized()
			var x := Vector3.RIGHT.slide(tangent).normalized()
			thread.append(path[i]+s*(width-.0022)*x+x.cross(tangent)*.0035)
		m.piping(thread, .00084, dye.lightened(.35), CLOTH, 4)


func _apron() -> void:
	var canvas := Color("43433c")
	m.drape([Vector4(-.132, .192, .152, .005), Vector4(-.12, .192, .15, .003),
		Vector4(-.089, .194, .15, .005), Vector4(-.046, .19, .148, .003),
		Vector4(-.018, .193, .149, .006), Vector4(.023, .194, .15, .004),
		Vector4(.065, .189, .15, .0), Vector4(.112, .168, .135, -.003)],
		canvas, .0038, .38, 42)
	# The bib hugs the rib cage and flares out into the waist ties.
	var rows := []
	for i in 27:
		var t := i/26.
		var y := .065+t*.335
		var width := .109 + .055*pow(1.-t, 2.5)
		var row := []
		for j in 23:
			var u := j/11.-1.
			var h := y + .01*u*u
			row.append(_surface(width*u, h, .012+.0018*sin(u*13.+t)))
		rows.append(row)
	m.patch(rows, canvas, CLOTH)
	m.piping(rows[26], .004, canvas.lightened(.09))
	m.piping(rows[25], .00085, Color("ad9a74"))
	for s in [-1., 1.]:
		var edging := []
		var stitching := []
		for row in rows:
			edging.append(row[0 if s < 0 else 22])
			stitching.append(row[1 if s < 0 else 21]+Vector3.FORWARD*.002)
		m.piping(edging, .003, canvas.lightened(.07))
		m.piping(stitching, .00078, Color("ad9a74"))
		var path := []
		for i in 13:
			path.append(_surface((.093+.00195*i)*s, .376+.009*i, .019))
		path.append_array([Vector3(s*.114, .511, -.032), Vector3(s*.113, .514, .013),
			Vector3(s*.112, .51, .049)])
		for i in 20:
			path.append(_surface(s*(.11-.0107*i), .49-.02*i, .013+s*.004, true))
		_strap(path, .014, OXIDE)
		m.oval(path[1]+Vector3.FORWARD*.005, Vector3(.0055,.0055,.003), GOLD, METAL)
		m.band(path.slice(3,5), .018, .005, Vector3.RIGHT, GOLD, METAL)
	_patch(.019, .212, .128, .088, .017, canvas.lightened(.046), CLOTH, Color("ab936d"))
	_patch(.03, .269, .059, .022, .026, OXIDE, HIDE, Color("ae784c"))
	for i in 4:
		var x := .014+i*.008
		m.piping([_surface(x,.278,.031), _surface(x+.005,.285,.031)], .0012, SOLE)
	for i in 6:
		m.oval(Vector3(-.022-.014*i,.101,-.15+.001*(i+1)*(i+1)*.47),Vector3(.002,.002,.001),NIGHT,HIDE)
	for i in 2:
		var x := -.026+.014*i
		var head := _surface(x, .34 -.007*i, .019)
		m.piping([_surface(x, .302, .018), head], .0041, INK, HIDE)
		m.oval(head, Vector3(.0045, .004, .0045), GOLD, METAL)
	m.profile([Vector4(.084,.181,.141,-.002), Vector4(.087,.183,.145,-.002),
		Vector4(.114,.175,.141,-.003), Vector4(.118,.17,.136,-.003)], OXIDE, HIDE, 40, .007, .79)
	m.tab(Vector3(.038, .101, -.149), Vector3(.021,.014,.004), GOLD, METAL)


func _camera() -> void:
	for s in [-1.,1.]:
		var path := [Vector3(s*.073,.209,-.162)]
		for i in 19:
			path.append(_surface(s*(.079+.0026*i), .243+i*.014, .017))
		path.append_array([Vector3(s*.123, .509, -.036), Vector3(s*.111, .517, .016),
			Vector3(s*.098,.515,.078), Vector3(s*.055,.504,.103), Vector3(0,.502,.099)])
		_strap(path, .009, INK)
		m.band(path.slice(2,4), .012, .005, Vector3.RIGHT, Color("616267"), METAL)
		m.oval(path[0], Vector3(.006,.006,.006), GOLD, METAL)
	var chrome := Color("b6b6ad")
	var at := Vector3(0, .174, -.164)
	m.tab(at, Vector3(.076, .043, .024), NIGHT, HIDE)
	m.tab(at+Vector3(0, .034, 0), Vector3(.076,.009,.025), chrome, METAL)
	m.tab(at+Vector3(0,-.04,0), Vector3(.076,.004,.025), chrome, METAL)
	m.tab(at+Vector3(0, .045,-.005), Vector3(.019,.011,.019), chrome, METAL)
	m.tab(at+Vector3(0, .045,-.025), Vector3(.012,.006,.003), Color("314452"), LENS)
	for s in [-1., 1.]:
		var dial := at+Vector3(.05*s, .049, 0)
		m.profile([Vector4(-.006,.014,.014,0),Vector4(.004,.014,.014,0)], NIGHT,HIDE,24,0,1,dial)
		m.profile([Vector4(.004,.013,.013,0),Vector4(.006,.012,.012,0)],chrome,METAL,24,0,1,dial)
		m.tab(at+Vector3(.061*s,.0,-.024), Vector3(.012,.03,.005), INK, HIDE)
	var lens := at+Vector3(0,-.004,-.022)
	var face := Basis(Vector3.RIGHT, -PI*.5)
	m.profile([Vector4(0,.037,.037,0),Vector4(.007,.037,.037,0),Vector4(.01,.032,.032,0),
		Vector4(.052,.032,.032,0),Vector4(.056,.034,.034,0),Vector4(.06,.034,.034,0)],
		NIGHT, HIDE, 40, 0, 1, lens, face)
	for d in [.006,.015,.03,.036,.041,.057]:
		m.profile([Vector4(d,.0345,.0345,0),Vector4(d+.0014,.0345,.0345,0)],
			chrome if d == .006 or d == .057 else Color("414343"), METAL, 36, 0, 1, lens, face)
	for i in 36:
		var angle := i*TAU/36.
		var p := lens + Vector3(.032*sin(angle),.032*cos(angle),-.023)
		m.piping([p+Vector3.BACK*.006,p+Vector3.FORWARD*.006],.0013,INK,HIDE,5)
	m.oval(lens+Vector3.FORWARD*.059, Vector3(.026,.026,.0038), Color("20394b"),LENS,
		Basis.IDENTITY,32,9)
	m.oval(lens+Vector3.FORWARD*.061, Vector3(.016,.016,.003), Color("13212e"), LENS)


func _rucksack() -> void:
	var bag := Color("3d5261")
	m.profile([Vector4(.081, .123, .054, .157), Vector4(.114, .154, .077, .173),
		Vector4(.273, .159, .087, .167), Vector4(.398, .15, .075, .153),
		Vector4(.452, .137, .069, .147), Vector4(.479, .095, .056, .142)], bag, CLOTH, 18, .028, .65)
	m.tab(Vector3(0, .197, .232), Vector3(.12, .069, .031), INK, CLOTH)
	m.tab(Vector3(0, .23, .26), Vector3(.122, .021, .009), bag, CLOTH)
	m.tab(Vector3(0, .346, .245), Vector3(.061, .038, .008), SOLE)
	for s in [-1., 1.]:
		m.piping([Vector3(.059*s, .154, .249), Vector3(.071*s, .254, .263),
			Vector3(.086*s, .346, .24), Vector3(.085*s, .455, .199)], .008, OXIDE, HIDE)
		m.tab(Vector3(.073*s, .272, .265), Vector3(.017, .018, .005), GOLD, METAL)
		_strap([Vector3(.088*s, .444, .145), Vector3(.138*s, .501, .065),
			Vector3(.139*s, .503, -.052), Vector3(.155*s, .384, -.113),
			Vector3(.167*s, .244, -.056), Vector3(.171*s, .182, .072),
			Vector3(.101*s, .15, .144)], .024, INK)
		m.piping([Vector3(.024*s, .328, .256), Vector3(0, .367, .256)], .006, jacket)
	m.piping([Vector3(-.052, .461, .14), Vector3(-.039, .504, .155),
		Vector3(.039, .504, .155), Vector3(.052, .461, .14)], .012, INK)


func arm(upper: Node3D, forearm: Node3D, side: float) -> void:
	# The wrist and biceps share a single contour through the elbow.
	var w := .052 if slim else .059
	var rolled := _outfit == SHIRT if _outfit >= 0 else style in [BARISTA, ARTIST]
	var rows := [
		Vector4(-.526,.026,.031,0), Vector4(-.524,.028,.033,0),
		Vector4(-.522,.042,.046,.0), Vector4(-.503,.042,.044,0),
		Vector4(-.485,.043,.046,.0), Vector4(-.465,.044,.046,.0),
		Vector4(-.445,.046,.048,.003), Vector4(-.425,.049,.05,.005),
		Vector4(-.412,.047,.051,.004), Vector4(-.396,.049,.054,.003),
		Vector4(-.377,.049,.056,.004), Vector4(-.364,.05,.056,.005),
		Vector4(-.351,w*.84,w*.96,.005), Vector4(-.338,w*.84,w*.98,.006),
		Vector4(-.327,w*.837,w*.956,.006), Vector4(-.312,w*.85,w*.953,.006),
		Vector4(-.304,w*.84,w*.952,.006), Vector4(-.291,w*.80,w*.94,.005),
		Vector4(-.28,w*.82,w*.93,.005), Vector4(-.264,w*.851,w*.945,.006),
		Vector4(-.25,w*.85,w*1.013,.004), Vector4(-.227,w*.91,w*1.05,.003),
		Vector4(-.211,w*.93,w*1.11,.001), Vector4(-.193,w*.94,w*1.128,.0),
		Vector4(-.163,w*.96,w*1.15,.002), Vector4(-.13,w,w*1.15,.004),
		Vector4(-.111,w*.99,w*1.17,.005), Vector4(-.097,w,w*1.22,.006),
		Vector4(-.079,w*1.06,w*1.24,.006), Vector4(-.053,w*1.09,w*1.26,.004),
		Vector4(-.035,w*1.095,w*1.25,.003), Vector4(-.017,w*1.09,w*1.2,.002),
		Vector4(.002,w*1.07,w*1.14,.002),Vector4(.023,w*.95,w*1.05,.004),
		Vector4(.033,w*.81,w*.92,.004), Vector4(.042,w*.63,w*.73,.004),
		Vector4(.048,w*.45,w*.52,.004), Vector4(.051,w*.27,w*.35,.004),
		Vector4(.052,w*.15,w*.16,.004)
	]
	var phase := 1.32*side + style*.79
	if _outfit == TEE:
		rows = rows.slice(23)
	elif rolled:
		rows = rows.slice(9)
	m.drape(rows, _sleeves, .0056, phase, 32)
	var seam := []
	for r: Vector4 in rows:
		if r.x < -.005:
			seam.append(Cut.cloth_point(r, side*1.97, .0056, phase))
	m.piping(seam, .0018, _sleeves.lightened(.074))
	if _outfit == TEE:
		m.profile([Vector4(-.2,w*1.025,w*1.215,0), Vector4(-.181,w*1.023,w*1.21,0)],
			_trim, KNIT, 20)
		# The bare elbow bends on the same panel as the upper arm.
		m.profile([Vector4(-.382,w*.68,w*.79,.005), Vector4(-.35,w*.81,w*.87,.005),
			Vector4(-.323,w*.8,w*.85,.003), Vector4(-.303,w*.74,w*.81,.002),
			Vector4(-.278,w*.75,w*.83,.001), Vector4(-.248,w*.84,w*.95,0),
			Vector4(-.204,w*.9,w*1.02,0), Vector4(-.166,w*.86,w,.002)], skin, SKIN, 20)
	elif not rolled:
		var accent := _trim if _outfit == VARSITY else SOLE.darkened(.17)
		for stripe in [-.144,-.124]:
			m.profile([Vector4(stripe,w*1.075,w*1.25,.004), Vector4(stripe+.007,w*1.075,w*1.25,.004)],
				accent, CLOTH, 24)
	else:
		var cuff := jacket.lightened(.084)
		m.drape([Vector4(-.407,w*1.01,w*1.126,.004),Vector4(-.403,w*1.105,w*1.158,.005),
			Vector4(-.396,w*1.11,w*1.17,.005), Vector4(-.382,w*1.04,w*1.14,.005),
			Vector4(-.371,w*1.06,w*1.16,.005), Vector4(-.366,w*1.10,w*1.165,.005),
			Vector4(-.362,w*.99,w*1.12,.005),Vector4(-.354,w*1.07,w*1.13,.005),
			Vector4(-.336,w*1.03,w*1.085,.005),Vector4(-.328,w*.98,w*1.05,.005),
			Vector4(-.321,w*.92,w*1.028,.005)],cuff,.0037,phase+2.,28)
		m.tab(Vector3(w*side,-.36, .018),Vector3(.005,.029,.01), _trim, CLOTH)
		m.oval(Vector3((w+.005)*side,-.372,.018),Vector3(.003,.006,.006), OXIDE, HIDE)
	m.bind(upper, "Sleeve", forearm)
	# Individual extensor mass narrows into the distal ulna and wrist.
	if rolled or _outfit == TEE:
		m.profile([Vector4(-.271,.026,.032,-.001),Vector4(-.247,.028,.035,0),
			Vector4(-.219,.028,.035,0),Vector4(-.189,.031,.036,.001),
			Vector4(-.141,w*.72,w*.75,.003), Vector4(-.116,w*.768,w*.83,.005),
			Vector4(-.088,w*.81,w*.872,.005),Vector4(-.063,w*.789,w*.82,.005)],
			skin,SKIN,24)
		if side < 0 and _outfit < 0:
			_watch(side)
	else:
		var extra := .005 if _outfit >= 0 else 0.
		var fold := -.23 if _outfit >= 0 else -.215
		m.profile([Vector4(-.263,.034,.038,0),Vector4(-.257,.037,.041,0),
			Vector4(fold,.044+extra,.048+extra,.001),Vector4(-.209,.045+extra,.049+extra,.001),
			Vector4(-.206,.044,.048,.001)],_trim,KNIT,24)
	_hand(side)
	m.bind(forearm, "Wrist", forearm, side)


func _watch(side: float) -> void:
	m.profile([Vector4(-.241,.032,.039,0),Vector4(-.219,.033,.039,0)],OXIDE,HIDE,24)
	var axis := Basis(Vector3.BACK,-side*PI*.5)
	var pos := Vector3(.031*side,-.23,0)
	m.profile([Vector4(0,.018,.018,0),Vector4(.006,.02,.02,0),Vector4(.008,.019,.019,0)],
		GOLD,METAL,28,0,1,pos,axis)
	pos.x += side*.008
	m.oval(pos,Vector3(.001,.017,.017),INK,LENS,Basis.IDENTITY,24,10)
	pos.x += side*.001
	for i in 12:
		var a := TAU*i/12
		var dir := Vector3(0,cos(a),sin(a))
		m.piping([pos+.0125*dir,pos+.016*dir],.0007,SOLE,HIDE,4)
	m.piping([pos+Vector3(0,.008,.006),pos,pos+Vector3(0,-.008,.01)],.001,SOLE,HIDE,5)


func _hand(side: float) -> void:
	# Back of the hand faces out. The thumb sits on the leading edge.
	var w := .93 if slim else 1.
	m.profile([Vector4(-.352,.014*w,.029*w,.001), Vector4(-.343,.018*w,.039*w,-.004),
		Vector4(-.328,.019*w,.043*w,-.004),Vector4(-.304,.021*w,.042*w,-.004),
		Vector4(-.285,.023*w,.036*w,-.003),Vector4(-.269,.026*w,.031*w,-.001),
		Vector4(-.248,.026*w,.034*w,0)],skin,SKIN,22,0,.86)
	var nail := skin.lerp(Color("d7aaa0"),.39)
	for i in 4:
		var z := (-.032+.019*i)*w
		var y := -.342 + absf(float(i)-1)*.0035
		var length: float = [.078,.086,.081,.067][i]*w
		var radius := (.0094-.00045*i)*w
		var knuckle := Vector3(.004*side,y,z)
		m.oval(knuckle,Vector3(.014,.015,.011)*w,skin)
		var finger := [knuckle+Vector3.UP*.01, knuckle,
			knuckle+Vector3(-.001*side,-length*.32,-.002),
			knuckle+Vector3(-.007*side,-length*.57,-.003),
			knuckle+Vector3(-.021*side,-length*.84,-.004),
			knuckle+Vector3(-.032*side,-length,-.004)]
		m.piping(finger,radius,skin,SKIN,8)
		m.oval(finger.back(),Vector3.ONE*radius,skin)
		if _outfit >= 0:
			continue
		m.oval(finger.back()+Vector3(.008*side,-.003,0),
			Vector3(.002,.007,.005),nail,SKIN,Basis(Vector3.BACK,-.72*side),8,5)
		m.piping([knuckle+Vector3(side*.009,.002,0),Vector3(.02*side,-.31,z*.91),
			Vector3(.023*side,-.283,z*.66)],.0016,skin,SKIN,5)
	m.oval(Vector3(-.007*side,-.299,-.033)*Vector3(w,1,w),Vector3(.017,.03,.018)*w,skin)
	var thumb := [Vector3(-.007*side,-.29,-.028),Vector3(-.014*side,-.315,-.044),
		Vector3(-.023*side,-.337,-.055),Vector3(-.034*side,-.358,-.053)]
	m.piping(thumb,.012*w,skin,SKIN,9)
	m.oval(thumb.back(),Vector3(.011,.011,.01)*w,skin)


func leg(thigh: Node3D, shin: Node3D, foot: Node3D, side: float) -> void:
	var w := .089 if slim else .094
	var seam := pants.lightened(.064)
	var rows := [
		Vector4(-.79,.05,.058,.002),Vector4(-.775,.053,.062,.005),
		Vector4(-.762,.056,.062,.006),Vector4(-.752,.059,.065,.006),
		Vector4(-.738,.053,.063,.008),Vector4(-.73,.052,.063,.008),
		Vector4(-.719,.054,.064,.006),Vector4(-.698,.058,.065,.01),
		Vector4(-.68,.055,.064,.01),Vector4(-.655,.057,.066,.013),
		Vector4(-.611,.06,.076,.02),Vector4(-.571,.061,.079,.022),
		Vector4(-.536,.064,.08,.017),Vector4(-.514,.066,.079,.015),
		Vector4(-.498,.063,.076,.009),Vector4(-.48,.061,.075,.004),
		Vector4(-.464,.064,.074,.003),Vector4(-.45,.063,.075,0),
		Vector4(-.438,.064,.079,-.005),Vector4(-.425,.064,.081,-.009),
		Vector4(-.409,.064,.079,-.009), Vector4(-.387,.061,.075,-.005),
		Vector4(-.37,.065,.078,-.01),Vector4(-.359,.068,.08,-.009),
		Vector4(-.34,.065,.079,-.008),Vector4(-.328,.065,.082,-.005),
		Vector4(-.297,.068,.088,-.003),Vector4(-.258,.073,.094,-.002),
		Vector4(-.2,w*.934,.103,-.003),Vector4(-.169,w*.978,.108,-.003),
		Vector4(-.14,w,.108,.002),Vector4(-.123,w,.111,.008),
		Vector4(-.109,w,.113,.01),Vector4(-.087,w*.95,.109,.011),
		Vector4(-.042,w*.831,.102,.011),Vector4(.017,w*.73,.091,.01),
		Vector4(.033,w*.57,.073,.006)
	]
	if _outfit >= 0:
		# Taper the top of each moving thigh into the waistband. This keeps
		# the trouser leg inside the shirt when the front knee rises.
		for i in rows.size():
			var inset := .022 * smoothstep(-.16, -.078, rows[i].x)
			rows[i].z -= inset
			rows[i].y -= inset*.40
	var phase := side*.94 + style*1.05
	m.drape(rows,pants,.004,phase)
	var edge := []
	for r: Vector4 in rows:
		edge.append(Cut.cloth_point(r,side*1.58,.004,phase))
	m.piping(edge,.0024,seam)
	if _outfit == SHIRT or (_outfit < 0 and style in [COURIER,ARTIST]):
		# Divided utility pocket with gusset and stitched cover.
		m.tab(Vector3(side*.082,-.206,.004), Vector3(.012,.075,.064), pants, CLOTH)
		m.tab(Vector3(side*.094,-.16,.004), Vector3(.006,.021,.066), seam, CLOTH)
		for s in [-1.,1.]:
			var pos := Vector3(side*.1,-.166,.004+.043*s)
			m.oval(pos,Vector3(.003,.006,.006), NIGHT,METAL)
			m.piping([pos+Vector3(-side*.005,-.104,0),pos+Vector3(-side*.005,-.017,0)],
				.0013,seam)
	m.bind(thigh, "Denim", shin)
	m.profile([Vector4(-.371, .055, .064, .003), Vector4(-.365, .057, .066,.005),
		Vector4(-.347, .059, .067, .005),Vector4(-.338,.061,.069,.008)], seam, CLOTH, 24, .027)
	m.oval(Vector3(0, -.376, 0), Vector3(.048, .073, .054), SOLE, KNIT)
	m.bind(shin, "Cuff")
	_shoe(foot,side)


func _shoe(foot: Node3D,side: float) -> void:
	var leather := _leather
	var sole := INK if leather == OXIDE else SOLE.darkened(.155)
	m.profile([Vector4(-.078, .058, .124, -.061), Vector4(-.058, .061, .13, -.061),
		Vector4(-.045,.06,.128,-.061),Vector4(-.032,.059,.118,-.058),
		Vector4(-.023,.058,.103,-.046),Vector4(-.01,.056,.092,-.032),
		Vector4(.013, .053, .074, -.013), Vector4(.039, .051, .06, 0)],
		leather, HIDE, 24, 0, .71)
	m.profile([Vector4(-.094, .057, .124, -.062),Vector4(-.09,.064,.131,-.061),
		Vector4(-.08,.064,.134,-.062), Vector4(-.065,.063,.134,-.062)],sole,CLOTH,26,0,.72)
	m.profile([Vector4(-.086,.065,.134,-.062),Vector4(-.083,.065,.135,-.062)],
		NIGHT,HIDE,24,0,.72)
	var outer := .059*side
	m.piping([Vector3(outer,-.05,-.129),Vector3(outer,-.039,-.065),
		Vector3(.052*side,-.009,.006)],.003,INK,HIDE)
	for s in [-1.,1.]:
		for i in 5:
			var y := -.019+i*.0105
			var z := -.131+i*.015
			var start := Vector3(.027*s,y,z)
			if _outfit < 0:
				m.oval(start,Vector3(.005,.003,.005),INK,METAL,Basis.IDENTITY,7,4)
			m.piping([start,Vector3(0,y+.011,z+.006),Vector3(-.027*s,y+.008,z+.013)],.0024,sole)
	m.band([Vector3(0,.005,.06),Vector3(0,.041,.057),Vector3(0,.043,.04),
		Vector3(0,.025,.038)],.011,.0025,Vector3.RIGHT,jacket)
	m.bind(foot, "Trainer")
