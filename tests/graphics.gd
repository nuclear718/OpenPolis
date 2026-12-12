extends SceneTree
## Run on the headless CI renderer or launch with --script tests/graphics.gd
## to also exercise the GPU pipeline and the performance switch.

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _keypress() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F3
	key.pressed = true
	Input.parse_input_event(key)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	for i in 4:
		await process_frame


func _run() -> void:
	var game := preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	for i in 12:
		await process_frame
	var rig = game.daylight
	var env: Environment = rig.environment
	var tracer = game.district.reflections
	var materials: Array[ShaderMaterial] = game.car.reflective_surfaces().duplicate()
	_check(materials.size() == 3, "bodywork, glass and shared alloy finish")
	_check(env.sky.sky_material.get_shader_parameter("clouds") is Texture2D, "HDR sky")
	_check(rig.sun.shadow_enabled, "directional shadows")
	_check(env.tonemap_mode == Environment.TONE_MAPPER_ACES and env.fog_enabled, "ACES and distance haze")
	_check(env.ssao_enabled == rig.can_switch, "ambient occlusion on Forward+")
	_check(env.sdfgi_enabled == rig.high_quality, "startup global illumination")
	if DisplayServer.get_name() != "headless":
		if rig.can_switch:
			_check(root.use_taa, "temporal anti-aliasing on Forward+")
		elif RenderingServer.get_current_rendering_method() == "mobile":
			_check(root.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA, "FXAA on Mobile")
	_check(game.district.pane_surfaces.size() == 2, "retail and upper glazing")
	materials.append_array(game.district.pane_surfaces)
	_check(rig.sun.basis.z.is_equal_approx(rig.SUN.normalized()), "sun aligned to sky")
	var map: Dictionary = preload("res://game/core/content.gd").load_all().district
	_check(tracer.boxes.size() == map.blocks.size()*4, "building envelopes")
	var index := 0
	for block in map.blocks:
		for corner in 4:
			var podium: float = 4.8 + 3.4 * (block.floors[corner] - 1)
			var floors: int = block.get("tower_floors", [0, 0, 0, 0])[corner]
			var height: float = tracer.boxes[index].size.y
			_check(height > podium if floors > 0 else is_equal_approx(height, podium),
				"reflection envelope follows roof at %s, corner %d" % [block.cell, corner])
			index += 1
	for road: ShaderMaterial in game.district.road_surfaces:
		for texture in ["base", "normal_gl", "arm", "grain"]:
			_check(road.get_shader_parameter(texture) is Texture2D, texture + " map")
		_check(road.get_shader_parameter("axis_count") == map.axes.size(), "street grid")
		materials.append(road)
	# Exercise culling even when the dummy renderer has no Forward+ backend.
	tracer.attach(materials, rig.SUN)
	tracer.set_enabled(true, game.focus())
	for surface in materials:
		var count: int = surface.get_shader_parameter("building_count")
		_check(count > 0 and count <= tracer.LIMIT, "local ray budget")
	tracer.follow(Vector3(9000, 0, 9000))
	_check(materials[0].get_shader_parameter("building_count") == 0, "sky fallback")
	tracer.set_enabled(rig.high_quality, game.focus())
	var initial: bool = rig.high_quality
	_check(initial == (rig.can_switch and not OS.get_cmdline_user_args().has("--graphics=performance")), "startup preset")
	game.hud.set_paused(true)
	var pos: Vector3 = game.car.position
	for i in 2:
		await _keypress()
		var active: bool = rig.can_switch and (not initial if i == 0 else initial)
		_check(rig.high_quality == active and tracer.enabled == active, "preset and ray state")
		_check(env.ssr_enabled == active and env.ssil_enabled == active, "screen-space effects")
		_check(env.volumetric_fog_enabled == active, "volumetric lighting")
		_check(env.sdfgi_enabled == active, "SDFGI follows quality")
		_check((materials[0].get_shader_parameter("building_count") > 0) == active, "no stale reflections")
		_check(game.car.position == pos and paused, "graphics do not change gameplay")
	game.hud.set_paused(false)
	var camera = game.camera
	var at: Vector3 = game.car.position
	camera.orbit(Vector2(80,-55))
	camera.zoom(5)
	for frame in 120:
		camera.follow(at, 0, 0, true, false, 1.0/60)
	_check(camera.fov < 32 and absf(camera.yaw) > .35, "parked detail shot holds")
	for frame in 90:
		camera.follow(at, 0, 35, true, false, 1.0/60)
	_check(camera.fov > 56 and absf(camera.yaw) < .01, "chase view resumes at speed")
	game.queue_free()
	for i in 5:
		await process_frame
	print("Graphics tests: %d checks, %d failures (%s)" % [checks, failures, RenderingServer.get_current_rendering_method()])
	quit(1 if failures else 0)
