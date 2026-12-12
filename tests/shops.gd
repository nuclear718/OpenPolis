extends SceneTree
## Walk the real doorways, trade through HUD input, then drive through the panes.

const Store := preload("res://game/world/store.gd")
const Game := preload("res://game/main.tscn")

var game
var checks := 0
var failures := 0


func _initialize() -> void:
	OS.unset_environment("OPENPOLIS_AI_URL")
	OS.unset_environment("OPENPOLIS_AI_MODEL")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await _ticks(3)


func _heading(store: Store) -> float:
	var back := store.global_basis.z
	return atan2(back.x, back.z)


func _enter(store: Store) -> void:
	game.player.position = store.to_global(Vector3(0., .04, 3.7))
	game.player.velocity = Vector3.ZERO
	game.camera.snap(game.player.position, _heading(store))
	await _ticks(3)
	_check(not store.contains(game.focus()), store.name + " starts outside")
	Input.action_press("forward")
	await _ticks(125)
	Input.action_release("forward")
	await _ticks(24)
	_check(store.to_local(game.focus()).z < -3., store.name + " can walk through the door")
	_check(game.hud.state.shop.get("inside", false), store.name + " inside HUD")
	await _key(KEY_F)


func _window_blocked(store: Store) -> bool:
	var a := store.to_global(Vector3(3.25, 1.2, 1.))
	var b := store.to_global(Vector3(3.25, 1.2, -1.))
	var query := PhysicsRayQueryParameters3D.create(a, b, 1)
	return not store.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _strike(store: Store, speed: float, expected: int, z := 2.7, x := 0.) -> void:
	var car = game.car
	car.reset_to(store.to_global(Vector3(x, 0, z)), _heading(store))
	await _ticks(8)
	car.linear_velocity = -store.global_basis.z * speed
	await _ticks(110)
	_check(store.stage == expected, "%s %.1f m/s: expected %d, got %d" % [store.name, speed, expected, store.stage])
	_check(_window_blocked(store) == (expected < 2), "glass collision at stage %d" % expected)
	var room_z := store.to_local(car.position).z
	if expected < 2:
		_check(room_z > 2., "intact glass stops the chassis")
	else:
		_check(room_z < -.2 and room_z > -7.8, "car enters and cannot pass through counter %d at %.2f" % [expected, room_z])
	_check(store.interior.get_node("Glazing").visible == (expected < 2), "glass visibility matches collision")
	_check(store.interior.get_node("CrackedGlass").visible == (expected == 1), "first cracks")
	_check(store.interior.get_node("TornCanopy").visible == (expected >= 3), "canopy collapse")
	_check(store.interior.get_node("ScatteredStock").visible == (expected >= 4), "shelves topple")
	_check(store.interior.get_node("Closed").visible == (expected == 5), "wrecked interior")
	_check(game.hud.state.shop.get("stage", -1) == expected, "HUD reports correct severity")


func _service(garage: Store) -> void:
	var car = game.car
	car.reset_to(garage.to_global(Vector3(0, 0, 3.7)), _heading(garage))
	await _ticks(10)
	car.linear_velocity = -garage.global_basis.z * 5.
	await _ticks(66)
	await _key(KEY_F)
	_check(garage.contains(car.position) and not game.hud.trading, "no tuning in motion")
	Input.action_press("brake")
	await _ticks(70)
	Input.action_release("brake")
	_check(garage.stage == 0 and garage.contains(car.position), "drive into bay without breaking glass")
	await _key(KEY_F)
	_check(game.hud.trading and game.driving, "stopped driver can tune from seat")
	await _key(KEY_A)
	_check(car._engine_scale == 1. and game.deliveries.balance == 20, "no free turbo")
	game.deliveries.accept("first_brew")
	game.deliveries.check(game.deliveries.target)
	await _key(KEY_A)
	await _key(KEY_A)
	_check(car._engine_scale == 1.25 and game.deliveries.balance == 90, "turbo fitted and billed only once")
	await _key(KEY_D)
	_check(car._engine_scale == 1. and game.deliveries.balance == 125, "trade-in restores acceleration")
	await _key(KEY_A)
	await _key(KEY_S)
	await _key(KEY_A)
	await _key(KEY_S)
	await _key(KEY_A)
	_check(car._grip_scale == 1.2 and game.deliveries.balance == 20, "tires and paint fitted")
	await _key(KEY_F)
	await _key(KEY_R)
	_check(car._grip_scale == 1.2 and car._engine_scale == 1.25, "recovery preserves tuning")
	game.hud.trade_requested.emit("grip", false)
	_check(car._grip_scale == 1.2 and game.deliveries.balance == 20, "no remote removal")


func _run() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await _ticks(12)
	var shops := {}
	for store in game.district.shops:
		shops[store.profile.id] = store
		_check(_window_blocked(store), store.name + " glass starts solid")
	_check(shops.size() == 10 and game.hud.state.shops.size() == 10, "ten shop markers")
	game.hud.trade_requested.emit("mug", false)
	_check(game.deliveries.balance == 0, "remote sale denied")
	await _key(KEY_E)
	for store in [shops.cafe, shops.workshop, shops.market, shops.garage, shops.bar,
			shops.florist, shops.records, shops.surf, shops.bakery, shops.photo]:
		await _enter(store)
		_check(game.hud.trading and game.hud.state.shop.items.size() == 3, store.name + " listings")
		if store == shops.cafe:
			var before: Vector3 = game.focus()
			await _key(KEY_D)
			_check(game.deliveries.balance == 14, "sell mug in cafe")
			await _key(KEY_S)
			await _key(KEY_A)
			_check(game.deliveries.balance == 2, "buy cold brew")
			await _key(KEY_R)
			_check(game.hud.trading and game.focus().distance_to(before) < .08, "modal blocks driving and walking")
			await _key(KEY_ESCAPE)
			_check(not paused and not game.hud.trading, "escape returns directly to the room")
			await _key(KEY_F)
		elif store == shops.workshop:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			click.position = game.hud._price_rect(game.hud._trade_row(2), false).get_center()
			game.hud._input(click)
			_check(game.deliveries.balance == 20, "sell cold brew for workshop price by mouse")
		elif store == shops.bar:
			await _key(KEY_J)
			_check(game._track == 1 and game.hud.trading, "play a record while shopping")
			await _key(KEY_J)
			await _key(KEY_J)
		await _key(KEY_F)
		_check(not game.hud.trading, "F closes trade")
		if store == shops.bar:
			for track in [1, 2, 0, 1]:
				await _key(KEY_J)
				_check(game.hud.state.shop.track == track and store.interior.get_node("NowPlaying").visible == (track != 0),
					"jukebox track %d and lights" % track)
		Input.action_press("back")
		await _ticks(135)
		Input.action_release("back")
		_check(not store.contains(game.focus()), store.name + " walks back outside")
		_check(game._track == 0, "music stops on exit")
	await _key(KEY_R)
	_check(game.deliveries.balance == 20, "recovery preserves wallet")
	await _key(KEY_J)
	_check(game._track == 0, "no jukebox outside the bar")
	await _service(shops.garage)
	await _strike(shops.garage, 7., 2, 2.7, 3.35)
	await _strike(shops.bar, 23., 5)
	await _key(KEY_R)
	await _key(KEY_E)
	await _enter(shops.bar)
	await _key(KEY_J)
	_check(not game.hud.trading and game._track == 0, "wrecked bar closes and disables jukebox")
	await _key(KEY_R)
	await _strike(shops.cafe, 3., 1)
	await _strike(shops.cafe, 4.5, 2)
	_check(shops.workshop.stage == 0 and shops.market.stage == 0, "damage isolated to one shop")
	await _strike(shops.market, 11., 3)
	await _strike(shops.workshop, 16., 4)
	await _strike(shops.workshop, 3., 5, -6.5)
	await _key(KEY_R)
	_check(shops.workshop.stage == 5, "reset cannot repair shop")
	await _key(KEY_E)
	await _enter(shops.workshop)
	_check(not game.hud.trading and not game.hud.state.shop.open, "closed workshop is walkable but refuses trade")
	await _enter(shops.market)
	_check(game.hud.trading and game.hud.state.shop.open, "other shop still trades after glass damage")
	game.queue_free()
	await _ticks(2)
	print("Shop integration: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
