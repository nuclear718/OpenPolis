extends SceneTree
## Probe real Jolt surfaces after construction, independently of rendering.

const District := preload("res://game/world/district.gd")
const Content := preload("res://game/core/content.gd")
const Language := preload("res://game/core/language.gd")

var _space: PhysicsDirectSpaceState3D
var _cases := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var content := Content.load_all()
	if content.is_empty():
		quit(1)
		return
	var district := District.new()
	root.add_child(district)
	var config: Dictionary = content.district
	district.build(config, content.shops)
	_check_signs(district, config)
	await physics_frame
	await physics_frame
	_space = district.get_world_3d().direct_space_state
	var spawn: Array = content.session.spawn
	_surface(Vector3(spawn[0], 0, spawn[2]), "vehicle spawn")
	for npc in content.npcs:
		var p: Array = npc.position
		_surface(Vector3(p[0], District.PAVEMENT, p[2]), npc.id + " sidewalk")
	for job in content.quests:
		var p: Array = job.target
		_surface(Vector3(p[0], 0, p[2]), job.id + " delivery")
	var axes: Array = config.axes
	for x: float in axes:
		for z: float in axes:
			_surface(Vector3(x, 0, z), "intersection")
	for block in config.blocks:
		var x := int(block.cell[0])
		var z := int(block.cell[1])
		var inset: float = config.road_width / 2 + 1.5
		var a := Vector3(axes[x] + inset, 1, axes[z] + inset)
		var b := Vector3(axes[x + 1] - inset, 1, axes[z + 1] - inset)
		for corner in [Vector3(a.x, 1, b.z), Vector3(b.x, 1, a.z)]:
			_check(_cast(a, corner).is_empty() and _cast(corner, b).is_empty(),
					"walkways beside " + block.sign.en)
	var ramp: Dictionary = config.ramp
	var normal := Vector3(0, ramp.length, ramp.height).normalized()
	for t in [0.1, 0.5, 0.9]:
		var p := Vector3(ramp.x, ramp.height * t, ramp.z + (0.5 - t) * ramp.length)
		_surface(p, "jump ramp", normal)
	var outer: float = axes.back() + config.road_width / 2
	for direction in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var start: Vector3 = Vector3.UP + outer * direction
		var hit := _cast(start, start + 3 * direction)
		_check(not hit.is_empty() and hit.normal.dot(direction) < -0.99, "harbour barrier")
	district.queue_free()
	await process_frame
	print("District tests: %d cases, %d failures" % [_cases, _failures])
	quit(1 if _failures else 0)


func _check_signs(district: District, config: Dictionary) -> void:
	var original := district.find_children("*", "Label3D", true, false)
	for code in ["en", "zh_TW", "ja", "en"]:
		var font := Language.font_for(code)
		district.set_language(code, font)
		var boards := district.find_children("*", "Label3D", true, false)
		_check(boards == original, "sign nodes are reused in " + code)
		var expected: Array[String] = []
		var tenants := {}
		for store in district.shops:
			var shop := store.profile
			tenants[Vector3i(shop.cell[0], shop.cell[1], shop.corner)] = shop.name[code]
			expected.append(shop.name[code])
		for block in config.blocks:
			var site := Vector3i(block.cell[0], block.cell[1], block.corner)
			if block.style != "hotel":
				expected.append(block.sign[code])
			for face in 2:
				if face != 0 or not tenants.has(site):
					expected.append(block.sign[code])
				if block.style == "hotel" and block.floors[int(block.corner)] >= 5:
					expected.append(config.hotel_sign[code])
		# Both directions along each street see the two connected destinations.
		var signs := {}
		for block in config.blocks:
			signs[Vector2i(block.cell[0], block.cell[1])] = block.sign[code]
		for link in [[1,0,1,1], [2,0,2,1], [0,1,0,2], [1,1,2,1], [2,1,3,1]]:
			for side in 2:
				expected.append(signs[Vector2i(link[0], link[1])])
				expected.append(signs[Vector2i(link[2], link[3])])
		var actual: Array[String] = []
		var readable := true
		for board: Label3D in boards:
			var caption := board.text.replace("\n", "")
			actual.append(caption)
			for glyph in caption:
				if board.font != font or not font.has_char(glyph.unicode_at(0)):
					readable = false
					printerr("Missing glyph or unexpected font on ", caption)
		expected.sort()
		actual.sort()
		_check(actual == expected, "all shop and vertical signs in " + code)
		_check(readable, "sign glyphs in " + code)


func _cast(a: Vector3, b: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _surface(point: Vector3, label: String, normal := Vector3.UP) -> void:
	var hit := _cast(point + 2 * Vector3.UP, point + Vector3.DOWN)
	_check(not hit.is_empty() and hit.position.distance_to(point) < 0.01 and hit.normal.dot(normal) > 0.999,
			label + " at " + str(point))


func _check(ok: bool, label: String) -> void:
	_cases += 1
	if not ok:
		_failures += 1
		push_error(label)
