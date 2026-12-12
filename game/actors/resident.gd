extends Node3D
## Articulated display rig. The kinematic capsule remains the only collision owner.

const Wardrobe := preload("res://game/actors/wardrobe.gd")
const HIP_HEIGHT := .922
const THIGH := .425
const SHIN := .405
const ANKLE := .094

var _portrait := preload("res://game/actors/portrait.gd").new()
var _hip := Node3D.new()
var _chest := Node3D.new()
var _head := Node3D.new()
var _phone := Node3D.new()
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _panels: Array[Wardrobe.Cut.JointPanel] = []
var _seated := false
var attention := 0.0
var _clock := 0.0
var _cycle := 0.0
var _pace := 0.0
var _call := 0.0
var _fear := 0.0


func build(style: int, jacket: Color) -> void:
	var outfit := Wardrobe.new(style, jacket)
	_clock = style*1.7
	scale = Vector3.ONE * [1., .966, 1.019, .954, 1.024][outfit.style]
	add_child(_hip)
	_hip.add_child(_chest)
	_chest.add_child(_head)
	_head.position = Vector3(0, .552, -.012)
	outfit.waistband(_hip)
	outfit.torso(_chest)
	_portrait.build(_head, outfit.style, jacket, outfit.skin)
	for s in [-1., 1.]:
		var thigh := _joint(_hip, Vector3(s*.091, 0, 0))
		var shin := _joint(thigh, Vector3.DOWN*THIGH)
		var foot := _joint(shin, Vector3.DOWN*SHIN)
		outfit.leg(thigh, shin, foot, s)
		_thighs.append(thigh)
		_shins.append(shin)
		_feet.append(foot)
		var shoulder := Vector3(s*(.168 if outfit.slim else .192), .421, .002)
		var arm := _joint(_chest, shoulder)
		var elbow := _joint(arm, Vector3.DOWN*.301)
		outfit.arm(arm, elbow, s)
		_arms.append(arm)
		_elbows.append(elbow)
	_elbows[1].add_child(_phone)
	_phone.position = Vector3(-.023, -.343, -.018)
	outfit.m.tab(Vector3.ZERO, Vector3(.007, .079, .039), Wardrobe.INK, Wardrobe.HIDE)
	outfit.m.bind(_phone, "Phone")
	_panels = outfit.m.panels
	animate(0, "idle", 0)


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint


func animate(speed: float, mode: String, delta: float) -> void:
	_clock += delta
	_portrait.animate(_clock, attention)
	if mode == "seated_driver" or mode == "seated_passenger":
		_sit(mode == "seated_driver")
		return
	if _seated:
		_seated = false
		for thigh in _thighs:
			thigh.visible = true
	_pace = lerpf(_pace, speed, 1 - exp(-21.0*delta))
	_fear = move_toward(_fear, 1.0 if mode == "flee" else 0.0, delta*5.)
	_call = move_toward(_call, 1.0 if mode == "report" else 0.0, delta*4.)
	var active := smoothstep(.02, 1.4, _pace)
	var run := smoothstep(2., 6., _pace)
	var period := lerpf(.89, .51, smoothstep(.5, 6., _pace))
	_cycle = fposmod(_cycle + delta * active / period, 1.)
	var contact := lerpf(.50, .224, smoothstep(1.2, 7.5, _pace))
	var wave := TAU * (_cycle - contact*.5)
	var idle := sin(_clock * 1.34) * (1-active)
	var drop := lerpf(.033, .081, run) * cos(2.*wave)
	var y := HIP_HEIGHT + active * (-.048 - drop)
	_hip.position = Vector3(idle*.013 + sin(wave)*active*.019, y, 0)
	_chest.rotation = Vector3(-.025 - active*(.078+.125*run) + idle*.009,
		idle*.03 + active*.132*cos(wave), idle*.024 + active*.052*sin(wave))
	_head.rotation = Vector3(-_chest.rotation.x*.69 + .032 * cos(_clock * 1.15),
		(.135-.084*attention)*sin(_clock*.84)-_chest.rotation.y*.74+_fear*.55, idle*.044)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var t := fposmod(_cycle+i*.5, 1.)
		_plant(i, t, contact, period, active, run, y, side)
		var counter := sin(TAU*(t-.5*contact))
		var swing := (.39+.4*run)*active*counter
		var curl := .23 + active*(.45+.80*run) + _fear*.3
		var arm_angle := swing - curl*.46 + idle*.054
		var elbow_angle := curl + swing*.24
		_arms[i].rotation = Vector3(arm_angle, -.13*side, side*(.115+.073*active))
		_elbows[i].rotation = Vector3(elbow_angle, 0, side*-.093)
	_phone.visible = _call > .45
	if _call > 0.0:
		_hold_phone()
	_dress()


func _dress() -> void:
	# Finish the pose in the same tick. A render between physics and idle
	# callbacks must not see the previous knee angle above the current shoe.
	for panel in _panels:
		panel.sync_pose()


# The seat locates the hip. Legs are hidden in the opaque lower cabin.
func _sit(driver: bool) -> void:
	if not _seated:
		_seated = true
		_pace = 0.
		_call = 0.
		_fear = 0.
		_hip.position = Vector3.ZERO
		_phone.visible = false
		for i in 2:
			var side := -1. if i == 0 else 1.
			_thighs[i].visible = false
			_arms[i].rotation = Vector3(.46 if driver else .1, 0, .08*side)
			_elbows[i].rotation = Vector3(1.96 if driver else 1.48, -.15*side, -.25*side)
		_dress()
	_chest.rotation = Vector3(.055 if driver else .1, 0, 0)
	_head.rotation = Vector3(-.058 + .018*sin(_clock*1.25), .06*sin(_clock*.86), 0)


func _hold_phone() -> void:
	# Bend the elbow in front of the chest. Aim the palm at the right ear.
	var arm := _arms[1]
	var elbow := _elbows[1]
	var ear := _head.transform * Vector3(.133, .05, -.033)
	var target := ear - arm.position
	var distance := target.length()
	var forward := target.normalized()
	var side := Vector3(.38, 0, -1).slide(forward).normalized()
	var reach := (.301*.301 + distance*distance - .343*.343) / (2.*distance)
	var bend := forward*reach + side*sqrt(maxf(.301*.301-reach*reach, 0))
	var upper := Quaternion(Vector3.DOWN, bend.normalized())
	var y := (bend-target).normalized()
	var x := Vector3.RIGHT.slide(y).normalized()
	var lower := Basis(x, y, x.cross(y)).get_rotation_quaternion()
	arm.quaternion = arm.quaternion.slerp(upper, _call)
	elbow.quaternion = elbow.quaternion.slerp(upper.inverse()*lower, _call)
	_phone.quaternion = lower.inverse()


func _plant(i: int, phase: float, contact: float, period: float, active: float,
		run: float, height: float, side: float) -> void:
	# The foot tracks backwards at ground speed, then the knee folds to lift it.
	var reach := minf(.421, .5*_pace*period*contact)
	var progress := clampf((phase-contact)/(1.-contact), 0., 1.)
	var z := reach*(phase/contact*2.-1.) if phase < contact else reach*cos(PI*progress)
	var lift := sin(PI*progress) * active * (.13+run*.25)
	z += (1.-active)*.026*side + lift*.49
	var vertical := height - ANKLE - lift
	var distance := clampf(Vector2(vertical, z).length(), .1, THIGH+SHIN-.00001)
	var upper := atan2(-z, vertical) + acos(clampf(
		(THIGH*THIGH + distance*distance - SHIN*SHIN)/(2.*distance*THIGH), -1., 1.))
	var lower := -acos(clampf(
		(distance*distance - THIGH*THIGH - SHIN*SHIN)/(2.*THIGH*SHIN), -1., 1.))
	_thighs[i].rotation = Vector3(upper, 0, side*.022)
	_shins[i].rotation.x = lower
	_feet[i].rotation = Vector3(-upper-lower-lift*2.4, -.105*side, -side*.022)
