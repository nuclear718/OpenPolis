extends RefCounted
## Features shared by the tuning bay and the music bar. All measurements are
## in the same doorstep frame as Shop. Backlit details share one neon batch.

const Kit := preload("res://game/world/district_kit.gd")
const FACE := Basis(Vector3.RIGHT, PI/2.)
const DARK := Color("101325")
const STEEL := Color("a7baca")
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


static func lights(g: Kit) -> void:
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
