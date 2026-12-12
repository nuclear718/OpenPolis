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
	_check(brain.mode_label() == "離線", "offline by default")
	for npc in npcs:
		brain.request(npc.id, "ask_job", "", {})
		_expect(npc.id, "offer_quest", npc.quest_id)
	var person: Dictionary = npcs[0]
	var id: String = person.id
	brain.request(id, "chat", "早安", {})
	_expect(id, "say")
	brain.request(id, "ask_ride", "", {})
	_expect(id, "follow")
	brain.request(id, "chat", "請跟我上車", {})
	_expect(id, "follow")
	brain.request(id, "chat", "Got a job?", {"locale": "en"})
	_expect(id, "offer_quest", person.quest_id)
	brain.request(id, "chat", "Hi!", {"locale": "en"})
	_check(answers.size() == 1 and answers[0].data.say == person.greeting_en, "English reply")
	_expect(id, "say")
	brain.request(id, "witness", "", {})
	_expect(id, "report")
	brain.request("_unknown", "ask_job", "", {})
	brain.request(id, "_invalid", "", {})
	_check(answers.is_empty(), "unknown event or NPC ignored")
	_test_decoder()

	OS.set_environment(MODEL, "test-model")
	OS.set_environment(KEY, "fake-for-loopback")
	for url in ["http://127.0.0.1.example.org/v1/chat/completions", "http://localhost@host/chat/completions"]:
		OS.set_environment(URL, url)
		brain.setup(npcs, jobs)
		_check(brain.mode_label() == "AI 備援", "reject non-local HTTP")
	if server.listen(0, "127.0.0.1") == OK:
		OS.set_environment(URL, "http://127.0.0.1:%d/v1/chat/completions" % server.get_local_port())
		brain.setup(npcs, jobs)
		await _test_server(id, person.quest_id)
		server.stop()
	else:
		_check(false, "loopback server could not bind")
	brain.free()
	print("NPC decision tests: %d failures" % failures)
	quit(1 if failures else 0)


func _expect(id: String, action: String, job := "") -> void:
	_check(answers.size() == 1, "expected one response for " + action)
	if answers.size() == 1:
		var answer: Dictionary = answers[0]
		_check(answer.id == id and answer.action == action, "wrong decision for " + action)
		_check(not answer.data.say.is_empty(), "missing line")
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
	brain.request(id, "chat", "哈".repeat(300), {"private": "never-send"})
	var remote := _response([_call("follow", '{"say":"出發吧！"}')])
	var raw := await _respond(remote)
	_check(raw.begins_with("POST /v1/chat/completions HTTP/1.1"), "method and path")
	_check(raw.contains("Authorization: Bearer fake-for-loopback"), "auth header")
	_check(not raw.contains("never-send"), "private context not sent")
	if raw.contains("\r\n\r\n"):
		var wire: Dictionary = JSON.parse_string(raw.split("\r\n\r\n", true, 1)[1])
		_check(wire.model == "test-model" and wire.tools.size() == 5, "tool schema")
		var msg: Dictionary = JSON.parse_string(wire.messages[1].content)
		_check(msg.message.length() == 240, "bounded player text")
	_check(answers.size() == 1 and answers[0].data.say == "出發吧！", "remote line")
	_expect(id, "follow")

	brain.request(id, "ask_job", "", {})
	await _respond(_response([_call("offer_quest", '{"say":"ok","reward":99999}')]))
	_expect(id, "offer_quest", job)
	_check(brain.mode_label() == "AI 備援", "malformed remote result uses fallback")
	brain.request(id, "chat", "報警", {})
	await _respond(remote, "503 Service Unavailable")
	_expect(id, "report")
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
