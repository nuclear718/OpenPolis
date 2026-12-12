extends RefCounted
## Body-local impact model, independent of the rendering and Jolt callbacks.
## Local -Z is the nose, -X the driver's left. A door hit can reach an adjacent
## fender. A broad, flat contact should fold both sides of the same bumper.

enum Zone { FRONT_LEFT, FRONT_RIGHT, LEFT, RIGHT, REAR_LEFT, REAR_RIGHT }
enum Stage { INTACT, SCUFFED, DENTED, CRIPPLED, WRECKED }

var zones := PackedFloat32Array([0., 0., 0., 0., 0., 0.])
var wear := 0.
var stage := Stage.INTACT


func strike(point: Vector3, normal: Vector3, spec: Dictionary, strength: float, limits: Dictionary) -> bool:
	if strength < limits.scuff or stage == Stage.WRECKED:
		return false
	var x := clampf(point.x * 2. / spec.width, -1., 1.)
	var z := clampf(point.z * 2. / spec.length, -1., 1.)
	var end := Zone.FRONT_LEFT if z < 0. else Zone.REAR_LEFT
	var side := Zone.LEFT if x < 0. else Zone.RIGHT
	var damage := clampf(.09 + .95 * inverse_lerp(limits.scuff, limits.total, strength), .09, 1.)
	var right := smoothstep(-.74, .74, x)
	# A glancing blow down the doors transfers some load into the near arch.
	# A corner hit carries both longitudinal and transverse deformation.
	var end_load := smoothstep(.42, .94, absf(z))
	var flank := clampf(absf(normal.x), 0., 1.)
	var bumper := maxf(end_load * (1. - .38 * flank), absf(normal.z) * smoothstep(.24, .7, absf(z)))
	var door := maxf(flank * (1. - .52 * end_load), (1. - end_load) * absf(x))
	var scale := damage / maxf(.1, maxf(door, bumper))
	_add(end, scale * bumper * minf(1., 2. * (1. - right)))
	_add(end + 1, scale * bumper * minf(1., 2. * right))
	_add(side, scale * door)
	wear = minf(1., wear + damage)
	if wear >= 1. or Array(zones).max() >= .93:
		stage = Stage.WRECKED
	elif wear >= .60:
		stage = Stage.CRIPPLED
	elif wear >= .30:
		stage = Stage.DENTED
	else:
		stage = Stage.SCUFFED
	return true


func _add(index: int, amount: float) -> void:
	zones[index] = minf(1., zones[index] + amount)
