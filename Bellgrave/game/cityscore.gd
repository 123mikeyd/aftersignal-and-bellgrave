extends "res://score.gd"
## Exile cycle. Keep the original synth bank, player pool and scrub clock.

func start(id: String, variant: int) -> void:
	stop()
	match id:
		"awakening":
			_length = 62.0
			_rise()
		"cityking":
			_length = 28.0
			_procession(clampi(variant, 0, 3))
		"dawn":
			_length = 56.0
			_crossing(clampi(variant, 0, 2))
		_:
			return
	_events.sort_custom(func(a, b): return a[0] < b[0])
	_mix()

# Each pair is a concert pitch and its time until the next entrance. Zero rests.
func _line(at: float, voice: int, unit: float, gain: float, phrase: Array) -> void:
	for i in range(0, phrase.size(), 2):
		var duration := unit * float(phrase[i+1])
		if phrase[i] != 0:
			var tail := 3.4 if voice in [HARP, BELL] else duration + minf(0.24, duration*0.24)
			_n(at, voice, phrase[i], tail, gain, 0.77 if duration > 1.4 else 1.12)
		at += duration

func _rise() -> void:
	# Buried heartbeat. The cello cannot finish its rising fourth until 18s.
	_n(0, HARP, 50, 4, 0.14)
	_n(0.12, ABYSS, 26, 6, 0.22)
	_n(0, BOWS, 38, 11, 0.053, 0.36)
	_line(1.6, BOWS, 0.8, 0.101, [50,3,53,1,52,4,0,3,50,2,53,1,49,3])
	_n(7.6, BELL, 61, 6, 0.096)
	_desks(9, 6, [26,45,51,64], 0.039, 1.9)
	for t in [4.0, 8.1, 11.5, 14.2, 16.0]:
		_n(t, SKIN, 31, 1.6, 0.063+t*0.006)
		_n(t+0.29, SKIN, 38, 1, 0.04+t*0.003)
	_line(15.4, HARP, 0.4, 0.14, [57,2,61,1,64,1,69,2])
	var arc := [DUSK, ASH, FROST, VEIL, DUSK, RIVER, ASH, GLASS, [33,45,50,64], VEIL]
	for i in arc.size():
		var c: Array = arc[i]
		var t := 18.0+i*3.5
		_desks(t, 3.5, c, 0.051+i*0.007)
		for j in (4 if i<4 else 8):
			var key := int(c[[0,1,2,1,3,2,1,2][j]])
			_n(t+j*0.4375, HARP if i<4 else BOWS, key+12 if i<4 else key, 2.6 if i<4 else 0.36, 0.092 if j%3==0 else 0.065)
		if i>=4:
			_n(t, SKIN, 33, 2, 0.19)
			_n(t+2.625, SKIN, 40, 1, 0.126)
	_line(18, BOWS, 0.4375, 0.134, [50,3,53,1,52,2,57,4,58,3,53,3,55,5,50,2,52,1,49,6])
	_line(32, HORN, 0.4375, 0.151, [50,3,53,1,52,2,57,6,60,2,57,2,58,4,65,3,62,1,60,6,55,2,57,8,61,6])
	_line(39, VIOLINS, 0.875, 0.093, [74,3,70,1,67,2,72,2,74,4,76,2,73,2])
	_n(49.8, SURGE, 57, 3.2, 0.142)
	_n(53, ABYSS, 26, 6, 0.27)
	_desks(53, 8.7, [38,45,53,69], 0.118, 0.24)
	_line(53, HORN, 1, 0.16, [62,4,57,3])
	_line(56, HARP, 0.64, 0.16, [62,2,65,1,64,2,69,3])

func _procession(v: int) -> void:
	# Governor: rolling undertow. Master: coins against a 3+3+2 hammer.
	# Pope: antiphonal procession. Steward: a distorted echo of the hero.
	var roots: Array = [
		[31,29,27,26,31,34,32,31], [35,35,38,36,35,41,36,35],
		[29,36,32,34,29,27,36,29], [26,27,32,33,26,25,27,26]][v]
	var patterns: Array = [[0,3,5], [0,3,6], [0,4], [0,1,4,6,9]][v]
	var tick := 3.5 / float([6,8,8,10][v])
	for i in 8:
		var t := i*3.5
		var r := int(roots[i])
		var power := 0.77+i*0.05
		if i==3:
			_n(t, BELL, r+36, 4, 0.136)
			_n(t+0.3, SURGE, 57, 3.2, 0.12)
			continue
		_desks(t, 3.4, [r,r+12,r+19,r+int([27,30,31,25][v])], 0.078*power)
		for beat in patterns:
			var hit := t+float(beat)*tick
			_n(hit, SKIN, 32 if beat==0 else 39, 1.4, power*(0.207 if beat==0 else 0.115))
			if v==1:
				_n(hit+0.08, BELL, r+36, 1.2, 0.102)
				_n(hit, HORN, r+12, 0.37, 0.16)
			elif v==3:
				_n(hit, BOWS, r+int([12,13,18][beat%3]), 0.31, 0.127)
		if v==0:
			_line(t, HARP, tick, 0.123, [r+31,1,r+27,1,r+24,1,r+19,2,r+24,1])
		elif v==2:
			_n(t, BELL, r+31, 4, 0.164)
			_n(t+1.75, HORN, r+19, 1.8, 0.098)
	_n(14, ABYSS, roots[4], 5, 0.298)
	_n(24.5, ABYSS, roots[7], 3.5, 0.32)
	match v:
		0:
			_line(0, HORN, tick, 0.158, [50,4,46,2,45,3,41,3,39,5])
			_line(14, VIOLINS, tick, 0.117, [67,3,74,2,70,1,65,5,62,1,63,3,60,2,56,1,55,5])
		1:
			_line(0, VIOLINS, tick, 0.114, [71,3,72,1,77,2,76,2,71,5,0,1,72,2,74,3,80,3,77,2])
			_line(14, HARP, tick, 0.208, [71,2,77,1,83,3,72,2,77,2,80,1,84,2,77,3,72,3,66,3,60,2,59,6])
		2:
			_line(0, HORN, tick, 0.157, [53,6,55,2,60,8,56,6,55,2])
			_line(14, VIOLINS, tick, 0.126, [72,6,68,2,67,4,63,4,64,7,67,1,65,8])
		3:
			_line(0, HARP, tick, 0.188, [62,4,65,2,64,4,68,7,63,3,62,5,56,5])
			_line(14, HORN, tick, 0.17, [50,4,47,2,48,4,44,6,49,4,51,3,57,4,56,3,50,9])

func _crossing(v: int) -> void:
	# The same four-note question, then three incompatible answers.
	_line(0, HARP, 0.8, 0.179, [62,3,65,1,64,2,69,4])
	var road: Array = [
		[DUSK,ASH,FROST,VEIL,DUSK,GLASS,ASH,FROST,[32,39,51,60],VEIL,RIFT,[26,45,52,61]],
		[DUSK,ASH,GLASS,RIVER,FROST,ASH,VEIL,DUSK,RIVER,GLASS,ASH,VEIL],
		[DUSK,ASH,RIVER,GLASS,FROST,DUSK,ASH,GLASS,RIVER,FROST,ASH,VEIL]][v]
	for i in road.size():
		var t := i*4.0
		var c: Array = road[i]
		var strength := 0.045+0.008*i
		if v==0 and i>=7:
			strength = 0.084-0.012*(i-7)
		_desks(t, 4, c, strength, 0.72 if v==0 else 1.23)
		if v>0 and i>=2:
			var steps := 6 if v==1 else 8
			for j in steps:
				var k := int(c[[0,1,2,3,2,1,2,1][j]])
				_n(t+j*4.0/steps, HARP, k+12 if k<58 else k, 2.3, strength*0.88)
		if v==2 and i>=6:
			_n(t, HORN, int(c[0])+12, 4.3, strength)
			_n(t, SKIN, 33, 2, strength*1.45)
	match v:
		0: # The pulse leaves before the last boat. No tonic resolution.
			_line(8, BOWS, 0.8, 0.13, [55,4,53,1,52,3,49,2,50,5,48,4,43,1,46,5,43,4])
			_line(24, SKIN, 1, 0.102, [31,2,38,2,31,3,38,5,31,5])
			_line(32, VIOLINS, 1, 0.084, [72,3,68,1,64,4,63,3,62,1,61,5])
			_n(47, BOWS, 26, 9, 0.063, 0.23)
			_line(47.5, BELL, 1, 0.107, [62,3,65,1,64,4])
		1: # Horn and cello trade the debt; the added ninth remains.
			_line(8, BOWS, 1, 0.129, [52,2,55,1,60,1,57,4,55,3,50,1,53,3,58,1])
			_line(24, HORN, 1, 0.125, [57,3,61,1,62,3,57,1,60,2,65,2,64,4])
			_line(36, VIOLINS, 1, 0.095, [67,3,64,1,65,2,70,2,69,3,73,1,74,4,76,3])
			_desks(48, 8, DUSK, 0.093, 0.38)
			_line(49, HARP, 0.8, 0.148, [50,1,57,1,65,2,64,3])
		2: # The soloist falls away; the refugees finish the phrase in major.
			_line(8, BOWS, 1, 0.138, [53,3,57,1,55,2,60,2,58,3,55,1,53,2,52,1,50,1])
			_line(24, VIOLINS, 0.5, 0.119, [70,6,74,2,72,4,79,4,77,5,76,1,72,2,74,6,70,2,77,4,82,4,81,5,76,3])
			_n(44.8, SURGE, 57, 3.2, 0.115)
			_desks(48, 8, DAWN, 0.112, 0.39)
			_n(48, BELL, 74, 4, 0.153)
			_line(48.2, HARP, 0.8, 0.174, [62,3,66,1,64,2,69,3])
