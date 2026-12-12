extends SceneTree
## Drive each display rig without a world, vehicle or physics step.

const Person := preload("res://game/actors/pedestrian.gd")
const Resident := preload("res://game/actors/resident.gd")
const CAST := ["courier", "yun", "bo", "sora", "tai"]
const STEP := 1.0 / 60.0

var checks := 0
var failures := 0
var actor: String


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", actor, " ", label)


func _run() -> void:
	for i in CAST.size():
		actor = CAST[i]
		if i > 0:
			_check(Person.look_for({"id":actor}) == i, "default appearance follows the ID")
			_check(Person.look_for({"id":"guest", "appearance":actor}) == i, "explicit appearance")
		var rig := Resident.new()
		root.add_child(rig)
		rig.build(i, Color.CORAL)
		_portrait(rig)
		_motion(rig)
		_seated(rig, "seated_driver" if i == 0 else "seated_passenger")
		rig.free()
		var walker := Resident.new()
		root.add_child(walker)
		walker.build(i, Color.CORAL, i)
		_impact(walker, -1. if i%2 == 0 else 1.)
		walker.free()
	print("Character tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _portrait(rig: Resident) -> void:
	var model := rig._head.get_node_or_null("Portrait")
	var hair := rig._head.get_node_or_null("Hair") as MeshInstance3D
	_check(hair != null and hair.mesh != null and hair.is_visible_in_tree(), "visible hair")
	_check(model != null and model.scene_file_path.get_file() == actor + ".glb", "portrait scene")
	if not model:
		return
	var face := model.get_child(0) as MeshInstance3D
	var skin := rig._portrait._skin
	_check(face and face.mesh and face.get_active_material(0) == skin, "skin on face mesh")
	if face and face.mesh:
		var arrays := face.mesh.surface_get_arrays(0)
		_check(arrays[Mesh.ARRAY_TEX_UV] != null and arrays[Mesh.ARRAY_NORMAL] != null,
			"portrait imported with UVs and normals")
	var texture := skin.get_shader_parameter("complexion") as Texture2D
	_check(texture and texture.resource_path.get_file() == actor + ".jpg", "matching complexion")
	var socket: Vector3 = skin.get_shader_parameter("eye")
	# The corneas sit a few millimetres behind the eyelid deformation centres.
	var left := false
	var right := false
	for child in rig._head.get_children():
		if child is MeshInstance3D and child.material_override == rig._portrait._eye:
			left = left or child.position.distance_to(socket * Vector3(-1, 1, 1)) < .004
			right = right or child.position.distance_to(socket) < .004
	_check(left and right, "both corneas aligned with the eyelids")


func _motion(rig: Resident) -> void:
	var left_leads := false
	var right_leads := false
	var stable := true
	var fitted := rig._panels.size() == 6
	for frame in 90:
		rig.animate(6., "flee", STEP)
		for panel in rig._panels:
			var pose: Basis = panel.material_override.get_shader_parameter("limb_rotation")
			fitted = fitted and pose.is_equal_approx(panel.joint.basis)
		var stride := rig._feet[0].global_position.z - rig._feet[1].global_position.z
		left_leads = left_leads or stride < -.25
		right_leads = right_leads or stride > .25
		for joint in rig._feet + rig._elbows + [rig._head]:
			stable = stable and joint.global_transform.is_finite()
	_check(fitted, "sleeves, hands and trouser cuffs track the joint on every tick")
	_check(stable and left_leads and right_leads, "finite transforms and alternating strides")
	for frame in 30:
		rig.animate(0., "report", STEP)
	var phone := rig._head.to_local(rig._phone.global_position)
	_check(rig._phone.is_visible_in_tree() and phone.x > .06 and phone.length() < .22,
		"report brings the phone to the right ear")


func _seated(rig: Resident, mode: String) -> void:
	# Sample a full blink cycle, including every character's timing offset.
	var closed := false
	var reopened := false
	var synced := true
	for frame in 420:
		rig.animate(0., mode, STEP)
		var lid: float = rig._portrait._skin.get_shader_parameter("blink")
		var eye: float = rig._portrait._eye.get_shader_parameter("blink")
		synced = synced and is_equal_approx(lid, eye)
		closed = closed or lid > .95
		reopened = reopened or (closed and lid < .05)
	_check(synced and reopened, "blink closes and reopens in sync while seated")
	_check(rig._hip.position.is_zero_approx() and not rig._phone.visible, "seat at hips, phone stowed")
	_check(not rig._feet[0].is_visible_in_tree() and not rig._feet[1].is_visible_in_tree(),
		"feet hidden inside cabin")
	rig.animate(0., "idle", STEP)
	_check(rig._feet[0].is_visible_in_tree() and rig._feet[1].is_visible_in_tree()
		and rig._head.global_position.y > 1.3, "standing pose restored on exit")


func _impact(rig: Resident, side: float) -> void:
	rig.animate(4., "run", .19)
	var foot := rig._feet[0].global_transform
	rig.fall_pose(0., side, false, STEP)
	_check(rig._feet[0].global_transform.is_equal_approx(foot), "fall starts mid-stride")
	for i in range(1, 31):
		rig.fall_pose(i/30., side, false, STEP)
	var breath := rig._chest.transform
	rig.fall_pose(1., side, false, .28)
	_check(rig._head.global_position.y < .25 and not rig._chest.transform.is_equal_approx(breath),
		"injured walker breathes on the ground")
	for i in range(29, -1, -1):
		rig.fall_pose(i/30., side, false, STEP)
	for frame in 40:
		rig.animate(1.2, "injured", STEP)
	_check(rig._hip.basis.is_equal_approx(Basis.IDENTITY) and rig._chest.rotation.x < -.18
		and rig._head.global_position.y > 1., "recover to a hunched, limping gait")
	var grounded := true
	for i in 31:
		rig.fall_pose(i/30., side, true, STEP)
		for shoe in rig._feet:
			grounded = grounded and shoe.global_position.is_finite() and shoe.global_position.y > .04
	_check(grounded and rig._head.global_position.y < .21, "fall keeps ankles above the road")
	var high_arm := 1 if side > 0 else 0
	var wrist := rig._elbows[high_arm].to_global(Vector3.DOWN*.36)
	var opposite := rig._shins[1-high_arm].global_position
	_check(wrist.z > .44 and absf(opposite.x) > .38 and absf(rig._head.rotation.y) > .75,
		"asymmetric final pose with bent knee, arm overhead and head turned")
	var rest := rig._head.global_transform
	rig.fall_pose(1., side, true, .5)
	_check(rest.is_equal_approx(rig._head.global_transform)
		and rig._portrait._skin.get_shader_parameter("blink") == 1.
		and rig._portrait._eye.get_shader_parameter("blink") == 1., "still with eyes closed")
	rig.animate(0., "idle", 0.)
	_check(rig._head.global_position.y > 1.3 and absf(rig._shins[0].rotation.y) < .01,
		"reused rig resets all rotations")
