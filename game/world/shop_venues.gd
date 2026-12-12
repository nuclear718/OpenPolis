extends RefCounted
## Features shared by the tuning bay and the music bar. All measurements are
## in the same doorstep frame as Shop. Backlit details share one neon batch.

const Kit := preload("res://game/world/district_kit.gd")
const FACE := Basis(Vector3.RIGHT, PI/2.)
const DARK := Color("101325")
const STEEL := Color("a7baca")
const RUBBER := Color("181d25")
const GOLD := Color("f4b850")
const CYAN := Color("25e9ee")
const PINK := Color("ff2782")
const PLUM := Color("33183b")
const LIME := Color("a9e858")
const JUKE := Vector3(-3.8, 0., -5.6)


static func emblem(g: Kit, garage: bool) -> void:
	if garage:
		# Tachometer face and needle.
		for i in 13:
			var axis := Basis(Vector3.BACK, lerpf(2., -2., i/12.))
			g.box(Vector3.BACK*.112+axis.y*.414, Vector3(.048, .12, .042), CYAN if i<9 else GOLD, axis)
		var needle := Basis(Vector3.BACK, -.91)
		g.box(Vector3(0, -.104, .154)+needle.y*.22, Vector3(.055, .46, .04), Color("ff4f28"), needle)
		g.stamp("pole", Vector3(0, -.104, .196), Vector3(.136, .054, .136), STEEL, FACE)
		g.box(Vector3(0, -.296, .146), Vector3(.38, .046, .04), CYAN)
	else:
		# Cocktail coupe with citrus wheel.
		for side: float in [-1., 1.]:
			g.box(Vector3(.192*side, .093, .124), Vector3(.54, .05, .04), PINK, Basis(Vector3.BACK, side*.72))
		g.box(Vector3(0, .254, .114), Vector3(.79, .05, .04), PINK)
		g.box(Vector3(0, -.22, .124), Vector3(.048, .296, .04), CYAN)
		g.box(Vector3(0, -.366, .124), Vector3(.4, .05, .04), CYAN)
		g.stamp("pole", Vector3(.31, .266, .16), Vector3(.213, .047, .213), LIME, FACE)


static func garage(g: Kit, accent: Color) -> void:
	# Flush tracks and approach arrows guide the wheels into the marked bay.
	for s: float in [-1., 1.]:
		g.stamp("aluminum", Vector3(.9*s, .02, -4.16), Vector3(.66, .009, 7.65), RUBBER)
		g.stamp("detail", Vector3(1.34*s, .02, -4.16), Vector3(.085, .01, 7.95), GOLD)
		for i in 26:
			g.stamp("detail", Vector3(.9*s, .026, -.47-.292*i), Vector3(.58, .005, .046), STEEL.darkened(.44))
		for i in 3:
			g.stamp("detail", Vector3(.232*s, .027, -.44-.72*i), Vector3(.114, .009, .68), GOLD, Basis(Vector3.UP, s*.81))
		# Twin posts, hydraulic runners, service arms and consoles. Clear to ±3 m.
		var base := Vector3(s*3.53, 0., -4.85)
		g.solid(base+Vector3.UP*1.78, Vector3(.53, 3.56, .67), accent)
		g.box(base+Vector3.UP*.138, Vector3(.83, .276, .96), DARK)
		for i in 2:
			g.stamp("aluminum", base+Vector3(s*(i-.5)*.31, 1.92, .35), Vector3(.081, 3.19, .076), STEEL)
		for i in 6:
			g.box(base+Vector3(0, 1.88+i*.23, .36), Vector3(.236, .086, .056), GOLD, Basis(Vector3.BACK, s*.56))
		g.box(base+Vector3(0, 1.2, .44), Vector3(.46, .61, .28), DARK)
		for i in 3:
			g.stamp("pole", base+Vector3(0, 1.016+i*.19, .6), Vector3(.117, .062, .117), [PINK, GOLD, CYAN][i], FACE)
		g.box(base+Vector3.UP*.33, Vector3(.49, .15, 3.43), GOLD)
		for d: float in [-1., 1.]:
			g.stamp("pole", base+Vector3(0, .445, 1.55*d), Vector3(.32, .095, .32), DARK)
		# Peg board with wrenches and an impact socket set.
		g.box(Vector3(s*3.91, 2.43, -11.72), Vector3(4.26, 2.26, .16), DARK)
		for i in 9:
			var at := Vector3(s*(2.22+.411*i), 3.09, -11.56)
			var length := .52+i*.057
			g.stamp("aluminum", at-Vector3.UP*length*.5, Vector3(.088, length, .068), STEEL)
			g.stamp("pole", at, Vector3(.244, .088, .244), STEEL, FACE)
			g.stamp("pole", at, Vector3(.132, .102, .132), DARK, FACE)
			g.stamp("pole", at-Vector3.UP*length, Vector3(.131, .095, .131), GOLD, FACE)
	g.box(Vector3(0, 3.59, -4.85), Vector3(7.59, .3, .64), accent)
	g.stamp("detail", Vector3(0, .027, -8.), Vector3(2.76, .009, .128), GOLD)


static func bar(g: Kit) -> void:
	# Sound cabinet and its brass speaker grille. Only the upper arch breaks.
	g.solid(JUKE+Vector3.UP*.535, Vector3(1.57, 1.07, .85), PLUM)
	for j in 17:
		g.stamp("trim", JUKE+Vector3((j-8)*.08, .447, .44), Vector3(.028, .69, .04), GOLD)
	for side: float in [-1., 1.]:
		var seat := Vector3(side*2.3, 0, -7.89)
		var shape := CylinderShape3D.new()
		shape.radius = .35
		shape.height = .77
		g.collider(seat+Vector3.UP*.385, shape)
		g.stamp("pole", seat+Vector3.UP*.04, Vector3(.61, .08, .61), DARK)
		g.stamp("pole", seat+Vector3.UP*.36, Vector3(.125, .61, .125), GOLD)
		g.stamp("pole", seat+Vector3.UP*.63, Vector3(.66, .07, .66), GOLD)
		g.stamp("pole", seat+Vector3.UP*.726, Vector3(.69, .163, .69), Color("af245b"))
		g.box(Vector3(side*4.22, 2.26, -11.74), Vector3(4.84, 2.97, .18), DARK)


static func back_bar(g: Kit) -> void:
	g.box(JUKE+Vector3.UP*1.395, Vector3(1.56, .65, .78), PLUM)
	g.stamp("pole", JUKE+Vector3.UP*1.7, Vector3(1.55, .75, 1.55), PLUM, FACE)
	g.stamp("pole", JUKE+Vector3(0, 1.7, .397), Vector3(1.16, .074, 1.16), GOLD, FACE)
	g.stamp("pole", JUKE+Vector3(0, 1.7, .43), Vector3(1.05, .05, 1.05), DARK, FACE)
	g.stamp("pole", JUKE+Vector3(0, 1.7, .46), Vector3(.36, .037, .36), PINK, FACE)
	for i in 19:
		var ring := Basis(Vector3.BACK, PI*(i/18.-.5))
		g.stamp("neon", JUKE+Vector3(0, 1.7, .42)+ring.y*.69, Vector3(.12, .065, .055), CYAN, ring)
	for i in 11:
		g.box(JUKE+Vector3(.112*(i-5), 1., .458), Vector3(.105, .13, .067), Color.WHITE if i%3 else PINK)
	for s: float in [-1., 1.]:
		g.stamp("neon", JUKE+Vector3(s*.69, 1.32, .44), Vector3(.064, .82, .047), CYAN)
		for tier in 3:
			var center := Vector3(s*4.22, 1.43+.746*tier, -11.44)
			g.box(center, Vector3(4.68, .083, .44), PLUM)
			g.stamp("neon", center+Vector3.BACK*.227, Vector3(4.67, .031, .045), PINK if tier%2 else CYAN)
			for i in 14:
				bottle(g, center+Vector3((i-6.5)*.316, .04, 0), i+tier)


static func music(g: Kit) -> void:
	# The illuminated spectrum stays visible even if the arch has collapsed.
	for i in 15:
		var height := .12 + .42*absf(sin(i*1.7))
		g.stamp("neon", JUKE+Vector3((i-7)*.083, .153+height*.5, .48), Vector3(.055, height, .023), PINK if i%3 else CYAN)
	for s: float in [-1., 1.]:
		for j in 14:
			var h := .14+.44*absf(cos(j*1.78))
			g.stamp("neon", Vector3((.73+j*.21)*s, .175+h*.5, -9.13), Vector3(.11, h, .02), PINK if j%3 else CYAN)


static func lights(g: Kit, garage_bay: bool) -> void:
	if garage_bay:
		for s: float in [-1., 1.]:
			g.stamp("neon", Vector3(3.525*s, 3.18, -4.49), Vector3(.46, .096, .119), CYAN)
			g.stamp("neon", Vector3(4.03*s, 3.45, -11.6), Vector3(4.03, .074, .066), CYAN)
			g.stamp("neon", Vector3(2.55*s, .026, -4.21), Vector3(.062, .009, 7.15), CYAN)
		for z: float in [-1.8, -4.85, -8.1]:
			for i in 6:
				var step := Basis(Vector3.UP, i*TAU/6.)
				g.stamp("neon", Vector3(0, 3.36, z)+step.z*1.26, Vector3(1.49, .067, .102), CYAN if i%3 else Color.WHITE, step)
	else:
		for s: float in [-1., 1.]:
			g.stamp("neon", Vector3(2.1*s, .865, -9.14), Vector3(3.13, .044, .043), PINK)
			g.stamp("neon", Vector3(5.52*s, 2.97, -6.), Vector3(.056, .073, 9.55), CYAN)
		for i in 5:
			var z := -2.-1.85*i
			g.stamp("neon", Vector3(0, 3.72, z), Vector3(11.23, .04, .046), PINK if i%2 else CYAN)
			for s: float in [-1., 1.]:
				g.stamp("pole", Vector3(3.45*s, 3.46, z), Vector3(.026, 1.24, .026), GOLD)
				g.stamp("bush", Vector3(3.45*s, 2.85, z), Vector3(.51, .53, .51), PINK if i%2 else CYAN)


static func bottle(g: Kit, p: Vector3, i: int) -> void:
	var tint: Color = [LIME, PINK, CYAN, GOLD][i%4]
	var h := .26+.057*(i%3)
	g.stamp("pole", p+Vector3.UP*h*.5, Vector3(.182, h, .182), tint.darkened(.36))
	g.stamp("pole", p+Vector3.UP*h*.48, Vector3(.19, .122, .19), tint)
	g.stamp("pole", p+Vector3.UP*(h+.082), Vector3(.087, .17, .087), tint.darkened(.36))
	g.stamp("pole", p+Vector3.UP*(h+.162), Vector3(.092, .042, .092), GOLD)


static func sample(g: Kit, item: String, p: Vector3) -> void:
	match item:
		"fizz":
			g.stamp("pole", p+Vector3.UP*.02, Vector3(.29, .031, .29), STEEL)
			g.stamp("pole", p+Vector3.UP*.128, Vector3(.041, .218, .041), STEEL)
			g.stamp("peak", p+Vector3.UP*.331, Vector3(.44, .28, .44), PINK, Basis(Vector3.RIGHT, PI))
			g.stamp("pole", p+Vector3(.182, .483, 0), Vector3(.132, .03, .132), LIME, FACE)
		"lime":
			g.stamp("pole", p+Vector3.UP*.066, Vector3(.557, .127, .557), GOLD)
			for i in 5:
				g.stamp("bush", p+Vector3.UP*.19+Vector3.BACK.rotated(Vector3.UP, i*TAU/5.)*.167, Vector3(.197, .19, .21), LIME)
			g.stamp("bush", p+Vector3.UP*.306, Vector3(.23, .21, .19), LIME)
		"lagoon":
			g.stamp("pole", p+Vector3.UP*.229, Vector3(.42, .46, .42), STEEL)
			g.stamp("pole", p+Vector3.UP*.227, Vector3(.428, .399, .428), Color("118c88"))
			g.stamp("pole", p+Vector3.UP*.23, Vector3(.436, .053, .436), Color.WHITE)
		"turbo":
			var hub := p+Vector3.UP*.227
			g.stamp("pole", hub, Vector3(.45, .28, .45), STEEL, FACE)
			g.stamp("pole", hub, Vector3(.32, .304, .32), DARK, FACE)
			g.stamp("pole", hub+Vector3(.177, .15, 0), Vector3(.147, .273, .147), STEEL, Basis(Vector3.BACK, PI*.5))
			for i in 8:
				var turn := Basis(Vector3.BACK, i*TAU/8.)
				g.box(hub+turn.y*.072+Vector3.BACK*.158, Vector3(.023, .156, .023), STEEL, turn*Basis(Vector3.BACK, .47))
		"grip":
			var center := p+Vector3.UP*.274
			g.stamp("pole", center, Vector3(.546, .216, .546), RUBBER, FACE)
			g.stamp("pole", center, Vector3(.346, .225, .346), STEEL, FACE)
			g.stamp("pole", center, Vector3(.29, .231, .29), DARK, FACE)
			for i in 26:
				var turn := Basis(Vector3.BACK, i*TAU/26.)
				g.box(center+turn.y*.265, Vector3(.047, .027, .205), RUBBER, turn*Basis(Vector3.UP, .24))
