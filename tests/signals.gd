extends SceneTree
## Check shared signal state headless. With a renderer, also verify every approach.

const District := preload("res://game/world/district.gd")
const Content := preload("res://game/core/content.gd")

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var config: Dictionary = Content.load_all().district
	var district := District.new()
	root.add_child(district)
	district.build(config)
	var batches := district.find_children("signal", "MultiMeshInstance3D", true, false)
	_check(batches.size() == config.blocks.size(), "one signal batch per block")
	if batches.is_empty():
		quit(1)
		return
	var surface: ShaderMaterial = batches[0].multimesh.mesh.material
	var lenses := 0
	var approaches := {}
	for node: MultiMeshInstance3D in batches:
		var batch := node.multimesh
		_check(batch.mesh.material == surface, "all approaches share a material")
		lenses += batch.instance_count
		# The dummy renderer does not store instance transforms.
		if DisplayServer.get_name() != "headless":
			_check_approaches(batch, config.axes, approaches)
	var n: int = config.axes.size()
	var expected := 4 * n * (n - 1)
	_check(lenses == expected * 9, "two roadside heads and one repeater per approach")
	if DisplayServer.get_name() != "headless":
		_check(approaches.size() == expected, "one unique overhead signal per approach")
	_check(surface.get_shader_parameter("phase") == Vector2i(2, 0), "green north/south at startup")
	for phase in [Vector2i(1, 0), Vector2i.ZERO, Vector2i(0, 2), Vector2i(0, 1), Vector2i(2, 0)]:
		district.set_signals(phase.x, phase.y)
		_check(surface.get_shader_parameter("phase") == phase, "signal phase " + str(phase))
	print("Signals: %d lenses, %d failures" % [lenses, _failures])
	quit(1 if _failures else 0)


func _check_approaches(batch: MultiMesh, axes: Array, approaches: Dictionary) -> void:
	for i in batch.instance_count:
		_check(batch.get_instance_color(i) == District.SIGNAL_CHANNELS[i % 3], "lens colour order")
		if i % 9 != 6:
			continue
		var head := batch.get_instance_transform(i)
		var facing := -head.basis.y.normalized()
		var x := _nearest(head.origin.x, axes)
		var z := _nearest(head.origin.z, axes)
		var dx := roundi(facing.x)
		var dz := roundi(facing.z)
		var bounds := Rect2i(0, 0, axes.size(), axes.size())
		_check(bounds.has_point(Vector2i(x + dx, z + dz)), "signal must face an incoming street")
		var offset := head.origin - Vector3(axes[x], 0., axes[z])
		_check(offset.dot(Vector3.UP.cross(facing)) > 0., "repeater over the driver's right-hand lane")
		approaches[Vector4i(x, z, dx, dz)] = true


func _nearest(value: float, axes: Array) -> int:
	var nearest := 0
	for i in axes.size():
		if absf(value - axes[i]) < absf(value - axes[nearest]):
			nearest = i
	return nearest


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		_failures += 1
