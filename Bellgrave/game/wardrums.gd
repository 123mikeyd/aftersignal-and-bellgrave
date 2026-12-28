extends "res://score.gd"
## The Road Under Banners. Shares the theatre's synthetic instruments and clock.

func start(id: String, variant: int) -> void:
	if id != "triumph" and id != "march":
		super.start(id, variant)
		return
	stop()
	if id == "triumph":
		_length = 72.0
		_homecoming()
	else:
		_length = 24.0
		_sortie(clampi(variant, 0, 5))
	_events.sort_custom(func(a, b): return a[0] < b[0])
	_mix()

# Three-second bars, in six. Each pair is an eighth-note offset and pitch.
# A final zero pitch cuts a phrase short for a breath or an answering part.
func _sing(at: float, voice: int, line: Array, gain: float) -> void:
	for i in range(0, line.size(), 2):
		if line[i+1] == 0:
			continue
		var beat := float(line[i])
		var end := float(line[i+2]) if i+2 < line.size() else 12.0
		var weight := 1.0 if fmod(beat, 3.0) == 0 else 0.81
		_n(at+beat*0.5, voice, line[i+1], (end-beat)*0.5+0.16, gain*weight, 0.85)

const STANDARD := [38,45,54,62]
const GREEN := [31,43,50,59]
const OATH := [35,42,50,66]
const RIDE := [33,40,49,64]
const FIELDS := [40,47,55,62]
const CALL_UP := [0,50, 2,54, 2.5,57, 3,62, 5,61, 6,59, 9,55, 11,57]

func _drums(at: float, hits: Array, gain: float) -> void:
	for step in hits:
		var beat := float(step)
		var deep := beat == 0 or beat == 3
		_n(at+beat*0.5, SKIN, (33 if beat == 0 else 38) if deep else 45,
			1.8 if deep else 0.74, gain*(1.0 if deep else 0.48))

func _homecoming() -> void:
	# The company answers the first horn from the far side of the gate.
	var road := [STANDARD,GREEN,OATH,RIDE,GREEN,STANDARD,FIELDS,RIDE,GREEN,OATH,RIDE,STANDARD]
	for bar in road.size():
		var t := bar*3.0
		var c: Array = road[bar]
		var power := 0.79 if bar < 4 else (1.0 if bar < 8 else 1.16)
		_desks(t, 3, c, 0.088*power, 0.62 if bar == 11 else 1.35)
		_drums(t, [0] if bar == 11 else ([0,2,3,4.5,5,5.5] if bar%4 == 3 else [0,2,3,5]), 0.205*power)
		if bar in [0,4,8,11]:
			_n(t+0.04, BELL, 74 if bar != 4 else 71, 3.8, 0.124)
		if bar >= 4 and bar < 11:
			_n(t+0.06, HORN, c[1], 2.86, 0.083, 1.33)
			for j in 6:
				_n(t+j*0.5, BOWS, c[[1,2,1,0,1,2][j]], 0.42, 0.067*power)
	_sing(0, HORN, CALL_UP, 0.201)
	_sing(6, HORN, [0,59, 1,57, 2,54, 3,50, 5,54, 6,52, 9,57, 11,0], 0.18)
	_sing(6, VIOLINS, [0,74, 4,71, 6,69, 9,73], 0.09)
	_sing(12, VIOLINS, [0,67, 2,71, 2.5,74, 3,79, 5,76, 6,78, 9,74, 11,69], 0.141)
	_sing(18, VIOLINS, [0,71, 2,74, 3,76, 5,79, 6,76, 8,74, 9,73, 10,69], 0.132)
	_sing(18, HORN, [0,55, 3,59, 6,57, 10,61], 0.152)
	_sing(24, HORN, [0,59, 2,62, 3,67, 5,64, 6,66, 9,62, 11,59], 0.194)
	_sing(24, VIOLINS, [0,74, 3,71, 6,74, 8,76, 9,78], 0.134)
	_sing(30, HORN, [0,57, 2,61, 2.5,64, 3,69, 5,64, 6,62, 11,0], 0.202)
	_sing(30, VIOLINS, [0,76, 3,73, 6,74], 0.129)

	# 36s: the ranks pass by. The two quick notes of the salute slow into
	# a private exchange between a plucked string and a single low bow.
	var hearth := [OATH,GREEN,DAWN,FIELDS,GREEN,[33,45,52,62]]
	for bar in hearth.size():
		var t := 36.0+bar*3
		var c: Array = hearth[bar]
		_desks(t, 3, c, 0.052, 0.9)
		for j in (2 if bar == 5 else 4):
			_n(t+float([0,0.52,1.49,2.24][j]), HARP, int(c[[0,1,2,1][j]])+12, 2.7, 0.119-j*0.013)
	_sing(36, BOWS, [0,50, 3,54, 5,57, 6,59, 10,55], 0.113)
	_sing(42, VIOLINS, [0,66, 3,69, 5,71, 6,67, 9,64], 0.084)
	_sing(48, BOWS, [0,55, 4,50, 6,52, 9,49, 11,0], 0.096)
	_n(51.48, HARP, 69, 2.6, 0.138)

	# 54s: the third flattens. Gold flashes twice; the last salute is
	# buried under a D pedal with a foreign E-flat still sounding above it.
	var shard := [DUSK,ASH,[31,43,51,62],[33,45,52,58],[26,45,53,63],[26,38,45,63]]
	for bar in shard.size():
		_desks(54.0+bar*3, 3, shard[bar], 0.062+bar*0.007, 1.65 if bar < 5 else 0.32)
	_n(54, BELL, 77, 4, 0.118)
	_n(57.25, BELL, 76, 4, 0.098)
	_sing(54, BOWS, [0,50, 3,53, 5,57, 6,58, 9,53], 0.122)
	_sing(60, VIOLINS, [0,67, 3,63, 6,64, 9,61], 0.079)
	for t in [60,63,65]:
		_drums(t, [0,0.65], 0.139)
	_n(66, ABYSS, 26, 5.9, 0.289)
	_sing(66, HORN, [0,38, 2,41, 2.5,44, 3,39, 8,38], 0.138)
	_n(68.6, BELL, 63, 3.4, 0.101)

# Six routes: convoy, prisoners, hold, assault, powder, wagons. Each has
# its own footfall and two-bar signal. Their replies converge on the road.
const ROUTES := [
	[STANDARD,GREEN,OATH,RIDE,FIELDS,GREEN,RIDE,STANDARD],
	[OATH,GREEN,FIELDS,OATH,GREEN,STANDARD,RIDE,OATH],
	[DUSK,GLASS,ASH,DUSK,FROST,ASH,VEIL,DUSK],
	[GREEN,STANDARD,FIELDS,GREEN,OATH,FIELDS,RIDE,STANDARD],
	[FIELDS,OATH,GREEN,FIELDS,GLASS,GREEN,RIDE,FIELDS],
	[ASH,RIVER,GLASS,DUSK,FROST,ASH,VEIL,STANDARD]]
const STEPS := [[0,2,3,5],[0,3.5],[0,1,1.5,3,4],[0,2,2.5,3,5],[0,1.5,3,4.5,5.5],[0,2,3,4.5]]
const SIGNALS := [CALL_UP,
	[1,54, 3,50, 5,54, 6,55, 8,59, 9,57, 10,55],
	[0,50, 1,50, 1.5,53, 3,57, 6,55, 9,52, 11,48],
	[0,55, 2,59, 3,62, 4,67, 6,66, 8,62, 9,57],
	[0,52, 1.5,59, 3,55, 4.5,52, 6,54, 9,50, 10.5,54],
	[0,53, 2,50, 3,58, 5,62, 6,60, 9,57, 11,53]]

func _sortie(v: int) -> void:
	var route: Array = ROUTES[v]
	var signal_notes: Array = SIGNALS[v]
	_sing(0, BOWS if v == 1 else HORN, signal_notes, 0.155)
	for bar in 8:
		var t := bar*3.0
		var c: Array = route[bar]
		_desks(t, 3, c, 0.06+0.005*bar, 0.56 if bar == 7 else 1.26)
		_drums(t, [0] if bar == 7 else STEPS[v], 0.127+0.012*bar)
		if bar == 3 or bar == 6:
			_drums(t, [5.25,5.75], 0.14)
		if bar in [0,4]:
			_n(t+0.13, BELL, int(c[2])+12, 3.8, 0.089)
		if bar < 7:
			for j in (6 if bar >= 3 else 3):
				var key := int(c[[1,2,1,0,2,1][j]])
				var pluck := v in [1,5] or (v == 0 and bar < 3)
				_n(t+0.5*j, HARP if pluck else BOWS, key+(12 if pluck else 0), 2.1 if pluck else 0.44, 0.094)
		if bar >= 2:
			_n(t, VIOLINS, int(c[2])+12, 3.24, 0.079, 1.28)
			_n(t+1.46, VIOLINS, int(c[1])+12, 1.7, 0.062)
		if bar >= 4:
			_n(t, HORN, int(c[0])+12, 3.16, 0.128, 1.14)
			_n(t+1.5, HORN, c[2], 1.57, 0.099)
	# A high echo of just the opening gesture over the final cadence.
	var echo := signal_notes.slice(0, 6)
	for i in [1,3,5]:
		echo[i] += 12
	echo.append_array([6, int(route[7][0])+36])
	_sing(18, VIOLINS, echo, 0.093)
