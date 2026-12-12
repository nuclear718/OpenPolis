extends RefCounted
## Shared tire, machined rim and ventilated disc. Rotate the complete assembly.

const Panels = preload("res://game/vehicle/panels.gd")
const SIDEWALL := Color("22262b")
const TREAD := Color("15191c")
const RIM := Color("ccaa79")
const POLISHED := Color("d9dddc")
const HUB := Color("343c44")


static func build(radius: float, paint: Color) -> MeshInstance3D:
	var mesh := Panels.new()
	mesh.lathe([Vector2(-0.131,0.0),Vector2(-0.133,0.289),Vector2(-0.121,0.33),
		Vector2(-0.101,radius),Vector2(0.101,radius),Vector2(0.121,0.33),
		Vector2(0.137,0.306),Vector2(0.14,0.278),Vector2(0.134,0.236),
		Vector2(0.122,0.216)],SIDEWALL,Panels.TIRE,44)
	for i in 3:
		var x := (i-1)*0.058
		mesh.lathe([Vector2(x-0.007,radius+0.001),Vector2(x+0.007,radius+0.001)],
			TREAD,Panels.TIRE,44)
	mesh.lathe([Vector2(0.12,0.246),Vector2(0.146,0.242),Vector2(0.151,0.23),
		Vector2(0.148,0.217),Vector2(0.117,0.212)],POLISHED,Panels.CHROME,44)
	mesh.lathe([Vector2(0.119,0.215),Vector2(0.088,0.211),Vector2(0.073,0.209),
		Vector2(0.073,0.0)],HUB,Panels.SATIN,36)
	mesh.lathe([Vector2(0.079,0.177),Vector2(0.085,0.177),Vector2(0.085,0.0)],
		Color("929495"),Panels.ALLOY,32)
	mesh.lathe([Vector2(0.081,0.097),Vector2(0.091,0.097),Vector2(0.091,0.0)],HUB,Panels.ALLOY,24)
	for i in 10:
		var spoke := Basis(Vector3.RIGHT,TAU*i/10)
		var slash := spoke*Basis(Vector3.BACK,-0.15)*Basis(Vector3.RIGHT,0.085)
		mesh.box(spoke*Vector3(0.122,0.134,0.007),Vector3(0.024,0.177,0.03),RIM,Panels.ALLOY,slash)
		mesh.box(spoke*Vector3(0.135,0.137,0.001),Vector3(0.004,0.164,0.008),POLISHED,Panels.CHROME,slash)
	mesh.lathe([Vector2(0.095,0.078),Vector2(0.134,0.076),Vector2(0.139,0.048),
		Vector2(0.139,0.0)],RIM,Panels.ALLOY,20)
	mesh.lathe([Vector2(0.14,0.035),Vector2(0.146,0.03),Vector2(0.146,0)],paint,Panels.ENAMEL,16)
	for i in 5:
		var p := Vector3(0.139,0.056,0).rotated(Vector3.RIGHT,TAU*i/5)
		mesh.lathe([Vector2(0.0,0.01),Vector2(0.007,0.01),Vector2(0.007,0)],HUB,Panels.CHROME,6,p)
	var wheel := mesh.finish()
	wheel.name = "Alloy"
	return wheel
