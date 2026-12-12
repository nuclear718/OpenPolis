extends SceneTree

const Content := preload("res://game/core/content.gd")

var failures := 0
var cases := 0


func _initialize() -> void:
	var data := Content.load_all()
	if data.is_empty():
		quit(1)
		return
	_check(Content.validate(data).is_empty(), "shipped content")
	var low_rise := data.duplicate(true)
	for block in low_rise.district.blocks:
		block.erase("tower_floors")
	_check(Content.validate(low_rise).is_empty(), "original districts without towers still load")
	for file in Content.FILES:
		var incomplete := data.duplicate()
		incomplete.erase(file)
		_check(Content.validate(incomplete).begins_with(file + ".json"), "missing " + file)

	# Check field names as well as rejection so an author can locate the error.
	_reject(data, ["district", "axes", 2], -160, "axes[2]")
	_reject(data, ["district", "axes", 4], 250, "axes")
	_reject(data, ["district", "blocks", 3, "cell"], [0, 0], "blocks[3].cell")
	_reject(data, ["district", "blocks", 0, "floors"], [2, 3.5, 2, 1], "blocks[0].floors")
	_reject(data, ["district", "blocks", 0, "tower_floors"], [2, 10], "blocks[0].tower_floors")
	_reject(data, ["district", "blocks", 0, "tower_floors"], [0, 33, 5, 14], "blocks[0].tower_floors")
	_reject(data, ["district", "blocks", 0, "corner"], 4, "blocks[0].corner")
	_reject(data, ["district", "blocks", 1, "wall"], "#k7k7k7", "blocks[1].wall")
	_reject(data, ["district", "blocks", 1, "sign", "zh_TW"], " ", "blocks[1].sign.zh_TW")
	_reject(data, ["district", "hotel_sign"], {"en": "HOTEL", "ja": "ホテル"}, "hotel_sign.zh_TW")
	_reject(data, ["district", "ramp", "x"], 40, "ramp")
	_reject(data, ["district", "ramp", "width"], "6", "ramp.width")
	_reject(data, ["session", "spawn"], [3, "0", 10], "spawn")
	_reject(data, ["session", "spawn"], [data.district.ramp.x, 0, data.district.ramp.z], "spawn")
	_reject(data, ["session", "run_speed"], 1, "run_speed")
	_reject(data, ["session", "district"], {"en": "SUNPORT", "zh_TW": "日光港"}, "district.ja")
	_reject(data, ["session", "witness_radius"], INF, "witness_radius")
	_reject(data, ["vehicle", "drive", "top_speed_kph"], 0, "drive.top_speed_kph")
	_reject(data, ["vehicle", "steering", "speed_falloff"], NAN, "steering.speed_falloff")
	_reject(data, ["vehicle", "suspension"], null, "suspension")
	_reject(data, ["quests", 0, "target"], [60, 0, -60], "target")
	_reject(data, ["quests", 0, "trigger"], "unknown", "trigger")
	_reject(data, ["quests", 0, "trigger"], [], "trigger")
	_reject(data, ["quests", 0, "reward"], -10, "reward")
	_reject(data, ["quests", 0, "title", "en"], 0, "title.en")
	_reject(data, ["quests", 0, "description", "ja"], "", "description.ja")
	_reject(data, ["quests", 1, "id"], data.quests[0].id, "id")
	_reject(data, ["npcs", 0, "position"], [7, 3], "position")
	_reject(data, ["npcs", 0, "position"], [0, 0, 20000], "position")
	_reject(data, ["npcs", 0, "quest_id"], "_missing", "quest_id")
	_reject(data, ["npcs", 1, "id"], data.npcs[0].id, "id")
	_reject(data, ["npcs", 0, "persona"], " ", "persona")
	_reject(data, ["npcs", 0, "name", "en"], null, "name.en")
	_reject(data, ["npcs", 0, "persona", "zh_TW"], false, "persona.zh_TW")
	_reject(data, ["npcs", 0, "greeting", "ja"], "  ", "greeting.ja")
	_reject(data, ["npcs", 0], false, "[0]")
	_reject(data, ["crowd", "count"], 12.5, "count")
	_reject(data, ["crowd", "colors"], ["navy"], "colors")
	_reject(data, ["crowd", "run_speed"], .5, "run_speed")
	_reject(data, ["crowd", "fatal_speed"], data.crowd.injury_speed, "fatal_speed")
	_reject(data, ["crowd", "injured", "zh_TW"], "", "injured.zh_TW")
	_reject(data, ["traffic", "routes", 0, "corners", 1], [3, 2], "routes[0].corners")
	_reject(data, ["traffic", "routes", 0, "vehicles", 1], ["bus", 12, 35], "overlapping")
	_reject(data, ["traffic", "routes", 0, "vehicles", 1], ["taxi", 55, -7], "vehicles[1]")
	_reject(data, ["traffic", "routes", 0, "vehicles", 1], ["tram", 55, 35], "vehicles[1]")
	_reject(data, ["traffic", "models", "bus", "colors"], ["teal"], "bus.colors")
	_reject(data, ["traffic", "notices", "wrecked", "ja"], " ", "wrecked.ja")
	_reject(data, ["traffic", "impact", "scuff"], 0., "scuff")
	_reject(data, ["traffic", "signals", "green"], -10., "green")
	var quiet := data.duplicate(true)
	quiet.traffic.routes = []
	_check(Content.validate(quiet).is_empty(), "traffic can be turned off")
	print("Content tests: %d cases, %d failures" % [cases, failures])
	quit(1 if failures else 0)


func _reject(data: Dictionary, path: Array, bad_value: Variant, field: String) -> void:
	var altered := data.duplicate(true)
	var parent: Variant = altered
	for key in path.slice(0, -1):
		parent = parent[key]
	parent[path.back()] = bad_value
	var issue := Content.validate(altered)
	_check(issue.begins_with(path[0] + ".json") and issue.contains(field), str(path) + " got " + issue)


func _check(ok: bool, label: String) -> void:
	cases += 1
	if not ok:
		failures += 1
		push_error(label)
