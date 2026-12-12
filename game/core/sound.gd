extends Node
## Small deterministic mono PCM loops, no sampled audio or external files.

const RATE := 22050
const Jukebox := preload("res://game/core/jukebox.gd")
var _music: AudioStreamPlayer
var _records: Array[AudioStreamWAV] = []
var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _thump: AudioStreamPlayer
var _horn: AudioStreamPlayer
var _bell: AudioStreamPlayer
var _glass: AudioStreamPlayer
var _till: AudioStreamPlayer
var _ratchet: AudioStreamPlayer
var _spray: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _voices := PackedStringArray()

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_engine = _voice("motor", true)
	_wind = _voice("wind", true)
	_skid = _voice("skid", true)
	_thump = _voice("impact", false)
	_horn = _voice("horn", false)
	_bell = _voice("bell", false)
	_glass = _voice("glass", false)
	_till = _voice("till", false)
	_ratchet = _voice("ratchet", false)
	_spray = _voice("spray", false)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -10.
	add_child(_music)
	# Synthesize once before gameplay to keep switching records instantaneous.
	_records = [Jukebox.render(1), Jukebox.render(2)]

func jukebox(track: int) -> void:
	if not _music:
		return
	_music.stop()
	if track == 0:
		return
	_music.stream = _records[track - 1]
	_music.play()

func set_language(code: String) -> void:
	if not _voices.is_empty():
		DisplayServer.tts_stop()
		_voices.clear()
	if OS.get_environment("OPENPOLIS_TTS") != "1" or DisplayServer.get_name() == "headless":
		return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	# Voice language tags may use either hyphens or underscores.
	var prefix := code.get_slice("_", 0)
	for voice in DisplayServer.tts_get_voices():
		var tag := str(voice.language).replace("-", "_").to_lower()
		if tag.get_slice("_", 0) != prefix:
			continue
		if code == "zh_TW" and (tag.ends_with("_tw") or tag.contains("hant")):
			_voices.insert(0, voice.id)
		else:
			_voices.append(voice.id)

func _voice(kind: String, looped: bool) -> AudioStreamPlayer:
	var pcm := PackedByteArray()
	pcm.resize(RATE * 2)
	var rand := RandomNumberGenerator.new()
	rand.seed = 752
	var filtered := 0.0
	for i in RATE:
		var t := float(i) / RATE
		var noise := rand.randf_range(-1.0, 1.0)
		filtered = lerpf(filtered, noise, .12)
		var wave := 0.0
		match kind:
			"motor":
				var p := TAU * 41.0 * t + .15 * sin(TAU * 3 * t)
				wave = .46 * sin(p) + .35 * sin(p*2) + .12 * sin(p*4) + .18 * filtered
			"wind":
				wave = filtered
			"skid":
				wave = .24 * sin(TAU*1200*t + sin(TAU*33*t)*2) + filtered + noise*.13
			"impact":
				wave = (.6 * sin(TAU * (108.0 - 110.0*t) * t) + filtered + .18*noise) * exp(-12.0*t)
			"glass":
				var rattle := pow(sin(t * 39. + sin(t * 88.)), 2.)
				wave = (noise - filtered) * (.36 + .38*rattle) * exp(-5.*t)
				wave += (.17*sin(TAU*3560.*t) + .15*sin(TAU*2435.*t)) * exp(-10.*t)
			"till":
				var local := t if t < .074 else t - .074
				var pitch := 988. if t < .074 else 1319.
				wave = (.45*sin(TAU*pitch*local) + .17*sin(TAU*pitch*2.7*local)) * exp(-21.*local)
			"ratchet":
				# A pair of quick strokes, with a ringing socket on the last tooth.
				var stamp := fmod(t, .32)
				var tooth := fmod(stamp, .026)
				if t < .64 and stamp < .21:
					wave = (.43*noise + .26*sin(12440.*tooth)) * exp(-260.*tooth)
				if stamp >= .21:
					var hit := stamp-.21
					wave = (.54*sin(2590.*hit) + .26*sin(6875.*hit) + filtered) * exp(-49.*hit)
			"spray":
				var pass_time := fmod(t, .5)
				var pressure := smoothstep(.0, .045, pass_time) * (1. - smoothstep(.24, .44, pass_time))
				wave = (noise - filtered) * pressure * (.27 + .1*sin(15.*t))
			"horn":
				var low := TAU * 394. * t
				var high := TAU * 493. * t
				wave = .32*sin(low) + .30*sin(high) + .12*sin(low*2.) + .09*sin(high*2.)
				wave *= smoothstep(0., .009, t) * (1. - smoothstep(.22, .29, t))
			"bell":
				var note := 659.25 if t < .14 else 987.77
				var stamp := t if t < .14 else t - .14
				wave = sin(TAU * note * stamp) * exp(-6.0*stamp) * minf(1.0, stamp*90.0)
		pcm.encode_s16(i * 2, clampi(roundi(30000 * wave), -32767, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = RATE
	var speaker := AudioStreamPlayer.new()
	add_child(speaker)
	speaker.stream = stream
	if looped:
		speaker.volume_db = -65
		speaker.play()
	return speaker

func update(speed: float, power: float, slip: float, driving: bool, dt: float) -> void:
	if not _engine:
		return
	var gear := mini(floori(speed / 36.0), 4)
	var rpm := 1.0 + speed * .035 - gear*.71 + absf(power)*.18
	_engine.pitch_scale = lerpf(_engine.pitch_scale, rpm, 1.0 - exp(-10.0*dt))
	_engine.volume_db = -21.0 + 6.0 * absf(power) if driving else -70.0
	_wind.volume_db = lerpf(-54, -14, smoothstep(5, 130, speed))
	_skid.volume_db = lerpf(-65, -18, slip)

func horn(distance: float) -> void:
	if _horn and distance < 48.:
		_horn.volume_db = -11. - distance * .62
		_horn.pitch_scale = .89 if distance > 0. else 1.
		_horn.play()

func impact(strength: float) -> void:
	if _thump:
		_thump.volume_db = clampf(strength - 21, -18, -5)
		_thump.play()

func complete() -> void:
	if _bell:
		_bell.volume_db = -14
		_bell.play()

func shatter() -> void:
	if _glass:
		_glass.volume_db = -9.
		_glass.play()

func purchase() -> void:
	if _till:
		_till.volume_db = -17.
		_till.play()

func service(item: String, fitting: bool) -> void:
	if not _ratchet:
		return
	var effect := _spray if item == "lagoon" else _ratchet
	effect.volume_db = -16.
	effect.pitch_scale = (1.14 if item == "grip" else 1.) * (1. if fitting else .85)
	effect.play()

func speak(reply: String) -> void:
	if not _voices.is_empty():
		DisplayServer.tts_speak(reply, _voices[0], 65, 1.0, 1.0, 0, true)

func stop_all() -> void:
	for player: AudioStreamPlayer in get_children():
		player.stop()
		player.stream = null
	if not _voices.is_empty():
		DisplayServer.tts_stop()
