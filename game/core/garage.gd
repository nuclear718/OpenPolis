extends RefCounted
## One stationary visit. Its menu and portrait share a camera separate from the
## chase rig, so closing the menu restores the player's driving or walking view.

const Lens := preload("res://game/core/garage_camera.gd")
const Owner := preload("res://game/actors/garage_owner.gd")
const Store := preload("res://game/world/store.gd")
const Car := preload("res://game/vehicle/car.gd")
const Language := preload("res://game/core/language.gd")

var store: Store
var owner: Owner
var lens: Lens
var _car: Car
var _counter_space: StaticBody3D
var _previous := 0
var _speaking := 0.
var _topic := -1
var _reflection := 0.


func setup(room: Store, vehicle: Car) -> void:
	store = room
	_car = vehicle
	for finish in _car.reflective_surfaces():
		finish.set_shader_parameter("garage_frame", store.global_transform.affine_inverse())
	owner = Owner.new()
	room.add_child(owner)
	owner.setup()
	# The service aisle can also be reached from either end of the desk.
	_counter_space = StaticBody3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .32
	shape.height = 1.81
	var volume := CollisionShape3D.new()
	volume.shape = shape
	_counter_space.add_child(volume)
	_counter_space.position = owner.position + Vector3.UP*.91
	room.add_child(_counter_space)
	lens = Lens.new()
	room.add_child(lens)


func parked() -> bool:
	return store.contains(_car.global_position) and not _car.is_overturned()


func consulting() -> bool:
	return lens.shot == Lens.Shot.OWNER


func begin(action: String) -> void:
	_previous = Lens.Shot.FRONT if parked() else Lens.Shot.BAY
	var first := _previous
	if action == "inspect":
		first = Lens.Shot.BAY
	elif action == "mechanic":
		first = Lens.Shot.OWNER
	_select(first)


func _select(index: int) -> void:
	if lens.shot != Lens.Shot.OWNER and lens.current:
		_previous = lens.shot
	lens.select(index, parked(), store.to_local(_car.global_position).x)
	_topic = -1
	_speaking = 3.8 if lens.shot == Lens.Shot.OWNER else 0.


func command(action: String, index: int) -> void:
	match action:
		"view":
			_select(index)
		"next":
			var first := Lens.Shot.FRONT if parked() else Lens.Shot.BAY
			_select(wrapi(lens.shot + 1, first, Lens.COUNT))
		"mechanic":
			_select(_previous if lens.shot == Lens.Shot.OWNER else Lens.Shot.OWNER)
		"ask":
			if lens.shot == Lens.Shot.OWNER and index in [0, 1, 2]:
				_topic = index
				_speaking = 4.4


func advance(dt: float, target: Vector3, active: bool, panel: bool, quality: bool, chase: Camera3D) -> void:
	# Blend reflected workshop lighting into the street as the car enters.
	var p := store.to_local(_car.global_position)
	var weight := smoothstep(-1.8, 1.8, -p.z) if store.stage < Store.CLOSED and absf(p.x) < 7. and p.z > -12. else 0.
	if not is_equal_approx(weight, _reflection):
		_reflection = weight
		for finish in _car.reflective_surfaces():
			finish.set_shader_parameter("interior_weight", weight)

	if active:
		if lens.shot < Lens.Shot.BAY and not parked():
			_select(Lens.Shot.BAY)
		lens.frame(store, _car, store.to_local(owner.face_position()), panel, quality, dt)
		if consulting():
			target = lens.global_position
	else:
		lens.release(chase)
		_speaking = 0.
	_speaking = maxf(0., _speaking-dt)
	if store.stage == Store.CLOSED and _counter_space.collision_layer != 0:
		_counter_space.collision_layer = 0
	owner.advance(dt, target, _speaking > 0., store.stage)


func snapshot(items: Array, wallet: int, language: Language) -> Dictionary:
	var reply := ""
	if lens.shot == Lens.Shot.OWNER:
		reply = _reply(items, wallet, language)
	return {"view":lens.shot, "parked":parked(), "reply":reply, "topic":_topic}


func _reply(items: Array, wallet: int, language: Language) -> String:
	match _topic:
		0:
			# Start with grip, then power. Only quote an offer from today's stock.
			var cheapest := 0
			for id in ["grip", "turbo", "lagoon"]:
				for item in items:
					if item.id == id and item.stock:
						if item.buy <= wallet:
							return language.line("garage.offer." + id) % item.buy
						cheapest = mini(cheapest, item.buy) if cheapest > 0 else item.buy
			if cheapest > 0:
				return language.line("garage.save") % (cheapest - wallet)
			return language.line("garage.full")
		1:
			for item in items:
				if item.id == "grip" and item.owned:
					return language.line("garage.cornering")
			return language.line("garage.driving")
		2:
			return language.line("garage.story")
		_:
			if store.stage > 0:
				return language.line("garage.damage")
			return language.line("garage.welcome" if parked() else "garage.walk")
