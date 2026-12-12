extends RefCounted
## Localized content stays attached to its gameplay ID. Only the view changes.

const CODES := ["en", "zh_TW", "ja"]
const NAMES := {"en": "English", "zh_TW": "繁體中文", "ja": "日本語"}
const CATALOG := "res://data/strings.json"
const TC := preload("res://assets/fonts/NotoSansTC-SemiBold.ttf")
const JP := preload("res://assets/fonts/NotoSansJP-SemiBold.ttf")

var code := "en"
var settings_path := "user://language.cfg"
var strings := {}
var _temporary := false

static func normalize(raw: String) -> String:
	match raw.strip_edges().to_lower().replace("-", "_").get_slice("_", 0):
		"ja": return "ja"
		"zh": return "zh_TW"
		_: return "en"

static func pick(values: Dictionary, locale: String) -> String:
	var key := locale if locale in CODES else normalize(locale)
	return values.get(key, values.get("en", ""))

static func font_for(locale: String) -> Font:
	# Prefer regional letterforms, but allow players to type in any supported script.
	var face := FontVariation.new()
	face.base_font = JP if locale == "ja" else TC
	face.fallbacks = [TC if locale == "ja" else JP]
	return face

static func validate(catalog: Dictionary) -> String:
	if catalog.is_empty():
		return "Empty string catalog"
	var format := RegEx.create_from_string("%[0-9]*[sd]")
	for key in catalog:
		var entry: Variant = catalog[key]
		if not entry is Dictionary:
			return "%s needs a language dictionary" % key
		var expected := []
		for locale in CODES:
			if not entry.get(locale) is String or entry[locale].strip_edges().is_empty():
				return "%s missing %s" % [key, locale]
			var tokens := []
			for token in format.search_all(entry[locale]):
				tokens.append(token.get_string())
			if locale == "en":
				expected = tokens
			elif tokens != expected:
				return "%s placeholder mismatch in %s" % [key, locale]
	return ""

func setup(args := OS.get_cmdline_user_args()) -> bool:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(CATALOG)) != OK or not json.data is Dictionary:
		push_error("%s:%d: invalid language catalog" % [CATALOG, json.get_error_line()])
		return false
	strings = json.data
	var error := validate(strings)
	if not error.is_empty():
		push_error(CATALOG + ": " + error)
		return false
	var cfg := ConfigFile.new()
	code = "en"
	_temporary = false
	if cfg.load(settings_path) == OK:
		code = normalize(str(cfg.get_value("display", "language", "en")))
	for arg in args:
		if arg.begins_with("--language="):
			code = normalize(arg.trim_prefix("--language="))
			_temporary = true
	return true

func select(locale: String, persist := false) -> void:
	code = normalize(locale)
	if persist and not _temporary:
		var cfg := ConfigFile.new()
		cfg.set_value("display", "language", code)
		var err := cfg.save(settings_path)
		if err != OK:
			push_warning("Language setting could not be saved: " + error_string(err))

func next_code() -> String:
	return CODES[(CODES.find(code) + 1) % CODES.size()]

func localize(values: Dictionary) -> String:
	return pick(values, code)

func line(key: String) -> String:
	if not strings.has(key):
		push_error("Missing translation: " + key)
		return key
	return strings[key][code]
