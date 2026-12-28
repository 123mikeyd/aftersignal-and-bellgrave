extends "res://score.gd"
## The unburied vow. Both movements share the knight's rising sixth.
const PERIOD := 100.0
var _war := false
var _tails := 0
static var _vowel: AudioStreamWAV

func start(id: String, variant: int) -> void:
	if id != "laststand" and id != "finalwar":
		super.start(id, variant)
		return
	stop()
	if not _vowel:
		_vowel = _singers()
	_war = id == "finalwar"
	_length = PERIOD if _war else 42.0
	if _war:
		_battle()
		# Pickups also reconstruct the ringing tails when seeking near zero.
		for i in _events.size():
			var e: Array = _events[i]
			if e[0] + e[3] > PERIOD:
				var pickup := e.duplicate()
				pickup[0] -= PERIOD
				_events.append(pickup)
				_tails += 1
	else:
		_requiem()
	_events.sort_custom(func(a,b): return a[0] < b[0])
	_mix()

func stop() -> void:
	_war = false
	_tails = 0
	super.stop()

func cue(time: float) -> void:
	super.cue(fmod(maxf(time,0.0),PERIOD) if _war else time)

func _mix() -> void:
	if _war:
		if _clock >= PERIOD:
			_clock = fmod(_clock,PERIOD)
			_next = _tails
			for player in _live:
				var shifted: Array = _live[player].duplicate()
				shifted[0] -= PERIOD
				_live[player] = shifted
		_length = PERIOD + 2.0 # Bypass the cinematic master fade.
	super._mix()
	if _war:
		_length = PERIOD
	# Use the bowed envelope and pitch reference, not the shared bank, for voices.
	for player: AudioStreamPlayer in _live:
		var e: Array = _live[player]
		if e.size() == 7 and player.stream != _vowel:
			player.stream = _vowel
			player.play(fmod((_clock-float(e[0]))*player.pitch_scale,2.0))

# Three slightly independent throats. Integer cycles in two seconds keep
# the vibrato and the closed-to-open vowel motion continuous at the splice.
static func _singers() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = RATE*2
	var pcm := PackedByteArray()
	pcm.resize(RATE*8)
	for i in RATE*2:
		var a := PI*i/RATE
		var p := 220*a
		var open := 0.5-0.5*cos(2*a)
		var mid := _mouth(p+0.11*sin(9*a),open)
		var l := _mouth(p-a+0.14*sin(10*a+1.1),open)
		var r := _mouth(p+a+0.10*sin(11*a+2.2),open)
		pcm.encode_s16(i*4,int((mid+l)*13900))
		pcm.encode_s16(i*4+2,int((mid+r)*13900))
	wav.data = pcm
	return wav

static func _mouth(p: float, open: float) -> float:
	return 0.38*sin(p)+0.14*sin(2*p)+(0.24-0.13*open)*sin(3*p+0.2) + open*0.19*sin(4*p)+0.105*sin(6*p+0.5)+0.047*sin(7*p)

func _choir(at: float, span: float, chord: Array, gain: float, swell := 1.45) -> void:
	for j in chord.size():
		_events.append([at+j*0.043,BOWS,chord[j],span-j*0.043,gain*(1.0-0.13*j),swell,true])

func _phrase(at: float, unit: float, kind: int, notes: Array, beats: Array, gain: float) -> void:
	for i in notes.size():
		var hold := unit*float(beats[i])
		if notes[i] != 0:
			_n(at,kind,notes[i],2.8 if kind==HARP else hold+0.16,gain*(1.0 if hold>0.54 else 0.79),1.13)
		at += hold

func _requiem() -> void:
	# The god speaks in parallel fifths. The knight answers alone.
	_n(0,ABYSS,26,5.5,0.34)
	_n(0.08,BELL,50,7,0.20)
	_choir(0,6.4,[38,45,51],0.108)
	_phrase(1.2,0.75,HORN,[38,45,44,39,38],[3,1,2,2,4],0.148)
	_choir(6,5.7,[34,41,50,57],0.115,0.48)
	_desks(6.1,4.8,[34,46,53,64],0.072,0.54)
	_n(10.6,BELL,81,2.9,0.11)
	# Memory: a small harp figure under a delayed violin answer.
	_phrase(11.55,0.72,HARP,[57,65,64,62,69,67,60,62],[2,1,1,3,1.5,0.5,2,4],0.215)
	_desks(12,4.5,RIVER,0.045)
	_desks(16.5,4.5,ASH,0.065)
	_phrase(16.5,0.75,VIOLINS,[62,70,69,65,64,62],[2,1,1,2,1,3],0.104)
	_choir(20.7,4.0,[33,45,52,61],0.075,1.85)
	_n(21.1,SURGE,57,3.2,0.12,1.6)
	# Rage: compress the vow against the drums, then cut to one toll.
	for b in 6:
		var t := 24.3+b*2.5
		var c: Array = [DUSK,[39,46,55,63],ASH,FROST,VEIL,[26,38,45,62]][b]
		_desks(t,2.5,c,0.079+0.009*b)
		_choir(t,2.9,[c[1],c[2],c[3]],0.082+0.009*b)
		_drums(t,b,0.84+b*0.08)
		if b in [0,5]: _n(t,ABYSS,26,4,0.29)
	_phrase(24.3,0.625,HORN,[45,53,52,50,46,55,53,50,49,52,50],[2,1,1,4,2,1,1,3,3,2,4],0.161)
	_phrase(29.3,0.625,VIOLINS,[70,69,65,67,74,73,76,74],[3,1,2,2,1,2,1,4],0.128)
	_n(39.25,BELL,62,2.75,0.22)
	_n(39.67,HARP,57,2.3,0.17)

# Two large skins and the dry answering strokes of a smaller tabor.
func _drums(t: float, bar: int, force: float) -> void:
	var accents: Array = [[0,3,6,8,12],[0,4,7,10,14],[0,3,6,11,12],[0,5,8,11,14]][bar%4]
	for step in accents:
		var heavy: bool = step==0 or step==8
		_n(t+step*0.15625,SKIN,31 if heavy else 38,1.32,(0.31 if heavy else 0.188)*force)
	for step in ([3,6,9,12,13,14,15] if bar%4==3 else [2,5,10,13]):
		_n(t+step*0.15625+0.018,SKIN,48+step%3,0.39,force*(0.074+0.026*(step%3)))

func _battle() -> void:
	# Forty 4/4 bars at 96 BPM. Broken march, lament, pursuit, coronation.
	var flat_two := [39,46,55,63]
	var road := [DUSK,ASH,FROST,VEIL,DUSK,flat_two,GLASS,VEIL,
		ASH,RIVER,GLASS,DUSK,FROST,ASH,flat_two,VEIL,
		DUSK,RIVER,ASH,GLASS,FROST,DUSK,flat_two,VEIL,
		DUSK,GLASS,ASH,FROST,flat_two,ASH,VEIL,VEIL,
		ASH,GLASS,DUSK,RIVER,FROST,flat_two,VEIL,VEIL]
	for b in road.size():
		var t := b*2.5
		var c: Array = road[b]
		var quiet := b>=16 and b<20
		var force: float = [0.96,1.04,0.53,1.09,1.16][b/8]
		if b>=20 and b<24: force += (b-19)*0.13
		_desks(t,2.5,c,0.085*force,1.24)
		if quiet:
			_n(t,SKIN,31,2,0.19)
			_phrase(t,0.625,HARP,[c[2],c[3],c[1]+12,c[2]+12],[1.5,0.5,1,1],0.165)
		else:
			_drums(t,b,force)
			var cells: Array = [0,1,0,2,1,0,2,1] if b%2==0 else [0,0,1,2,0,1,2,0]
			for j in 8:
				var key: int = c[cells[j]]
				_n(t+j*0.3125,BOWS,key+12 if cells[j]==0 else key,0.266,force*(0.148 if j in [0,3,6] else 0.094),0.58)
		if b%4!=3 or b>=20:
			_choir(t,2.87,[c[1],c[2],c[3]],0.104 if quiet else force*0.092)
		if b%8==0 and not quiet:
			_n(t,ABYSS,26,4,0.24)
			_n(t+0.04,BELL,c[0]+36,4,0.159)
		if b in [7,23,31,39]: _n(t-0.7,SURGE,57,3.2,0.078,1.7)
	# Four-bar sentences. The last dominant resolves on the loop downbeat.
	var lines := [[45,53,52,50,46,43,49,52],[50,57,58,55,51,52,55,49],
		[65,74,72,69,67,64,65,62],[67,70,69,65,63,67,64,61],
		[57,65,64,60,62,65,64,60],[43,50,53,50,51,46,49,52],
		[50,58,57,55,53,50,46,43],[51,58,55,53,52,50,49,45],
		[70,77,76,72,74,69,72,77],[79,77,75,70,69,73,76,73]]
	for i in lines.size():
		var high := i in [2,3,4,8,9]
		var rhythm: Array = [[2,1,1,3,1,4,1.5,2.5],[3,0.5,0.5,2,2,3,1,4],[1.5,2,0.5,4,2,2,3,1]][i%3]
		_phrase(i*10,0.625,VIOLINS if high else HORN,lines[i],rhythm,0.123 if high else 0.165)
		if i in [6,7]:
			_phrase(i*10,0.625,VIOLINS,lines[i].map(func(x): return x+24),rhythm,0.077)
		if i>=8:
			_phrase(i*10,1.25,HORN,[lines[i][0]-24,lines[i][3]-24,lines[i][4]-24,lines[i][7]-24],[2,2,2,2],0.136)
