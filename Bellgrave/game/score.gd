extends Node
## Cutscene clock in seconds. cue() can also scrub or skip a scene.
## All PCM is made locally; only the main thread touches the scene tree.

enum { HARP, BOWS, HORN, BELL, SKIN, ABYSS, VIOLINS, SURGE }
const ROOT := [62,45,45,69,33,26,69,57]
const RATE := 24000
const LENGTH := [2.4,2.0,2.0,4.2,2.1,5.8,2.0,3.2]
const ATTACK := [0.003,0.36,0.16,0.004,0.002,0.008,0.28,0.01]
static var _bank := {}
var _thread := Thread.new()
var _making := 0
var _events: Array = []
var _live: Dictionary = {}
var _idle: Array[AudioStreamPlayer] = []
var _length := 0.0
var _clock := 0.0
var _next := 0
var _external := false

func _ready() -> void:
	_prepare()

func _prepare() -> void:
	if _thread.is_started():
		if _thread.is_alive():
			return
		_bank[_making] = _thread.wait_to_finish()
	while _making < ROOT.size() and _bank.has(_making):
		_making += 1
	if _making < ROOT.size():
		_thread.start(_sample.bind(_making))

func _exit_tree() -> void:
	stop()
	if _thread.is_started():
		_bank[_making] = _thread.wait_to_finish()

static func _sample(k: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = RATE
	var frames := int(RATE * float(LENGTH[k]))
	var data := PackedByteArray()
	data.resize(frames * 4)
	var looped := k == BOWS or k == VIOLINS or k == HORN
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = frames
	var rng := RandomNumberGenerator.new()
	rng.seed = 7013 + k
	var low := 0.0
	var air := 0.0
	var base := TAU * 440.0 * pow(2.0, (int(ROOT[k])-69)/12.0)
	var hall := PackedVector2Array()
	hall.resize(4217)
	for i in frames:
		var t := float(i) / RATE
		var p := base * t
		var a := PI * t
		var noise := rng.randf_range(-1.0,1.0)
		low += 0.033 * (noise-low)
		air += 0.42 * (noise-air)
		var s := Vector2.ZERO
		match k:
			BOWS, VIOLINS, HORN:
				# Integer turns per two seconds: seamless unison, independent desks.
				var vibrato := 0.055 if k == HORN else (0.25 if k == VIOLINS else 0.09)
				var l := p - a + vibrato*sin(9*a+0.4)
				var r := p + a + vibrato*sin(11*a)
				var m := p + vibrato*sin(10*a+2.3)
				if k == HORN:
					s = Vector2(_brass(l),_brass(r))*0.24 + Vector2.ONE*_brass(m)*0.48
				else:
					s = Vector2(_bow(l),_bow(r))*0.31 + Vector2.ONE*_bow(m)*0.31
					s += Vector2(_bow(p+2*a+1.2),_bow(p-2*a+1.7))*0.14
					s += Vector2.ONE*air*0.018*sin(a)
			HARP:
				var pluck := sin(p)*exp(-2.1*t) + 0.46*sin(2.002*p)*exp(-4*t)
				pluck += (0.22*sin(3.007*p)+0.14*sin(5.03*p)+air*0.45)*exp(-12*t)
				s = Vector2(0.64,0.39)*pluck
			BELL:
				var toll := (0.4*sin(p)+0.18*sin(0.501*p))*exp(-0.98*t)
				toll += (0.27*sin(2.71*p)+0.19*sin(1.493*p))*exp(-2.2*t)
				toll += (0.17*sin(4.13*p)+0.11*sin(6.38*p))*exp(-6*t)
				s = Vector2(0.48,0.79)*toll + Vector2.ONE*0.08*sin(1.005*p)*exp(-1.5*t)
			SKIN:
				var skin := p - 4.9*exp(-36*t) - 1.8*exp(-9*t)
				var hit := 0.67*sin(skin)*exp(-3.2*t)+0.28*sin(1.59*skin)*exp(-5*t)
				hit += (air*0.66+0.21*sin(2.33*skin))*exp(-34*t)
				s = Vector2(0.86,0.81)*hit
			ABYSS:
				var fall := p - 12*exp(-8*t) - 26*exp(-0.86*t)
				var quake := (sin(fall)*0.59+sin(2*fall)*0.25+low*1.5)*exp(-0.74*t)
				s = Vector2.ONE*quake + Vector2(sin(3.03*fall),sin(2.98*fall))*0.16*exp(-1.1*t)
				s += Vector2.ONE*air*0.56*exp(-4*t)
			SURGE:
				var climb := p*(0.49+0.17*t)
				s = Vector2(sin(climb),sin(1.014*climb))*0.18 + Vector2.ONE*(low+air*0.38)
				s *= pow(t/3.2,2.8)
		if not looped:
			# Cross-fed early reflections, unequal paths; no global bus edits.
			var echo := Vector2(hall[(i+2674)%4217].y,hall[(i+1980)%4217].x)
			hall[i%4217] = s + echo*0.54 + hall[i%4217]*0.25
			s = (s+echo*0.24)*minf(1.0,(frames-i)/1200.0)*minf(1.0,t*950.0)
		data.encode_s16(i*4,int(clampf(s.x,-1,1)*32760))
		data.encode_s16(i*4+2,int(clampf(s.y,-1,1)*32760))
	wav.data = data
	return wav

static func _bow(x: float) -> float:
	return 0.52*sin(x)+0.27*sin(2*x+0.4)+0.18*sin(3*x)+0.12*sin(4*x+1.8)+0.08*sin(5*x)+0.052*sin(7*x)+0.034*sin(9*x)

static func _brass(x: float) -> float:
	return 0.56*sin(x)+0.32*sin(2*x)+0.21*sin(3*x+0.3)+0.11*sin(4*x)+0.05*sin(6*x)

func start(id: String, variant: int) -> void:
	stop()
	match id:
		"intro":
			_length = 38.0
			_camp()
		"night":
			_length = 68.0
			_night()
		"duel":
			var v := clampi(variant,0,4)
			_length = [14.0,16.0,18.0,38.0,20.0][v]
			_arrival(v)
		"end":
			_length = 52.0
			_ending(clampi(variant,1,3))
	_events.sort_custom(func(a,b): return a[0] < b[0])
	_mix()

func stop() -> void:
	for player in _live.keys():
		_release(player)
	_length = 0.0
	_next = 0
	_clock = 0.0
	_external = false
	_events.clear()

func _release(player: AudioStreamPlayer) -> void:
	player.stop()
	_live.erase(player)
	_idle.append(player)

func cue(time: float) -> void:
	if _length <= 0.0:
		return
	_external = true
	if time < _clock-0.05 or time > _clock+0.25:
		for player in _live.keys():
			_release(player)
		_next = 0
	_clock = maxf(time,0.0)
	_mix()

func _process(delta: float) -> void:
	if _making < ROOT.size():
		_prepare()
	if _length > 0:
		if not _external:
			_clock += delta
		_external = false
		_mix()

func _mix() -> void:
	if _clock >= _length:
		stop()
		return
	while _next < _events.size() and _events[_next][0] <= _clock:
		var e: Array = _events[_next]
		var age: float = _clock-e[0]
		if age >= e[3]:
			_next += 1
			continue
		var k: int = e[1]
		if not _bank.has(k):
			break
		_next += 1
		var pitch := pow(2.0,(float(e[2])-int(ROOT[k]))/12.0)
		var offset := age*pitch
		if offset >= LENGTH[k]:
			if _bank[k].loop_mode == AudioStreamWAV.LOOP_DISABLED:
				continue
			offset = fmod(offset,LENGTH[k])
		var player: AudioStreamPlayer
		if _idle.is_empty():
			player = AudioStreamPlayer.new()
			add_child(player)
		else:
			player = _idle.pop_back()
		player.stream = _bank[k]
		player.pitch_scale = pitch
		player.volume_db = -80.0
		player.play(offset)
		_live[player] = e
	for player: AudioStreamPlayer in _live.keys():
		var e: Array = _live[player]
		var age: float = _clock-e[0]
		var span: float = e[3]
		if age >= span or not player.playing:
			_release(player)
			continue
		var attack := minf(ATTACK[e[1]],span*0.26)
		var env := smoothstep(0,attack,age+0.005)*smoothstep(0,minf(0.72,span*0.33),span-age)
		env *= lerpf(1.0,e[5],smoothstep(0,span*0.82,age))
		player.volume_linear = env*float(e[4])*smoothstep(0,1.55,_length-_clock)

func _n(at: float, kind: int, midi: float, span: float, gain: float, swell := 1.0) -> void:
	_events.append([at,kind,midi,span,gain,swell])

# Voicings are concert MIDI pitches: bass, inner desks, upper strings.
const DUSK := [38,45,53,64]
const ASH := [34,41,50,65]
const RIVER := [41,48,57,64]
const GLASS := [36,43,52,62]
const FROST := [31,43,50,58]
const VEIL := [33,45,52,61]
const RIFT := [26,39,45,56]
const DAWN := [38,45,54,64]

func _desks(at: float, span: float, chord: Array, gain: float, swell := 1.32) -> void:
	for j in chord.size():
		var key: int = chord[j]
		_n(at+j*0.036,VIOLINS if key>=58 else BOWS,key,span+0.45-j*0.036,
			gain*float([1.0,0.66,0.59,0.45][j]),swell)

# The campfire call: an open fifth, the close upper neighbour, then a
# delayed falling third. The rift crushes the fifth and reverses the turn.
func _call(at: float, beat: float, kind: int, pitches: Array, gain: float) -> void:
	var onset := [0.0,1.5,2.0,3.75,4.5,6.0]
	for j in pitches.size():
		var span := beat*(float(onset[j+1])-float(onset[j])+0.21 if j<5 else 2.18)
		if kind == BELL or kind == HARP:
			span = 3.6
		_n(at+beat*float(onset[j]),kind,pitches[j],span,gain*float([0.86,0.64,1,0.56,0.82,0.77][j]))

func _camp() -> void:
	var harmony := [DUSK,ASH,RIVER,GLASS,FROST,ASH,[33,45,50,64],DUSK]
	for bar in harmony.size():
		var c: Array = harmony[bar]
		var at := bar*4.5
		_desks(at,5.9 if bar==7 else 4.5,c,0.047 if bar<3 else 0.076)
		for j in (2 if bar==7 else 5):
			_n(at+float([0,0.58,1.11,2.81,3.42][j]),HARP,
				int(c[[0,1,2,1,3][j]])+(0 if j==4 else 12),3.4,0.135-j*0.012)
	_call(0.32,1.125,HARP,[62,69,70,65,62,60],0.20)
	_call(9.18,1.125,BOWS,[53,60,62,57,55,52],0.117)
	_call(18.25,1.125,VIOLINS,[62,69,70,67,65,62],0.105)
	_n(22.64,BELL,77,3.6,0.069)
	_call(27.12,1.125,HARP,[64,69,67,61,62,57],0.18)
	_n(33.92,BELL,69,4.0,0.083)

func _breach(at: float, root: int, power: float) -> void:
	_n(at-3.2,SURGE,57,3.21,power*0.28,1.9)
	_n(at,ABYSS,root,6.1,power*0.48)
	_n(at+0.032,SKIN,root+7,2.6,power*0.27)
	_n(at+0.13,BELL,root+31,6.0,power*0.23)
	_n(at+0.18,HORN,root+12,4.9,power*0.22,0.45)
	_n(at+0.32,HORN,root+18,3.5,power*0.105,0.48)

func _night() -> void:
	_call(0.08,1.41,HARP,[62,69,70,65,61,58],0.14)
	_desks(0,6,DUSK,0.057)
	_desks(6,6,[34,45,52,61],0.072)
	_n(9.7,BELL,57,6,0.13)
	_call(12,1.45,BOWS,[50,56,55,51,49,45],0.14)
	var chords := [[32,39,50,58],VEIL,RIFT,[26,38,44,57],[26,39,45,63],[26,44,51,64]]
	for bar in chords.size():
		var at := 12.0+4.0*bar
		_desks(at,3.0 if bar==5 else 4.0,chords[bar],0.058+0.011*bar,1.68)
		for j in (1 if bar==5 else 2):
			_n(at+2*j,SKIN,32,1.85,0.085+0.035*bar)
			_n(at+2*j+0.34,SKIN,39,1.13,0.045+0.016*bar)
		if bar>=2:
			for j in (6 if bar==5 else 8):
				_n(at+j*0.5,BOWS,[50,45,51,50][j%4],0.42,0.072+j*0.006)
	# A breath before the sky splits, then wildly separated choirs.
	_breach(36,26,1.0)
	for j in 5:
		_n(36.15+0.16*j,VIOLINS,[69,70,76,75,81][j],7.6-j*0.27,0.026,2.3)
	_desks(40,4,RIFT,0.094)
	_breach(44,25,0.83)
	_desks(44,5,[25,37,44,62],0.078)
	_desks(49,5,[29,41,47,63],0.083)
	_call(48,1.23,HORN,[38,44,43,39,37,32],0.18)
	for j in 8:
		_n(46+j*1.25,SKIN,33+j%3,2,0.21-0.014*j)
	_desks(54,6,[26,38,45,63],0.105,0.45)
	_desks(60,8,[26,45,51,64],0.05,0.39)
	_call(58.2,1.29,BELL,[62,69,70,65,61,50],0.099)

func _arrival(v: int) -> void:
	if v==3:
		# Istra recognises the call. The last note becomes the enemy pedal.
		_call(0.16,1.21,HARP,[62,69,70,65,62,61],0.194)
		_desks(0,5,DUSK,0.056)
		_desks(5,5,ASH,0.076)
		_call(9.9,1.24,VIOLINS,[69,76,77,72,70,68],0.105)
		_desks(10,5,FROST,0.091)
		_desks(15,4.5,VEIL,0.096,1.85)
		_n(17,BELL,61,5,0.21)
	var root: int = [31,29,28,26,25][v]
	var sig: Array = [[0,7,10,5,3,0],[0,1,7,8,6,1],[0,5,3,10,7,6],[0,7,8,3,1,0],[0,6,13,12,7,1]][v]
	var at := 20.0 if v==3 else 0.0
	var beat := (_length-at)/16.0
	var line := []
	for step in sig:
		line.append(root+12+int(step))
	_call(at,beat,HORN,line,0.205)
	_call(at+beat*8,beat,VIOLINS,line.map(func(x): return x+24),0.114)
	for bar in 4:
		var t := at+bar*beat*4
		var bass: int = root+int([0,sig[3],sig[4],0][bar])
		_desks(t,4*beat,[bass,bass+12,bass+19,root+36+int(sig[bar])],0.084,1.46)
		var pulse: Array = [[0,1.5,3],[0,0.75,2.5],[0,1,1.5,3],[0,2.5],[0,0.5,1.5,2.75,3.5]][v]
		for step in pulse:
			_n(t+float(step)*beat,SKIN,root+(7 if step==0 else 12),2,0.25 if step==0 else 0.146)
		if bar!=2:
			_n(t,BELL,bass+36,3.7,0.122)
	_breach(at+8*beat,root,0.69)

func _ending(v: int) -> void:
	var cadence: Array = [[FROST,ASH,VEIL,DUSK],[ASH,GLASS,RIVER,[41,48,57,65]],
		[FROST,GLASS,VEIL,DAWN]][v-1]
	var harmony := [DUSK,ASH,FROST,VEIL,DUSK,RIVER,GLASS,ASH,GLASS]+cadence
	for bar in harmony.size():
		var at := 4.0*bar
		var c: Array = harmony[bar]
		var gain: float = [0.04,0.05,0.056,0.063,0.072,0.084,0.088,0.099,0.112,0.13,0.135,0.112,0.075][bar]
		_desks(at,4,c,gain)
		if bar>=4 and bar<=11:
			for j in 6:
				_n(at+j*0.6667,HARP,int(c[[0,1,2,1,3,2][j]])+(0 if j==4 else 12),2.7,gain*0.95)
		if bar>=6 and bar<=11:
			_n(at,HORN,int(c[0])+12,4.4,gain*1.18,1.32)
			_n(at,SKIN,33,2.3,gain*1.73)
			_n(at+2.67,SKIN,40,1.6,gain)
	_call(0.18,1.85,BOWS,[50,57,58,53,50,49],0.145)
	_n(5.3,BELL,62,5.1,0.077)
	_call(15.88,1.02,HARP,[62,69,70,65,64,60],0.213)
	_call(24,1.0,VIOLINS,[67,74,76,72,70,65],0.124)
	_n(32.8,SURGE,57,3.2,0.173)
	_n(36,BELL,74,4.3,0.181)
	var answer: Array = [[74,81,82,77,76,73],[70,77,79,76,72,69],[74,81,83,79,76,78]][v-1]
	_call(36,1.46,VIOLINS,answer,0.153)
	_n(47.94,BELL,[62,65,74][v-1],4.1,0.134)
	_n(48.1,HARP,[65,69,66][v-1],3.4,0.148)
