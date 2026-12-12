extends SceneTree
## Use a private config so running the suite never changes the player's preference.

const Language := preload("res://game/core/language.gd")
const Game := preload("res://game/main.tscn")
const Content := preload("res://game/core/content.gd")
const Director := preload("res://game/ai/director.gd")
var checks := 0
var failures := 0
var path := "user://locale-test-%s.cfg" % OS.get_process_id()

func _initialize() -> void:
	OS.unset_environment("OPENPOLIS_AI_URL")
	OS.unset_environment("OPENPOLIS_AI_MODEL")
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", message)
		failures += 1

func _frames(n := 3) -> void:
	for i in n:
		await process_frame

func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await _frames()

func _settings() -> void:
	var locale := Language.new()
	locale.settings_path = path
	_check(locale.setup([]) and locale.code == "en", "first run defaults to English")
	locale.select("zh-TW", true)
	_check(locale.setup([]) and locale.code == "zh_TW", "choice survives a reload")
	_check(locale.setup(["--language=ja-JP"]) and locale.code == "ja", "session override")
	locale.select("en", true)
	_check(locale.setup([]) and locale.code == "zh_TW", "overrides leave saved choice alone")
	_check(locale.setup(["--language=unknown"]) and locale.code == "en", "unsupported locale")
	_check(Language.validate({"key": {"en":"Hi","ja":"やあ"}}) != "", "missing translation")
	_check(Language.validate({"key": {"en":"%s","zh_TW":"%s","ja":"%d"}}) != "", "format tokens")
	var content := Content.load_all()
	for code in Language.CODES:
		var font := Language.font_for(code)
		var messages := [Language.NAMES[code], content.session.district[code], content.traffic.horn[code]]
		for source in [locale.strings, Director.REPLIES, Director.MODES, content.traffic.notices]:
			for entry in source.values():
				messages.append(entry[code])
		for resident in content.npcs:
			messages.append(resident.name[code])
			messages.append(resident.greeting[code])
		for shop in content.shops:
			messages.append(shop.name[code])
			for item in shop.items:
				messages.append(item.name[code])
				_check(font.get_string_size(item.name[code], 0, -1, 19).x <= 184, code + " item name")
		for job in content.quests:
			messages.append(job.title[code])
			messages.append(job.description[code])
			_check(font.get_string_size(job.title[code], 0, -1, 20).x <= 262, code + " job title")
		var missing := ""
		for message in messages:
			for character in message:
				if not font.has_char(character.unicode_at(0)):
					missing += character
		_check(missing.is_empty(), code + " missing glyphs: " + missing)
	locale.select("en")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run() -> void:
	_settings()
	var game := Game.instantiate()
	game.language.settings_path = path
	root.add_child(game)
	await _frames(12)
	_check(game.hud.state.district == "SUNPORT", "initial district")
	await _key(KEY_F)
	_check(game.hud.chat.placeholder_text.contains("Yun"), "localized prompt")
	await _key(KEY_L)
	_check(game.hud.chat.visible and game.language.code == "en", "typing L does not switch")
	game.hud.chat.text_submitted.emit("Any work?")
	await _frames()
	_check(game.hud.state.job == "First Brew", "English delivery")
	await _key(KEY_G)
	await _frames(110)
	_check(game.hud.state.companion.contains("Yun") and not game.companion.visible, "rider seated")
	await _key(KEY_ESCAPE)
	_check(paused, "pause")
	var position: Vector3 = game.car.position
	await _key(KEY_L)
	_check(paused and game.hud.state.district == "日光港", "Chinese while paused")
	_check(game.hud.state.job == "燈塔早班" and game.hud.state.companion.contains("阿芸"), "Chinese job and rider")
	_check(game.hud.state.ai == "離線" and game.hud._line.is_empty(), "no stale English reply")
	await _key(KEY_L)
	_check(paused and game.hud.state.district == "サンポート", "Japanese while paused")
	_check(game.hud.state.job == "朝一番のコーヒー" and game.hud.state.companion.contains("ユン"), "Japanese job and rider")
	_check(game.hud.state.ai == "オフライン" and game.car.position == position, "physics stays paused")
	_check(game.deliveries.active.id == "first_brew" and game.companion.profile.id == "yun", "stable gameplay IDs")
	await _key(KEY_ESCAPE)
	_check(not paused, "resume")
	game.deliveries.check(game.deliveries.target)
	_check(game.hud._line.contains("配達完了") and game.hud._line.contains("朝一番のコーヒー"), "localized payout")
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.hud._language_rect().get_center()
	event.pressed = true
	game.hud._input(event)
	_check(game.language.code == "en" and game.hud.state.money == 120, "button returns to English with earnings")
	var reload := Language.new()
	reload.settings_path = path
	_check(reload.setup([]) and reload.code == "en", "button choice persisted")
	game.queue_free()
	await _frames()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Language tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
