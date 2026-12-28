extends Node
## Local stereo ambience. No bus edits or gameplay RNG consumption.

const RATE := 22050.0
const BLOCK := 256
const DT := BLOCK / RATE
const MASK := 32767
const WALK := [0.26, 0.24, 0.26, 0.24]
const TROT := [0.09, 0.41, 0.09, 0.41]
const GALLOP := [0.17, 0.145, 0.205, 0.48]
const WEIGHT := [0.91, 0.76, 1.0, 0.86]

var _rng := RandomNumberGenerator.new()
var _player := AudioStreamPlayer.new()
var _out: AudioStreamGeneratorPlayback
var _buffer := PackedVector2Array()
var _events := PackedVector2Array()
var _cursor := 0
var _hooves: Array[PackedFloat32Array] = []
var _birds: Array[PackedFloat32Array] = []
var _drops: Array[PackedFloat32Array] = []
var _coals: Array[PackedFloat32Array] = []
var _region := -1
var _speed := 0.0
var _muted := true
var _blend := Vector4.ZERO
var _clock := 0.0
var _next := 0.0
var _step := 0.0
var _foot := 0
var _flock := 0
var _pan := 0.0
var _bass := Vector2.ZERO
var _dc := Vector2.ZERO
var _air := Vector2.ZERO
var _hiss := Vector2.ZERO
var _res := Vector2.ZERO
var _prev := Vector2.ZERO

func _ready() -> void:
	_buffer.resize(BLOCK)
	_events.resize(MASK + 1)
	for i in 6:
		_hooves.append(_strike(0.85 + i * 0.06))
		_birds.append(_call(i))
		_drops.append(_bubble(610.0 + i * 153.0, false))
		_coals.append(_bubble(92.0 + i * 41.0, true))
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 0.085
	_player.stream = stream
	add_child(_player)

func mix(region: int, speed: float, muted: bool) -> void:
	_speed = clampf(speed, 0.0, 26.0)
	region = clampi(region, 0, 3)
	if region != _region:
		_region = region
		_next = 0.25
		_flock = 0
	if muted != _muted:
		_muted = muted
		if muted:
			_player.stop()
			_out = null
			_events.fill(Vector2.ZERO)
			_blend = Vector4.ZERO
			_step = 0.0

func _process(_delta: float) -> void:
	if _muted:
		return
	if not _player.playing:
		_player.play()
		_out = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	while _out.get_frames_available() >= BLOCK:
		_render()
		if not _out.push_buffer(_buffer):
			break

# Bake short transients once. Hollow wall, softer ground impact and a delayed rim strike.
func _strike(pitch: float) -> PackedFloat32Array:
	var wave := PackedFloat32Array()
	wave.resize(3969)
	var soil := 0.0
	for i in wave.size():
		var t := i / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		soil += 0.18 * (noise - soil)
		var p := TAU * pitch * t
		var body := (0.31 * sin(p * 93.0 + 2.1 * (1.0 - exp(-120.0*t))) + 0.36 * soil) * exp(-30.0*t)
		var shell := (0.33 * sin(p * 389.0) + 0.17 * sin(p * 694.0) + 0.16 * noise) * exp(-92.0*t)
		var u := maxf(t - 0.012 * pitch, 0.0)
		var rim := (0.21 * sin(TAU * u * 1030.0) + 0.22 * noise) * exp(-155.0*u) * minf(1.0, u*3000.0)
		wave[i] = (body + shell + rim) * minf(t * 1800.0, 1.0)
	return wave

func _call(index: int) -> PackedFloat32Array:
	var wave := PackedFloat32Array()
	wave.resize(2866 + index * 482)
	var phase := 0.0
	for i in wave.size():
		var x := float(i) / wave.size()
		var sweep := sin(x * PI * (1.2 + index * 0.21))
		var trill := sin(x * TAU * (3.0 + index)) * x
		phase += TAU * (2190.0 + index * 231.0 + 671.0 * sweep + 168.0 * trill) / RATE
		wave[i] = sin(PI*x) * (0.75 + 0.25 * trill) * (sin(phase) + 0.09 * sin(phase*2.0))
	return wave

func _bubble(freq: float, hot: bool) -> PackedFloat32Array:
	var wave := PackedFloat32Array()
	wave.resize(3175 if hot else 5292)
	for i in wave.size():
		var t := i / RATE
		var p := TAU * freq * t * (1.0 + 0.57 * (1.0 - exp(-54.0*t)))
		var snap := _rng.randf_range(-1.0, 1.0) * exp(-260.0*t)
		var ring := sin(p) + 0.23 * sin(p * 2.39)
		wave[i] = (ring * exp((-48.0 if hot else -29.0)*t) + snap * (1.5 if hot else 0.4)) * minf(t*2100.0, 1.0)
	return wave

# Add to a fixed-size future audio timeline, including sub-block offsets and reflections.
func _place(wave: PackedFloat32Array, level: float, pan: float, delay: float = 0.0) -> void:
	var gain := Vector2(sqrt(1.0-pan), sqrt(1.0+pan)) * level
	var start := _cursor + int(delay * RATE)
	for i in wave.size():
		_events[(start + i) & MASK] += gain * wave[i]

func _gait() -> void:
	if _speed < 0.3:
		_step = 0.0
		_foot = 0
		return
	if _step < DT:
		var trot := smoothstep(5.0, 10.0, _speed)
		var gallop := smoothstep(12.0, 17.0, _speed)
		var gap := lerpf(WALK[_foot], TROT[_foot], trot)
		gap = lerpf(gap, GALLOP[_foot], gallop)
		var stride_hz := 0.46 + 0.067 * _speed
		var side := -0.19 if _foot == 0 or _foot == 3 else 0.19
		var level: float = (0.36 + 0.009 * _speed) * WEIGHT[_foot] * _rng.randf_range(0.93, 1.04)
		var tone := _rng.randi_range(0, 2) + (3 if _foot % 2 else 0)
		_place(_hooves[tone], level, side, _step)
		if _region == 3:
			_place(_hooves[tone], level * 0.13, -side, _step + 0.154)
		_step += gap * _rng.randf_range(0.96, 1.04) / stride_hz
		_foot = (_foot + 1) % 4
	_step -= DT

func _wildlife() -> void:
	_next -= DT
	if _next > 0.0:
		return
	var index := _rng.randi_range(0, 5)
	var side := _rng.randf_range(-0.83, 0.83)
	match _region:
		0:
			_next = 1.0
		1:
			if _flock == 0:
				_pan = side
				_flock = _rng.randi_range(2, 5)
			_place(_birds[index], _rng.randf_range(0.026, 0.057), _pan)
			_flock -= 1
			_next = _rng.randf_range(0.24, 0.41) if _flock else _rng.randf_range(1.8, 5.6)
		2:
			_place(_coals[index], _rng.randf_range(0.022, 0.10), side)
			_next = _rng.randf_range(0.045, 0.32)
		3:
			var level := _rng.randf_range(0.057, 0.103)
			_place(_drops[index], level, side)
			for delay in [0.113, 0.231, 0.378, 0.584, 0.816, 1.087]:
				level *= 0.64
				side = -side * 0.87
				_place(_drops[index], level, side, delay)
			_next = _rng.randf_range(0.68, 3.1)

func _render() -> void:
	_gait()
	_wildlife()
	_clock += DT
	var target := Vector4.ZERO
	target[_region] = 1.0
	_blend = _blend.lerp(target, 0.033)
	var gust := 0.66 + 0.22 * sin(_clock * 0.91) + 0.12 * sin(_clock * 2.31)
	var low := _blend.dot(Vector4(0.39 * gust, 0.091, 0.52, 0.21))
	var mid := _blend.dot(Vector4(0.106 * gust, 0.044, 0.068, 0.012))
	var high := _blend.dot(Vector4(0.019 * gust, 0.012, 0.038 * gust, 0.002))
	# Slowly moving narrow wind resonance driven by the same broadband turbulence.
	var pole := 1.985 * cos(TAU * (310.0 + 167.0 * gust) / RATE)
	var howl := _blend.x * gust * 0.00053
	for i in BLOCK:
		var noise := Vector2(_rng.randf() - 0.5, _rng.randf() - 0.5) * 2.0
		_bass += (noise - _bass) * 0.027
		_dc += (_bass - _dc) * 0.009
		_air += (noise - _air) * 0.14
		_hiss += (noise - _hiss) * 0.67
		var resonant := noise + pole * _res - 0.9851 * _prev
		_prev = _res
		_res = resonant
		var bed := (_bass - _dc) * low + (_air - _bass) * mid + (_hiss - _air) * high + resonant * howl
		_buffer[i] = bed + _events[_cursor]
		_events[_cursor] = Vector2.ZERO
		_cursor = (_cursor + 1) & MASK
