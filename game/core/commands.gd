extends RefCounted
## The sole sampler for continuous player input. Positive steering turns right.

const KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT], "brake": [KEY_SPACE],
	"enter": [KEY_E], "talk": [KEY_F], "job": [KEY_Q], "ride": [KEY_G],
	"jukebox": [KEY_J],
	"inspect": [KEY_V], "mechanic": [KEY_T], "ask_owner": [KEY_ENTER, KEY_KP_ENTER],
	"horn": [KEY_B], "recover": [KEY_R], "look_back": [KEY_C], "map": [KEY_TAB],
	"help": [KEY_H], "pause": [KEY_ESCAPE], "hide_ui": [KEY_F2], "graphics": [KEY_F3], "language": [KEY_L],
}

static func install() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in KEYS[action]:
			var binding := InputEventKey.new()
			binding.physical_keycode = key
			InputMap.action_add_event(action, binding)

static func sample(occupied: bool, blocked: bool) -> Dictionary:
	return {
		"throttle": 0.0 if blocked else Input.get_axis("back", "forward"),
		"steer": 0.0 if blocked else Input.get_axis("left", "right"),
		"handbrake": blocked or Input.is_action_pressed("brake"),
		"run": not blocked and Input.is_action_pressed("run"),
		"occupied": occupied
	}
