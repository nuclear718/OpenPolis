extends RefCounted
## Original four-bar loops. Each step is an eighth note, 0 is a rest.

const RATE := 16000
const HARBOR := [
	[38, 53, 57, 60,  69, 0, 72, 76, 77, 76, 72, 0],
	[43, 53, 59, 62,  71, 0, 69, 67, 0, 62, 65, 69],
	[36, 52, 55, 59,  67, 0, 64, 0, 62, 64, 67, 71],
	[33, 52, 55, 61,  73, 0, 76, 0, 69, 67, 64, 61],
]
const BOARDWALK := [
	[41, 57, 60, 64,  72, 69, 0, 65, 69, 0, 72, 76],
	[40, 55, 59, 62,  74, 71, 0, 67, 71, 0, 67, 64],
	[33, 55, 60, 64,  69, 72, 0, 76, 79, 76, 72, 0],
	[36, 55, 58, 64,  67, 64, 0, 60, 64, 67, 70, 72],
]


static func _pitch(note: int) -> float:
	return TAU * 440. * pow(2., (note - 69.) / 12.)


static func render(track: int) -> AudioStreamWAV:
	var fast := track == 2
	var phrase := BOARDWALK if fast else HARBOR
	var step := 3600 if fast else 5000
	var length := step * 8 * phrase.size()
	var pcm := PackedByteArray()
	pcm.resize(2 * length)
	var noise := RandomNumberGenerator.new()
	noise.seed = track
	for beat in 32:
		var bar: Array = phrase[beat >> 3]
		var i := beat % 8
		var key: int = bar[4+i]
		var lead := _pitch(key)
		var bass := _pitch(bar[0] + (7 if i == 6 else 0))
		var a := _pitch(bar[1])
		var b := _pitch(bar[2])
		var c := _pitch(bar[3])
		var kick := i % 4 == 0 or (fast and i == 3)
		var hat := .095 if i % 4 == 2 else .026
		for j in step:
			var t := float(j) / RATE
			var u := float((i % 2) * step + j) / RATE
			var tail := minf(1., (step - j) * .01)
			var env := minf(1., t * 220.) * tail
			var wave := .09 * (sin(a*u) + sin(b*u) + sin(c*u)) * (1. - exp(-42.*u)) * exp(-6.*u)
			wave += .21 * sin(bass*u) * exp(-5.*u)
			wave *= tail if i % 2 == 1 else 1.
			if key:
				wave += env * .24 * sin(lead*t + (.8 if fast else .3)*sin(lead*2.*t)) * exp(-8.*t)
			if kick:
				wave += .31 * sin(320.*t + 10.*(1.-exp(-42.*t))) * exp(-18.*t)
			wave += hat * noise.randf_range(-1.,1.) * exp(-37.*t)
			pcm.encode_s16((beat * step + j) * 2, clampi(roundi(wave*31000.), -32767, 32767))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = length
	return stream
