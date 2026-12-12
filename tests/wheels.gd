extends SceneTree
## Drive the wheel mounts directly so the expected roll is independent of Jolt.

const Car := preload("res://game/vehicle/car.gd")
const Coachwork := preload("res://game/vehicle/coachwork.gd")
const Content := preload("res://game/core/content.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	var model := Coachwork.new()
	root.add_child(model)
	model.build(Content.load_all().vehicle, Car.HUBS)
	_check(model._wheels.size() == 4, "four wheel mounts")
	var shared: Mesh
	for i in model._wheels.size():
		var mount := model._wheels[i]
		var rim := mount.get_node_or_null("Alloy") as MeshInstance3D
		var caliper := mount.get_node_or_null("Caliper") as MeshInstance3D
		_check(rim != null and caliper != null, "rim and caliper at hub %d" % i)
		if not rim or not caliper:
			continue
		if not shared:
			shared = rim.mesh
			_geometry(shared)
		_check(rim.mesh == shared, "shared geometry %d" % i)
		_check(rim.get_active_material(0) in model.reflective_surfaces, "street reflections %d" % i)
		_check(rim.layers == 2 and caliper.layers == 2, "vehicle render layers %d" % i)
		_motion(model, i, rim, caliper)
	model.free()
	print("Wheel tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _geometry(mesh: Mesh) -> void:
	var bounds := mesh.get_aabb()
	_check(absf(bounds.size.y - 2 * Coachwork.RADIUS) < .005, "tire fits suspension radius")
	var data := mesh.surface_get_arrays(0)
	var polished := false
	var rubber := false
	for uv: Vector2 in data[Mesh.ARRAY_TEX_UV]:
		polished = polished or (uv.x > .8 and uv.y < .25)
		rubber = rubber or (uv.x < .1 and uv.y > .5)
	_check(polished and rubber, "distinct metal and rubber finishes")
	var valid_normals := true
	for normal: Vector3 in data[Mesh.ARRAY_NORMAL]:
		if not normal.is_finite() or absf(normal.length_squared() - 1.0) > .01:
			valid_normals = false
			break
	_check(valid_normals, "unit wheel normals")


func _motion(model: Coachwork, i: int, rim: MeshInstance3D, caliper: MeshInstance3D) -> void:
	var hub: Vector3 = Car.HUBS[i]
	model.wheel(i, Coachwork.RADIUS, 0.0, 0.0)
	var resting := rim.global_basis
	var brake := caliper.global_transform.translated(-hub)
	_check(resting.x.dot(Vector3.RIGHT) * signf(hub.x) > .999, "faces outward %d" % i)

	# A quarter circumference rolls both sides forward, including mirrored rims.
	var angle := .32 if i < 2 else 0.0
	var steering := Basis(Vector3.UP, angle)
	var center := hub + Vector3.DOWN * .22
	var travel := Coachwork.RADIUS * PI / 2
	model.wheel(i, Coachwork.RADIUS + .22, angle, travel)
	var rolling := steering * Basis(Vector3.RIGHT, -PI / 2) * resting
	_check(rim.global_position.is_equal_approx(center), "suspension travel %d" % i)
	_check(rim.global_basis.is_equal_approx(rolling), "rolling direction %d" % i)
	var mounted := Transform3D(steering, center) * brake
	_check(caliper.global_transform.is_equal_approx(mounted), "caliper follows steering only %d" % i)
	model.wheel(i, Coachwork.RADIUS, 0.0, -travel)
	_check(rim.global_basis.is_equal_approx(resting), "reverse restores orientation %d" % i)
