extends "res://score.gd"
## Four breaths per confession. Each row: cello, viola, then sung pitches.
## Zero leaves a space in the line; the strings can finish the thought.
const PARTS := [
	# Lark: the second hand takes the work; the first can finally rest.
	[[38,53,62,65,64,62], [41,57,60,65,67,69], [43,58,67,65,62,60], [38,57,64,66,62,0]],
	# The same two breaths keep fogging the spoon.
	[[38,53,62,65,64,63], [37,52,62,65,64,61], [36,51,62,65,64,63], [38,51,62,63,62,63]],
	# Nen: two short calls lengthen into a name he keeps.
	[[40,47,59,59,55,54], [43,50,59,59,62,57], [36,52,55,57,60,64], [40,47,59,59,56,52]],
	# Each new hand takes up the tread behind him.
	[[40,47,59,59,55,54], [39,46,58,58,54,53], [38,45,57,57,60,63], [40,46,59,59,54,0]],
	# Oda: hooked thumbs, a missed turn, then a whole dance.
	[[41,48,60,64,65,69], [38,53,69,67,65,62], [34,53,65,0,0,0], [41,57,60,64,65,69]],
	# A chain against the cheek. The answer never comes.
	[[41,48,60,64,65,61], [40,47,59,62,64,60], [38,53,60,64,65,69], [37,53,65,64,61,0]]
]
const ENTRIES := [[0.85,2.35,5.15,6.6], [1.1,1.95,3.6,6.55], [0.35,2.1,3.85,7.35]]
const VOICE := 8
static var _vowel: AudioStreamWAV
var _witness := false

func start(id: String, variant: int) -> void:
	_witness = id == "witness"
	if not _witness:
		super.start(id,variant)
		return
	stop()
	if not _vowel:
		_vowel = _sing()
	_length = 42.0
	var v := clampi(variant,0,5)
	var person := v >> 1
	var dark := v % 2 == 1
	var entries: Array = ENTRIES[person]
	for bar in 4:
		var t := bar*10.5
		var row: Array = PARTS[v][bar]
		var weight: float = [0.8,0.94,1.1,0.76][bar]
		_n(t,BOWS,row[0],10.5,0.09*weight,0.68)
		_n(t+0.21,BOWS,row[1],8.9,0.055*weight,1.2)
		for j in 4:
			var key: int = row[j+2]
			if key == 0:
				continue
			var at: float = entries[j]
			var until: float = entries[j+1] if j<3 else 9.92
			var span := until-at+0.14
			if dark and person == 0:
				span *= 0.73
			_n(t+at,VOICE,key,span,0.119*weight,0.78 if j%2 else 1.16)
		match person:
			0:
				_n(t+4.15,VIOLINS,row[2]+12,2.6,0.034,0.46)
				_n(t+8.15,VIOLINS,row[4]+12,2.3,0.041,0.55)
			1:
				for step in (8 if dark else 4):
					_n(t+step*1.25,BOWS,row[0]+(12 if step%2 else 7),0.74,0.052,0.55)
			2:
				for step in 12:
					if bar == 2 and not dark and step >= 3:
						break
					var turn: int = [0,7,12][step%3]
					_n(t+step*0.875,VIOLINS,row[1]+12+turn,0.81,0.038,0.55)
	_events.sort_custom(func(a,b): return a[0] < b[0])
	_mix()

# The parent bank is shared with other scenes. Keep the singer local to
# this score and use the same live player pool, seek cursor and stop logic.
func _mix() -> void:
	if not _witness:
		super._mix()
		return
	if _clock >= _length:
		stop()
		return
	while _next < _events.size() and _events[_next][0] <= _clock:
		var e: Array = _events[_next]
		var age: float = _clock-e[0]
		var k: int = e[1]
		if age >= e[3]:
			_next += 1
			continue
		if k != VOICE and not _bank.has(k):
			break
		_next += 1
		var player: AudioStreamPlayer
		if _idle.is_empty():
			player = AudioStreamPlayer.new()
			add_child(player)
		else:
			player = _idle.pop_back()
		player.stream = _vowel if k == VOICE else _bank[k]
		var base: int = 57 if k == VOICE else ROOT[k]
		player.pitch_scale = pow(2.0,(float(e[2])-base)/12.0)
		player.volume_db = -80
		player.play(fmod(age*player.pitch_scale,player.stream.get_length()))
		_live[player] = e
	for player: AudioStreamPlayer in _live.keys():
		var e: Array = _live[player]
		var age: float = _clock-e[0]
		var span: float = e[3]
		if age >= span:
			_release(player)
			continue
		var rise := 0.46 if e[1] == VOICE else 0.29
		var env := smoothstep(0,minf(rise,span*0.3),age)*smoothstep(0,minf(0.8,span*0.35),span-age)
		player.volume_linear = env*e[4]*lerpf(1.0,e[5],age/span)*smoothstep(0,1.8,_length-_clock)

# A3, a closed oo opening toward ah. Integral cycles across the loop seam.
static func _sing() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = RATE*2
	var pcm := PackedByteArray()
	pcm.resize(wav.loop_end*2)
	for i in wav.loop_end:
		var a := PI*i/RATE
		var x := 440*a + 0.21*sin(9*a+0.3*sin(2*a)) + 0.12*sin(3*a)
		var open := 0.5-0.5*cos(2*a)
		var s := 0.38*sin(x)+(0.26-0.13*open)*sin(2*x+0.2)
		s += (0.08+0.18*open)*sin(3*x)+0.13*sin(4*x+0.5)+0.085*sin(5*x)+0.025*sin(11*x)
		pcm.encode_s16(i*2,int(s*28500))
	wav.data = pcm
	return wav
