extends SceneTree
## No provider, key or network access needed. HTTP stays on a random loopback port.

const Director := preload("res://game/ai/director.gd")
const Protocol := preload("res://game/ai/tool_protocol.gd")
const URL := "OPENPOLIS_AI_URL"
const MODEL := "OPENPOLIS_AI_MODEL"
const KEY := "OPENPOLIS_AI_KEY"

var brain := Director.new()
var answers := []
var failures := 0
var server := TCPServer.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	# Never inherit a developer's actual credentials or send to their live endpoint.
	for variable in [URL, MODEL, KEY]:
		OS.unset_environment(variable)
	var npcs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs.json"))
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
	root.add_child(brain)
	brain.decided.connect(func(id: String, action: String, data: Dictionary) -> void:
		answers.append({"id": id, "action": action, "data": data})
	)
	brain.setup(npcs, jobs)
	_check(brain.mode_label() == "Offline" and not brain.is_online(), "offline by default")
	_check(brain.mode_label("zh_TW") == "離線", "Chinese status")
	_check(brain.mode_label("ja") == "オフライン", "Japanese status")
	for npc in npcs:
		for quest in jobs:
			if quest.id == npc.quest_id:
				_test_languages(npc, quest)
	var person: Dictionary = npcs[0]
	var id: String = person.id
	brain.request(id, "chat", "Hello", {})
	_expect(id, "say", "", person.greeting.en)
	brain.request(id, "chat", "請跟我上車", {"locale": "ja-JP"})
	_expect(id, "follow", "", Director.REPLIES.follow.ja)
	brain.request(id, "ask_ride", "", {"locale": "zh-TW"})
	_expect(id, "follow", "", Director.REPLIES.follow.zh_TW)
	brain.request("_unknown", "ask_job", "", {})
	brain.request(id, "_invalid", "", {})
	_check(answers.is_empty(), "unknown event or NPC ignored")
	_test_decoder()

	OS.set_environment(MODEL, "test-model")
	OS.set_environment(KEY, "fake-for-loopback")
	for url in ["http://127.0.0.1.example.org/v1/chat/completions", "http://localhost@host/chat/completions"]:
		OS.set_environment(URL, url)
		brain.setup(npcs, jobs)
		_check(brain.mode_label() == "Fallback" and not brain.is_online(), "reject non-local HTTP")
	if server.listen(0, "127.0.0.1") == OK:
		OS.set_environment(URL, "http://127.0.0.1:%d/v1/chat/completions" % server.get_local_port())
		brain.setup(npcs, jobs)
		_check(brain.is_online() and brain.mode_label("ja") == "AI接続", "online status")
		await _test_server(id, person.quest_id)
		server.stop()
	else:
		_check(false, "loopback server could not bind")
	brain.free()
	print("NPC decision tests: %d failures" % failures)
	quit(1 if failures else 0)


func _test_languages(person: Dictionary, quest: Dictionary) -> void:
	var examples := {
		"en": ["Hello!", "Want a ride?", "Got a job?", "Run away!", "Call the police!"],
		"zh_TW": ["早安！", "跟我上車", "有工作嗎？", "快逃！", "請報警！"],
		"ja": ["こんにちは！", "車に乗って", "仕事ある？", "逃げて！", "警察を呼んで！"],
	}
	var instructions := {"en": "English", "zh_TW": "繁體中文", "ja": "日本語"}
	for locale in examples:
		var context := {"locale": locale}
		var lines: Array = examples[locale]
		brain.request(person.id, "chat", lines[0], context)
		_expect(person.id, "say", "", person.greeting[locale])
		brain.request(person.id, "chat", lines[1], context)
		_expect(person.id, "follow", "", Director.REPLIES.follow[locale])
		brain.request(person.id, "chat", lines[2], context)
		_expect(person.id, "offer_quest", quest.id, quest.description[locale])
		brain.request(person.id, "ask_job", "", context)
		_expect(person.id, "offer_quest", quest.id, quest.description[locale])
		brain.request(person.id, "chat", lines[3], context)
		_expect(person.id, "flee", "", Director.REPLIES.flee[locale])
		brain.request(person.id, "chat", lines[4], context)
		_expect(person.id, "report", "", Director.REPLIES.report[locale])
		brain.request(person.id, "danger", "", context)
		_expect(person.id, "flee", "", Director.REPLIES.flee[locale])
		brain.request(person.id, "witness", "", context)
		_expect(person.id, "report", "", Director.REPLIES.report[locale])
		var body := Protocol.encode("test", person, quest, "chat", lines[0], locale)
		var wire: Dictionary = JSON.parse_string(body)
		var prompt: String = wire.messages[0].content
		for field in [person.name, person.persona, quest.description, instructions]:
			_check(prompt.contains(field[locale]), "localized prompt for " + locale)
		for tool in wire.tools:
			var expected: String = Protocol.ACTIONS[tool.function.name][locale]
			_check(tool.function.description == expected, "localized tool description for " + locale)


func _expect(id: String, action: String, job := "", line := "") -> void:
	_check(answers.size() == 1, "expected one response for " + action)
	if answers.size() == 1:
		var answer: Dictionary = answers[0]
		_check(answer.id == id and answer.action == action, "wrong decision for " + action)
		_check(not answer.data.say.is_empty(), "missing line")
		if line:
			_check(answer.data.say == line, "unexpected reply from " + id + " for " + action)
		_check(answer.data.get("quest_id", "") == job, "quest must belong to NPC")
	answers.clear()


func _call(action: String, arguments: Variant) -> Dictionary:
	return {"type": "function", "function": {"name": action, "arguments": arguments}}


func _response(calls: Array) -> String:
	return JSON.stringify({"choices": [{"message": {"role": "assistant", "tool_calls": calls}}]})


func _test_decoder() -> void:
	var args := JSON.stringify({"say": "好啊！"})
	var ride := _call("follow", args)
	_check(Protocol.decode(_response([ride]), "ask_ride").get("action") == "follow", "valid call")
	_check(Protocol.decode(_response([ride]), "ask_job").is_empty(), "event allowlist")
	for malformed in [
		"{", "42", "[]", '{"choices":[null]}', _response([]), _response([null]),
		_response([ride, ride]), _response([{"type": false}]), _response([_call("teleport", args)]),
		_response([_call("say", {"say": "unencoded args"})]),
		_response([_call("offer_quest", '{"say":"ok","quest_id":"foreign"}')]),
		_response([_call("say", JSON.stringify({"say": "A".repeat(81)}))]),
		_response([_call("say", '{"say":42}')]), _response([_call("say", '{"say":" "} "bad"')]),
	]:
		_check(Protocol.decode(malformed, "chat").is_empty(), "malformed call accepted")


func _test_server(id: String, job: String) -> void:
	brain.request(id, "chat", "哈".repeat(300), {"locale": "zh_TW", "private": "never-send"})
	var remote := _response([_call("follow", '{"say":"出發吧！"}')])
	var raw := await _respond(remote)
	_check(raw.begins_with("POST /v1/chat/completions HTTP/1.1"), "method and path")
	_check(raw.contains("Authorization: Bearer fake-for-loopback"), "auth header")
	_check(not raw.contains("never-send"), "private context not sent")
	if raw.contains("\r\n\r\n"):
		var wire: Dictionary = JSON.parse_string(raw.split("\r\n\r\n", true, 1)[1])
		_check(wire.model == "test-model" and wire.tools.size() == 5, "tool schema")
		_check(wire.messages[0].content.contains("繁體中文"), "selected locale reached provider")
		var msg: Dictionary = JSON.parse_string(wire.messages[1].content)
		_check(msg.message.length() == 240, "bounded player text")
	_check(answers.size() == 1 and answers[0].data.say == "出發吧！", "remote line")
	_expect(id, "follow")

	brain.request(id, "ask_job", "", {"locale": "ja"})
	await _respond(_response([_call("offer_quest", '{"say":"ok","reward":99999}')]))
	_expect(id, "offer_quest", job)
	_check(brain.mode_label("zh_TW") == "AI 備援", "malformed remote result uses fallback")
	brain.request(id, "chat", "通報して！", {"locale": "ja"})
	await _respond(remote, "503 Service Unavailable")
	_expect(id, "report", "", Director.REPLIES.report.ja)
	brain.request(id, "chat", "", {})
	brain.request(id, "danger", "", {})
	_expect(id, "flee")
	await process_frame
	_check(brain.get_child_count() == 0 and answers.is_empty(), "danger cancels stale requests")


# Minimal HTTP fixture. Use bytes for Content-Length because conversations include CJK.
func _respond(body: String, status := "200 OK") -> String:
	var deadline := Time.get_ticks_msec() + 3000
	var peer: StreamPeerTCP
	var received := PackedByteArray()
	while Time.get_ticks_msec() < deadline and answers.is_empty():
		await process_frame
		if not peer and server.is_connection_available():
			peer = server.take_connection()
		if not peer:
			continue
		peer.poll()
		var count := peer.get_available_bytes()
		if count == 0:
			continue
		received.append_array(peer.get_data(count)[1])
		var raw := received.get_string_from_ascii()
		var offset := raw.find("\r\n\r\n")
		if offset < 0:
			continue
		var length := raw.to_lower().get_slice("content-length: ", 1).get_slice("\r\n", 0).to_int()
		if length == 0 or received.size() < offset + 4 + length:
			continue
		var response := "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s"
		peer.put_data((response % [status, body.to_utf8_buffer().size(), body]).to_utf8_buffer())
		break
	while answers.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	return received.get_string_from_utf8()
