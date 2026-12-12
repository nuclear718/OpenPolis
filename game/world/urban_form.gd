extends RefCounted
## Towers and elevated galleries reuse the commercial podiums as their bases.
## Each street elevation is in local metres, with +Z facing the pavement.

const Kit := preload("res://game/world/district_kit.gd")
const SKIN := preload("res://game/world/tower.gdshader")
const GRAPHITE := Color("45515d")
const BRONZE := Color("bc9064")
const TITANIUM := Color("c6c9c4")
const SHADOW := Color("222d38")
const FLOOR := 3.6
const DECK := 3.1


static func install(g: Kit) -> void:
	var mesh := _plate(.31, 6)
	var bevel := _plate(.098, 2)
	var cladding := g._shader(SKIN)
	cladding.set_shader_parameter("band", true)
	g._add("cladding", mesh.duplicate(), cladding)
	var curtain := g._shader(SKIN)
	g._add("curtain", mesh, curtain)
	g._add("chamfer", bevel.duplicate(), cladding)
	g._add("office", bevel, curtain)


# Extruded rounded rectangle. Duplicate the seam for the curtain wall UVs and
# the roof perimeter for hard edges where the horizontal flashing meets glass.
static func _plate(radius: float, segments: int) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	var arc := PackedFloat32Array([0.])
	for k in 4:
		var turn := Basis(Vector3.UP, -PI * .5 * k)
		var center := turn * Vector3(1, 0, 1) * (.5 - radius)
		for i in segments + 1:
			var n := turn * Vector3.RIGHT.rotated(Vector3.UP, -PI * .5 * i / segments)
			normals.append(n)
			points.append(center + n * radius)
	points.append(points[0])
	normals.append(normals[0])
	for i in points.size() - 1:
		arc.append(arc[i] + points[i].distance_to(points[i+1]))
	for i in points.size() - 1:
		for j in [0, 1, 3, 0, 3, 2]:
			var idx := i + (int(j) % 2)
			var high := float(j >= 2)
			mesh.set_normal(normals[idx])
			mesh.set_uv(Vector2(arc[idx] / arc[-1], high))
			mesh.add_vertex(points[idx] + Vector3.UP * (high - .5))
		for y: float in [-1., 1.]:
			mesh.set_normal(Vector3.UP * y)
			for p: Vector3 in [Vector3.ZERO, points[i + int(y < 0)], points[i + int(y > 0)]]:
				mesh.set_uv(Vector2(p.x, p.z) + Vector2.ONE * .5)
				mesh.add_vertex(p + Vector3.UP * y * .5)
	mesh.index()
	return mesh.commit()


static func tower(g: Kit, width: float, depth: float, floors: int, variant: int) -> void:
	var site := g.frame
	var cladding := "chamfer" if variant == 2 else "cladding"
	var curtain := "office" if variant == 2 else "curtain"
	var w := width * (.82 if variant == 1 else .73)
	var d := depth * (.74 if variant == 0 else .81)
	var h := FLOOR * floors
	var trim := BRONZE if variant == 0 else TITANIUM
	var metal := GRAPHITE if variant != 0 else trim
	_garden(g, width, depth, variant)
	if variant == 1:
		# Set the shorter wing back towards the courtyard.
		g.frame = g.frame.translated_local(Vector3(.03 * width, 0, .03 * depth))

	# A recessed plant floor separates the podium from the tower.
	g.stamp(cladding, Vector3.UP * 1.54, Vector3(w * .88, 3.08, d * .88), SHADOW)
	g.stamp(cladding, Vector3.UP * 2.73, Vector3(w + 1.38, .82, d + 1.38), trim)
	g.frame = g.frame.translated_local(Vector3.UP * DECK)
	g.stamp(curtain, Vector3.UP * h * .5, Vector3(w, h, d), metal)
	# Projecting sunshades wrap the corners. Taller buildings have a second
	# lobe enclosing the lift bank and a recessed, stepped crown.
	var stride: int = [2, 4, 6][variant]
	for i in range(stride, floors, stride):
		var y := i * FLOOR
		g.stamp(cladding, Vector3.UP * (y - .22), Vector3(w + 1.04, .52, d + 1.04), metal)
		g.stamp(cladding, Vector3.UP * (y + .15), Vector3(w + 1.18, .15, d + 1.18), trim)
	if variant != 0:
		var wing := Vector3(-w * .32, .303 * h, -d * .2)
		var size := Vector3(.61 * w, .606 * h, .86 * d)
		g.stamp(curtain, wing, size, GRAPHITE)
		g.stamp(cladding, wing + Vector3.UP * .303 * h, Vector3(size.x + .7, 1., size.z + .7), trim)
	# Recessed service spine with edge blades and a fluted centre screen.
	for face in 4:
		var turn := Basis(Vector3.UP, PI / 2 * face)
		var span := w if face % 2 == 0 else d
		var offset := d if face % 2 == 0 else w
		var x := span * (.118 if face % 2 == 0 else -.12)
		if variant == 2:
			x *= 2.42
		var p := Vector3(x, h * .5, offset * .5)
		g.stamp("aluminum", turn * p, Vector3(2.38, h + .4, 1.02), SHADOW, turn)
		for side: float in [-1., 1.]:
			var rib := p + Vector3(side * 1.05, .32, .55)
			g.stamp("aluminum", turn * rib, Vector3(.33, h + 1.4, 1.09), trim, turn)
		for j in 5:
			g.stamp("trim", turn * (p + Vector3((j-2) * .3, 0, .64)), Vector3(.11, h, .34), metal, turn)
		if variant == 2:
			# Wide diagonal outriggers on the straight part of the curtain.
			for i in range(0, floors - 3, 4):
				var run := span * .43
				var angle := atan2(run, 4. * FLOOR) * (1. if i % 8 == 0 else -1.)
				var pos := Vector3(-x * .33, (i+2)*FLOOR, offset*.5+.39)
				g.stamp("aluminum", turn * pos, Vector3(.48, Vector2(run, FLOOR*4.).length(), .48),
					TITANIUM, turn * Basis(Vector3.BACK, angle))
	g.stamp(cladding, Vector3.UP * h, Vector3(w + 1.47, 1.6, d + 1.47), metal)
	g.stamp(cladding, Vector3.UP * (h + .79), Vector3(w + 1.59, .2, d + 1.59), trim)
	g.stamp(cladding, Vector3.UP * (h + 1.35), Vector3(w * .86, 1.25, d * .86), SHADOW)
	var cap := h + 1.96
	if variant == 2:
		var mast := Vector3(w * .175, h + 4.65, -d*.15)
		g.stamp(cladding, mast, Vector3(w*.46, 8.7, d*.53), GRAPHITE)
		for i in 6:
			g.stamp(cladding, mast + Vector3.UP * (.8 + i*.64), Vector3(w*.48, .21, d*.59), TITANIUM)
		cap = h + 9.
	elif floors >= 10:
		g.stamp(curtain, Vector3.UP * (h + 5.5), Vector3(w * .74, 7.2, d * .74), GRAPHITE)
		g.stamp(cladding, Vector3.UP * (h + 9.), Vector3(w * .8, 1.06, d * .8), trim)
		cap = h + 9.52
	# Smaller mechanical housings catch light in aerial views.
	for i in 3:
		var pos := Vector3((i - 1) * w * .116, cap + .43, 0.)
		if variant == 2:
			pos += Vector3(w*.175, 0, -d*.15)
		g.stamp("aluminum", pos, Vector3(w*.1, .88, d*.18), GRAPHITE)
		for j in [-1, 1]:
			g.stamp("pole", pos + Vector3(0, .46, j*d*.045), Vector3.ONE * d*.068, SHADOW)
		if floors >= 14 and variant != 1:
			var height := 4. + 4.5 * i
			g.stamp("pole", pos + Vector3(0, height / 2, .03*d), Vector3(.23, height, .23), GRAPHITE)
	g.frame = site


# Roof planting stops short of the corners so the street signage stays legible.
static func _garden(g: Kit, width: float, depth: float, variant: int) -> void:
	var site := g.frame
	for face in 2:
		g.frame = site.rotated_local(Vector3.UP, PI * .5 * face)
		var span := width if face == 0 else depth
		var setback := depth if face == 0 else width
		var p := Vector3(0, .81, setback * .5 - .96)
		g.stamp("aluminum", p, Vector3(span * .75, .56, 1.32), GRAPHITE)
		g.stamp("trim", p + Vector3.UP * .27, Vector3(span * .75 + .1, .09, 1.36), BRONZE)
		for i in 12:
			var turn := Basis(Vector3.UP, i * 2.4)
			var at := p + Vector3((i - 5.5) * span * .059, .19, .16 * turn.z.z)
			var leaf := Color("417039").lerp(Color("8caa4a"), .46 + .42*turn.x.x)
			g.stamp("flax", at, Vector3(2.2, 1.+.55*turn.z.x, 1.8), leaf, turn)
			if (variant+i) % 5 == 0:
				var size := Vector3.ONE * (.43 + .078*turn.x.x)
				g.stamp("bough", at, size, Color("66553f"), turn)
				g.stamp("canopy", at, size, leaf, turn)
	g.frame = site


# Connect neighbouring towers across the street. Running along the local X
# axis allows each span to land on the two actual, seeded building centres.
static func bridges(g: Kit, lots: Dictionary, ramp: Dictionary) -> void:
	g.begin("Skywalks")
	for key: Vector3i in lots:
		if key.z != 0:
			continue
		for next: Vector3i in [key + Vector3i(1, 0, 3), key + Vector3i(0, 1, 1)]:
			# Alternate crossings so that successive galleries don't mask the
			# lighthouse and the southern waterfront in the same sightline.
			if not lots.has(next) or (next.z == 3 and key.y % 2 == 0):
				continue
			var a: AABB = lots[key].bounds
			var b: AABB = lots[next].bounds
			var height := 12.8 + 3.4 * ((key.x + key.y + next.z + 1) % 3)
			if minf(a.end.y, b.end.y) < height + 4.:
				continue
			var from := a.get_center()
			var to := b.get_center()
			from.y = height
			to.y = height
			var flight := Vector3(ramp.x, height, ramp.z)
			var clearance := Geometry3D.get_closest_point_to_segment(flight, from, to)
			if clearance.distance_to(flight) < maxf(ramp.length * .5, ramp.width * .5) + 5.:
				continue
			var dir := from.direction_to(to)
			g.frame = Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), from.lerp(to, .5))
			var inset := minf(a.size.x, b.size.x) if next.z == 3 else minf(a.size.z, b.size.z)
			var span := from.distance_to(to) - inset * .32
			if span > 16.:
				_gallery(g, span, [lots[key].sign, lots[next].sign])
	g.finish()


static func _gallery(g: Kit, span: float, destinations: Array) -> void:
	g.stamp("aluminum", Vector3(0, -.24, 0), Vector3(span, .61, 4.5), GRAPHITE)
	g.stamp("aluminum", Vector3(0, 3.16, 0), Vector3(span, .37, 4.65), TITANIUM)
	g.stamp("aluminum", Vector3(0, 3.42, 0), Vector3(span, .18, 4.2), GRAPHITE)
	# Soffit channels and recessed service lights remain visible from the road.
	for j in 7:
		g.stamp("aluminum", Vector3(0, -.59, (j-3)*.56), Vector3(span, .19, .25), SHADOW)
	var bays := ceili(span / 2.36)
	var step := span / bays
	var frame := g.frame
	for side in 2:
		g.frame = frame.rotated_local(Vector3.UP, PI * side)
		_directory(g, destinations[side], destinations[1-side])
		g.stamp("aluminum", Vector3(0, -.25, 2.21), Vector3(span, .83, .34), TITANIUM)
		g.stamp("aluminum", Vector3(0, -.48, 2.395), Vector3(span, .135, .04), GRAPHITE)
		g.stamp("aluminum", Vector3(0, .24, 2.09), Vector3(span, .22, .39), BRONZE)
		g.stamp("aluminum", Vector3(0, 2.92, 2.14), Vector3(span, .19, .36), SHADOW)
		g.stamp("fixture", Vector3(0, 3.04, 2.34), Vector3(span, .071, .07), Color("fff5db"))
		g.stamp("fixture", Vector3(0, -.57, 1.37), Vector3(span, .06, .13), Color("fff9ed"))
		for i in bays:
			var x := (i - bays * .5 + .5) * step
			g.stamp("pane", Vector3(x, 1.57, 1.99), Vector3(step, 2.66, 1.), Color("366678"))
			g.stamp("aluminum", Vector3(x-step*.5, 1.57, 2.07), Vector3(.119, 2.7, .19), GRAPHITE)
			var tilt := atan2(step, 3.17) * (1. if i % 2 == 0 else -1.)
			g.stamp("aluminum", Vector3(x, 1.57, 2.23), Vector3(.17, Vector2(step, 3.17).length(), .24),
				TITANIUM, Basis(Vector3.BACK, tilt))
			if absf(x) > 6.5:
				g.stamp("aluminum", Vector3(x, -.10, 2.403), Vector3(.048, .58, .057), GRAPHITE)
				for j in 3:
					g.stamp("aluminum", Vector3(x, 2.81-j*.14, 2.39), Vector3(step, .049, .19), BRONZE)
			# The stiffener is deepest at the abutments, tapering towards midspan.
			var drop: float = 2.55 * pow(absf(2.*x / span), 2.8)
			g.stamp("aluminum", Vector3(x, -.72 - drop*.5, 1.92), Vector3(step+.012, .31 + drop, .52), GRAPHITE)
			var slope := -signf(x) * atan(14.28 / span * pow(absf(2.*x / span), 1.8))
			g.stamp("aluminum", Vector3(x, -.84 - drop, 2.16), Vector3(step/cos(slope)+.03, .26, .38),
				BRONZE, Basis(Vector3.BACK, slope))
			if side == 0:
				g.stamp("aluminum", Vector3(x, -.72, 0), Vector3(.13, .15, 4.04), GRAPHITE)
	g.frame = frame


# Powder-coated two-way directory mounted off the bridge truss.
static func _directory(g: Kit, left: Dictionary, right: Dictionary) -> void:
	var p := Vector3(0, 1.42, 2.56)
	g.stamp("aluminum", p, Vector3(12.52, 2.42, .38), SHADOW)
	g.box(p + Vector3.BACK * .18, Vector3(12.28, 2.19, .13), Color("0b414b"))
	g.stamp("trim", p + Vector3.BACK * .26, Vector3(.04, 1.44, .03), TITANIUM)
	for s: float in [-1., 1.]:
		g.signboard(left if s < 0 else right, p + Vector3(s*2.59, .03, .28), Vector2(4.08, 1.12))
		var arrow := p + Vector3(5.41*s, 0., .28)
		g.box(arrow, Vector3(1.04, .13, .05), TITANIUM)
		for v: float in [-1., 1.]:
			g.box(arrow + Vector3(.298*s, v*.22, 0), Vector3(.69, .144, .057),
				TITANIUM, Basis(Vector3.BACK, -s*v*PI*.25))
		g.stamp("fixture", p + Vector3(s*5.65, 1.16, .195), Vector3(1.03, .05, .025), TITANIUM)


# Double rail with an inset, lacquered panel and the harbour's rising sun.
static func blade(g: Kit, width: float, depth: float, title: Dictionary, accent: Color) -> void:
	var site := g.frame
	var corner := Vector3(width*.5, 8.76, depth*.5)
	g.frame = site.translated_local(corner).rotated_local(Vector3.UP, PI*.25)
	for s: float in [-1., 1.]:
		g.stamp("aluminum", Vector3(.72*s, -1.4, -.98), Vector3(.134, 5.21, .14), GRAPHITE)
		g.stamp("aluminum", Vector3(.72*s, -1.32, -.15), Vector3(.16, .2, 2.1), GRAPHITE)
		g.stamp("aluminum", Vector3(.72*s, .85, -.15), Vector3(.16, .2, 2.1), GRAPHITE)
		g.stamp("aluminum", Vector3(1.2*s, 0, 1.04), Vector3(.083, 8.18, .51), BRONZE)
	g.stamp("aluminum", Vector3(0, 0, .97), Vector3(2.36, 8., .37), GRAPHITE)
	g.box(Vector3(0, 0, 1.18), Vector3(2.26, 7.81, .14), accent.darkened(.17))
	g.signboard(title, Vector3(0, -.9, 1.3), Vector2(1.62, 5.07), true)
	g.stamp("pole", Vector3(0, 2.88, 1.285), Vector3(1.27, .045, 1.27),
		Color("ffc368"), Basis(Vector3.RIGHT, PI*.5))
	for j in 3:
		g.box(Vector3(0, 2.34+.15*j, 1.32), Vector3(1.56, .065, .04), accent.darkened(.17))
	g.stamp("fixture", Vector3(0, 1.94, 1.29), Vector3(1.85, .044, .06), TITANIUM)
	g.frame = site
