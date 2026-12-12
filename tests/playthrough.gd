extends SceneTree
## Test the actual scene, including its Jolt world and real command sampler.

var failures := 0
var checks := 0

func _initialize() -> void:
	OS.unset_environment("OPENPOLIS_AI_URL")
	OS.unset_environment("OPENPOLIS_AI_MODEL")
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _press(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await _ticks(3)

func _run() -> void:
	var game := preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	await _ticks(12)
	var car = game.car
	var player = game.player
	var yun = game.people.yun
	var spawn: Vector3 = car.position
	_check(game.driving and not player.visible, "starts in the car")
	var horns := []
	game.traffic.honk.connect(func(distance: float): horns.append(distance))
	await _press(KEY_B)
	_check(horns == [0.], "B sounds the player's horn")
	var driver: Node3D = player._body
	var rider: Node3D = yun._body
	_check(driver.get_parent() == car.driver_seat() and driver.is_visible_in_tree(),
		"driver's own rig is visible behind the wheel")
	_check(game.closest() == yun, "first contact within reach")
	await _press(KEY_F)
	_check(game.hud.chat.visible, "keyboard opens chat")
	_check(game.conversation.current and not game.conversation.is_position_behind(yun.eye_line()),
		"chat frames the speaker")
	game.hud.chat.text_submitted.emit("請報警")
	_check(game.alert > 0 and yun.mode == "report", "report changes world alert")
	await _press(KEY_G)
	_check(game.camera.current, "closing chat restores the chase camera")
	await _ticks(110)
	_check(game.companion == yun and not yun.visible, "companion walks to passenger seat")
	_check(rider.get_parent() == car.passenger_seat() and rider.is_visible_in_tree(),
		"Yun keeps her actual appearance on board")
	await _press(KEY_R)
	_check(rider.get_parent() == car.passenger_seat() and car.passenger_seat().get_child_count() == 1,
		"reset with passenger keeps a single rig")
	await _press(KEY_G)
	_check(game.companion == null and yun.visible, "passenger can leave")
	_check(rider.get_parent() == yun and rider.is_visible_in_tree(),
		"passenger rig returns to the original pedestrian")
	await _press(KEY_E)
	_check(not game.driving and player.visible, "E exits at ground level")
	_check(driver.get_parent() == player and driver.is_visible_in_tree(),
		"driver rig returns to the player")
	var before: Vector3 = player.position
	Input.action_press("forward")
	Input.action_press("run")
	await _ticks(20)
	Input.action_release("forward")
	Input.action_release("run")
	_check(before.z-player.position.z > 1.5, "running moves the character")
	await _press(KEY_E)
	_check(game.driving, "can re-enter at short range")
	_check(driver.get_parent() == car.driver_seat(), "re-entering reuses the same rig")
	await _press(KEY_E)
	player.position.y = -12.0
	await _ticks(5)
	_check(game.driving and car.position.distance_to(spawn) < .5, "recover from fall")
	await _press(KEY_Q)
	_check(game.deliveries.active.get("id") == "first_brew", "keyboard accepts local mission")
	_check(not game.deliveries.accept("airmail"), "no overwriting a running job")
	game.alert = 0
	Input.action_press("forward")
	var apex := 0.0
	var elapsed := 0
	for i in 680:
		await physics_frame
		elapsed += 1
		apex = maxf(apex, car.position.y)
		if game.deliveries.balance > 0:
			break
	Input.action_release("forward")
	_check(game.alert == 0, "clean landing does not trigger a report")
	_check(not game.deliveries.accept("first_brew"), "no duplicate payout at destination")
	_check(apex > 4.0, "clears ramp in real district")
	_check(game.deliveries.balance == 120 and game.deliveries.active.is_empty(), "pay at lighthouse")
	_check(car.position.z < -220, "actual arrival, no teleport")
	print("North run: %.2f s, jump apex %.2f m, balance %d" % [elapsed/60.0,apex,game.deliveries.balance])
	await _press(KEY_E)
	_check(game.driving, "cannot exit at speed")
	await _press(KEY_R)
	_check(car.position.distance_to(spawn)<.5 and car.speed_kph()<1, "R returns to start")
	_check(game.deliveries.balance == 120, "reset keeps reward")
	yun.cooldown = 0
	game.alert = 0
	car.impact.emit(12)
	await _ticks(2)
	_check(game.alert > 10, "witness reports impact")
	yun.cooldown = 0
	yun.position = car.position + Vector3.RIGHT * 4.0
	car.linear_velocity = Vector3.FORWARD * 15
	await _ticks(3)
	_check(yun.mode == "flee", "fast approach startles bystander")
	var obstruction = game.traffic.vehicles[0]
	obstruction.freeze = true
	obstruction.position = game._spawn
	await _ticks(3)
	await _press(KEY_R)
	_check(car.position.distance_to(spawn) > 5. and car.speed_kph() < 1., "reset avoids a blocked spawn")
	game.queue_free()
	await process_frame
	await process_frame
	print("Playthrough: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
