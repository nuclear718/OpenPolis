extends RefCounted
## Body parts share a local convention. Height is +Y, facing is -Z.
## The hip is the origin for the jacket, the chin for the face.

const Cut := preload("res://game/actors/tailor.gd")
const INK := Color("202433")
const DENIM := Color("25344b")
const SOLE := Color("e7e3d6")
const GOLD := Color("d9a559")
const OXIDE := Color("80482e")
const NIGHT := Color("16171e")
const SKIN := Cut.SKIN
const HIDE := Cut.LEATHER
const HAIR := Cut.HAIR
const METAL := Cut.BRASS
const LENS := Cut.GLASS
const CLOTH := Cut.CLOTH

enum { COURIER, BARISTA, ARTIST, COACH, HOST }
var m := Cut.new()
var style: int
var jacket: Color
var skin: Color
var hair: Color
var pants: Color
var slim: bool


func _init(index: int, color: Color) -> void:
	style = index % 5
	jacket = color.darkened(.08)
	skin = [Color("b57851"), Color("dda17a"), Color("955a40"), Color("e6b28f"), Color("b57d5b")][style]
	hair = [Color("201815"), Color("39201c"), Color("211b20"), Color("79422b"), Color("251f23")][style]
	pants = [INK, DENIM, Color("665441"), Color("342536"), Color("333546")][style]
	slim = style in [BARISTA, COACH]


func face(parent: Node3D) -> void:
	var chin := .033 if slim else .046
	m.profile([
		Vector4(.002, .022, .027, -.059), Vector4(.011, chin, .053, -.042),
		Vector4(.034, .063, .075, -.019), Vector4(.058, .075, .092, -.004),
		Vector4(.085, .083, .099, .000), Vector4(.108, .084, .093, .005),
		Vector4(.128, .085, .103, .005), Vector4(.168, .086, .095, .008),
		Vector4(.194, .077, .088, .011), Vector4(.222, .046, .05, .011)
	], skin, SKIN, 20, 0, .88)
	var lip := skin.lerp(Color("9d3f3a"), .58 if slim else .34)
	m.piping([Vector3(-.023, .049, -.094), Vector3(-.012, .045, -.097), Vector3(0, .044, -.098),
		Vector3(.012, .045, -.097), Vector3(.023, .049, -.094)], .0021, lip, SKIN)
	m.oval(Vector3(0, .041, -.096), Vector3(.016, .003, .002), lip.lightened(.06))
	m.profile([Vector4(.068, .004, .009, -.096), Vector4(.074, .014, .014, -.1),
		Vector4(.082, .011, .016, -.104), Vector4(.122, .006, .006, -.096)], skin, SKIN, 10)
	for s in [-1., 1.]:
		m.oval(Vector3(.083*s, .088, .001), Vector3(.015, .031, .019), skin)
		m.oval(Vector3(.092*s, .088, -.008), Vector3(.006, .017, .009), skin.darkened(.17))
		if slim:
			m.oval(Vector3(.091*s, .062, -.002), Vector3(.006, .008, .005), GOLD, METAL)
		_eye(s)
	if style in [ARTIST, HOST, COURIER]:
		m.profile([Vector4(-.002, .027, .029, -.058), Vector4(.011, .051, .056, -.044),
			Vector4(.023, .062, .077, -.024), Vector4(.032, .068, .079, -.022), Vector4(.036, .065, .076, -.018)], hair.lerp(skin, .34), HAIR, 16)
		for s in [-1., 1.]:
			m.piping([Vector3(s*.052, .023, -.061), Vector3(s*.068, .041, -.046),
				Vector3(s*.078, .068, -.028), Vector3(s*.08, .108, -.022)], .008, hair, HAIR)
			m.oval(Vector3(s*.011, .056, -.097), Vector3(.015, .004, .003), hair, HAIR, Basis(Vector3.BACK, -s*.22))
	_hair()
	if style in [BARISTA, ARTIST]:
		_shades()
	if style in [COURIER, COACH]:
		_cap()
	if style == HOST:
		_headset()
	m.bind(parent, "Portrait")


func _eye(s: float) -> void:
	var plane := Basis(Vector3.UP, -s*.29)
	var socket := Vector3(s*.033, .102, -.089)
	m.oval(socket, Vector3(.016, .006, .006), Color("d4cec3"), SKIN, plane)
	m.oval(socket+plane*Vector3(0, .0005, -.0053), Vector3(.0055, .0055, .002), Color("33211c"), LENS, plane)
	m.oval(socket+plane*Vector3(-.001, .002, -.0075), Vector3(.0012, .0012, .0007), SOLE, LENS, plane, 6, 4)
	m.piping([Vector3(s*.017, .103, -.096), Vector3(s*.032, .108, -.095),
		Vector3(s*.052, .106, -.084)], .0016, hair, HAIR)
	m.piping([Vector3(s*.016, .121, -.098), Vector3(s*.035, .126, -.095),
		Vector3(s*.045, .127, -.091), Vector3(s*.058, .121, -.082)], .0035, hair, HAIR)


func _hair() -> void:
	m.oval(Vector3(0, .15, .048), Vector3(.095, .097, .086), hair, HAIR, Basis.IDENTITY, 16, 9)
	m.oval(Vector3(0, .204, .012), Vector3(.094, .057, .113), hair, HAIR, Basis.IDENTITY, 16, 9)
	for s in [-1., 1.]:
		m.piping([Vector3(s*.078, .108, -.022), Vector3(s*.078, .158, -.017),
			Vector3(s*.067, .184, -.055), Vector3(s*.044, .208, -.045)], .015, hair, HAIR)
	if style == COACH:
		# Gather the ponytail just under the back of the cap.
		m.oval(Vector3(0, .126, .132), Vector3(.044, .043, .044), jacket, CLOTH)
		m.piping([Vector3(0, .13, .147), Vector3(0, .115, .18),
			Vector3(0, .044, .17), Vector3(.025, -.07, .182)], .037, hair, HAIR, 10)
	if style in [COURIER, COACH]:
		return
	# Stagger the fringe and alternate highlights along the part.
	for i in range(-5, 6):
		var x := float(i)*.013
		var shade := hair.lightened(.015 * posmod(i, 4))
		var crown := .238 - 8*x*x
		var lock := .157 if slim else .165
		m.piping([Vector3(x, lock-.18*x+.008*sin(i*2.6), -.083 + 7*x*x),
			Vector3(x+.022, crown-.033, -.091+5*x*x),
			Vector3(x+.014, crown+.008, -.022), Vector3(x, crown, .067)], .016, shade, HAIR, 6)
	if slim:
		# Two loose strands and hair gathered at the nape.
		for s in [-1., 1.]:
			m.piping([Vector3(.055*s, .199, -.06), Vector3(.082*s, .149, -.048),
				Vector3(.079*s, .095, -.042), Vector3(.084*s, .065, -.055)], .0065, hair, HAIR)
		var bun := Vector3(0, .223, .117)
		m.oval(bun, Vector3(.07, .067, .075), hair, HAIR, Basis.IDENTITY, 14, 7)
		m.oval(bun+Vector3(0, -.042, .011), Vector3(.06, .02, .066), jacket, CLOTH)


func _shades() -> void:
	for s in [-1., 1.]:
		var rim := Vector3(.039*s, .106, -.102)
		var frame := Basis(Vector3.UP, -s*.19)
		m.oval(rim, Vector3(.036, .027, .006), GOLD, METAL, frame, 16)
		m.oval(rim+Vector3(0, 0, -.003), Vector3(.034, .0245, .006), Color("4a3230"), LENS, frame, 16)
		m.piping([rim+Vector3(.031*s, 0, .006), Vector3(.089*s, .108, -.060),
			Vector3(.089*s, .109, .003)], .0027, GOLD, METAL)
	m.piping([Vector3(-.008, .115, -.11), Vector3(.008, .115, -.11)], .002, GOLD, METAL)


func _cap() -> void:
	m.oval(Vector3(0, .201, .004), Vector3(.109, .089, .13), jacket, CLOTH, Basis.IDENTITY, 16, 9)
	m.profile([Vector4(.15, .106, .124, .002), Vector4(.195, .111, .129, .004),
		Vector4(.227, .109, .127, .003)], jacket, CLOTH, 18)
	m.oval(Vector3(0, .159, -.122), Vector3(.105, .009, .081), INK, CLOTH, Basis(Vector3.RIGHT, -.09), 16, 6)
	m.oval(Vector3(0, .288, .004), Vector3(.012, .007, .012), INK, CLOTH)
	m.tab(Vector3(0, .202, -.12), Vector3(.024, .015, .004), SOLE)


func _headset() -> void:
	var band := []
	for i in 11:
		var angle := i * PI / 10
		band.append(Vector3(.111*cos(angle), .105+.177*sin(angle), .013))
	m.piping(band, .015, INK, HIDE, 8)
	for s in [-1., 1.]:
		m.oval(Vector3(.103*s, .09, .006), Vector3(.03, .059, .048), NIGHT, HIDE)
		m.oval(Vector3(.126*s, .09, .006), Vector3(.015, .047, .043), jacket, HIDE)
		m.oval(Vector3(.135*s, .09, .006), Vector3(.007, .031, .026), INK, METAL)


func waistband(parent: Node3D) -> void:
	m.profile([Vector4(-.104, .124, .092, .018), Vector4(-.058, .166, .121, .012),
		Vector4(-.011, .185, .127, .011), Vector4(.028, .169, .114, .006),
		Vector4(.054, .121, .082, .004)], pants, CLOTH, 16, 0, .74)
	m.bind(parent, "Waist")


func torso(parent: Node3D) -> void:
	var waist := .146 if slim else .169
	var chest := .167 if slim else .185
	var shoulder := .189 if slim else .216
	var hem := jacket.darkened(.26)
	m.profile([
		Vector4(.031, .168, .121, .004), Vector4(.05, .184, .138, .005),
		Vector4(.069, waist+.026, .132, -.004),
		Vector4(.079, waist+.015, .118, -.002), Vector4(.10, waist+.022, .121, .002),
		Vector4(.14, waist, .111, .001), Vector4(.189, waist+.01, .114, .001),
		Vector4(.206, waist+.006, .113, -.003), Vector4(.257, chest, .111, -.001),
		Vector4(.317, chest+.008, .128, -.012), Vector4(.373, chest+.012, .129, -.013),
		Vector4(.416, shoulder-.01, .113, 0), Vector4(.465, shoulder, .104, .008),
		Vector4(.496, shoulder-.017, .098, .009), Vector4(.532, .10, .09, .003),
		Vector4(.54, .066, .075, 0)
	], jacket, CLOTH, 22, .038)
	m.profile([Vector4(.014, .193, .14, .009), Vector4(.028, .191, .14, .006),
		Vector4(.048, .19, .141, .003)], hem, CLOTH, 18, 0, .79)
	m.profile([Vector4(.48, .085, .076, 0), Vector4(.537, .063, .065, .001),
		Vector4(.607, .056, .063, .000), Vector4(.655, .057, .065, .003)], skin, SKIN)
	m.profile([Vector4(.497, .124, .107, .004), Vector4(.53, .102, .094, .001),
		Vector4(.554, .081, .088, .001)], hem, CLOTH)
	if style == BARISTA:
		_apron()
	else:
		_zipper(shoulder)
		if style == ARTIST:
			_camera()
		if style == COURIER:
			_rucksack()
	m.bind(parent, "Outerwear")


func _zipper(shoulder: float) -> void:
	var seam := [Vector3(0, .023, -.136), Vector3(0, .061, -.138), Vector3(0, .15, -.115),
		Vector3(0, .25, -.124), Vector3(0, .315, -.152), Vector3(0, .376, -.153),
		Vector3(0, .429, -.118), Vector3(0, .512, -.103)]
	m.piping(seam, .007, INK)
	for i in seam.size():
		seam[i] += Vector3.FORWARD * .006
	m.piping(seam, .002, GOLD, METAL)
	m.tab(Vector3(0, .425, -.129), Vector3(.007, .016, .005), GOLD, METAL)
	for s in [-1., 1.]:
		var p := Vector3(s*.106, .094, -.102)
		m.piping([p, Vector3(s*.126, .195, -.086)], .008, INK)
		m.piping([Vector3(shoulder*.95*s, .465, .048), Vector3(.136*s, .512, .013),
			Vector3(.081*s, .539, -.021)], .012, SOLE)
	m.tab(Vector3(.091, .361, -.13), Vector3(.034, .016, .004), INK, HIDE, Basis(Vector3.UP, -.34))
	m.piping([Vector3(.072, .354, -.144), Vector3(.105, .367, -.134)], .003, SOLE)


func _apron() -> void:
	# Crossed leather straps over a canvas bib with a pen pocket and brass rings.
	var canvas := Color("4b4a41")
	m.profile([Vector4(.012, .197, .144, .006), Vector4(.044, .196, .146, .005),
		Vector4(.092, .185, .14, -.001), Vector4(.125, .169, .139, -.001)], canvas, CLOTH, 18, 0, .72)
	m.profile([Vector4(.087, .186, .149, 0), Vector4(.13, .181, .146, 0)], OXIDE, HIDE, 18, 0, .7)
	m.tab(Vector3(0, .285, -.136), Vector3(.108, .159, .017), canvas, CLOTH, Basis(Vector3.RIGHT, -.038))
	m.tab(Vector3(.014, .317, -.149), Vector3(.066, .047, .009), OXIDE, HIDE)
	m.tab(Vector3(.026, .344, -.16), Vector3(.025, .01, .004), GOLD, METAL)
	for s in [-1., 1.]:
		m.piping([Vector3(s*.094, .411, -.149), Vector3(s*.117, .473, -.09),
			Vector3(s*.124, .518, -.034), Vector3(s*.128, .522, .041),
			Vector3(s*.11, .453, .112), Vector3(-s*.107, .109, .124)], .013, OXIDE, HIDE)
		m.oval(Vector3(.095*s, .415, -.152), Vector3(.009, .009, .005), GOLD, METAL)


func _camera() -> void:
	for s in [-1., 1.]:
		m.piping([Vector3(.076*s, .164, -.146), Vector3(.111*s, .378, -.128),
			Vector3(.1*s, .514, -.071), Vector3(.094*s, .529, .031)], .009, INK)
	m.tab(Vector3(0, .177, -.143), Vector3(.102, .063, .033), INK, HIDE)
	m.tab(Vector3(0, .219, -.145), Vector3(.098, .017, .036), Color("b9b7af"), METAL)
	m.oval(Vector3(.015, .168, -.195), Vector3(.055, .055, .063), NIGHT, HIDE)
	m.oval(Vector3(.015, .168, -.237), Vector3(.042, .042, .023), Color("2f4457"), LENS)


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
		m.piping([Vector3(.088*s, .444, .145), Vector3(.138*s, .519, .065),
			Vector3(.139*s, .516, -.052), Vector3(.155*s, .384, -.113),
			Vector3(.167*s, .244, -.056), Vector3(.171*s, .182, .072),
			Vector3(.101*s, .15, .144)], .024, INK)
		m.piping([Vector3(.024*s, .328, .256), Vector3(0, .367, .256)], .006, jacket)
	m.piping([Vector3(-.052, .461, .14), Vector3(-.039, .504, .155),
		Vector3(.039, .504, .155), Vector3(.052, .461, .14)], .012, INK)


func arm(upper: Node3D, forearm: Node3D, side: float) -> void:
	var w := .058 if slim else .068
	m.profile([
		Vector4(-.322, w*.8, w*.87, .006), Vector4(-.298, w*.86, w*.94, .009),
		Vector4(-.268, w*.8, w*.89, .01), Vector4(-.23, w*.94, w*1.01, .003),
		Vector4(-.21, w*.87, w*.95, 0), Vector4(-.19, w*.99, w*1.02, -.003),
		Vector4(-.093, w*1.1, w*1.21, -.003), Vector4(-.017, w*1.15, w*1.26, 0),
		Vector4(.022, w*1.01, w*1.11, 0), Vector4(.043, w*.79, w*.82, 0),
		Vector4(.059, w*.39, w*.54, 0)
	], jacket, CLOTH, 14, .05)
	if style != BARISTA:
		m.profile([Vector4(-.147, w*1.098, w*1.16, -.003),
			Vector4(-.118, w*1.12, w*1.20, -.003)], SOLE, CLOTH)
	m.bind(upper, "Sleeve")
	var rolled := style == BARISTA or style == ARTIST
	var base := skin if rolled else jacket
	m.profile([
		Vector4(-.285, .032, .037, 0), Vector4(-.264, .036, .041, 0),
		Vector4(-.194, .041, .046, 0), Vector4(-.119, w*.764, w*.81, 0),
		Vector4(-.064, w*.829, w*.904, .001), Vector4(-.023, w*.831, w*.913, .008),
		Vector4(.01, w*.758, w*.86, .004), Vector4(.037, w*.32, w*.41, 0)
	], base, SKIN if rolled else CLOTH, 12)
	if rolled:
		m.profile([Vector4(-.088, w*.889, w*1.001, .003), Vector4(-.059, w*1.03, w*1.12, .003),
			Vector4(-.025, w*1.12, w*1.18, .011), Vector4(.022, w*1.08, w*1.14, .009)], jacket.lightened(.12), CLOTH, 14, .045)
	else:
		m.profile([Vector4(-.257, .041, .047, 0), Vector4(-.204, .046, .052, 0),
			Vector4(-.176, .046, .049, 0)], jacket.darkened(.34), CLOTH)
		m.oval(Vector3(0, -.271, 0), Vector3(.033, .034, .035), skin)
	if side > 0:
		m.profile([Vector4(-.263, .039, .043, 0), Vector4(-.233, .042, .046, 0)], OXIDE, HIDE)
		m.oval(Vector3(.039, -.245, -.004), Vector3(.008, .024, .024), GOLD, METAL)
		m.oval(Vector3(.044, -.245, -.004), Vector3(.006, .019, .019), INK, LENS)
	_hand(side)
	m.bind(forearm, "Wrist")


func _hand(side: float) -> void:
	m.oval(Vector3(0, -.311, -.002), Vector3(.03, .057, .043), skin, SKIN)
	for i in 4:
		var z := -.035 + .019*i
		var end := -.406 + absf(float(i)-1)*.009
		m.piping([Vector3(.004*side, -.332, z), Vector3(0, end+.023, z-.008),
			Vector3(-.018*side, end, z-.006)], .009, skin, SKIN, 6)
	m.piping([Vector3(0, -.29, -.031), Vector3(-.013*side, -.319, -.052),
		Vector3(-.024*side, -.344, -.056)], .013, skin, SKIN, 7)


func leg(thigh: Node3D, shin: Node3D, foot: Node3D, side: float) -> void:
	var w := .089 if slim else .094
	var seam := pants.lightened(.063)
	m.profile([
		Vector4(-.451, .053, .065, 0), Vector4(-.422, .065, .081, -.012),
		Vector4(-.387, .061, .073, -.005), Vector4(-.36, .069, .081, -.012),
		Vector4(-.332, .065, .075, -.009), Vector4(-.26, .072, .095, -.001),
		Vector4(-.147, w, .107, -.008), Vector4(-.042, w, .117, .013),
		Vector4(.017, w*.93, .111, .012), Vector4(.051, w*.69, .087, .006)
	], pants, CLOTH, 14, .04)
	if not slim:
		m.tab(Vector3(side*.081, -.21, .006), Vector3(.014, .074, .068), pants, CLOTH)
		m.tab(Vector3(side*.096, -.169, .006), Vector3(.011, .022, .07), seam, CLOTH)
	m.bind(thigh, "Denim")
	m.profile([Vector4(-.367, .048, .055, .002), Vector4(-.333, .055, .064, .006),
		Vector4(-.308, .051, .065, .009), Vector4(-.278, .057, .064, .008),
		Vector4(-.238, .052, .064, .011), Vector4(-.15, .062, .08, .022),
		Vector4(-.093, .067, .081, .014), Vector4(-.05, .061, .075, .004),
		Vector4(-.036, .068, .077, 0), Vector4(.001, .065, .08, -.006),
		Vector4(.036, .047, .059, 0)], pants, CLOTH, 14, .042)
	m.profile([Vector4(-.368, .054, .063, .003), Vector4(-.347, .059, .067, .005),
		Vector4(-.322, .06, .069, .008)], seam, CLOTH)
	m.oval(Vector3(0, -.376, 0), Vector3(.048, .073, .054), SOLE, CLOTH)
	m.bind(shin, "Cuff")
	var leather := OXIDE if style == BARISTA else SOLE
	m.profile([Vector4(-.078, .058, .124, -.061), Vector4(-.05, .062, .132, -.063),
		Vector4(-.03, .06, .127, -.062), Vector4(-.015, .059, .115, -.052),
		Vector4(.018, .054, .077, -.013), Vector4(.039, .054, .062, 0)], leather, HIDE, 14, 0, .75)
	m.profile([Vector4(-.094, .057, .124, -.062), Vector4(-.083, .064, .131, -.061),
		Vector4(-.065, .064, .134, -.062)], INK if style == BARISTA else SOLE, CLOTH, 14, 0, .71)
	var outer := .059*side
	m.piping([Vector3(outer, -.05, -.129), Vector3(outer, -.039, -.065),
		Vector3(outer, -.003, .006)], .008, INK, HIDE)
	for i in 3:
		var y := -.01+i*.008
		var z := -.122+i*.017
		m.piping([Vector3(-.033, y, z), Vector3(0, y+.009, z), Vector3(.033, y, z)], .004, SOLE)
	m.tab(Vector3(0, .002, .059), Vector3(.026, .02, .01), jacket, HIDE)
	m.bind(foot, "Trainer")
