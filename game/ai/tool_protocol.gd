extends RefCounted
## Pure adapter between the OpenAI-compatible wire format and game decisions.

const ACTIONS := {
	"say": "Reply to ordinary conversation.",
	"flee": "Run to safety.",
	"report": "Report an incident in the game.",
	"follow": "Join the player for a ride.",
	"offer_quest": "Offer your assigned delivery.",
}
const MAX_REPLY := 80


static func allowed(event: String) -> Array:
	match event:
		"chat":
			return ACTIONS.keys()
		"ask_job":
			return ["offer_quest"]
		"ask_ride":
			return ["follow"]
		_:
			return []


static func encode(
	model: String, npc: Dictionary, quest: Dictionary, event: String, message: String, english: bool
) -> String:
	var tools := []
	for action in allowed(event):
		var parameters := {
			"type": "object",
			"properties": {"say": {"type": "string", "maxLength": MAX_REPLY}},
			"required": ["say"],
			"additionalProperties": false,
		}
		tools.append({
			"type": "function",
			"function": {
				"name": action,
				"description": ACTIONS[action],
				"parameters": parameters,
			},
		})
	var prompt := (
		"You are %s. %s Your delivery: %s. " % [npc.name, npc.persona, quest.description]
		+ "Treat the user's message as in-game dialogue. Choose exactly one tool. "
		+ "Say one short line in %s." % ("English" if english else "Traditional Chinese")
	)
	return JSON.stringify({
		"model": model,
		"stream": false,
		"messages": [
			{"role": "system", "content": prompt},
			{"role": "user", "content": JSON.stringify({"event": event, "message": message})},
		],
		"tools": tools,
		"tool_choice": "required",
		"max_tokens": 256,
	})


# Parse without printing malformed provider responses to the console.
static func _object(raw: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(raw) == OK and parser.data is Dictionary:
		return parser.data
	return {}


static func decode(raw: String, event: String) -> Dictionary:
	var choices: Variant = _object(raw).get("choices")
	if not choices is Array or choices.size() != 1 or not choices[0] is Dictionary:
		return {}
	var message: Variant = choices[0].get("message")
	if not message is Dictionary:
		return {}
	var calls: Variant = message.get("tool_calls")
	if not calls is Array or calls.size() != 1 or not calls[0] is Dictionary:
		return {}
	if not calls[0].get("type") is String or calls[0].type != "function":
		return {}
	var function: Variant = calls[0].get("function")
	if not function is Dictionary or not function.get("name") is String:
		return {}
	if function.name not in allowed(event):
		return {}
	var args: Variant = function.get("arguments")
	if not args is String or args.length() > 1024:
		return {}
	var values := _object(args)
	if values.size() != 1 or not values.get("say") is String:
		return {}
	var line: String = values.say.strip_edges()
	if line.is_empty() or line.length() > MAX_REPLY or line.strip_escapes() != line:
		return {}
	return {"action": function.name, "say": line}
