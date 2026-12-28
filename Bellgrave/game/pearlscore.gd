extends "res://score.gd"

# Three for me, two for you. Neri's spoon becomes the pulse of the sea.
const KNOCK := [0, 1, 2, 6, 7]
const PEARL := [38, 45, 52, 65]
const REEDS := [34, 41, 48, 62]
const MILL := [31, 43, 53, 58]
const BRIDGE := [38, 45, 54, 64]

func start(id: String, variant: int) -> void:
	stop()
	match id:
		"pearldoor":
			_length = 65.0
			_descent()
		"seaking":
			_length = 30.0
			_lord(clampi(variant, 0, 4))
		"pearlend":
			_length = 78.0
			_bridge(clampi(variant, 0, 2))
		_:
			super.start(id, variant)
			return
	_events.sort_custom(func(a, b): return a[0] < b[0])
	_mix()

func _spoon(t: float, unit: float, key: int, gain: float) -> void:
	for i in 5:
		_n(t + unit * int(KNOCK[i]), BELL, key if i < 3 else key - 5, 1.7,
			gain * float([1, 0.6, 0.82, 0.93, 0.65][i]))

# A phrase takes one full breath; onset positions include the final release.
func _breath(t: float, span: float, voice: int, notes: Array, gain: float,
		steps := [0, 3, 4, 6, 11, 16]) -> void:
	var unit := span / float(steps.back())
	for i in notes.size():
		var dur := unit * (int(steps[i+1]) - int(steps[i]))
		_n(t + unit * int(steps[i]), voice, notes[i], 2.5 if voice == HARP else dur + 0.17,
			gain * float([0.91, 0.69, 0.8, 1, 0.85][i]), 0.78)

func _descent() -> void:
	var depths := [[50,57,64,69],[48,55,62,69],[46,53,62,65],[45,52,58,64],
		[43,50,57,62],[41,48,55,62],PEARL,[36,43,50,63],REEDS,[33,40,51,58],
		MILL,[29,41,47,57],[26,38,45,52]]
	var song := [[76,74,69,72,67],[70,69,64,65,62],[62,60,57,58,53],
		[57,53,52,55,51],[50,48,45,46,40],[41,39,38,35,33]]
	for b in 13:
		var t := b * 5.0
		var c: Array = depths[b]
		_desks(t, 5, c, 0.042 + minf(b, 12-b)*0.009, 1.42 if b < 10 else 0.68)
		if b < 10:
			for j in 5:
				_n(t + 0.41*j, HARP, int(c[[3,2,1,2,0][j]]) + (0 if j==0 else 12), 3, 0.117 - b*0.007)
		if b >= 5:
			_n(t, SKIN, 38-b, 2.8, 0.15 if b < 11 else 0.07)
			_n(t+0.57, SKIN, 45-b, 1.8, 0.063)
	for i in 6:
		_breath(0.3 + i*10, 9.5, [HARP,VIOLINS,VIOLINS,BOWS,HORN,HORN][i], song[i], 0.122)
	_spoon(5.6, 0.24, 81, 0.118)
	_spoon(15.4, 0.29, 76, 0.155)
	_spoon(26, 0.36, 69, 0.108)
	_n(36.8, SURGE, 57, 3.2, 0.19, 1.6)
	_n(40, ABYSS, 29, 5, 0.34)
	_spoon(52, 0.55, 62, 0.083)
	_n(60, ABYSS, 26, 5, 0.21)
	_n(60.35, BELL, 50, 4.65, 0.135)

func _lord(v: int) -> void:
	# Bass itinerary, call and answering line, in Tidebook.LORDS order.
	var bass: Array = [[29,32,27,29,36,29],[35,36,35,30,36,35],[31,38,34,36,33,31],
		[26,26,29,32,27,26],[33,29,36,34,28,33]][v]
	var calls: Array = [[41,48,44,39,41],[71,72,66,65,71],[43,50,55,53,50],
		[50,51,57,56,53],[69,64,65,72,71]][v]
	var replies: Array = [[48,46,41,39,36],[72,71,77,78,72],[58,55,53,51,48],
		[53,60,59,56,50],[76,72,71,65,64]][v]
	var rhythm: Array = [[0,6,7,11,16,20],[0,1,7,8,13,20],[0,3,4,8,10,20],
		[0,5,10,12,17,20],[0,2,4,11,15,20]][v]
	var voice: int = [HORN,VIOLINS,HORN,BOWS,VIOLINS][v]
	_breath(0, 10, voice, calls, 0.155, rhythm)
	_breath(10, 10, voice, replies, 0.14, rhythm)
	_breath(20, 10, voice, calls, 0.18, rhythm)
	_n(16.8, SURGE, 57, 3.2, 0.13, 1.8)
	_n(20, ABYSS, bass[0], 5, 0.32)
	for b in 6:
		var t := 5.0*b
		var r: int = bass[b]
		var weight := 0.061 + 0.009*b
		_desks(t, 5, [r,r+12,r+19,r+int([31,30,27,24,26][v])], weight)
		match v:
			0: # Dorr: the cage swings back after each footfall.
				_n(t, SKIN, 29, 3, 0.32)
				_n(t+3, SKIN, 36, 2, 0.21)
				_n(t+3.44, BELL, r+24, 3, 0.115)
				_n(t+1, BOWS, r+7, 3.8, 0.057, 1.9)
			1: # Vaska: close incisions and a paired pulse.
				for j in 4:
					var hit := t + j*1.25
					_n(hit, SKIN, 35, 0.66, 0.17)
					_n(hit+0.21, SKIN, 42, 0.45, 0.095)
					_n(hit+0.58, HARP, r+24+j%2, 0.6, 0.147)
					_n(hit+0.75, BOWS, r+13-j%2, 0.32, 0.101)
			2: # Ulen: a battery answers the brass across the harbour.
				for j in [0,3,4,8,12,14,15]:
					_n(t+j*0.3125, SKIN, 31 if j%4==0 else 43, 1, 0.23 if j%4==0 else 0.1)
				for j in 4:
					_n(t+j*1.25, BOWS, r+int([12,19,15,19][j]), 0.85, 0.127)
			3: # Leviathan: draw the stops over a held pedal, then exhale.
				for j in 4:
					_n(t+j*0.44, HORN if j<2 else VIOLINS, r+int([7,12,31,36][j]), 4.88-j*0.44, 0.049, 1.72)
				_n(t+1.8, SURGE, 57, 3.2, 0.133)
			4: # Ossia answers the spoon in a mirror of plucked strings.
				_spoon(t+0.25, 0.37, r+36, 0.113)
				for j in 10:
					_n(t+j*0.5, HARP, r+int([24,31,39,38,31,26,31,38,39,31][j]), 2.2, 0.104)

func _bridge(v: int) -> void:
	# Water falls; the receipt and the bell. Each bank takes its own road.
	var road: Array = [PEARL,REEDS,MILL,[33,45,52,60],PEARL,[41,48,55,64],REEDS]
	road += [[MILL,[30,42,48,57],[29,41,48,56],[28,40,46,55],[27,39,46,53],[26,38,45,52]],
		[PEARL,[36,43,52,62],REEDS,MILL,[33,40,50,57],[38,45,52,57]],
		[[43,50,59,62],[45,52,61,64],[47,54,62,69],[43,50,59,66],[33,45,52,61],BRIDGE]][v]
	_n(0, ABYSS, 31, 5, 0.32)
	_breath(0.55, 11, BOWS, [52,50,45,48,46], 0.135)
	_breath(12, 12, HARP, [74,72,69,70,64], 0.2)
	_breath(24, 12, VIOLINS, [64,65,69,74,72], 0.118)
	_n(36, BELL, 62, 5.8, 0.187)
	_spoon(37, 0.39, 74, 0.111)
	var lines: Array = [[[55,53,50,48,42],[48,46,44,40,34],[39,38,33,34,26]],
		[[65,64,57,60,62],[62,60,57,58,55],[57,62,64,60,57]],
		[[71,69,62,66,73],[74,76,78,83,79],[76,73,69,76,78]]][v]
	for i in 3:
		_breath(42+i*12, 11.8, [BOWS,VIOLINS,VIOLINS][v], lines[i], 0.125)
	for b in 13:
		var t := 6.0*b
		var c: Array = road[b]
		var gain: float = [0.065,0.048,0.055,0.061,0.072,0.093,0.11,0.076,0.082,0.094,0.104,0.089,0.057][b]
		if b >= 7:
			gain *= float([0.63,0.88,1.12][v])
		_desks(t, 6, c, gain, 0.43 if b==12 else 1.25)
		if b in [4,5,6] or (b>=7 and v==2 and b<12):
			_n(t, HORN, int(c[0])+12, 6, gain, 1.16)
			_n(t, SKIN, 33, 2.6, gain*1.6)
		if b >= 7 and v==0:
			_n(t, BELL, int(c[0])+24, 5.9, 0.12)
			continue
		var count := 8 if b>=7 and v==2 else 5
		for j in count:
			var idx: int = [0,1,2,3,1,2,3,2][j]
			_n(t+j*5.4/count, HARP, int(c[idx])+(0 if idx==3 else 12), 2.7, gain*1.38)
	if v==2:
		_spoon(72.3, 0.27, 81, 0.12)
	elif v==1:
		_n(73.2, BELL, 69, 4.8, 0.088)
