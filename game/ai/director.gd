extends Node
## One pending conversation per character. The world owns all side effects.

signal decided(npc_id: String, action: String, payload: Dictionary)

const Protocol := preload("res://game/ai/tool_protocol.gd")
const Language := preload("res://game/core/language.gd")
# The input language can differ from the selected language for replies.
const INTENTS := {
	"report": ["police", "report", "報警", "报警", "警察", "通報"],
	"flee": ["run away", "get away", "flee", "快跑", "快逃", "逃跑", "閃開", "逃げ", "どいて"],
	"follow": [
		"ride", "follow", "hop in", "come with me", "上車", "搭車", "跟我", "同行",
		"乗って", "乗る", "乗ろう", "一緒に", "ついてきて", "ついて来て",
	],
	"offer_quest": [
		"job", "work", "quest", "delivery", "任務", "委託", "工作", "幫忙",
		"仕事", "依頼", "配達", "手伝",
	],
}
const REPLIES := {
	"follow": {"en": "Save me a seat!", "zh_TW": "等我一下，留個位子！", "ja": "待って！席を空けといてね。"},
	"report": {"en": "I've called the police!", "zh_TW": "我已經報警了！", "ja": "警察に通報したよ！"},
	"flee": {"en": "Watch out!", "zh_TW": "小心！快閃！", "ja": "危ない！逃げて！"},
}
const MODES := {
	"offline": {"en": "Offline", "zh_TW": "離線", "ja": "オフライン"},
	"online": {"en": "AI", "zh_TW": "連線 AI", "ja": "AI接続"},
	"fallback": {"en": "Fallback", "zh_TW": "AI 備援", "ja": "代替応答"},
}

var _people := {}
var _jobs := {}
var _pending := {}
var _url := ""
var _model := ""
var _failed := false


func setup(npcs: Array, quests: Array) -> void:
	for id in _pending.keys():
		cancel(id)
	_people.clear()
	_jobs.clear()
	for quest in quests:
		_jobs[quest.id] = quest
	for npc in npcs:
		if _jobs.has(npc.quest_id):
			_people[npc.id] = npc

	_url = OS.get_environment("OPENPOLIS_AI_URL").strip_edges()
	_model = OS.get_environment("OPENPOLIS_AI_MODEL").strip_edges()
	_failed = false
	if _url.is_empty() and _model.is_empty():
		return
	# Keep plain HTTP on the loopback interface. Disallow userinfo and query strings.
	var endpoint := RegEx.create_from_string(
		"^(https://[A-Za-z0-9.-]+|http://(127[.]0[.]0[.]1|localhost))"
		+ "(:[0-9]{1,5})?(/[A-Za-z0-9_.-]+)*/chat/completions$"
	)
	if _model.is_empty() or endpoint.search(_url) == null:
		_url = ""
		_failed = true


func is_online() -> bool:
	return not _url.is_empty() and not _failed


func mode_label(locale: String = "en") -> String:
	if _failed:
		return Language.pick(MODES.fallback, locale)
	return Language.pick(MODES.online if is_online() else MODES.offline, locale)


func cancel(npc_id: String) -> void:
	if _pending.has(npc_id):
		var http: HTTPRequest = _pending[npc_id]
		_pending.erase(npc_id)
		http.cancel_request()
		http.queue_free()


func request(npc_id: String, event: String, message: String, context: Dictionary) -> void:
	if not _people.has(npc_id) or event not in ["chat", "ask_ride", "ask_job", "danger", "witness"]:
		return
	cancel(npc_id)
	var npc: Dictionary = _people[npc_id]
	var quest: Dictionary = _jobs[npc.quest_id]
	var locale := Language.normalize(str(context.get("locale", "en")))
	var line := message.left(240).strip_escapes().strip_edges()
	var fallback := _local(npc, quest, event, line, locale)
	# Hazards preempt any outstanding conversation and never wait for a model.
	if _url.is_empty() or event in ["danger", "witness"]:
		_publish(npc_id, fallback)
		return

	var headers := PackedStringArray(["Content-Type: application/json"])
	var key := OS.get_environment("OPENPOLIS_AI_KEY")
	if key != key.strip_escapes():
		_failed = true
		_publish(npc_id, fallback)
		return
	if not key.is_empty():
		headers.append("Authorization: Bearer " + key)

	var http := HTTPRequest.new()
	http.timeout = 8.0
	http.body_size_limit = 16384
	http.max_redirects = 0
	add_child(http)
	_pending[npc_id] = http
	http.request_completed.connect(_on_response.bind(http, npc_id, event, fallback), CONNECT_ONE_SHOT)
	var body := Protocol.encode(_model, npc, quest, event, line, locale)
	if http.request(_url, headers, HTTPClient.METHOD_POST, body) != OK:
		cancel(npc_id)
		_failed = true
		_publish(npc_id, fallback)


func _on_response(
	result: int, code: int, _headers: PackedStringArray, body: PackedByteArray,
	http: HTTPRequest, npc_id: String, event: String, fallback: Dictionary
) -> void:
	if _pending.get(npc_id) != http:
		return
	_pending.erase(npc_id)
	http.queue_free()
	var choice := {}
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		choice = Protocol.decode(body.get_string_from_utf8(), event)
	_failed = choice.is_empty()
	_publish(npc_id, fallback if _failed else choice)


func _publish(npc_id: String, choice: Dictionary) -> void:
	var payload := {"say": choice.say}
	if choice.action == "offer_quest":
		# No remote coordinates, arbitrary quest IDs or rewards can cross this boundary.
		payload.quest_id = _people[npc_id].quest_id
	decided.emit(npc_id, choice.action, payload)


func _intent(line: String) -> String:
	for action in INTENTS:
		for phrase in INTENTS[action]:
			if line.contains(phrase):
				return action
	return "say"


func _local(
	npc: Dictionary, quest: Dictionary, event: String, line: String, locale: String
) -> Dictionary:
	var actions := {"ask_job": "offer_quest", "ask_ride": "follow", "danger": "flee", "witness": "report"}
	var action: String = actions[event] if actions.has(event) else _intent(line.to_lower())
	var reply: Dictionary = REPLIES.get(action, npc.greeting)
	if action == "offer_quest":
		reply = quest.description
	return {"action": action, "say": Language.pick(reply, locale)}
