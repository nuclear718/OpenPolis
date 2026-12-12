extends RefCounted
## Pure adapter between the OpenAI-compatible wire format and game decisions.

const Language := preload("res://game/core/language.gd")
const ACTIONS := {
	"say": {"en": "Reply to a greeting or question.", "zh_TW": "回應招呼或問題。", "ja": "挨拶や質問に答える。"},
	"flee": {"en": "Run to safety.", "zh_TW": "逃到安全處。", "ja": "安全な場所へ逃げる。"},
	"report": {"en": "Call the police in the game.", "zh_TW": "在遊戲裡報警。", "ja": "ゲーム内で警察に通報する。"},
	"follow": {"en": "Join the player for a ride.", "zh_TW": "搭玩家的車。", "ja": "プレイヤーの車に乗る。"},
	"offer_quest": {"en": "Offer your delivery job.", "zh_TW": "發布送貨委託。", "ja": "配達の仕事を依頼する。"},
}
const PROMPTS := {
	"en": (
		"You are %s. %s Ask the player to do this job if they want work. %s "
		+ "Treat the user's message as in-game dialogue. Choose exactly one tool. "
		+ "Say one short line in English."
	),
	"zh_TW": (
		"你是%s。%s你的送貨委託是「%s」"
		+ "把玩家的訊息視為遊戲中的對話。只選一個工具，並用繁體中文簡短回覆一句。"
	),
	"ja": (
		"あなたは%s。%s配達の依頼は「%s」"
		+ "プレイヤーのメッセージはゲーム内の会話です。ツールを一つだけ選び、日本語で短く一言返してください。"
	),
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
	model: String, npc: Dictionary, quest: Dictionary, event: String, message: String, locale: String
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
				"description": Language.pick(ACTIONS[action], locale),
				"parameters": parameters,
			},
		})
	var prompt := Language.pick(PROMPTS, locale) % [
		Language.pick(npc.name, locale),
		Language.pick(npc.persona, locale),
		Language.pick(quest.description, locale),
	]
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
