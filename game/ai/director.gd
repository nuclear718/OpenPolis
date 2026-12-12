extends Node
## One pending conversation per character. The world owns all side effects.

signal decided(npc_id: String, action: String, payload: Dictionary)

const Protocol := preload("res://game/ai/tool_protocol.gd")
const INTENTS := {
	"report": ["報警", "报警", "police", "report"],
	"flee": ["快跑", "快逃", "逃跑", "閃開", "run away", "get away", "flee"],
	"follow": ["上車", "搭車", "跟我", "同行", "ride", "follow", "hop in", "come with me"],
	"offer_quest": ["任務", "委託", "工作", "幫忙", "job", "work", "quest", "delivery"],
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


func mode_label() -> String:
	if _failed:
		return "AI 備援"
	return "離線" if _url.is_empty() else "連線 AI"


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
	var english := str(context.get("locale", "zh-TW")).begins_with("en")
	var line := message.left(240).strip_escapes().strip_edges()
	var fallback := _local(npc, quest, event, line, english)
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
	var body := Protocol.encode(_model, npc, quest, event, line, english)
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
	npc: Dictionary, quest: Dictionary, event: String, line: String, english: bool
) -> Dictionary:
	var actions := {"ask_job": "offer_quest", "ask_ride": "follow", "danger": "flee", "witness": "report"}
	var action: String = actions[event] if actions.has(event) else _intent(line.to_lower())
	var reply: String
	match action:
		"follow":
			reply = "Save me a seat!" if english else "等我一下，留個位子！"
		"offer_quest":
			reply = quest.get("description_en", quest.description) if english else quest.description
		"report":
			reply = "I've called the police!" if english else "我已經報警了！"
		"flee":
			reply = "Watch out!" if english else "小心！快閃！"
		_:
			reply = npc.get("greeting_en", npc.name) if english else npc.get("greeting", npc.name)
	return {"action": action, "say": reply}
