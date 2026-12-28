extends Node
## AfterSignal foley. All sources are made locally once; the audio thread only plays PCM.

const RATE := 22050
const AIR_RATE := 8000
const VOICES := 5
# A layer is [offset, attack, decay, gain, lower Hz, upper Hz, material Hz].
# A material frequency adds an isolated, damped contact resonance, not a note sequence.
const LAYERS := {
	"light": [[0,.012,.037,.72,1200,7400,0],[.047,.001,.016,.85,530,4800,0]], # blade and tip
	"heavy": [[0,.024,.08,.68,250,2400,0],[.087,.002,.065,1,45,830,109],[.11,.004,.048,.34,790,4200,0]],
	"guard": [[0,.001,.028,.77,1700,8600,1421],[.002,.002,.074,.62,540,3600,837],[.025,.004,.023,.32,1900,5100,0]],
	"dodge": [[0,.016,.055,.9,520,3500,0],[.071,.019,.045,.64,280,2200,0],[.13,.005,.027,.35,70,550,0]],
	"hit": [[0,.001,.013,1,900,6600,0],[.005,.002,.048,.96,42,540,83]],
	"arrow": [[0,.001,.022,.72,980,6100,619],[.024,.018,.068,1,2450,9300,0]],
	"heal": [[0,.004,.028,.46,360,2200,319],[.052,.037,.10,.72,1400,5700,0],[.098,.024,.069,.5,380,1700,0]], # cork, dressing drawn tight
	"knock": [[0,.001,.036,.92,70,1170,181],[.084,.001,.028,.68,180,1460,193]],
	"bell": [[0,.001,.022,.85,1400,6100,0],[0,.002,.23,.69,220,1080,431],[0,.002,.148,.47,670,2600,1123],[.001,.001,.083,.31,1800,5100,2311]], # one dented alarm casing
	"rescue": [[0,.018,.066,.65,250,1940,0],[.091,.002,.024,1,980,6400,902],[.111,.004,.043,.61,190,1100,0]], # strap, buckle, release
	"choice": [[0,.011,.034,.59,1600,7200,0],[.053,.001,.023,1,390,3200,291]], # paper and stamp
	"victory": [[0,.035,.105,.8,460,4100,0],[.132,.001,.037,.82,740,3200,622],[.18,.006,.094,.91,50,950,0]], # standard unfurls and plants
	"storm": [[0,.06,.24,.95,25,270,0],[.09,.007,.08,.55,340,3400,0],[.28,.07,.17,.66,40,420,0]],
	"step": [[0,.002,.031,.95,45,760,96],[.031,.01,.019,.67,1200,5400,0]],
}
const LEVEL := {"light":.123,"heavy":.174,"guard":.155,"dodge":.092,"hit":.173,"arrow":.115,"heal":.105,"knock":.135,"bell":.15,"rescue":.125,"choice":.093,"victory":.15,"storm":.168,"step":.084}
const IMPORTANCE := {"step":0,"dodge":1,"arrow":1,"light":1,"storm":2,"guard":2,"heavy":2,"hit":3,"heal":3,"knock":3,"bell":4,"rescue":4,"victory":4,"choice":4}

var _clips: Dictionary = {}
var _airs: Array[AudioStreamWAV] = []
var _voices: Array[AudioStreamPlayer] = []
var _beds: Array[AudioStreamPlayer] = []
var _stamp := PackedInt64Array()
var _rank := PackedInt32Array()
var _last: Dictionary = {}
var _serial := 0
var _room := 0
var _front := 0
var _blend := 1.0

func _ready() -> void:
	setup()
	region(_room)

func setup() -> void:
	if not _clips.is_empty():
		return
	for id: String in LAYERS:
		_clips[id] = _make_clip(id)
	for i in 3:
		_airs.append(_make_air(i))
	for i in VOICES:
		_voices.append(_player())
		_stamp.append(0)
		_rank.append(0)
	for i in 2:
		_beds.append(_player())
	set_process(false)

func _player() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	if OS.has_feature("web"):
		voice.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	add_child(voice)
	return voice

func play_cue(id: String) -> void:
	if not LAYERS.has(id) or not is_inside_tree():
		return
	setup()
	var now := Time.get_ticks_msec()
	var debounce := 62 if id == "step" else 18
	if now - int(_last.get(id, -1000)) < debounce:
		return
	var slot := 0
	for i in _voices.size():
		if not _voices[i].playing:
			slot = i
			break
		if _rank[i] < _rank[slot] or (_rank[i] == _rank[slot] and _stamp[i] < _stamp[slot]):
			slot = i
	if _voices[slot].playing and _rank[slot] > int(IMPORTANCE[id]):
		return
	_last[id] = now
	_serial += 1
	_rank[slot] = IMPORTANCE[id]
	_stamp[slot] = _serial
	var voice := _voices[slot]
	voice.stop()
	voice.stream = _clips[id]
	voice.pitch_scale = 1.0 + float((_serial * 7) % 11 - 5) * .008
	voice.play()

func region(chapter: int) -> void:
	_room = chapter
	if not is_inside_tree():
		return
	setup()
	var air := _airs[posmod(chapter, _airs.size())]
	if _beds[_front].stream == air and _beds[_front].playing:
		return
	var previous := _beds[_front]
	_front = 1 - _front
	var next := _beds[_front]
	next.stop()
	next.stream = air
	_blend = 0.0 if previous.playing else 1.0
	next.volume_linear = _blend
	next.play()
	set_process(_blend < 1.0)

func _process(delta: float) -> void:
	_blend = minf(1.0, _blend + delta * 3.3)
	_beds[_front].volume_linear = _blend
	_beds[1 - _front].volume_linear = 1.0 - _blend
	if _blend >= 1.0:
		_beds[1 - _front].stop()
		set_process(false)

func _make_clip(id: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var frames := 0
	var samples := PackedFloat32Array()
	for layer: Array in LAYERS[id]:
		frames = maxi(frames, ceili((float(layer[0]) + float(layer[1]) + 5.0 * float(layer[2])) * RATE))
	samples.resize(frames)
	for layer: Array in LAYERS[id]:
		var start := roundi(float(layer[0]) * RATE)
		var attack := maxi(1, roundi(float(layer[1]) * RATE))
		var decay := exp(-1.0 / (float(layer[2]) * RATE))
		var low := 1.0 - exp(-TAU * float(layer[4]) / RATE)
		var high := 1.0 - exp(-TAU * float(layer[5]) / RATE)
		var resonance := TAU * float(layer[6]) / RATE
		var slow := 0.0
		var fast := 0.0
		var env := 1.0
		for i in range(frames - start):
			var grain := rng.randf_range(-1, 1)
			slow += low * (grain - slow)
			fast += high * (grain - fast)
			var body := (fast - slow) * 2.6
			if resonance > 0.0:
				body += sin(i * resonance) * .68
			var rise := minf(1.0, float(i) / attack)
			samples[i + start] += float(layer[3]) * body * env * rise
			if i >= attack:
				env *= decay
	for i in 64:
		samples[frames - 1 - i] *= float(i) / 64.0
	return _pcm(samples, RATE, LEVEL[id], false)

func _make_air(kind: int) -> AudioStreamWAV:
	# Wind behind masonry, exposed grit, and a sheltered draft. Fold the tail
	# onto the head so the loop wraps through adjacent noise samples, not silence.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77047 + 3931 * kind
	var frames := AIR_RATE * 4 + 1777 * kind
	var overlap := AIR_RATE / 2
	var buf := PackedFloat32Array()
	buf.resize(frames + overlap)
	var gust := 0.0
	var slow := 0.0
	var fast := 0.0
	var drift := 0.0
	var target := 0.0
	var edge: float = [.079,.30,.13][kind]
	var floor_edge: float = [.012,.042,.022][kind]
	for i in buf.size():
		var grain := rng.randf_range(-1, 1)
		if i % 1709 == 0:
			target = rng.randf_range(.32, 1)
		drift += .0008 * (target - drift)
		gust += .019 * (grain - gust)
		slow += floor_edge * (grain - slow)
		fast += edge * (grain - fast)
		buf[i] = drift * (fast - slow + .35 * gust)
	for i in overlap:
		buf[i] = lerpf(buf[frames + i], buf[i], float(i) / overlap)
	buf.resize(frames)
	return _pcm(buf, AIR_RATE, [.022,.029,.016][kind], true)

func _pcm(samples: PackedFloat32Array, rate: int, peak: float, looping: bool) -> AudioStreamWAV:
	var raw_peak := .00001
	for value in samples:
		raw_peak = maxf(raw_peak, absf(value))
	var scale := 32767.0 * peak / raw_peak
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, roundi(samples[i] * scale))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	return wav
