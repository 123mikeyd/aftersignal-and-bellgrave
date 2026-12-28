extends Node
## Winter cycle. All event times are in scene seconds; no changes to shared buses.

enum { ICE, CELLI, GALE, DRUM, HORN, CHOIR, FIDDLES, CRASH }
const RATE := 24000
const KEY := [69,45,60,33,45,57,69,60]
const SECONDS := [3,2,5,2,2,2,2,3]
const RISE := [0.004,0.32,0.6,0.003,0.12,0.62,0.27,0.006]
const TAIL := [0.6,0.63,0.9,0.32,0.44,0.85,0.54,0.7]
static var _bank: Dictionary = {}
var _worker := Thread.new()
var _index := 0
var _events: Array = []
var _voices: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _length := 0.0
var _time := 0.0
var _cursor := 0
var _cued := false

func _ready() -> void:
	_warm()

func _warm() -> void:
	if _worker.is_started():
		if _worker.is_alive():
			return
		_bank[_index] = _worker.wait_to_finish()
	while _index < KEY.size() and _bank.has(_index):
		_index += 1
	if _index < KEY.size():
		if _worker.start(_render.bind(_index)) != OK:
			_bank[_index] = _render(_index)

func _exit_tree() -> void:
	stop()
	if _worker.is_started():
		_bank[_index] = _worker.wait_to_finish()

# Each sustained desk completes integral cycles, including its vibrato and beating.
static func _tone(k: int, x: float) -> float:
	match k:
		CHOIR: # open vowel, resonances around 660 and 1100 Hz
			return 0.33*sin(x)+0.15*sin(2*x)+0.35*sin(3*x+0.7)+0.14*sin(4*x)+0.21*sin(5*x)+0.045*sin(11*x)
		HORN:
			return 0.46*sin(x)+0.34*sin(2*x+0.1)+0.23*sin(3*x)+0.13*sin(4*x)+0.09*sin(5*x)+0.05*sin(7*x)
		_:
			return 0.5*sin(x)+0.22*sin(2*x+1.2)+0.16*sin(3*x)+0.12*sin(4*x)+0.1*sin(5*x+2)+0.08*sin(7*x)+0.04*sin(9*x)

static func _render(k: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.stereo = true
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var frames := RATE * int(SECONDS[k])
	if k in [CELLI,HORN,CHOIR,FIDDLES]:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = frames
	var data := PackedByteArray()
	data.resize(frames*4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41813+k
	var low := Vector2.ZERO
	var mist := Vector2.ZERO
	var room := PackedVector2Array()
	room.resize(4931)
	var speed := TAU*440.0*pow(2.0,(int(KEY[k])-69)/12.0)
	var vibrato := 0.21 if k in [CHOIR,FIDDLES] else 0.063
	for i in frames:
		var t := float(i)/RATE
		var p := speed*t
		var a := PI*t
		var s := Vector2.ZERO
		if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			var left := _tone(k,p-a+vibrato*sin(9*a))
			var right := _tone(k,p+a+vibrato*sin(11*a+1.5))
			var center := _tone(k,p+vibrato*sin(10*a+0.7))
			s = Vector2(left,right)*0.36+Vector2.ONE*center*0.43
			s += Vector2(_tone(k,p+2*a+1.7),_tone(k,p-2*a+2.3))*0.17
		else:
			var noise := Vector2(rng.randf_range(-1,1),rng.randf_range(-1,1))
			low += (noise-low)*0.018
			mist += (noise-mist)*(0.13+0.06*sin(4.7*t))
			match k:
				ICE:
					s = Vector2(0.7,0.46)*(sin(p)*0.66+sin(2.006*p)*0.29)*exp(-1.73*t)
					s += Vector2(0.32,0.57)*(sin(3.14*p)+0.53*sin(5.27*p))*exp(-5.6*t)*0.44
					s += mist*exp(-51*t)*0.33
				DRUM:
					var head := p-8*exp(-24*t)-3*exp(-4*t)
					s = Vector2.ONE*(0.68*sin(head)+0.23*sin(1.51*head))*exp(-3*t)
					s += (mist+Vector2.ONE*0.16*sin(3.27*head))*exp(-23*t)
				GALE:
					var howl := 2010*t+68*sin(1.7*t)+11*sin(3.4*t)
					s = low*2.5+mist*0.42+Vector2(sin(howl),sin(howl+0.7))*0.044
					s *= sin(PI*t/5)*(0.64+0.19*sin(3.9*t)+0.13*sin(7*t))
				CRASH:
					s = (noise*0.27+mist*0.55)*exp(-1.95*t)+low*1.65*exp(-1.27*t)
					s += Vector2.ONE*0.42*sin(238*t-20*exp(-6*t))*exp(-1.6*t)
			var reflection := Vector2(room[(i+2114)%4931].y,room[(i+3158)%4931].x)
			room[i%4931] = s+reflection*0.55+room[i%4931]*0.22
			s = (s+reflection*0.32)*minf(1,t*650)*minf(1,(frames-i)/1800.0)
		data.encode_s16(i*4,int(clampf(s.x,-1,1)*32760))
		data.encode_s16(i*4+2,int(clampf(s.y,-1,1)*32760))
	wav.data = data
	return wav

func start(id: String, variant: int) -> void:
	stop()
	match id:
		"voyage": _voyage()
		"winterking": _king(clampi(variant,0,3))
		"winterend": _mercy(clampi(variant,0,2))
		_: return
	var t := 0.0
	var i := 0
	while t < _length:
		var level := 0.15 if id == "winterking" else 0.11
		if id == "winterend": level *= 0.78*(1-t/_length)
		_note(t,GALE, [57,61,55,59,60][i%5],5.8,level)
		t += 2.63
		i += 1
	_events.sort_custom(func(a,b): return a[0]<b[0])
	_mix()

func _note(t: float,k: int,key: int,d: float,gain: float) -> void:
	if t < _length:
		_events.append([t,k,pow(2.0,(key-int(KEY[k]))/12.0),minf(d,_length-t),gain])

# Chord rows: bass, three inner voices, then the featured line.
func _pad(t: float,d: float,c: Array,g: float,voices: float) -> void:
	_note(t,CELLI,c[0],d+0.46,0.18*g)
	_note(t+0.06,CELLI,c[1],d+0.33,0.092*g)
	_note(t+0.12,FIDDLES,c[3],d+0.26,0.078*g)
	if voices > 0:
		for j in range(1,4):
			_note(t+j*0.055,CHOIR,c[j],d+0.61,0.105*voices)

func _voyage() -> void:
	_length = 65
	# Mist, the oars in 3+3+2, a break in the ice, then landfall.
	var chart := [[38,50,57,64,69],[34,53,58,62,65],[41,48,57,65,72],[36,52,55,62,67],
		[38,50,53,57,69],[31,50,58,65,70],[34,53,57,62,74],[33,52,57,61,73],
		[38,50,57,65,74],[36,52,55,60,76],[34,53,58,62,77],[31,50,55,58,74],
		[39,51,58,67,70],[33,52,57,64,73],[38,50,53,60,74],[38,50,57,64,69]]
	for i in chart.size():
		var c: Array = chart[i]
		var t := 4.0*i
		var g: float = [0.48,0.56,0.64,0.7,0.82,0.86,0.93,0.66,1,1,1.1,1,0.45,0.95,1.1,0.55][i]
		_pad(t,4,c,g,g if i in [2,3,6,8,9,10,11,12,13,14,15] else 0.0)
		_note(t,ICE,c[4],3,0.14*g)
		if i in [4,8,14]: _note(t,CRASH,57,3.3,0.22)
		if i in [0,12,15]: continue
		_note(t+0.27,HORN,c[4]-12,2.53,0.165*g)
		_note(t+2.52,HORN,c[3]-5 if i==7 else c[3],1.68,0.13*g)
		for j in 8:
			var accent := j in [0,3,6]
			if accent and i>=4: _note(t+j*0.5,DRUM,32 if j==0 else 39,1.7,0.24*g if j==0 else 0.13*g)
			if i>=4 or accent:
				_note(t+j*0.5,CELLI,c[[1,2,3,1,3,2,1,2][j]],0.42,0.13*g if accent else 0.075*g)
			if i in [8,9,10,11,13,14] and j in [3,5,6]:
				_note(t+j*0.5,FIDDLES,c[4]+[0,0,0,0,0,-2,0,0][j],0.96,0.12)

func _king(v: int) -> void:
	_length = [26.0,25.0,28.0,29.0][v]
	var root: int = [36,33,38,34][v]
	var path: Array = [[0,1,0,-2,3,1,0],[0,3,6,5,1,-1,0],[0,-2,-4,0,6,1,0],[0,7,1,4,3,6,0]][v]
	var call: Array = [[7,8,3,0],[0,6,5,3],[12,10,7,8],[3,0,7,13]][v]
	var beat := _length/28.0
	for i in 7:
		var t := i*4*beat
		var r := root+int(path[i])
		var g: float = [0.73,0.65,0.93,0.52,1,0.79,1.16][i]
		_pad(t,4*beat,[root if i<3 else r,r+12,r+19,r+27],g,g if i>=2 else 0.0)
		if i in [0,3,6]: _note(t,ICE,r+36,3,0.15)
		if i in [2,4,6]:
			_note(t,CRASH,55+v,3.4,0.26)
			_note(t,HORN,r+7,3.6*beat,0.16)
		if i==3: continue
		for j in 4:
			var at := t+j*beat
			if j==0 or (i>=2 and j!=1):
				_note(at,DRUM,30+v+2*j,1.8,0.29*g if j==0 else 0.18*g)
			if i in [1,5] or j==0:
				_note(at,HORN,r+12+int(call[j]),beat*(1.17 if i in [1,5] else 3.4),0.19*g)
			if i==5:
				for subdivision in 3:
					_note(at+beat*subdivision/3,DRUM,43+subdivision,0.44,0.046*(j+1))

func _mercy(v: int) -> void:
	_length = 48
	# One plea, three answers: suspended, homecoming, or a major third above the pedal.
	var chart := [[38,50,53,60,69],[34,50,57,65,70],[41,48,57,60,72],[36,52,55,62,67],
		[31,50,58,62,70],[38,53,57,64,69],[39,51,58,67,75],[36,52,55,60,76]]
	chart.append_array([[[34,53,57,62,74],[31,50,58,65,70],[33,52,57,62,69],[38,50,57,64,62]],
		[[41,53,57,60,77],[34,50,58,65,74],[36,52,55,62,72],[41,48,57,65,69]],
		[[31,50,55,59,74],[35,50,54,59,78],[33,52,57,61,76],[38,50,54,62,74]]][v])
	for i in chart.size():
		var t := i*4.0
		var c: Array = chart[i]
		var g: float = [0.45,0.5,0.6,0.58,0.78,0.69,0.83,0.94,1,0.85,0.61,0.43][i]
		_pad(t,4,c,g,g if i>=3 else 0.0)
		_note(t,FIDDLES,c[4],3.78,0.14*g)
		_note(t,ICE,c[2]+12,3,0.13)
		if i<11:
			_note(t+1.5,ICE,c[3]+12,2,0.089)
			_note(t+2.25,ICE,c[4],2.4,0.105)
			_note(t+2.86,FIDDLES,chart[i+1][4],1.34,0.094*g)
		if i in [4,6,7,8,9]:
			_note(t,DRUM,31,2.2,0.135*g)
			_note(t+0.35,HORN,c[4]-12,3.69,0.112*g)
		if i==8: _note(t,CRASH,51,4,0.11)

func _release(p: AudioStreamPlayer) -> void:
	p.stop()
	_voices.erase(p)
	_pool.append(p)

func _reset() -> void:
	for p in _voices.keys(): _release(p)
	_cursor = 0

func stop() -> void:
	_reset()
	_events.clear()
	_length = 0
	_time = 0
	_cued = false

func cue(time: float) -> void:
	if _length <= 0: return
	if time < _time-0.05 or time > _time+0.25: _reset()
	_time = maxf(0,time)
	_cued = true
	_mix()

func _process(delta: float) -> void:
	if _index < KEY.size(): _warm()
	if _length <= 0: return
	if not _cued: _time += delta
	_cued = false
	_mix()

func _mix() -> void:
	if _time >= _length:
		stop()
		return
	while _cursor < _events.size() and _events[_cursor][0] <= _time:
		var e: Array = _events[_cursor]
		var k: int = e[1]
		var age: float = _time-e[0]
		if age >= e[3]:
			_cursor += 1
			continue
		if not _bank.has(k): break
		_cursor += 1
		var wav: AudioStreamWAV = _bank[k]
		var offset: float = age*e[2]
		if offset >= SECONDS[k] and not wav.loop_mode: continue
		var p: AudioStreamPlayer
		if _pool.is_empty():
			p = AudioStreamPlayer.new()
			add_child(p)
		else: p = _pool.pop_back()
		p.stream = wav
		p.pitch_scale = e[2]
		p.volume_db = -80
		p.play(fmod(offset,SECONDS[k]))
		_voices[p] = e
	for p: AudioStreamPlayer in _voices.keys():
		var e: Array = _voices[p]
		var age: float = _time-e[0]
		var d: float = e[3]
		if age >= d or not p.playing:
			_release(p)
			continue
		var k: int = e[1]
		var attack := minf(RISE[k],0.25*d)
		var release := minf(TAIL[k],0.48*d)
		var amp := smoothstep(0,attack,age)*smoothstep(0,release,d-age)
		p.volume_linear = amp*float(e[4])*smoothstep(0,1.2,_length-_time)
