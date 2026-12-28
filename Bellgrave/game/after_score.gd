extends "res://score.gd"
## The Second Face / Three Vigils. Original cues, sharing the theatre's
## stereo instrument bank, voice pool, seekable clock and release envelopes.

func start(id: String, variant: int) -> void:
	stop()
	match id:
		"mirror":
			_length = 52.0
			_second_face()
		"lastfilm":
			_length = 72.0
			_vigil(clampi(variant, 0, 2))
		_:
			return
	_events.sort_custom(func(a, b): return a[0] < b[0])
	_mix()

# The six attacks leave an empty beat after the falling semitone. The
# reflection turns each interval upside down and enters across the bar.
const FACE := [64, 63, 69, 67, 60, 62]
const SHADOW := [40, 41, 35, 37, 44, 42]

func _verse(at: float, unit: float, voice: int, notes: Array, gain: float) -> void:
	var beats := [0.0, 1.5, 3.5, 4.0, 6.5, 7.5, 10.0]
	for j in notes.size():
		var span := (float(beats[j+1]) - float(beats[j])) * unit + 0.19
		if j == 1:
			span *= 0.51
		if voice == HARP or voice == BELL:
			span = 3.8
		_n(at + unit * float(beats[j]), voice, notes[j], span,
			gain * float([1, 0.78, 0.67, 1.09, 0.85, 0.97][j]), 0.78 if j == 5 else 1.13)

# A sucked-in breath, then the sound of the glass separating in two.
func _split(at: float, strength: float) -> void:
	_n(at - 3.2, SURGE, 57, 3.22, strength * 0.16, 2.1)
	_n(at, ABYSS, 28, 5.6, strength * 0.38)
	for j in 5:
		_n(at + 0.045 * j * j, BELL, [64, 75, 71, 82, 63][j], 4.6, strength * (0.14 - 0.019*j))

func _second_face() -> void:
	_verse(0.0, 0.72, HARP, FACE, 0.20)
	_verse(3.48, 0.72, HORN, SHADOW, 0.127)
	_desks(0, 4, [28, 47, 55, 63], 0.042)
	_desks(4, 4, [28, 41, 53, 59], 0.062, 1.65)
	_split(8, 0.80)
	# Two surges of eight two-second bars, separated by a lone heartbeat.
	var basses := [28, 28, 29, 32, 33, 30, 35, 35, 28, 31, 33, 29, 36, 34, 35, 28]
	var treble := [67, 63, 64, 59, 60, 64, 66, 63, 71, 70, 72, 76, 75, 76, 78, 75]
	for bar in basses.size():
		var at := 8.0 + bar * 2.0 + (6.0 if bar >= 8 else 0.0)
		var bass: int = basses[bar]
		var force := 0.74 + 0.04 * (bar % 8) + (0.16 if bar >= 8 else 0.0)
		_desks(at, 2, [bass, bass+19, bass+24, treble[bar]], 0.078*force, 1.39)
		var pattern := [0, 3, 6] if bar % 2 == 0 else [0, 2, 5]
		for tick in pattern:
			_n(at + tick*0.25, SKIN, 35 if tick == 0 else 42, 1.55, force*(0.25 if tick == 0 else 0.137))
		for j in 8:
			if bar < 8 and j in [2, 5, 7]:
				continue
			var offset: int = [12, 19, 24, 13, 12, 24, 19, 18][j]
			_n(at + 0.25*j, BOWS, bass+offset, 0.245, force*(0.147 if j in pattern else 0.085))
	_verse(9, 0.69, VIOLINS, FACE, 0.13)
	_verse(16, 0.75, HORN, [45, 46, 40, 42, 49, 47], 0.171)
	_n(24, BELL, 52, 6.2, 0.105)
	for t in [25.1, 26.82, 28.1]:
		_n(t, SKIN, 30, 1.7, 0.092)
		_n(t+0.29, SKIN, 37, 1, 0.049)
	_split(30, 0.94)
	_verse(30, 0.78, HORN, SHADOW, 0.185)
	_verse(31.5, 0.61, VIOLINS, [76, 75, 81, 79, 72, 74], 0.125)
	_verse(38, 0.76, VIOLINS, [72, 71, 77, 76, 70, 75], 0.15)
	_verse(39, 0.62, HORN, [48, 49, 43, 44, 50, 45], 0.16)
	_split(46, 1.0)
	_desks(46, 6, [28, 47, 52, 64], 0.095, 0.23)
	_n(48.4, HARP, 64, 3, 0.136)
	_n(49.9, BELL, 63, 3, 0.072)

# Six slow beats per panel. The same lament becomes a coronation, a
# question over an immovable pedal, or a round that opens into E major.
const CROWN := [
	[28,47,55,64], [36,43,52,63], [33,45,52,60], [35,42,51,66],
	[28,47,55,71], [31,43,50,70], [32,44,51,59], [33,45,52,60],
	[36,43,55,64], [38,45,54,69], [35,47,51,66], [28,47,55,63]]
const MIST := [
	[28,47,54,64], [28,46,53,63], [28,45,52,59], [28,42,50,61],
	[29,48,55,64], [28,47,54,62], [28,46,53,60], [31,45,52,59],
	[33,47,55,64], [28,45,54,62], [28,46,53,63], [28,47,54,69]]
const PARDON := [
	[28,47,55,64], [36,43,52,59], [31,43,50,59], [33,40,48,62],
	[36,43,52,67], [38,45,54,64], [35,47,55,62], [33,45,52,61],
	[30,42,49,64], [33,45,54,61], [35,42,52,63], [28,47,56,64]]

func _vigil(v: int) -> void:
	var panels: Array = [CROWN, MIST, PARDON][v]
	var contour: Array = [
		[0.46,0.55,0.75,0.85,1.02,1.13,0.32,0.81,1.16,1.32,1.41,0.81],
		[0.44,0.62,0.68,0.48,0.92,0.76,0.29,0.46,0.94,1.11,0.65,0.44],
		[0.42,0.51,0.64,0.81,0.91,0.88,0.26,0.55,0.86,1.09,1.22,0.66]][v]
	for bar in panels.size():
		var c: Array = panels[bar]
		var at := bar*6.0
		var g: float = contour[bar]
		if bar == 6:
			_n(at, BELL, c[1], 6.4, 0.088)
			_n(at+1.3, HARP, c[2], 4.2, 0.108)
			_n(at+3.7, HARP, c[3], 3.6, 0.081)
			continue
		_desks(at, 6, c, g*0.089, 0.38 if bar == 11 else 1.44)
		if v == 0:
			_n(at, HORN, c[0]+12, 5.8, 0.121*g, 1.36)
			if bar in range(2,11):
				for step in [0, 2.5, 3, 5.25]:
					_n(at+step, SKIN, 35 if step == 0 else 40, 2, g*(0.19 if step == 0 else 0.102))
		elif v == 1:
			_n(at+0.34, BELL, c[2]+12, 5, g*0.151)
			_n(at+2.83, HARP, c[3]-12, 3.6, g*0.152)
			if bar in [2, 4, 8, 10]:
				_n(at, SURGE, 45, 6.15, 0.076*g, 1.8)
		else:
			for j in (3 if bar == 11 else 8):
				var degree: int = [0,1,2,3,1,2,3,2][j]
				_n(at+j*0.75, HARP, c[degree]+(12 if degree < 3 else 0), 3.1, g*(0.147-0.009*j))
		if bar in [4, 5, 8, 9, 10]:
			_n(at+0.41, VIOLINS, c[2]+12, 5.9, 0.044*g, 1.67)
	_verse(0.12, 1.14, HARP, FACE, 0.176)
	match v:
		0:
			_verse(12, 1.18, BOWS, [52, 51, 57, 55, 54, 51], 0.134)
			_verse(24, 1.14, VIOLINS, [71, 70, 76, 74, 67, 70], 0.12)
			_split(48, 0.74)
			_verse(42, 1.11, HORN, [45, 44, 50, 52, 55, 60], 0.157)
			_verse(54, 1.17, VIOLINS, [69, 68, 74, 78, 76, 75], 0.153)
			_n(66, ABYSS, 28, 5.8, 0.29)
			_n(66.21, BELL, 51, 6, 0.169)
		1:
			_verse(12.3, 1.09, BOWS, SHADOW, 0.115)
			_verse(23.7, 1.17, BELL, [64, 65, 59, 62, 66, 64], 0.135)
			_verse(42.8, 1.45, VIOLINS, [67, 66, 72, 71, 64, 66], 0.094)
			_verse(51.1, 1.25, BOWS, [45, 46, 40, 41, 48, 46], 0.111)
			_n(65.8, BELL, 64, 5, 0.093)
			_n(68.1, HARP, 66, 3.5, 0.12)
		2:
			_verse(12, 1.12, BOWS, [55, 54, 60, 59, 52, 57], 0.133)
			_verse(24, 1.16, VIOLINS, [67, 64, 69, 67, 62, 66], 0.119)
			_verse(42, 1.17, BOWS, [57, 56, 62, 61, 54, 52], 0.117)
			_verse(48, 1.17, VIOLINS, [69, 68, 74, 73, 66, 64], 0.122)
			_verse(55, 1.1, HORN, [54, 52, 57, 56, 51, 52], 0.133)
			_n(66.12, BELL, 71, 4.2, 0.106)
			_n(68.5, HARP, 64, 3.5, 0.136)
