extends SceneTree
## Exercise real keyboard, mouse and camera selection in a running district.
const Game := preload("res://game/main.tscn")
const Lens := preload("res://game/core/garage_camera.gd")
var game
var checks := 0
var failures := 0


func _initialize() -> void:
	OS.unset_environment("OPENPOLIS_AI_URL")
	OS.unset_environment("OPENPOLIS_AI_MODEL")
	OS.unset_environment("OPENPOLIS_TTS")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _ticks(n := 3) -> void:
	for i in n:
		await physics_frame


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await _ticks()


func _click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = true
	game.hud._input(event)
	await _ticks()


func _run() -> void:
	game = Game.instantiate()
	var path := "user://garage-test-%s.cfg" % OS.get_process_id()
	game.language.settings_path = path
	root.add_child(game)
	await _ticks(14)
	var bay = game.garage.store
	var lens = game.garage.lens
	var owner = game.garage.owner
	var ui = game.hud
	var panel = ui._garage
	game.language.select("zh_TW")
	game._apply_language()
	await _key(KEY_V)
	await _key(KEY_T)
	_check(not ui.trading and not lens.current, "garage shortcuts remain local")
	_check(bay.to_local(owner.face_position()).z < -10.3, "owner behind service counter")
	await _key(KEY_E)
	game.player.position = bay.to_global(Vector3(0.,.04,-6.))
	game.player.velocity = Vector3.ZERO
	await _ticks()
	await _key(KEY_T)
	_check(ui.trading and lens.current and lens.shot == Lens.Shot.OWNER, "talk on foot")
	_check(ui.state.shop.garage.reply == game.language.line("garage.walk"), "visiting without car")
	await _key(KEY_ENTER)
	_check(ui.state.shop.garage.reply == game.language.line("garage.save") % 20, "real shortfall")
	await _key(KEY_S)
	await _key(KEY_ENTER)
	_check(ui.state.shop.garage.reply == game.language.line("garage.driving"), "driving tip")
	await _click(panel._topic(2).get_center())
	_check(ui.state.shop.garage.reply == game.language.line("garage.story"), "click owner's story")
	await _key(KEY_L)
	_check(game.language.code == "ja" and ui.state.shop.garage.reply == game.language.line("garage.story"), "topic survives language change")
	await _key(KEY_T)
	_check(lens.shot == Lens.Shot.BAY, "return from counter")
	await _key(KEY_1)
	_check(lens.shot == Lens.Shot.BAY, "car views skipped while car is outside")
	await _key(KEY_V)
	_check(lens.shot == Lens.Shot.LEFT, "cycle without car")
	await _click(panel._close().get_center())
	_check(not ui.trading and game.camera.current and game.player._body.visible, "restore walking view and avatar")
	await _key(KEY_R)
	var back: Vector3 = bay.global_basis.z
	var heading := atan2(back.x, back.z)
	game.car.reset_to(bay.to_global(Vector3(0.,0.,-4.45)),heading)
	game.camera.snap(game.car.position,heading)
	await _ticks(18)
	await _key(KEY_F)
	_check(lens.current and lens.shot == Lens.Shot.FRONT, "default parked composition")
	var eyes: Array[Vector3] = []
	for i in Lens.COUNT:
		await _key(KEY_1+i)
		_check(lens.shot == i and root.get_camera_3d() == lens, "lens %d selected" % i)
		var eye: Vector3 = lens.global_position
		_check(eye.is_finite() and bay.to_local(eye).y < 3.4, "below ceiling")
		for previous in eyes:
			_check(eye.distance_to(previous) > .4, "distinct camera")
		eyes.append(eye)
	_check(ui.state.shop.garage.reply == game.language.line("garage.welcome"), "greet driver")
	game.deliveries.accept("first_brew")
	game.deliveries.check(game.deliveries.target)
	await _click(panel._topic(0).get_center())
	_check(ui.state.shop.garage.reply == game.language.line("garage.offer.grip") % 35, "budget-aware tire quote")
	await _key(KEY_A)
	_check(game.deliveries.balance == 120, "no accidental purchase during conversation")
	await _key(KEY_V)
	_check(lens.shot == Lens.Shot.FRONT, "cycle to beginning")
	await _click(panel._tab(2).get_center())
	_check(lens.shot == Lens.Shot.WHEEL, "lens by mouse")
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(40,-20)
	move.button_mask = MOUSE_BUTTON_MASK_RIGHT
	ui._input(move)
	var before: float = lens.fov
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	ui._input(wheel)
	await _ticks(22)
	_check(lens.fov < before and eyes[2].distance_to(lens.global_position) > .1, "wheel zoom and orbit")
	await _key(KEY_F2)
	await _key(KEY_A)
	_check(not ui.visible and game.deliveries.balance == 120, "photo mode blocks invisible purchases")
	await _key(KEY_4)
	_check(lens.shot == Lens.Shot.BAY, "photo shortcuts while hidden")
	await _key(KEY_F2)
	await _click(panel._choice(1).get_center())
	await _click(panel._action(true).get_center())
	_check(game.deliveries.balance == 85 and game.car._grip_scale > 1., "install from inspection")
	await _key(KEY_T)
	await _click(panel._topic(0).get_center())
	_check(ui.state.shop.garage.reply == game.language.line("garage.offer.turbo") % 50, "recommendation changes after installing tires")
	await _click(panel._topic(1).get_center())
	_check(ui.state.shop.garage.reply == game.language.line("garage.cornering"), "advice accounts for fitted tires")
	await _key(KEY_ESCAPE)
	_check(game.camera.current and not ui.trading and not paused, "Escape restores chase rig")
	await _key(KEY_V)
	_check(lens.shot == Lens.Shot.BAY and lens.current, "enter wide view with V")
	await _key(KEY_F2)
	await _key(KEY_ESCAPE)
	_check(ui.visible and not ui.trading, "reveal driving HUD on exit")
	for angle in [heading, heading+PI]:
		for depth: float in [-.4, -3., -6.8]:
			game.car.reset_to(bay.to_global(Vector3(.4,0.,depth)),angle)
			await _ticks(7)
			await _key(KEY_F)
			for i in [0, 1]:
				await _key(KEY_1+i)
				var subject: Vector3 = game.car.position + Vector3.UP*.28
				_check(not lens.is_position_behind(subject) and subject.distance_to(lens.global_position) > 3.2,
					"body visible, view %d at %.1f" % [i,depth])
				var query := PhysicsRayQueryParameters3D.create(subject, lens.global_position, 1)
				_check(bay.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "clear sight line")
			await _key(KEY_ESCAPE)
	await _key(KEY_T)
	bay.record_hit(bay._glass, bay.to_global(Vector3(3.2, 1., 0.)), 22.)
	await _ticks(4)
	_check(bay.stage == 5 and not owner.visible and not ui.trading and game.camera.current, "shut the bay, end consultation")
	await _key(KEY_V)
	_check(not lens.current, "closed shop has no active visit")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.traffic.stop_all()
	game.sound.stop_all()
	game.queue_free()
	await _ticks()
	print("Garage: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
