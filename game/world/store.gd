extends Node3D
## Shop-local coordinates: the centre of the doorway is the origin, -Z is inside.

signal damaged(stage: int, strength: float, shattered: bool)

const Car := preload("res://game/vehicle/car.gd")
const WIDTH := 14.
const DEPTH := 12.
const HEIGHT := 4.2
const GLASS_LAYER := 16
const SHATTERED := 2
const CLOSED := 5

var profile: Dictionary
var stage := 0
var interior := preload("res://game/world/shop.gd").new()
var _glass := StaticBody3D.new()
var _pending := 0.
var _cooldown := 0.
var _breaching := false


func setup(data: Dictionary, accent: Color, kit = null) -> void:
	profile = data
	name = data.id
	add_child(interior)
	interior.setup(profile, accent, kit)
	_glass.collision_layer = 1 | GLASS_LAYER
	_glass.collision_mask = 0
	add_child(_glass)
	# Only the garage has a centre passage wide enough to admit the Sol.
	var door := 2. * interior.door_half
	for side in [-1., 1.]:
		var pane := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3((WIDTH - door) * .5, 3.2, .15)
		pane.shape = shape
		pane.position = Vector3(side * (WIDTH + door) * .25, 1.6, 0.)
		_glass.add_child(pane)


func contains(at: Vector3) -> bool:
	var p := to_local(at)
	return absf(p.x) < WIDTH/2 and p.z < -.1 and p.z > -DEPTH and p.y > -.25 and p.y < HEIGHT


func near_entrance(at: Vector3) -> bool:
	var p := to_local(at)
	return absf(p.x) < WIDTH/2 + 2. and p.z >= -.1 and p.z < 14. and absf(p.y) < HEIGHT


## Collapse all points on a contact manifold before changing the scene tree.
func record_hit(body: StaticBody3D, at: Vector3, closing: float) -> void:
	if stage == CLOSED or _cooldown > 0. or _breaching:
		return
	var p := to_local(at)
	if p.y < .1 or p.y > HEIGHT or absf(p.x) > WIDTH/2 + .1 or p.z < -DEPTH-.1 or p.z > .25:
		return
	# Shelving and panes are our children. The room walls belong to the block.
	if is_ancestor_of(body) or absf(p.x) > WIDTH/2 - .1 or p.z < -DEPTH+.1:
		_pending = maxf(_pending, closing)


func advance(car: Car, dt: float) -> void:
	_cooldown = maxf(0., _cooldown - dt)
	var incoming := -global_basis.z.dot(car.linear_velocity)
	# A single run can take several seconds to reach the back counter.
	# Rearm when the chassis has stopped, turned away or left the room.
	if _breaching and (incoming < .5 or to_local(car.global_position).z > 3.):
		_breaching = false
	if _cooldown > 0. or _breaching or stage == CLOSED:
		return
	var strength := _pending
	_pending = 0.
	if stage < SHATTERED and global_position.distance_squared_to(car.global_position) < 100.:
		# Predict a breach with the actual chassis, not a proximity trigger.
		if incoming >= 1.8 and stage + _severity(incoming) >= SHATTERED and car.approaching(_glass, GLASS_LAYER, dt):
			strength = maxf(strength, incoming)
			car.linear_velocity += global_basis.z * incoming * .26
	var change := _severity(strength)
	if change == 0:
		return
	var before := stage
	stage = mini(CLOSED, stage + change)
	var shattered := before < SHATTERED and stage >= SHATTERED
	if shattered:
		_glass.collision_layer = 0
		_breaching = true
	_cooldown = .4
	interior.set_damage(stage)
	damaged.emit(stage, strength, shattered)


static func _severity(speed: float) -> int:
	# Normal component in m/s. A grazing pass cannot level a shop.
	if speed >= 20.: return 5
	if speed >= 14.: return 4
	if speed >= 9.: return 3
	if speed >= 5.: return 2
	if speed >= 1.8: return 1
	return 0
