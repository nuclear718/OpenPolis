extends Node3D
## Six moving sources share two seamless, mono PCM loops. The nearest drivers
## keep their own voices as they pass each other, so stereo motion stays continuous.

const Driver := preload("res://game/traffic/driver.gd")
const RATE := 22050
const CAPACITY := 6
const RANGE := 52.


class Voice:
	var driver: Driver
	var engine: AudioStreamPlayer3D
	var tyres: AudioStreamPlayer3D
	var gain := 0.
	var tone := 1.

	func release() -> void:
		engine.stop()
		tyres.stop()
		driver = null
		gain = 0.


var _voices: Array[Voice] = []
var _nearest: Array[Driver] = []
var _refresh := 0.


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var motor := _loop(true)
	var road := _loop(false)
	for i in CAPACITY:
		var voice := Voice.new()
		voice.engine = _speaker(motor)
		voice.tyres = _speaker(road)
		_voices.append(voice)


func _speaker(stream: AudioStreamWAV) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.volume_db = -80.
	# Manual distance gain below has a finite maximum even inside the vehicle.
	speaker.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	add_child(speaker)
	return speaker


func _loop(motor: bool) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(RATE * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 831 if motor else 619
	var low := 0.
	var mid := 0.
	# Revisit the first samples with the filter history from the end of the loop.
	var initial := rng.state
	for i in RATE + 256:
		if i == RATE:
			rng.state = initial
		var sample := i % RATE
		var noise := rng.randf_range(-1., 1.)
		low = lerpf(low, noise, .036)
		mid = lerpf(mid, noise, .28)
		var wave := .94 * (mid - low) + .09 * noise
		if motor:
			var t := TAU * sample / RATE
			var p := t * 42. + .18 * sin(t * 3.) + .09 * sin(t * 7.)
			wave = .37*sin(p) + .27*sin(2.*p) + .11*sin(3.*p) + .1*sin(5.*p) + .39*low
		pcm.encode_s16(sample * 2, clampi(roundi(wave * 30000.), -32767, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = RATE
	return stream


func advance(dt: float, vehicles: Array[Driver], focus: Vector3) -> void:
	if _voices.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	var ear := camera.global_position if camera else focus
	_refresh -= dt
	if _refresh <= 0.:
		_refresh = .1
		_nearest.clear()
		for driver in vehicles:
			if not is_instance_valid(driver) or driver.wrecked() or driver.stalled > 0.:
				continue
			if driver.global_position.distance_squared_to(ear) < RANGE * RANGE:
				_nearest.append(driver)
		_nearest.sort_custom(func(a: Driver, b: Driver) -> bool:
			return ear.distance_squared_to(a.global_position) < ear.distance_squared_to(b.global_position))
		if _nearest.size() > CAPACITY:
			_nearest.resize(CAPACITY)
	var pending := _nearest.duplicate()
	for voice in _voices:
		var driver := voice.driver
		if not is_instance_valid(driver):
			if voice.engine.playing:
				voice.release()
			continue
		if driver in pending and not driver.wrecked() and driver.stalled <= 0.:
			pending.erase(driver)
			voice.gain = minf(1., voice.gain + dt * 8.)
		else:
			voice.gain = maxf(0., voice.gain - dt * 12.)
			if voice.gain == 0.:
				voice.release()
				continue
		_mix(voice, ear, dt)
	for voice in _voices:
		if pending.is_empty():
			break
		if voice.driver:
			continue
		var driver: Driver = pending.pop_front()
		if not is_instance_valid(driver) or driver.wrecked() or driver.stalled > 0.:
			continue
		voice.driver = driver
		voice.tone = clampf(1.16 - driver.spec.mass_kg * .00011, .73, 1.05)
		voice.engine.pitch_scale = voice.tone
		_mix(voice, ear, dt)
		var offset := float(driver.get_index() % 19) / 19.
		voice.engine.play(offset)
		voice.tyres.play(offset)


func _mix(voice: Voice, ear: Vector3, dt: float) -> void:
	var driver := voice.driver
	var source := driver.global_position + Vector3.UP * .62
	voice.engine.global_position = source
	voice.tyres.global_position = source
	var delta := ear - source
	var distance := delta.length()
	var gain := voice.gain * (1. - smoothstep(35., RANGE, distance)) / sqrt(1. + distance*distance / 25.)
	var speed := minf(18., driver.linear_velocity.length())
	var shift := 1. + clampf(driver.linear_velocity.dot(delta.normalized()) / 343., -.08, .08)
	var rpm := 1. + speed * .1 - .32 * floorf(speed / 7.)
	voice.engine.pitch_scale = lerpf(voice.engine.pitch_scale, voice.tone * rpm * shift, 1. - exp(-9. * dt))
	voice.tyres.pitch_scale = (.73 + speed * .047) * shift
	voice.engine.volume_db = linear_to_db(maxf(.0001, gain * lerpf(.048, .097, smoothstep(0., 10., speed))))
	voice.tyres.volume_db = linear_to_db(maxf(.0001, gain * .10 * smoothstep(.3, 13., speed)))


func stop_all() -> void:
	for voice in _voices:
		voice.release()
		voice.engine.stream = null
		voice.tyres.stream = null
	_voices.clear()
	_nearest.clear()
