extends RefCounted
## Small procedural mesh library shared by the street trees and waterfront.

static func _strip(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, distance: float) -> void:
	mesh.set_normal(normal.normalized())
	for v in [a, b, c, a, c, d]:
		mesh.set_uv(Vector2(1.0 if v == b or v == c else 0.0, distance))
		mesh.add_vertex(v)


static func _stem(t: float) -> Vector3:
	return Vector3(0.036 * sin(PI * t), 0.44 * t - 0.65 * t * t, t)


static func frond() -> ArrayMesh:
	# Local +Z axis runs from crown to tip. Individual leaflets are V-folded.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := _stem(i / 9.0)
		var b := _stem((i + 1) / 9.0)
		var u := Vector3.RIGHT * 0.01
		_strip(mesh, a - u, a + u, b + u, b - u, Vector3.UP, a.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = 51923
	for side: float in [-1.0, 1.0]:
		for i in 17:
			var t := (i + 0.5 + rng.randf_range(-0.25, 0.25)) / 18.0
			var foot := _stem(t)
			var spread := 0.047 + 0.122 * pow(sin(PI * t), 0.62)
			var tip := foot + Vector3(side * spread, -spread * rng.randf_range(0.3, 0.94), 0.047 + 0.07 * t)
			var along := Vector3(0, (0.44 - 1.3 * t) * 0.035, 0.035)
			var fold := foot.lerp(tip, 0.5) + Vector3.UP * 0.022
			var n := Vector3(side * 0.3, 1.0, 1.3 * t - 0.44)
			_strip(mesh, foot - along, foot + along, fold + along * 0.75, fold - along * 0.75, n, t)
			_strip(mesh, fold - along * 0.75, fold + along * 0.75, tip + along * 0.06, tip - along * 0.06, n + Vector3.RIGHT * side * 0.55, t)
	mesh.index()
	return mesh.commit()


static func flax() -> ArrayMesh:
	# Tapered blades share their midpoint so they stay joined in the wind.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7763
	for i in 39:
		var spin := Basis(Vector3.UP, 2.39996 * i + rng.randf_range(-.24, .24))
		var level := i / 39.
		var start := spin.z * (.04 + .07 * level)
		var tip := spin * Vector3(rng.randf_range(-.15, .15), .91 - .74 * level, .13 + .46 * level)
		tip *= rng.randf_range(.74, 1.07)
		var mid := start.lerp(tip, .49) + Vector3.UP * (.075 + .083 * level)
		var width := spin.x * rng.randf_range(.019, .044)
		for side: float in [-1., 1.]:
			mesh.set_normal((Vector3.UP * .2 - spin.z).normalized())
			mesh.set_uv(Vector2(side * .5 + .5, 0))
			mesh.add_vertex(start + width * side * .23)
			mesh.set_normal((Vector3.UP * .68 - spin.z + spin.x * side * .43).normalized())
			mesh.set_uv(Vector2(side * .5 + .5, .49))
			mesh.add_vertex(mid + width * side)
		mesh.set_normal((Vector3.UP - spin.z * .38).normalized())
		mesh.set_uv(Vector2(.5, 1.))
		mesh.add_vertex(tip)
		for offset in [0, 2, 3, 0, 3, 1, 1, 3, 4]:
			mesh.add_index(i * 5 + offset)
	return mesh.commit()


static func trunk() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii := [0.83, 0.56, 0.51, 0.42, 0.40, 0.52, 0.35]
	var levels := [0.0, 0.05, 0.31, 0.63, 0.88, 0.96, 1.0]
	for i in 12:
		for j in levels.size() - 1:
			for offset: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var t := (i + offset.x) / 12.0
				var h: float = levels[j + offset.y]
				var axis := Vector3(cos(t * TAU), 0, sin(t * TAU))
				var point := axis * float(radii[j + offset.y]) + Vector3.UP * h + Vector3.RIGHT * 1.8 * h * h
				mesh.set_normal(axis)
				mesh.set_uv(Vector2(t, h))
				mesh.add_vertex(point)
	mesh.index()
	return mesh.commit()


static func frond_lod() -> ArrayMesh:
	# From the next block the gaps between individual leaflets are subpixel.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := _stem(i / 6.0)
		var b := _stem((i + 1) / 6.0)
		var u := Vector3.RIGHT * (0.027 + 0.094 * sin(PI * a.z))
		var v := Vector3.RIGHT * (0.027 + 0.094 * sin(PI * b.z))
		_strip(mesh, a - u, a + u, b + v, b - v, Vector3(0, 1, 1.3 * a.z - 0.44), a.z)
	mesh.index()
	return mesh.commit()


# A vase-shaped zelkova. Both LODs use the same fork positions as the wood.
static func _branch(index: int) -> PackedVector3Array:
	var ring := Basis(Vector3.UP, index * 2.39996)
	var tier := index / 8.0
	var root := Vector3(.03, 3.85 + tier * .56, .08)
	var joint := root + ring * Vector3(.16, .68 + tier * .45, .59 - tier * .42)
	var fork := joint + ring * Vector3(-.32, .58 + tier * .73, .77 - tier * .64)
	return PackedVector3Array([
		root, joint, fork,
		joint + ring * Vector3(.62, .77 + tier, .93 - .69 * tier),
		fork + ring * Vector3(-.57, .44 + .56 * tier, .38),
		fork + ring * Vector3(.25, .29 + .43 * tier, .81 - .54 * tier)
	])


static func _limb(mesh: SurfaceTool, a: Vector3, b: Vector3, base: float, tip: float, sides: int) -> void:
	var axis := (b - a).normalized()
	# Interleave adjacent tapered sections at the joints so angled bends never
	# reveal the open ends of the cylinders from underneath the crown.
	if a.y > 0.:
		a -= axis * base * .47
	b += axis * tip * .47
	var u := axis.cross(Vector3.BACK).normalized()
	var v := axis.cross(u)
	for i in sides:
		for point in [0, 1, 2, 2, 1, 3]:
			var t := float(i + (point >> 1)) / sides
			var n := u * cos(TAU * t) + v * sin(TAU * t)
			# U > 1 distinguishes zelkova bark from palm rings in the shared material.
			mesh.set_normal(n)
			if point % 2 == 0:
				mesh.set_uv(Vector2(2. + t, a.y))
				mesh.add_vertex(a + n * base)
			else:
				mesh.set_uv(Vector2(2. + t, b.y))
				mesh.add_vertex(b + n * tip)


static func bough() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heel := Vector3(.02, .36, -.02)
	var bend := Vector3(-.04, 1.65, .04)
	_limb(mesh, Vector3.ZERO, heel, .31, .195, 10)
	_limb(mesh, heel, bend, .20, .156, 10)
	_limb(mesh, bend, Vector3(.03, 4.52, .08), .16, .107, 10)
	for i in 9:
		var p := _branch(i)
		_limb(mesh, p[0], p[1], .096, .071, 6)
		_limb(mesh, p[1], p[2], .075, .049, 6)
		for j in range(3, 6):
			_limb(mesh, p[1 if j == 3 else 2], p[j], .047, .011, 4)
	mesh.index()
	return mesh.commit()


static func canopy(distant := false) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61142
	var first := 0
	for i in 9:
		var p := _branch(i)
		for j in range(3, 6):
			var outward := (p[j] - Vector3.UP * 6.).normalized()
			for k in (3 if distant else 8):
				var spin := Basis(Vector3.UP, 2.39996 * k + i * .79 + j * 2.)
				var scale := rng.randf_range(.85, 1.31) * (1.5 if distant else 1.)
				var direction := (spin.z + outward * .37 + Vector3.UP * rng.randf_range(-.6, 1.25)).normalized()
				var reach := direction * scale
				var width := spin.x.rotated(direction, rng.randf_range(-1.35, 1.35)) * scale * .56
				var tint := rng.randf()
				# Fold each spray along its central vein. Distant sprays are one quad.
				var fold := Vector3.ZERO if distant else direction.cross(width) * .38
				var cuts := 1 if distant else 2
				for cut in cuts + 1:
					var u := float(cut) / cuts
					var edge := width * (2. * u - 1.)
					for v: float in [0., 1.]:
						var pos: Vector3 = p[j] + edge + reach * v + fold * absf(2. * u - 1.)
						mesh.set_normal((outward + direction * v + Vector3.UP * .55 + edge).normalized())
						mesh.set_uv(Vector2(u, v))
						mesh.set_uv2(Vector2(smoothstep(4.6, 7.8, pos.y), tint))
						mesh.add_vertex(pos)
					if cut > 0:
						for offset in [0, 2, 3, 0, 3, 1]:
							mesh.add_index(first - 2 + offset)
					first += 2
	return mesh.commit()


# Bake a single spray of paired serrated leaves to a shared RGBA cutout.
# Channels store pigment, fold, woody tissue and coverage respectively.
static func spray() -> ImageTexture:
	var mask := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3059
	var root := Vector2(128, 0)
	_stroke(mask, root, Vector2(130, 222), 2.5)
	for i in 13:
		var side := -1. if i % 2 else 1.
		var base := root + Vector2(1, 13 + i * 14)
		var end := base + Vector2(side * rng.randf_range(56., 93.) * (1. - .05 * i), rng.randf_range(43., 65.))
		_stroke(mask, base, end, 1.45)
		for k in 8:
			var at := base.lerp(end, .16 + .12 * k)
			var angle := rng.randf_range(.62, 1.35) * (-1. if k % 2 else 1.)
			var dir := (end - base).normalized().rotated(angle)
			_stroke(mask, at, at + dir * rng.randf_range(16., 31.), rng.randf_range(4., 7.), rng.randf_range(.27, .92))
	mask.generate_mipmaps()
	return ImageTexture.create_from_image(mask)


static func _stroke(mask: Image, a: Vector2, b: Vector2, radius: float, pigment := 0.) -> void:
	var axis := (b - a).normalized()
	var across := axis.orthogonal()
	var length := a.distance_to(b)
	for i in ceili(length):
		var t := i / length
		var width := radius * (1. - .78 * t)
		if pigment > 0.:
			width = radius * pow(sin(t * PI), .78) * (.95 + .05 * sin(47. * t))
		for j in range(-ceili(width), ceili(width) + 1):
			var p := Vector2i(a + axis * i + across * j)
			if p.x < 2 or p.x > 253 or p.y < 0 or p.y > 253:
				continue
			var shade := pigment + .073 * signf(j) + (.17 if j == 0 else 0.)
			mask.set_pixelv(p, Color(shade, .5 + .38 * signf(j), 1. if pigment == 0. else 0., 1.))


# Taper the mast into a swept, flattened light housing in local +Z.
static func luminaire() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Height, reach, horizontal and vertical radii of each elliptical section.
	var sections := PackedVector4Array([
		Vector4(5.52, 0., .116, .106), Vector4(6.02, 0., .125, .122),
		Vector4(6.35, .061, .122, .134), Vector4(6.61, .213, .109, .142),
		Vector4(6.81, .47, .088, .121), Vector4(6.95, .81, .072, .104),
		Vector4(7.02, 1.24, .066, .079), Vector4(7.05, 1.78, .078, .062),
		Vector4(7.06, 2.26, .154, .074), Vector4(7.06, 2.59, .22, .093),
		Vector4(7.06, 3.48, .239, .085), Vector4(7.06, 3.87, .187, .062),
		Vector4(7.06, 4.04, .084, .043), Vector4(7.06, 4.07, .001, .001)
	])
	const SIDES := 10
	for row in sections.size():
		var section := sections[row]
		var span := sections[mini(row + 1, sections.size() - 1)] - sections[maxi(row - 1, 0)]
		var normal := Vector3(0, span.y, -span.x).normalized()
		for i in SIDES:
			var ring := Vector2.from_angle(i * TAU / SIDES)
			mesh.set_normal((Vector3.RIGHT * ring.x / section.z + normal * ring.y / section.w).normalized())
			mesh.add_vertex(Vector3(0., section.x, section.y) + Vector3.RIGHT * ring.x * section.z + normal * ring.y * section.w)
			if row == 0:
				continue
			var a := row * SIDES + i
			var b := row * SIDES + (i + 1) % SIDES
			for vertex in [a - SIDES, a, b, b, b - SIDES, a - SIDES]:
				mesh.add_index(vertex)
	return mesh.commit()


static func ridgeline(limit: float) -> ArrayMesh:
	# Two continuous coastal ridges, each sampled along concentric contours.
	var noise := FastNoiseLite.new()
	noise.seed = 391
	noise.frequency = 0.006
	noise.fractal_octaves = 5
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SECTIONS := 364
	const ROWS := 13
	for layer in 2:
		for row in ROWS:
			var t := float(row) / (ROWS - 1)
			for i in SECTIONS:
				var ray := Vector2.from_angle(i * TAU / SECTIONS)
				var p := ray * (limit + 312 + 281 * layer + 225 * t)
				var shape := noise.get_noise_2dv(p)
				var rim := noise.get_noise_2dv(ray * 147 + Vector2(49 * layer, 0))
				var y := sin(PI * t) * (65 + 71 * layer + 74 * shape + 94 * rim) - 4
				var green := Color("225446").lerp(Color("678478"), 0.39 + shape)
				var rock := Color("627681").lerp(Color("958777"), 0.52 + rim)
				var tint := green.lerp(rock, smoothstep(32.0, 78.0, y + shape * 38))
				mesh.set_color(tint.lerp(Color("55788f"), layer * 0.46))
				mesh.add_vertex(Vector3(p.x, y, p.y))
				if row == 0:
					continue
				var k := (layer * ROWS + row) * SECTIONS
				var a := k + i
				var b := k + (i + 1) % SECTIONS
				for idx in [a - SECTIONS, a, b, b, b - SECTIONS, a - SECTIONS]:
					mesh.add_index(idx)
	mesh.generate_normals()
	return mesh.commit()


static func basalt() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9881
	const SEGMENTS := 9
	for ring in 5:
		for i in SEGMENTS:
			var direction := Vector2.from_angle((i + ring * 0.25) * TAU / SEGMENTS)
			var r := rng.randf_range(0.39, 0.58) * (1.0 - smoothstep(1.0, 3.6, ring))
			var height := [0.0, 0.32, 0.82, 0.91, 0.92][ring] as float
			height -= 0.45
			if ring < 4:
				height += rng.randf_range(-0.09, 0.09)
			mesh.add_vertex(Vector3(r * direction.x, height, r * direction.y))
			if ring == 0:
				continue
			var a := ring * SEGMENTS + i
			var b := ring * SEGMENTS + (i + 1) % SEGMENTS
			for idx in [a - SEGMENTS, b, a, b, a - SEGMENTS, b - SEGMENTS]:
				mesh.add_index(idx)
	mesh.generate_normals()
	return mesh.commit()


static func sail() -> ArrayMesh:
	# A triangular sail with a bowed belly and a taut luff along local X = 0.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var t := i / 8.0
		var u := (i + 1) / 8.0
		var a := Vector3(t, 0, 0.084 * sin(PI * t))
		var b := Vector3(u, 0, 0.084 * sin(PI * u))
		var normal := Vector3(0.264 * cos(PI * t), 0, -1.0)
		_strip(mesh, a, b, Vector3(u, 1.0 - u, 0), Vector3(t, 1.0 - t, 0), normal, t)
	return mesh.commit()


static func hull() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var a := i / 8.0
			var b := (i + 1) / 8.0
			var p := Vector3(a - 0.5, 0.41 + 0.18 * a * a, 0.51 * side * sin((a * 0.78 + 0.22) * PI))
			var q := Vector3(b - 0.5, 0.41 + 0.18 * b * b, 0.51 * side * sin((b * 0.78 + 0.22) * PI))
			var normal := Vector3(-0.5 * cos((a * 0.78 + 0.22) * PI), -0.22, side)
			var scale := Vector3(0.85, -0.92, 0.63)
			_strip(mesh, p, q, q * scale, p * scale, normal, a)
			_strip(mesh, p, q, Vector3(q.x, q.y, 0), Vector3(p.x, p.y, 0), Vector3.UP, a)
	return mesh.commit()
