extends Node3D
## Only local quest definitions decide destinations and payouts.

signal completed(title: Dictionary, reward: int)

var active := {}
var target := Vector3.ZERO
var balance := 0
var done := {}
var _jobs := {}
var _ring := MeshInstance3D.new()

func setup(quests: Array) -> void:
	for quest in quests:
		_jobs[quest.id] = quest
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffcf4a")
	_ring.material_override = mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

func accept(id: String) -> bool:
	if not active.is_empty() or not _jobs.has(id) or done.has(id):
		return false
	active = _jobs[id]
	target = Vector3(active.target[0], active.target[1], active.target[2])
	var mesh := TorusMesh.new()
	mesh.outer_radius = active.radius
	mesh.inner_radius = active.radius * .92
	_ring.mesh = mesh
	_ring.scale.y = .32
	_ring.position = target + Vector3.UP * .12
	_ring.visible = true
	return true

func check(at: Vector3) -> void:
	if active.is_empty() or active.trigger != "arrive":
		return
	if at.distance_to(target) <= active.radius:
		var finished := active
		active = {}
		_ring.visible = false
		done[finished.id] = true
		balance += int(finished.reward)
		completed.emit(finished.title, int(finished.reward))
