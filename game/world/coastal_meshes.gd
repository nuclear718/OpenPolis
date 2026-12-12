extends RefCounted
## Small procedural mesh library. Geometry is shared by all palms and planters.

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
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 31:
		var spin := Basis(Vector3.UP, 2.39996 * i)
		var level := float(i) / 31.0
		var start := spin * Vector3(0, 0, 0.17 * level)
		var mid := spin * Vector3(0, 0.46 - 0.2 * level, 0.14 + 0.25 * level)
		var tip := spin * Vector3(0, 0.9 - 0.81 * level, 0.19 + 0.42 * level)
		var u := spin.x * 0.055
		var n := spin * Vector3(0, 0.7, -1)
		_strip(mesh, start - u * 0.2, start + u * 0.2, mid + u, mid - u, n, 0.32)
		_strip(mesh, mid - u, mid + u, tip + u * 0.04, tip - u * 0.04, n + Vector3.UP, 0.96)
	mesh.index()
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
