extends "res://score.gd"
## Six rites. Film time is in seconds; the inherited mixer handles scrubbing.

func start(id: String, variant: int) -> void:
	if id != "ritual":
		super.start(id, variant)
		return
	stop()
	_length = 24.0
	var order := clampi(variant, 0, 5)
	var root: int = [35, 38, 40, 36, 33, 37][order]
	_n(0, ABYSS, root - 9, 5.1, 0.24)
	match order:
		0: _iron()
		1: _blood()
		2: _frost()
		3: _plague()
		4: _storm()
		5: _grave()
	# A shared intake of breath and downbeat for the cut to combat.
	_n(17.8, SURGE, 57, 3.2, 0.11, 1.6)
	_n(21, ABYSS, root - 10, 3, 0.36)
	_n(21, SKIN, 32, 2, 0.37)
	_n(21, BOWS, root, 3, 0.18, 0.4)
	_n(21.08, BELL, root + 24, 2.92, 0.19)
	_events.sort_custom(func(a, b): return a[0] < b[0])
	_mix()

# Seven three-second bars, alternating hammer and rim strokes.
func _iron() -> void:
	for bar in 7:
		var t := 3.0 * bar
		_n(t, BOWS, [35,35,30,32,35,36,30][bar], 3.4, 0.13, 1.4)
		_n(t, SKIN, 30, 2, 0.5)
		for off in ([0.75,1.5,1.69,2.63] if bar % 2 else [1.125,1.5,2.25]):
			_n(t + off, SKIN, 39 if off == 1.5 else 34, 1, 0.26)
		if bar >= 3:
			_n(t + 0.37, HORN, [42,47,48,42][bar-3], 2.3, 0.19)
			_n(t + 1.5, BELL, 54, 2, 0.13)
	for i in 6:
		_n(20.25 + i*0.125, SKIN, 43-i, 0.62, 0.11+0.035*i)

# A paired pulse under two blades trading short upbeats.
func _blood() -> void:
	for i in 14:
		var t := 1.5*i
		_n(t, SKIN, 34, 1.2, 0.29)
		_n(t+0.28, SKIN, 39, 0.73, 0.17)
		_n(t, BOWS, [38,41,37,33,38,39,33][i/2], 1.62, 0.14)
		var note: int = [62,69,65,64,70,69,61,64,74,72,65,67,61,62][i]
		_n(t+0.32, VIOLINS, note, 1.04, 0.135, 0.61)
		_n(t+1.11, HARP, note-12, 1.3, 0.24)
		_n(t+1.31, HARP, note-5, 1, 0.13)

func _frost() -> void:
	for i in 4:
		var t := 5.25*i
		_n(t, BOWS, [40,36,43,35][i], 5.7, 0.13)
		_n(t, VIOLINS, [71,66,69,66][i], 5.5, 0.064, 1.7)
		var phrase: Array = [[76,71,78,79,66],[74,67,71,62,64],[79,78,71,76,69],[66,74,71,63,64]][i]
		for j in 5:
			var at := t + float([0,0.66,1.97,2.3,3.94][j])
			_n(at, BELL, phrase[j], 3.3, 0.15)
			_n(at+0.29, HARP, phrase[j]-12, 2, 0.13)

# Uneven five-step measures; a close dissonance slowly closes in.
func _plague() -> void:
	for i in 10:
		var t := 2.1*i
		var bass: int = [36,36,35,30,32,35,36,42,41,35][i]
		_n(t, BOWS, bass, 2.48, 0.16)
		_n(t+0.42, HARP, bass+18, 1.3, 0.23)
		_n(t+1.26, SKIN, 45, 0.68, 0.18)
		_n(t+1.68, HARP, bass+13, 1.1, 0.19)
		if i % 2 == 0:
			_n(t, HORN, 48, 4.5, 0.08, 1.4)
			_n(t, VIOLINS, 61-i*0.11, 4.4, 0.035, 2.0)

func _storm() -> void:
	for i in 6:
		var t := 3.5*i
		var base: int = [33,40,36,38,41,40][i]
		_n(t, BOWS, base, 3.9, 0.17)
		_n(t, HORN, base+12, 1.35, 0.19)
		_n(t+1.31, HORN, base+19, 2.16, 0.15, 1.4)
		for j in 8:
			var at := t + j*0.4375
			_n(at, HARP, base + int([24,31,36,26,31,27,24,19][j]), 1.1, 0.18)
			if j in [0,3,6] or i >= 4:
				_n(at, SKIN, 31+j, 1, 0.28 if j == 0 else 0.15)

func _grave() -> void:
	for i in 3:
		var t := i*7.0
		_n(t, BELL, [49,56,47][i], 6.9, 0.33)
		_n(t, BOWS, 37, 7.45, 0.13, 0.72)
		_n(t+0.6, BOWS, 44, 6.2, 0.076, 1.6)
		var chant: Array = [[49,52,47],[54,56,52],[47,45,44]][i]
		for j in 3:
			_n(t+0.88+1.75*j, HORN, chant[j], 2.12, 0.12)
		_n(t+5.4, BELL, 68-i*3, 4.1, 0.092)

# Independent, bounded spell voices; no Master bus or game RNG changes.
static var _casts := {}
var _voices: Array[AudioStreamPlayer] = []
var _cursor := -1

func stop() -> void:
	super.stop()
	for voice in _voices:
		voice.stop()

func effect(id: int, spell: int) -> void:
	if id < 0 or id > 5 or spell < 0 or spell > 2:
		return
	var key := id*3+spell
	if not _casts.has(key):
		_casts[key] = _cast(id, spell)
	_cursor = (_cursor+1)%6
	if _cursor == _voices.size():
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	var player := _voices[_cursor]
	player.stream = _casts[key]
	player.volume_db = -7.0
	player.play()

static func _cast(id: int, spell: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = 22050
	var length: float = [0.74,1.54,1.88][spell]
	var frames := roundi(length*wav.mix_rate)
	var data := PackedByteArray()
	data.resize(frames*4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41213 + 37*id + spell
	var room := PackedVector2Array()
	room.resize(2683)
	var hz: float = [133,184,586,113,225,164][id]
	var rumble := 0.0
	var air := 0.0
	var wet := Vector2.ZERO
	for i in frames:
		var t := float(i)/wav.mix_rate
		var white := rng.randf_range(-1,1)
		rumble += 0.028*(white-rumble)
		air += 0.36*(white-air)
		var phase := TAU*hz*t
		var env := 0.0
		var pan := 0.0
		var body := 0.0
		match spell:
			0: # Release and receding Doppler sweep.
				phase = phase*0.76 - hz*0.77*exp(-12*t)
				env = exp(-8*t)
				pan = 0.54*tanh(13*t-1.05)
				body = (air+rumble)*env*0.47
			1: # Rising shell settling into a beating fifth.
				phase += hz*0.28*exp(-6*t)
				env = (1-exp(-18*t))*exp(-2.5*t)
				pan = 0.42*sin(7*t)
				body = env*(0.27*sin(phase*1.501)+0.19*sin(phase+11*t)+rumble)
			2: # Compressed front, low bloom, falling debris.
				phase = phase*0.58 - hz*0.16*exp(-17*t)
				env = exp(-3.8*t)
				pan = 0.32*sin(21*t)*exp(-2*t)
				body = (0.52*sin(284*t-15*exp(-14*t))+rumble*1.8)*env + air*exp(-11*t)
		var tone := 0.0
		match id:
			0: # Struck iron plate
				tone = 0.57*sin(phase)+0.34*sin(2.74*phase)+0.24*sin(4.16*phase)*exp(-7*t)
			1: # Slicing edge, double pulse
				tone = (0.48*sin(phase+1.9*sin(phase*0.5))+air*0.77)*(0.78+0.37*cos(39*t))
			2: # Ice splinters
				tone = 0.36*sin(phase)+0.23*sin(1.507*phase)+0.21*sin(2.43*phase)*sin(43*t)+0.17*white
			3: # Burbling vapour
				tone = 0.54*sin(phase+4*sin(51*t+sin(29*t))) + (air+rumble)*(0.67+0.4*sin(96*t))
			4: # Arcing discharge
				tone = 0.39*sin(phase+2*sin(phase*1.72)) + (white-air)*0.79*pow(absf(sin(67*t+sin(41*t))),6)
			5: # Bronze bowl and breath
				tone = 0.51*sin(phase)+0.28*sin(phase*1.009)+0.21*sin(phase*2.61)+0.36*air
		var dry := Vector2(1-pan,1+pan)*(body+tone*env)*minf(1,t*650)
		var reflections := Vector2(room[(i+1822)%2683].y,room[(i+1404)%2683].x)
		wet += (reflections-wet)*0.48
		room[i%2683] = dry + wet*0.48 + room[i%2683]*0.24
		var out := dry + wet*0.32
		var fade := 29900.0*minf(1,(frames-1-i)/1730.0)
		data.encode_s16(i*4, int(fade*tanh(out.x)))
		data.encode_s16(i*4+2, int(fade*tanh(out.y)))
	wav.data = data
	return wav
