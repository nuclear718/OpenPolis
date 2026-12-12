extends RefCounted
## Small displays for the neighbourhood shops. The same shapes appear on
## the counter, in the side racks and in larger arrangements on the back wall.

const Kit := preload("res://game/world/district_kit.gd")
const FACE := Basis(Vector3.RIGHT, PI / 2.)
const INK := Color("192637")
const DARK := Color("10131d")
const CREAM := Color("fff1ce")
const SUN := Color("ffb63b")
const CORAL := Color("f15555")
const SEA := Color("22b8ac")
const SKY := Color("82d7ed")
const LEAF := Color("50a557")
const CRUST := Color("ca6a2e")
const SHELVES := {
	"bakery": ["tart", "loaf", "loaf"],
	"florist": ["vase", "rose", "fern"],
	"records": ["vinyl", "phones", "tape"],
	"photo": ["film", "camera", "album"],
	"surf": ["board", "goggles", "board"],
}


static func _disc(g: Kit, p: Vector3, diameter: float, tint: Color, depth := .018) -> void:
	g.stamp("pole", p, Vector3(diameter, depth, diameter), tint, FACE)


static func emblem(g: Kit, kind: String) -> void:
	match kind:
		"bakery":
			# A stem and two rows of wheat grains.
			g.box(Vector3(0, -.06, .11), Vector3(.037, .74, .035), CREAM)
			for side: float in [-1., 1.]:
				for i in 3:
					var grain := Vector3(side*.118, -.19+.18*i, .126)
					g.stamp("bush", grain, Vector3(.134, .286, .047), SUN, Basis(Vector3.BACK, -.81*side))
			g.stamp("bush", Vector3(0, .354, .126), Vector3(.14, .23, .05), SUN)
		"florist":
			_bloom(g, Vector3.BACK*.135, .85, CORAL)
		"records":
			_disc(g, Vector3.BACK*.098, .908, CREAM)
			_record(g, Vector3.BACK*.122, .82, CORAL)
		"photo":
			g.box(Vector3(0, -.035, .119), Vector3(.83, .51, .045), CREAM)
			g.box(Vector3(0, .25, .119), Vector3(.35, .144, .045), CREAM)
			_disc(g, Vector3(0, -.03, .158), .405, INK)
			_disc(g, Vector3(0, -.03, .173), .265, SKY)
			_disc(g, Vector3(.29, .125, .16), .073, CORAL)
		"surf":
			_disc(g, Vector3(.116, .142, .104), .446, SUN)
			for i in 3:
				var w := .88 - .11*i
				g.box(Vector3(0, -.093-.109*i, .135), Vector3(w, .066, .028), CREAM if i == 0 else SEA)


static func product(g: Kit, kind: String, p: Vector3, variant: int, side: float) -> void:
	if not SHELVES.has(kind):
		return
	var before := g.frame
	var turn := Basis(Vector3.UP, -side * PI * .5)
	g.frame = before * Transform3D(turn.scaled(Vector3.ONE * 1.23), p)
	var tint: Color = [SEA, CORAL, SUN][variant]
	_display(g, SHELVES[kind][variant], Vector3.ZERO, tint)
	g.frame = before


static func sample(g: Kit, item: String, p: Vector3) -> void:
	_display(g, item, p, CORAL)


static func _display(g: Kit, item: String, p: Vector3, tint: Color) -> void:
	match item:
		"loaf":
			g.box(p+Vector3.UP*.025, Vector3(.59, .05, .34), CREAM)
			_loaf(g, p+Vector3.UP*.05)
		"tart":
			g.stamp("pole", p+Vector3.UP*.063, Vector3(.49, .126, .49), CRUST)
			g.stamp("pole", p+Vector3.UP*.131, Vector3(.43, .023, .43), SUN)
			for i in 8:
				var icing := Vector3(.168, .147, 0).rotated(Vector3.UP, TAU*i/8.)
				g.stamp("bush", p+icing, Vector3(.091, .078, .091), CREAM)
			var slice := p+Vector3.UP*.171
			_disc(g, slice, .183, Color("fccc35"), .041)
			_disc(g, slice+Vector3.BACK*.022, .156, CREAM)
			_disc(g, slice+Vector3.BACK*.032, .131, SUN)
		"rose", "fern", "vase":
			var clay := CREAM if item == "rose" else (CRUST if item == "fern" else SEA)
			g.stamp("bush", p+Vector3.UP*.15, Vector3(.29, .32, .29), clay)
			g.stamp("pole", p+Vector3.UP*.294, Vector3(.15, .1, .15), clay)
			g.stamp("pole", p+Vector3.UP*.341, Vector3(.182, .037, .182), SUN)
			g.stamp("pole", p+Vector3.UP*.362, Vector3(.125, .012, .125), INK)
			if item != "vase":
				for i in 6:
					var leaf := Basis(Vector3.UP, TAU*i/6.) * Basis(Vector3.BACK, .85+.37*(i%2))
					g.stamp("bush", p+Vector3.UP*.342+leaf.y*.135, Vector3(.091,.307,.045), LEAF.darkened(.18*(i%2)), leaf)
				if item == "rose":
					g.box(p+Vector3.UP*.45, Vector3(.022, .2, .023), LEAF)
					for side: float in [-1., 1.]:
						_bloom(g, p+Vector3(side*.117, .482, 0), .165, Color("ff8e98"))
					_bloom(g, p+Vector3(0, .551, .04), .197, tint)
		"vinyl":
			g.box(p+Vector3.UP*.035, Vector3(.38, .07, .18), INK)
			_record(g, p+Vector3.UP*.31, .564, tint)
		"tape":
			for j in 2:
				var at := p+Vector3(0, .143+.286*j, 0)
				g.box(at, Vector3(.495, .281, .106), DARK)
				g.box(at+Vector3(0, .025, .055), Vector3(.432, .165, .015), CREAM if j else tint)
				for s: float in [-1., 1.]:
					_disc(g, at+Vector3(s*.11, .025, .068), .093, INK)
					_disc(g, at+Vector3(s*.11, .025, .082), .041, SUN)
		"phones":
			g.box(p+Vector3.UP*.025, Vector3(.32, .05, .21), INK)
			g.box(p+Vector3.UP*.282, Vector3(.045, .47, .06), SUN)
			for j in range(-4, 5):
				var arc := Basis(Vector3.BACK, .345*j)
				g.box(p+Vector3.UP*.308+arc.y*.22, Vector3(.088,.04,.118), DARK, arc)
			for s: float in [-1., 1.]:
				var ear := p+Vector3(.193*s, .238, 0)
				g.stamp("bush", ear, Vector3(.156, .301, .244), tint)
				g.stamp("bush", ear-Vector3.RIGHT*.069*s, Vector3(.096, .267, .223), INK)
		"film":
			for s: float in [-1., 1.]:
				var roll := p+Vector3(s*.127, .187, 0)
				g.stamp("pole", roll, Vector3(.229, .364, .229), DARK)
				g.stamp("pole", roll, Vector3(.234, .299, .234), SUN)
				g.stamp("pole", roll, Vector3(.237, .068, .237), CORAL)
				g.stamp("pole", roll+Vector3.UP*.198, Vector3(.098, .05, .098), INK)
		"camera":
			var at := p+Vector3.UP*.16
			g.box(at, Vector3(.516, .32, .19), INK)
			g.box(at+Vector3.UP*.128, Vector3(.524, .07, .195), CREAM)
			g.box(at+Vector3.UP*.19, Vector3(.198, .081, .17), CREAM)
			g.box(at+Vector3(.177,.179,0), Vector3(.082,.034,.093), CORAL)
			_disc(g, at+Vector3.BACK*.153, .265, DARK, .13)
			_disc(g, at+Vector3.BACK*.221, .237, CREAM)
			_disc(g, at+Vector3.BACK*.236, .21, INK)
			_disc(g, at+Vector3(-.04, .04, .251), .057, SKY)
		"album":
			g.box(p+Vector3.UP*.239, Vector3(.392, .478, .094), tint)
			g.box(p+Vector3(-.156, .239, 0), Vector3(.031, .48, .099), SUN)
			_print(g, p+Vector3(.016,.27,.058), .235, SKY)
		"board":
			g.box(p+Vector3.UP*.025, Vector3(.308, .05, .18), INK)
			_board(g, p+Vector3.UP*.34, .624, tint)
		"goggles":
			g.box(p+Vector3.UP*.089, Vector3(.49, .09, .142), DARK)
			for s: float in [-1., 1.]:
				var glass := p+Vector3(.125*s, .096, .087)
				_disc(g, glass, .207, tint, .095)
				_disc(g, glass+Vector3.BACK*.053, .162, INK)
				_disc(g, glass+Vector3.BACK*.065, .14, SKY)


static func _bloom(g: Kit, p: Vector3, diameter: float, tint: Color) -> void:
	for i in 6:
		var petal := Basis(Vector3.BACK, TAU*i/6.)
		g.stamp("bush", p+petal.y*.29*diameter, Vector3(.33,.477,.13)*diameter, tint, petal)
	g.stamp("bush", p+Vector3.BACK*.061*diameter, Vector3(.39,.39,.19)*diameter, SUN)


static func _loaf(g: Kit, p: Vector3) -> void:
	var center := p+Vector3.UP*.089
	g.stamp("bush", center, Vector3(.548, .246, .3), CRUST)
	for i in range(-1, 2):
		var cut := center + Vector3(.118*i, .101-.012*abs(i), .037)
		g.stamp("bush", cut, Vector3(.048, .041, .156), CREAM, Basis.from_euler(Vector3(.25,.33,0)))


static func _record(g: Kit, p: Vector3, size: float, tint: Color) -> void:
	_disc(g, p, size, DARK, .043)
	_disc(g, p+Vector3.BACK*.023, size*.89, Color("364459"))
	_disc(g, p+Vector3.BACK*.033, size*.848, DARK)
	_disc(g, p+Vector3.BACK*.044, size*.39, tint)
	_disc(g, p+Vector3.BACK*.055, size*.082, CREAM)


static func _print(g: Kit, p: Vector3, size: float, tint: Color) -> void:
	g.box(p, Vector3(size, size*1.16, .022), CREAM)
	g.box(p+Vector3(0,.071*size,.014), Vector3(.88*size,.88*size,.014), tint)
	_disc(g, p+Vector3(.155*size, .22*size, .028), size*.229, SUN)
	g.box(p+Vector3(0,-.21*size,.023), Vector3(.88*size, .32*size, .014), SEA)
	g.stamp("peak", p+Vector3(-.139*size,.103*size,.043), Vector3(.211*size,.293*size,.014), CREAM)
	g.box(p+Vector3(-.139*size,-.065*size,.043), Vector3(.292*size,.049*size,.014), INK)


static func _board(g: Kit, p: Vector3, size: float, tint: Color) -> void:
	g.stamp("bush", p, Vector3(.305, 1., .078)*size, tint)
	g.stamp("bush", p+Vector3.BACK*.013*size, Vector3(.055, .941, .061)*size, CREAM)
	for j in 2:
		g.box(p+Vector3(0, -.22+.048*j, .038)*size, Vector3(.232,.027,.015)*size, INK, Basis(Vector3.BACK,.21))


static func room(g: Kit, kind: String) -> void:
	for s: float in [-1., 1.]:
		var center := Vector3(s*4.46, 2.25, -11.81)
		match kind:
			"bakery":
				# Twin deck ovens with brass timers and trays of fresh loaves.
				g.box(center, Vector3(3.62, 2.56, .312), INK)
				for j in 2:
					var oven := center+Vector3(-.19, .59-j*1.17, .16)
					g.box(oven, Vector3(2.92, 1.07, .047), Color("743c23"))
					g.stamp("fixture", oven+Vector3.UP*.432+Vector3.BACK*.049, Vector3(2.78,.043,.071), CREAM)
					_disc(g, oven+Vector3(1.77,.183,.023), .254, SUN)
					g.box(oven+Vector3(1.77,.216,.048), Vector3(.028,.128,.02), INK, Basis(Vector3.BACK,.6))
					for k in 2:
						var tray := oven+Vector3(0, -.411+.414*k, .277)
						g.box(tray, Vector3(2.862, .059, .56), CREAM)
						for i in 4:
							_loaf(g, tray+Vector3((i-1.5)*.686,.032,0))
			"florist":
				g.box(center, Vector3(3.78, 2.81, .112), Color("205641"))
				for j in 6:
					var vine := center+Vector3((j-2.5)*.573, 0, .124)
					g.box(vine, Vector3(.042,2.8,.044), LEAF)
					for i in 4:
						var bud := vine+Vector3(0, (i-1.5)*.61+.126*sin(j*1.64+i), .032)
						var tint: Color = [CORAL, CREAM, Color("fc8daa")][(i+j)%3]
						_bloom(g, bud, .474, tint)
			"records":
				for j in 2:
					for i in 3:
						var sleeve := center+Vector3((i-1)*1.23, .626-j*1.25, .059)
						var tint: Color = [SUN, CORAL, SEA][(i+j)%3]
						g.box(sleeve, Vector3(1.153,1.153,.053), tint)
						_record(g, sleeve+Vector3.BACK*.05, .983, tint)
			"photo":
				for j in 2:
					var line := center+Vector3(0, 1.26-j*1.39, .086)
					g.box(line, Vector3(4.06, .036, .041), INK)
					for i in 3:
						var pin := line+Vector3((i-1)*1.273, 0, .047)
						var tint: Color = [SKY, Color("ff8f65"), Color("9583bc")][(j+i)%3]
						_print(g, pin-Vector3.UP*.593, 1.028, tint)
						g.box(pin+Vector3.BACK*.034, Vector3(.067,.208,.06), SUN)
			"surf":
				for k in 2:
					g.box(center+Vector3(0, -.351-k, .071), Vector3(4.13,.145,.131), INK)
				for i in 4:
					var tint: Color = [SEA, CORAL, SUN, SKY][i]
					_board(g, center+Vector3((i-1.5)*1.054, -.192, .26), 3.38-.154*(i%2), tint)
