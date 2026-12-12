extends RefCounted
## Validate all files and cross-file references before the scene builds anything.

const Language := preload("res://game/core/language.gd")
const Route := preload("res://game/traffic/routes.gd")
const FILES := ["district", "session", "vehicle", "quests", "npcs", "crowd", "traffic", "shops"]
const SHOP_TYPES := ["cafe", "market", "workshop", "garage", "bar", "bakery", "florist", "records", "photo", "surf"]
const UPGRADES := ["turbo", "grip", "lagoon"]
const VEHICLE_RANGES := {
	"mass_kg": [100, 10000],
	"drive": {
		"top_speed_kph": [1, 500], "reverse_speed_kph": [1, 300],
		"acceleration": [0.01, 100], "braking": [0.01, 100],
		"coast_deceleration": [0.01, 100], "handbrake_deceleration": [0.01, 100],
	},
	"steering": {
		"lock_degrees": [1, 89], "response": [0.01, 100], "speed_falloff": [0.01, 200],
		"grip": [0.01, 100], "corner_response": [0.01, 100], "slide_grip": [0.01, 100],
		"slide_recovery": [0.01, 100], "yaw_assist": [0.01, 100],
	},
	"suspension": {
		"ride_height": [0.32, 3], "travel": [0.01, 2],
		"spring_rate": [1, 1e6], "damping": [1, 1e5],
	},
}
const SESSION_RANGES := {
	"heading_degrees": [-360, 360], "interaction_radius": [0.1, 100],
	"walk_speed": [0.1, 30], "run_speed": [0.1, 50], "alert_seconds": [0.1, 3600],
	"danger_speed_kph": [0, 500], "danger_radius": [0.1, 100], "witness_radius": [0.1, 500],
	"report_impact_mps": [0.1, 100],
}


static func load_all() -> Dictionary:
	var data := {}
	for key in FILES:
		var path := "res://data/%s.json" % key
		var file := FileAccess.open(path, FileAccess.READ)
		if not file:
			push_error("%s: %s" % [path, error_string(FileAccess.get_open_error())])
			return {}
		var json := JSON.new()
		if json.parse(file.get_as_text()) != OK:
			push_error("%s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
			return {}
		data[key] = json.data
	var issue := validate(data)
	if not issue.is_empty():
		push_error("res://data/" + issue)
		return {}
	return data


static func validate(data: Dictionary) -> String:
	for key in FILES:
		if key in ["npcs", "quests", "shops"]:
			if not data.get(key) is Array or data[key].is_empty():
				return key + ".json: expected a nonempty array"
		elif not data.get(key) is Dictionary:
			return key + ".json: expected an object"

	var issue := _district(data.district)
	if not issue.is_empty():
		return "district.json" + issue
	issue = _vehicle(data.vehicle)
	if not issue.is_empty():
		return "vehicle.json" + issue
	issue = _session(data.session, data.district)
	if not issue.is_empty():
		return "session.json" + issue
	issue = _crowd(data.crowd)
	if not issue.is_empty():
		return "crowd.json" + issue
	issue = _traffic(data.traffic, data.district)
	if not issue.is_empty():
		return "traffic.json" + issue
	issue = _shops(data.shops, data.district)
	if not issue.is_empty():
		return "shops.json" + issue
	return _people_and_jobs(data)


static func _shops(shops: Array, district: Dictionary) -> String:
	# District validation already guarantees a building at each cell and corner.
	var last: int = district.axes.size() - 2
	var sites := {}
	var ids := {}
	var names := {}
	for i in shops.size():
		var path := "[%d]" % i
		var shop: Variant = shops[i]
		if not shop is Dictionary or shop.get("id") not in SHOP_TYPES:
			return path + ".id: unknown shop type"
		if ids.has(shop.id):
			return path + ".id: duplicate shop " + shop.id
		ids[shop.id] = true
		var issue := _translated(shop, ["name"])
		if issue.is_empty() and shop.has("accent"):
			issue = _fields(shop, [], ["accent"])
		if not issue.is_empty():
			return path + issue
		var cell: Variant = shop.get("cell")
		if not cell is Array or cell.size() != 2 or not _integer(cell[0], 0, last) or not _integer(cell[1], 0, last):
			return path + ".cell: expected [column, row] inside the grid"
		if not _integer(shop.get("corner"), 0, 3):
			return path + ".corner: expected an integer from 0 to 3"
		var site := Vector3i(int(cell[0]), int(cell[1]), int(shop.corner))
		if sites.has(site):
			return path + ".corner: building already occupied by " + sites[site]
		sites[site] = shop.id
		if not shop.get("items") is Array or shop.items.is_empty() or shop.items.size() > 3:
			return path + ".items: expected 1 to 3 listings"
		var listed := {}
		for j in shop.items.size():
			var prefix := path + ".items[%d]" % j
			var item: Variant = shop.items[j]
			if not item is Dictionary:
				return prefix + ": expected an object"
			issue = _fields(item, ["id"])
			if issue.is_empty():
				issue = _translated(item, ["name"])
			if not issue.is_empty():
				return prefix + issue
			if listed.has(item.id):
				return prefix + ".id: duplicate item " + item.id
			listed[item.id] = true
			if names.has(item.id) and names[item.id] != item.name:
				return prefix + ".name: conflicting names for " + item.id
			names[item.id] = item.name
			if not _integer(item.get("buy"), 2, 1000000):
				return prefix + ".buy: expected an integer from 2 to 1000000"
			if not _integer(item.get("sell"), 1, int(item.buy) - 1):
				return prefix + ".sell: expected a positive integer below buy price"
			if not _integer(item.get("stock"), 0, 999):
				return prefix + ".stock: expected an integer from 0 to 999"
			if not item.get("starter", false) is bool:
				return prefix + ".starter: expected a boolean"
			# Each upgrade is either in the garage or fitted to the one player car.
			if (item.id in UPGRADES) != (shop.id == "garage"):
				return prefix + ".id: upgrades belong exclusively to the garage"
			if shop.id == "garage" and (item.stock != 1 or item.get("starter", false)):
				return prefix + ": the garage must hold exactly one of each upgrade"
	return ""


static func _traffic(t: Dictionary, district: Dictionary) -> String:
	var issue := _ranges(t, {
		"lane_offset":[1.8, district.road_width * .5 - 1.5],
		"signals":{"green":[4,90], "amber":[1,8], "clearance":[.5,10]},
		"impact":{"scuff":[.5,10], "total":[2,60]},
	})
	if not issue.is_empty():
		return issue
	if t.impact.total <= t.impact.scuff:
		return ".impact.total: must exceed scuff"
	issue = _translated(t, ["horn"])
	if not issue.is_empty():
		return issue
	if not t.get("notices") is Dictionary:
		return ".notices: expected localized vehicle conditions"
	issue = _translated(t.notices, ["scuffed", "dented", "crippled", "wrecked"])
	if not issue.is_empty():
		return ".notices" + issue
	if not t.get("models") is Dictionary:
		return ".models: expected vehicle profiles"
	for kind in t.models:
		var spec: Variant = t.models[kind]
		var prefix := ".models." + str(kind)
		if kind not in ["sedan", "taxi", "van", "bus"] or not spec is Dictionary:
			return prefix + ": unknown model or invalid profile"
		issue = _ranges(spec, {"length":[3.8,10], "height":[1.25,3.6], "width":[1.6,2.6],
			"mass_kg":[600,12000], "acceleration":[.5,6]})
		if not issue.is_empty():
			return prefix + issue
		if not spec.get("colors") is Array or spec.colors.is_empty():
			return prefix + ".colors: expected a palette"
		for color in spec.colors:
			if not _fields({"paint":color}, [], ["paint"]).is_empty():
				return prefix + ".colors: expected #RRGGBB"
	if not t.get("routes") is Array or t.routes.size() > 48:
		return ".routes: expected up to 48 circuits"
	var starts: Array[Vector3] = []
	for i in t.routes.size():
		var loop: Variant = t.routes[i]
		var path := ".routes[%d]" % i
		if not loop is Dictionary or not loop.get("corners") is Array or not Route.valid(
				district.axes, t.lane_offset, loop.corners, district.road_width):
			return path + ".corners: expected a connected circuit on the district grid"
		var route := Route.new()
		route.build(district.axes, t.lane_offset, loop.corners, district.road_width)
		if not loop.get("vehicles") is Array:
			return path + ".vehicles: expected vehicle list"
		for j in loop.vehicles.size():
			var entry: Variant = loop.vehicles[j]
			var index := path + ".vehicles[%d]" % j
			if not entry is Array or entry.size() != 3 or not entry[0] is String or not t.models.has(entry[0]):
				return index + ": expected [model, metres, km/h]"
			if not _number(entry[1], 0., route.length) or not _number(entry[2], 8., 60.):
				return index + ": check distance around circuit and speed (8–60 km/h)"
			var point: Vector3 = route.sample(entry[1]).position
			for other in starts:
				if point.distance_squared_to(other) < 36.:
					return index + ": overlapping traffic spawns"
			starts.append(point)
			if starts.size() > 48:
				return index + ": limit traffic to 48 vehicles"
	return ""


static func _crowd(c: Dictionary) -> String:
	if not _integer(c.get("count"), 0, 40):
		return ".count: expected 0 to 40 pedestrians"
	if not _integer(c.get("seed"), 0, 2147483647):
		return ".seed: expected a nonnegative 32-bit integer"
	var issue := _ranges(c, {"walk_speed": [.1, 3], "run_speed": [.1, 9], "run_chance": [0, 1],
		"injury_speed": [.1, 20], "fatal_speed": [.2, 100]})
	if not issue.is_empty():
		return issue
	if c.run_speed <= c.walk_speed:
		return ".run_speed: must exceed walk_speed"
	if c.fatal_speed <= c.injury_speed:
		return ".fatal_speed: must exceed injury_speed"
	if not c.get("colors") is Array or c.colors.is_empty():
		return ".colors: expected a palette"
	for color in c.colors:
		if not _fields({"dye":color}, [], ["dye"]).is_empty():
			return ".colors: expected #RRGGBB"
	return _translated(c, ["injured", "dead"])


static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= low and value <= high


# JSON parses even whole numbers as floats.
static func _integer(value: Variant, low: int, high: int) -> bool:
	return _number(value, low, high) and floorf(value) == value


static func _ranges(obj: Dictionary, rules: Dictionary) -> String:
	for key in rules:
		var rule: Variant = rules[key]
		var value: Variant = obj.get(key)
		if rule is Dictionary:
			if not value is Dictionary:
				return ".%s: expected an object" % key
			var issue := _ranges(value, rule)
			if not issue.is_empty():
				return "." + key + issue
		elif not _number(value, rule[0], rule[1]):
			return ".%s: expected a number in [%s, %s]" % [key, rule[0], rule[1]]
	return ""


static func _fields(obj: Dictionary, texts: Array, colors: Array = []) -> String:
	for key in texts:
		if not obj.get(key) is String or obj[key].strip_edges().is_empty():
			return ".%s: expected nonempty text" % key
	for key in colors:
		var value: Variant = obj.get(key)
		if not value is String or value.length() != 7 or not value.begins_with("#") or not Color.html_is_valid(value):
			return ".%s: expected #RRGGBB" % key
	return ""


static func _translated(obj: Dictionary, keys: Array) -> String:
	for key in keys:
		var captions: Variant = obj.get(key)
		if not captions is Dictionary:
			return ".%s: expected a translation object" % key
		var issue := _fields(captions, Language.CODES)
		if not issue.is_empty():
			return "." + key + issue
	return ""


static func _on_road(x: float, z: float, district: Dictionary, margin := 0.0) -> bool:
	var half: float = district.road_width / 2.0 - margin
	var limit: float = district.axes.back() + half
	if absf(x) > limit or absf(z) > limit:
		return false
	for axis in district.axes:
		if absf(axis - x) <= half or absf(axis - z) <= half:
			return true
	return false


static func _point(value: Variant, district: Dictionary, road: bool, margin := 0.0) -> bool:
	if not value is Array or value.size() != 3:
		return false
	var limit: float = district.axes.back() + district.road_width / 2.0
	if not _number(value[0], -limit, limit) or not _number(value[2], -limit, limit):
		return false
	if not _number(value[1], 0, 1):
		return false
	return not road or _on_road(value[0], value[2], district, margin)


static func _district(d: Dictionary) -> String:
	if not _integer(d.get("seed"), -2147483648, 2147483647):
		return ".seed: expected a 32-bit integer"
	var issue := _ranges(d, {"road_width": [12, 32], "sidewalk_width": [3.5, 8]})
	if issue.is_empty():
		issue = _translated(d, ["hotel_sign"])
	if not issue.is_empty():
		return issue
	if not d.get("axes") is Array or d.axes.size() < 2 or d.axes.size() > 17:
		return ".axes: expected 2 to 17 road positions"
	for i in d.axes.size():
		if not _number(d.axes[i], -2000, 2000):
			return ".axes[%d]: expected a finite position within 2000 m" % i
		if i > 0 and d.axes[i] - d.axes[i - 1] < 96:
			return ".axes[%d]: roads must increase with at least 96 m spacing" % i
	if d.axes.front() != -d.axes.back():
		return ".axes: center the outermost roads on the origin"
	issue = _ranges(d, {"ramp": {
		"x": [-2000, 2000], "z": [-2000, 2000],
		"width": [2, d.road_width], "length": [2, 64], "height": [0.1, 12],
	}})
	if not issue.is_empty():
		return issue
	for sign_x in [-1, 1]:
		for sign_z in [-1, 1]:
			var x: float = d.ramp.x + sign_x * d.ramp.width / 2.0
			var z: float = d.ramp.z + sign_z * d.ramp.length / 2.0
			if not _on_road(x, z, d):
				return ".ramp: place the entire ramp on asphalt"
	var side: int = d.axes.size() - 1
	if not d.get("blocks") is Array or d.blocks.size() != side * side:
		return ".blocks: expected %d blocks, one per cell" % (side * side)
	var seen := {}
	for i in d.blocks.size():
		var prefix := ".blocks[%d]" % i
		var block: Variant = d.blocks[i]
		if not block is Dictionary:
			return prefix + ": expected an object"
		issue = _fields(block, ["style"], ["wall", "accent"])
		if issue.is_empty():
			issue = _translated(block, ["sign"])
		if not issue.is_empty():
			return prefix + issue
		if block.style not in ["market", "flats", "hotel", "studio"]:
			return prefix + ".style: unknown building style"
		var cell: Variant = block.get("cell")
		if not cell is Array or cell.size() != 2 or not _integer(cell[0], 0, side - 1) or not _integer(cell[1], 0, side - 1):
			return prefix + ".cell: expected [column, row] inside the grid"
		var index := Vector2i(int(cell[0]), int(cell[1]))
		if seen.has(index):
			return prefix + ".cell: duplicate cell " + str(index)
		seen[index] = true
		if not _integer(block.get("corner"), 0, 3):
			return prefix + ".corner: expected an integer from 0 to 3"
		if not block.get("floors") is Array or block.floors.size() != 4:
			return prefix + ".floors: expected four floor counts"
		for count in block.floors:
			if not _integer(count, 1, 32):
				return prefix + ".floors: expected integers in [1, 32]"
		if block.has("tower_floors"):
			if not block.tower_floors is Array or block.tower_floors.size() != 4:
				return prefix + ".tower_floors: expected four floor counts"
			for count in block.tower_floors:
				if not _integer(count, 0, 32):
					return prefix + ".tower_floors: expected integers in [0, 32]"
	return ""


static func _vehicle(car: Dictionary) -> String:
	var issue := _fields(car, ["name"], ["paint", "stripe"])
	return _ranges(car, VEHICLE_RANGES) if issue.is_empty() else issue


static func _session(session: Dictionary, district: Dictionary) -> String:
	var issue := _translated(session, ["district"])
	if not issue.is_empty():
		return issue
	if not _point(session.get("spawn"), district, true, 2.3):
		return ".spawn: expected [x, y, z] on a road with room for the car"
	var ramp: Dictionary = district.ramp
	if (
		absf(session.spawn[0] - ramp.x) < ramp.width / 2.0 + 2.3
		and absf(session.spawn[2] - ramp.z) < ramp.length / 2.0 + 2.3
	):
		return ".spawn: keep the car clear of the ramp"
	issue = _ranges(session, SESSION_RANGES)
	if not issue.is_empty():
		return issue
	if session.run_speed < session.walk_speed:
		return ".run_speed: must be at least walk_speed"
	return ""


static func _people_and_jobs(data: Dictionary) -> String:
	var jobs := {}
	for i in data.quests.size():
		var path := "quests.json[%d]" % i
		var job: Variant = data.quests[i]
		if not job is Dictionary:
			return path + ": expected an object"
		var issue := _fields(job, ["id"])
		if issue.is_empty():
			issue = _translated(job, ["title", "description"])
		if not issue.is_empty():
			return path + issue
		if jobs.has(job.id):
			return path + ".id: duplicate " + job.id
		jobs[job.id] = true
		if not job.get("trigger") is String or job.trigger != "arrive":
			return path + ".trigger: expected arrive"
		if not _point(job.get("target"), data.district, true):
			return path + ".target: expected [x, y, z] on a road"
		if not _integer(job.get("reward"), 0, 1000000):
			return path + ".reward: expected a nonnegative integer up to 1000000"
		if not _number(job.get("radius"), 0.5, 100):
			return path + ".radius: expected a number in [0.5, 100]"
	var people := {}
	for i in data.npcs.size():
		var path := "npcs.json[%d]" % i
		var npc: Variant = data.npcs[i]
		if not npc is Dictionary:
			return path + ": expected an object"
		var issue := _fields(npc, ["id", "quest_id"], ["color"])
		if issue.is_empty():
			issue = _translated(npc, ["name", "persona", "greeting"])
		if not issue.is_empty():
			return path + issue
		if people.has(npc.id):
			return path + ".id: duplicate " + npc.id
		people[npc.id] = true
		if not jobs.has(npc.quest_id):
			return path + ".quest_id: unknown quest " + npc.quest_id
		if not _point(npc.get("position"), data.district, false):
			return path + ".position: expected [x, y, z] within district limits"
	return ""
