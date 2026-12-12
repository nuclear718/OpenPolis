extends Node3D
## Composition root and single writer for simulation state.

const Content := preload("res://game/core/content.gd")
const Language := preload("res://game/core/language.gd")
const Commands := preload("res://game/core/commands.gd")
const Person := preload("res://game/actors/pedestrian.gd")
const Dashboard := preload("res://game/ui/hud.gd")
const Store := preload("res://game/world/store.gd")
const STOPPED := 3.0

var car := preload("res://game/vehicle/car.gd").new()
var daylight := preload("res://game/world/daylight.gd").new()
var traffic := preload("res://game/traffic/traffic.gd").new()
var crowd := preload("res://game/world/crowd.gd").new()
var district := preload("res://game/world/district.gd").new()
var camera := preload("res://game/core/chase_camera.gd").new()
var conversation := preload("res://game/core/conversation_camera.gd").new()
var garage := preload("res://game/core/garage.gd").new()
var director := preload("res://game/ai/director.gd").new()
var deliveries := preload("res://game/core/deliveries.gd").new()
var trade := preload("res://game/core/trade.gd").new()
var sound := preload("res://game/core/sound.gd").new()
var language := Language.new()
var hud := Dashboard.new()
var player := Person.new()
var people := {}
var driving := true
var companion: Person
var alert := 0.0
var settings: Dictionary
var _model: Dictionary
var _spawn: Vector3
var _heading: float
var _pending: Array[String] = []
var _crash := 0.0
var _trade_result := ""
var _trade_item := ""
var _trade_store: Store
var _bar: Store
var _track := 0
var _show_shop_tip := true

func _ready() -> void:
	var data := Content.load_all()
	if data.is_empty() or not language.setup():
		get_tree().quit(1)
		return
	language.strings["guide.horn"] = data.traffic.horn
	settings = data.session
	_model = data.vehicle
	_spawn = _vector(settings.spawn)
	_heading = deg_to_rad(settings.heading_degrees)
	Commands.install()
	add_child(daylight)
	add_child(district)
	district.build(data.district, data.shops)
	for store in district.shops:
		car.structure_hit.connect(store.record_hit)
		store.damaged.connect(_shop_damaged.bind(store))
		if store.profile.id == "bar":
			_bar = store
	add_child(car)
	car.setup(_model)
	add_child(traffic)
	traffic.populate(data.district, data.traffic)
	if daylight.can_switch:
		var surfaces := car.reflective_surfaces().duplicate()
		surfaces.append_array(district.road_surfaces)
		surfaces.append_array(district.pane_surfaces)
		surfaces.append_array(traffic.surfaces)
		district.reflections.attach(surfaces, daylight.SUN)
	car.impact.connect(func(strength: float): _crash = maxf(_crash, strength))
	add_child(player)
	player.setup({"id":"player", "color":"#ff7040"}, _spawn, 0)
	for profile in data.npcs:
		var person := Person.new()
		add_child(person)
		person.setup(profile, _vector(profile.position), Person.look_for(profile))
		people[profile.id] = person
	add_child(crowd)
	crowd.populate(data.district, data.crowd, _spawn, people.values(), _heading)
	crowd.impact.connect(func(speed: float, fatal: bool):
		sound.impact(speed)
		camera.bump(minf(speed, 7.))
		hud.notify(language.localize(data.crowd.dead if fatal else data.crowd.injured), Dashboard.RED, 2.4)
	)
	add_child(director)
	director.setup(data.npcs, data.quests)
	director.decided.connect(_apply_decision)
	add_child(deliveries)
	deliveries.setup(data.quests)
	trade.setup(data.shops, deliveries)
	deliveries.completed.connect(_complete)
	add_child(camera)
	add_child(conversation)
	for store in district.shops:
		if store.profile.id == "garage":
			garage.setup(store, car)
	if daylight.can_switch:
		# Moving objects receive SDFGI without leaving a silhouette in its static field.
		for actor: Node in [car, traffic, player, crowd, garage.owner] + people.values():
			if not actor:
				continue
			for mesh: GeometryInstance3D in actor.find_children("*", "GeometryInstance3D", true, false):
				mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(sound)
	get_tree().auto_accept_quit = false
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(hud)
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.setup(data.district, language)
	traffic.honk.connect(sound.horn)
	traffic.crash.connect(func(stage: int, strength: float):
		_crash = maxf(_crash, minf(strength * .65, 14.))
		var key: String = ["", "scuffed", "dented", "crippled", "wrecked"][stage]
		hud.notify(language.localize(data.traffic.notices[key]), Dashboard.RED if stage >= 3 else Dashboard.GOLD, 1.7)
	)
	hud.change_language.connect(_cycle_language)
	hud.trade_requested.connect(_exchange)
	hud.garage_command.connect(_garage_command)
	hud.garage_orbit.connect(func(delta: Vector2, steps: float):
		if hud.trading and _trade_store == garage.store:
			garage.lens.adjust(delta, steps)
	)
	hud.music_requested.connect(_cycle_track)
	hud.change_graphics.connect(_toggle_graphics)
	hud.submitted.connect(func(id: String, line: String): _ask(people[id], "chat", line))
	_recover()
	district.reflections.set_enabled(daylight.high_quality, focus())
	_apply_language()


func _toggle_graphics() -> void:
	if not daylight.can_switch:
		return
	daylight.set_quality(not daylight.high_quality)
	district.reflections.set_enabled(daylight.high_quality, focus())
	hud.present(snapshot(), 0.0)
	if not hud.paused and not hud.help:
		hud.notify(hud.state.graphics, Dashboard.SEA, 1.8)


func _cycle_language() -> void:
	language.select(language.next_code(), true)
	_apply_language()
	# Physics is suspended in the pause menu, so refresh its snapshot immediately.
	hud.present(snapshot(), 0.0)

func _apply_language() -> void:
	# Out-of-date replies or speech must not arrive after a switch.
	for id in people:
		director.cancel(id)
	TranslationServer.set_locale(language.code)
	var face := Language.font_for(language.code)
	district.set_language(language.code, face)
	hud.set_language(face)
	sound.set_language(language.code)

func _input(event: InputEvent) -> void:
	if hud.trading:
		if event.is_action_pressed("pause") or event.is_action_pressed("talk"):
			hud.set_trading(false)
			get_viewport().set_input_as_handled()
		return
	if hud.chat.visible:
		if event.is_action_pressed("pause"):
			hud.end_chat()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and driving and car.speed_kph() <= STOPPED:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			camera.zoom(event.factor * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0))
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera.orbit(event.relative)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action_pressed("pause"):
		if hud.help or hud.show_map:
			hud.help = false
			hud.show_map = false
		else:
			hud.set_paused(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("help"):
		hud.help = not hud.help
		hud.show_map = false
		hud.visible = true
	elif event.is_action_pressed("map"):
		hud.show_map = not hud.show_map
		hud.help = false
		hud.visible = true
	elif event.is_action_pressed("hide_ui") and not (hud.help or hud.show_map):
		hud.visible = not hud.visible
	elif not hud.help and not hud.show_map:
		for action in ["enter","recover","job","ride","talk","horn","jukebox","inspect","mechanic"]:
			if event.is_action_pressed(action):
				_pending.append(action)

func _physics_process(dt: float) -> void:
	for store in district.shops:
		store.advance(car, dt)
	if hud.trading and not _can_trade():
		hud.set_trading(false)
	for action in _pending:
		perform(action)
	_pending.clear()
	var blocked := hud.chat.visible or hud.help or hud.show_map or hud.trading
	var command := Commands.sample(driving, blocked)
	car.set_command(command)
	if driving:
		player.seated_pose(dt)
	else:
		var move := Vector3(command.steer, 0, -command.throttle).normalized().rotated(Vector3.UP, camera.yaw)
		player.step(move * (settings.run_speed if command.run else settings.walk_speed), dt)
	if car.position.y < -5.0 or (not driving and player.position.y < -5.0):
		_recover()
	alert = maxf(0.0, alert-dt)
	_update_people(dt)
	var at := focus()
	if _track != 0 and not _at_jukebox():
		_set_track(0)
	var locals := people.values()
	if not driving:
		locals.append(player)
	crowd.advance(dt, car, at, locals)
	traffic.advance(dt, car, locals + crowd.walkers, at)
	district.set_signals(traffic.north_south, traffic.east_west)
	district.reflections.follow(at)
	deliveries.check(at)
	var speed := car.speed_kph() if driving else 0.0
	var facing := car.global_basis.z
	if Vector2(facing.x,facing.z).length() > .3:
		_heading = atan2(facing.x, facing.z)
	camera.follow(at, _heading, speed, driving, not blocked and Input.is_action_pressed("look_back"), dt)
	conversation.frame(people.get(hud.speaker()), daylight.high_quality, camera)
	var in_bay := hud.trading and _trade_store == garage.store
	if garage.store:
		var eye := at + Vector3.UP*.58 if driving else player.eye_line()
		garage.advance(dt, eye, in_bay, hud.visible, daylight.high_quality, camera)
	if not driving:
		player.set_close_view(in_bay or camera.global_position.distance_to(at+Vector3.UP*1.4) < .72)
	sound.update(speed, command.throttle, car.slip_amount(), driving, dt)
	hud.present(snapshot(), dt)

func focus() -> Vector3:
	return car.position if driving else player.position

func closest() -> Person:
	var nearest: Person
	var best: float = settings.interaction_radius
	for person: Person in people.values():
		if not person.visible:
			continue
		var distance := person.position.distance_to(focus())
		if distance <= best:
			nearest = person
			best = distance
	return nearest

func perform(action: String) -> void:
	if hud.trading or hud.chat.visible:
		return
	if action == "jukebox":
		_cycle_track()
		return
	if action in ["mechanic", "inspect"] and (not garage.store or not garage.store.contains(focus())):
		return
	if action == "horn":
		if driving:
			traffic.sound_horn(car)
		return
	if action == "recover":
		_recover()
		return
	if car.speed_kph() > STOPPED and driving:
		hud.notify(language.line("car.stop"))
		return
	if action == "enter":
		_toggle_car()
		return
	if action == "ride" and companion:
		_leave()
		return
	if action in ["talk", "inspect", "mechanic"]:
		for store in district.shops:
			if (not driving or store.profile.id == "garage") and store.contains(focus()):
				_trade_store = store
				_trade_result = ""
				if _can_trade():
					if store == garage.store:
						garage.begin(action)
					hud.set_trading(true)
					if action == "mechanic":
						sound.speak(_shop_snapshot(focus()).garage.reply)
				elif store.stage == Store.CLOSED:
					hud.notify(language.line("shop.stage5"), Dashboard.RED)
				return
	var person := closest()
	if not person:
		hud.notify(language.line("chat.find"))
		return
	match action:
		"talk":
			hud.start_chat(person.profile)
		"ride":
			_ask(person, "ask_ride")
		"job":
			_ask(person, "ask_job")

func _recover() -> void:
	if hud.trading:
		hud.set_trading(false)
	for id in people:
		director.cancel(id)
	_heading = deg_to_rad(settings.heading_degrees)
	car.reset_to(_recovery_spot(), _heading)
	player.board(car.driver_seat(), true)
	driving = true
	if companion:
		_seat()
	camera.snap(car.position, _heading)
	car.set_command({"occupied": true})
	_crash = 0

# A wreck can stay at the cafe for the rest of the session. Try nearby
# landing spots along the same road before resetting into an occupied bay.
func _recovery_spot() -> Vector3:
	var probe := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.45, 1.55, 5.4)
	probe.shape = shape
	probe.collision_mask = 1 | 8
	var basis_at_spawn := Basis(Vector3.UP, _heading)
	var space := get_world_3d().direct_space_state
	for distance: float in [0., 6., 12., 18., 24., -6., -12., -18., -24.]:
		var candidate := _spawn + basis_at_spawn.z * distance
		probe.transform = Transform3D(basis_at_spawn, candidate + Vector3.UP * .86)
		if space.intersect_shape(probe, 1).is_empty():
			return candidate
	return _spawn


func _toggle_car() -> void:
	if driving:
		var floor_spot := _exit_spot(-1)
		if not floor_spot.is_finite() or car.is_overturned():
			hud.notify(language.line("car.blocked"))
			return
		player.disembark(floor_spot)
		player.rotation.y = _heading
		driving = false
		if _show_shop_tip:
			_show_shop_tip = false
			if _shop_snapshot(player.position).is_empty():
				hud.notify(language.line("shop.intro"), Dashboard.SEA, 5.)
	elif player.position.distance_to(car.position) < 3.8 and car.speed_kph() <= STOPPED:
		player.board(car.driver_seat(), true)
		driving = true
		camera.snap(car.position, _heading)
	else:
		hud.notify(language.line("car.approach"))

func _exit_spot(side: int) -> Vector3:
	var space := get_world_3d().direct_space_state
	for sign_x in [side, -side]:
		var spot: Vector3 = car.position + car.global_basis.x * (2.1 * sign_x)
		var floor_ray := PhysicsRayQueryParameters3D.create(spot+Vector3.UP, spot-Vector3.UP*2.6, 1)
		var hit := space.intersect_ray(floor_ray)
		if hit.is_empty() or hit.normal.y < .8:
			continue
		var ground: Vector3 = hit.position + Vector3.UP*.05
		var capsule := CapsuleShape3D.new()
		capsule.radius = .36
		capsule.height = 1.84
		var test := PhysicsShapeQueryParameters3D.new()
		test.shape = capsule
		test.transform.origin = ground + Vector3.UP*.93
		test.collision_mask = 15
		if space.intersect_shape(test, 1).is_empty():
			return ground
	return Vector3.INF

func _ask(person: Person, event: String, line := "") -> void:
	if person.position.distance_to(focus()) > settings.interaction_radius:
		hud.notify(language.line("chat.moved"))
		return
	if event == "ask_job" and deliveries.done.has(person.profile.quest_id):
		hud.notify(language.line("job.done"))
		return
	if event == "ask_job" and not deliveries.active.is_empty():
		hud.notify(language.line("job.busy"))
		return
	hud.notify(language.line("chat.thinking") % language.localize(person.profile.name), Dashboard.FAINT, 8.2)
	director.request(person.profile.id, event, line, {"locale": language.code})

func _apply_decision(id: String, action: String, payload: Dictionary) -> void:
	var person: Person = people[id]
	if not person.visible:
		return
	if action not in ["report","flee"] and (
		person.position.distance_to(focus()) > settings.interaction_radius
		or (driving and car.speed_kph() > STOPPED)
	):
		hud.notify(language.line("chat.too_far"))
		return
	match action:
		"report", "flee":
			if action == "report":
				alert = settings.alert_seconds
			if person == companion:
				companion = null
			person.react(action, car.position)
		"follow":
			if companion and companion != person:
				hud.notify(language.line("ride.full"))
				return
			companion = person
			person.mode = "follow"
		"offer_quest":
			if deliveries.done.has(payload.quest_id):
				hud.notify(language.line("job.done"))
				return
			if not deliveries.accept(payload.quest_id):
				hud.notify(language.line("job.busy"))
				return
	hud.notify(language.line("chat.line") % [language.localize(person.profile.name), payload.say], Dashboard.SNOW, 4.5)
	sound.speak(payload.say)

func _seat() -> void:
	companion.board(car.passenger_seat())

func _leave() -> void:
	if not companion.visible:
		var exit := _exit_spot(1)
		if not exit.is_finite() or car.speed_kph() > STOPPED:
			hud.notify(language.line("ride.no_room"))
			return
		companion.disembark(exit)
	companion.mode = "idle"
	companion.home = companion.position
	hud.notify(language.line("ride.goodbye") % language.localize(companion.profile.name))
	companion = null

func _update_people(dt: float) -> void:
	if _crash > 0.0:
		camera.bump(_crash)
		sound.impact(_crash)
	for person: Person in people.values():
		if not person.visible:
			continue
		var distance := person.position.distance_to(car.position)
		if person.cooldown <= 0 and person != companion:
			if _crash >= settings.report_impact_mps and distance < settings.witness_radius:
				director.request(person.profile.id, "witness", "", {"locale": language.code})
			elif distance < settings.danger_radius and car.speed_kph() > settings.danger_speed_kph:
				director.request(person.profile.id, "danger", "", {"locale": language.code})
		person.behave(focus(), dt)
		if person == companion and driving:
			if distance < 2.3 and car.speed_kph() <= STOPPED:
				_seat()
			elif distance > 24:
				person.mode = "idle"
				companion = null
				hud.notify(language.line("ride.lost"))
	if companion and not companion.visible:
		companion.seated_pose(dt)
	_crash = 0.0

func _complete(title: Dictionary, reward: int) -> void:
	var label := language.line("job.all" if deliveries.done.size() == people.size() else "job.complete")
	hud.notify("%s   /   %s     + $%d" % [label, language.localize(title), reward], Dashboard.GOLD, 4.2)
	sound.complete()

func _at_jukebox() -> bool:
	return _bar != null and not driving and _bar.stage < Store.CLOSED and _bar.contains(player.position)


func _cycle_track() -> void:
	if _at_jukebox():
		_set_track((_track + 1) % 3)


func _set_track(track: int) -> void:
	_track = track
	_bar.interior.set_music(track != 0)
	sound.jukebox(track)


func _can_trade() -> bool:
	if not _trade_store or _trade_store.stage == Store.CLOSED or not _trade_store.contains(focus()):
		return false
	return not driving or (_trade_store.profile.id == "garage" and car.speed_kph() <= STOPPED and not car.is_overturned())


func _garage_command(action: String, index: int) -> void:
	if not hud.trading or _trade_store != garage.store or not _can_trade():
		return
	garage.command(action, index)
	var state := snapshot()
	if garage.consulting():
		sound.speak(state.shop.garage.reply)
	hud.present(state, 0.)


func _exchange(item: String, buying: bool) -> void:
	if not hud.trading or not _can_trade():
		return
	if _trade_store == garage.store and (not hud.visible or garage.consulting()):
		return
	_trade_item = item
	_trade_result = trade.exchange(_trade_store.profile.id, item, buying)
	if _trade_result in ["bought", "sold"]:
		if _trade_store.profile.id == "garage":
			car.set_upgrade(item, buying)
			_trade_result = "installed" if buying else "removed"
			sound.service(item, buying)
		else:
			sound.purchase()
	elif _trade_store.profile.id == "garage":
		if _trade_result == "empty":
			_trade_result = "already"
		elif _trade_result == "missing":
			_trade_result = "stock_car"
	hud.present(snapshot(), 0.)


func _shop_damaged(stage: int, strength: float, shattered: bool, store: Store) -> void:
	_crash = maxf(_crash, strength)
	if shattered:
		sound.shatter()
	var label := language.localize(store.profile.name)
	hud.notify("%s   /   %d/5   %s" % [label, stage, language.line("shop.stage%d" % stage)], Dashboard.RED, 2.5)


func _shop_snapshot(at: Vector3) -> Dictionary:
	for store in district.shops:
		var inside := store.contains(at)
		if not inside and not store.near_entrance(at):
			continue
		var rows := []
		var feedback := ""
		if hud.trading and store == _trade_store:
			rows = trade.items(store.profile.id)
			for row in rows:
				row.name = language.localize(row.name)
			if not _trade_result.is_empty():
				feedback = language.line("shop." + _trade_result)
		var details := {"id":store.profile.id, "name":language.localize(store.profile.name), "inside":inside, "track":_track,
			"stage":store.stage, "open":store.stage < Store.CLOSED, "items":rows,
			"feedback":feedback, "feedback_item":_trade_item}
		if store == garage.store and hud.trading and _trade_store == store:
			details.garage = garage.snapshot(rows, deliveries.balance, language)
		return details
	return {}


func _hints(person: Person, shop: Dictionary) -> Array:
	if driving and car.is_overturned():
		return [["R",language.line("hint.recover")]]
	if driving and car.speed_kph() > STOPPED:
		return [["S",language.line("hint.brake")],["Space",language.line("hint.drift")],["C",language.line("hint.rear")],["R",language.line("hint.reset")]]
	var hints := []
	if driving or player.position.distance_to(car.position) < 3.8:
		hints.append(["E",language.line("hint.exit" if driving else "hint.enter")])
	if shop.get("inside", false) and (not driving or shop.id == "garage"):
		if shop.open:
			hints.append(["F",language.line("shop.tune" if shop.id == "garage" else "shop.trade")])
			if shop.id == "bar":
				hints.append(["J",language.line("shop.jukebox%d" % _track)])
			elif shop.id == "garage":
				hints.append(["V",language.line("garage.camera")])
				hints.append(["T",language.line("garage.talk")])
		else:
			hints.append(["R",language.line("hint.return")])
		return hints
	if person:
		hints.append(["F",language.line("hint.talk") % language.localize(person.profile.name)])
		if deliveries.active.is_empty() and not deliveries.done.has(person.profile.quest_id):
			hints.append(["Q",language.line("hint.job")])
	if companion or person:
		hints.append(["G",language.line("hint.end" if companion else "hint.invite")])
	if driving:
		hints.append(["W",language.line("hint.gas")])
	if hints.is_empty():
		hints.append(["R",language.line("hint.return")])
	return hints

func snapshot() -> Dictionary:
	var shops := []
	for store in district.shops:
		shops.append({"id":store.profile.id, "label":language.localize(store.profile.name),
			"position":_xz(store.global_position), "stage":store.stage})
	var shop := _shop_snapshot(focus())
	var dots := []
	var markers := []
	if not hud.trading and shop.get("id") == "garage" and shop.inside and shop.open:
		var pos := garage.owner.face_position() + Vector3.UP * .34
		if not camera.is_position_behind(pos) and pos.distance_to(focus()) < 9.:
			markers.append({"screen":camera.unproject_position(pos), "job":false,
				"label":language.line("garage.name"), "color":Dashboard.SEA})
	for person: Person in people.values():
		if not person.visible:
			continue
		var point := person.position + Vector3.UP * 2.25
		var color := Color.html(person.profile.color)
		dots.append({"position": _xz(point), "color": color, "label": language.localize(person.profile.name)})
		if person.position.distance_to(focus()) < 30 and not camera.is_position_behind(point):
			markers.append({"screen": camera.unproject_position(point), "job":false,
				"label":language.localize(person.profile.name), "color":color})
	if not deliveries.active.is_empty():
		var point := deliveries.target + Vector3.UP * 4.2
		if not camera.is_position_behind(point):
			markers.append({"screen":camera.unproject_position(point), "job":true})
	var speed := car.speed_kph()
	var gear := "N" if speed < .9 else ("R" if car.linear_velocity.dot(car.global_basis.z)>0 else "D")
	if car.slip_amount() > .5:
		gear = language.line("hud.drift")
	var rider := ""
	if companion:
		rider = language.line("ride.following" if companion.visible else "ride.seated") % language.localize(companion.profile.name)
	return {
		"graphics":language.line("graphics.quality" if daylight.high_quality else "graphics.performance"),
		"can_switch":daylight.can_switch,
		"district":language.localize(settings.district), "online":director.is_online(),
		"money":deliveries.balance, "completed":deliveries.done.size(), "total":people.size(), "alert":alert, "ai":director.mode_label(language.code),
		"driving":driving, "speed":speed, "gear":gear, "limit":_model.drive.top_speed_kph,
		"model":_model.name, "pos":_xz(focus()), "car_pos":_xz(car.position),
		"yaw":_heading if driving else player.rotation.y, "companion":rider,
		"dots":dots, "markers":markers, "hints":_hints(closest(), shop), "shops":shops, "shop":shop,
		"job":language.localize(deliveries.active.get("title",{})), "target":_xz(deliveries.target),
		"brief":language.localize(deliveries.active.get("description",{})), "distance":focus().distance_to(deliveries.target)
	}

static func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])

static func _xz(at: Vector3) -> Vector2:
	return Vector2(at.x,at.z)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		set_physics_process(false)
		traffic.stop_all()
		sound.stop_all()
		# Allow the mixer to release active loops before destroying their resources.
		await get_tree().create_timer(.12, true).timeout
		get_tree().quit()
