extends "res://score.gd"
## Half a penny. The two short notes return on opposite sides of the beat.

func start(id: String, variant: int) -> void:
	stop()
	match id:
		"writ":
			_length = 58.0
			_writ()
		"creditor":
			_length = 28.0
			_creditor(clampi(variant,0,3))
		"settlement":
			_length = 64.0
			_settlement(clampi(variant,0,2))
		_:
			super.start(id, variant)
			return
	_events.sort_custom(func(a,b): return a[0] < b[0])
	_mix()

# Left-hand wooden catch, right-hand brass tooth, then a faint recoil.
func _escapement(at: float, step: float, count: int, gain: float) -> void:
	for j in count:
		var t := at + step*j
		if j%2 == 0:
			_n(t,HARP,84,0.088,gain)
		else:
			_n(t,BELL,79,0.114,gain*0.74)
			_n(t+0.058,HARP,76,0.072,gain*0.35)

func _penny(at: float, unit: float, kind: int, keys: Array, gain: float) -> void:
	var beats := [0.0,0.48,1.0,3.55,4.0,5.75,6.36,8.0]
	for j in keys.size():
		var span := (float(beats[j+1])-float(beats[j])+0.19)*unit
		_n(at+unit*float(beats[j]),kind,keys[j],2.3 if kind==HARP else span,
			gain*float([0.72,0.52,1,0.57,0.89,0.62,0.81][j]),1.25 if j==2 else 0.74)

func _writ() -> void:
	# A child's keepsake. The scrap of paper drops and the counting begins.
	_penny(0.24,1.19,HARP,[69,67,60,62,65,64,62],0.168)
	_desks(1,9,[38,45,53,60],0.041)
	_n(6.61,BELL,81,2.1,0.058)
	_penny(10,1.25,BOWS,[57,55,48,50,53,52,49],0.124)
	_desks(10,5,[34,41,50,60],0.05)
	_desks(15,5,VEIL,0.059)
	_escapement(20,0.625,32,0.071)
	_n(20,HARP,74,2,0.21)
	_n(20.14,BELL,81,3,0.106)
	for j in 5:
		var c: Array = [DUSK,ASH,FROST,[33,43,52,61],[26,45,53,63]][j]
		_desks(20+5*j,5,c,0.046+j*0.014,1.53)
		_n(20+5*j,HARP,int(c[0])+12,3,0.142)
		_n(21.88+5*j,HARP,int(c[1])+12,3,0.112)
	_penny(25,1.25,VIOLINS,[77,76,70,69,67,65,62],0.101)
	_penny(35,1.25,HORN,[52,50,49,45,46,45,38],0.135)
	_n(40,ABYSS,26,5,0.245)
	_n(40.1,BELL,58,6,0.175)
	# Pell answers from across the road, a semitone short of home.
	_desks(45,5,[34,41,50,57],0.069,0.75)
	_desks(50,8,[33,45,52,62],0.061,0.45)
	_penny(46,1.37,HARP,[69,67,60,62,65,64,61],0.184)
	_n(54.88,BELL,61,3.1,0.094)

func _creditor(v: int) -> void:
	var base: int = [31,29,35,26][v]
	var ground: Array = [[0,3,5,2,0,3,7,0],[0,6,0,6,1,7,6,0],
		[0,-2,1,-4,0,1,3,0],[0,8,5,7,0,1,7,0]][v]
	for j in 8:
		var t := j*3.5
		var bass := base+int(ground[j])
		_desks(t,3.5,[bass,bass+12,bass+19,base+31],0.057+0.008*j,1.34)
		match v:
			0: # Sennett: clipped orders against a limping file of boots.
				for beat in [0,3,4,6]:
					_n(t+beat*0.4375,SKIN,bass+5,1.2,0.235 if beat==0 else 0.119)
					_n(t+beat*0.4375,BOWS,bass+19,0.29,0.142)
			1: # Hobbett: the weight sweeps across a tritone.
				_escapement(t,0.875,4,0.139)
				_n(t,BELL,bass+24,3.45,0.175)
				_n(t+1.75,HARP,bass+30,1.65,0.17)
			2: # Librarian: a canon copied one entry late.
				for k in 5:
					var key := bass+int([24,31,32,27,26][k])
					_n(t+k*0.35,HARP,key,1.55,0.143)
					_n(t+k*0.35+0.7,VIOLINS,key+12,0.48,0.092)
			3: # Caldrin weighs the two coins; the mechanism runs away.
				_escapement(t,0.4375 if j<4 else 0.21875,8 if j<4 else 16,0.098)
				_n(t,SKIN,33,2.2,0.25)
				_n(t+0.44,BELL,bass+36,3,0.135)
				_n(t+2.62,SKIN,38,1.3,0.15)
	var order: Array = [[50,50,43,46,48,46,45],[41,47,41,47,42,48,47],
		[47,50,48,47,43,42,46],[57,55,48,50,53,52,49]][v]
	_penny(0,1.69,HORN,order,0.163)
	_n(10.8,SURGE,57,3.2,0.122,1.56)
	_n(14,ABYSS,base,4.9,0.29)
	_penny(14,1.29,VIOLINS,order.map(func(p): return p+24),0.125)
	_n(24.5,HORN,base+12,3.5,0.21,0.54)
	_n(24.55,BELL,base+31,3.45,0.173)

func _settlement(v: int) -> void:
	# The same road up to the pear tree; three ways of dividing the fruit.
	var paths := [
		[RIFT,VEIL,FROST,[32,44,51,62],ASH,VEIL,RIFT,[26,38,45,63]],
		[ASH,RIVER,GLASS,FROST,ASH,VEIL,DUSK,[38,45,52,62]],
		[RIVER,GLASS,[35,42,50,62],[31,43,50,59],DAWN,[33,45,52,61],[31,43,54,59],[38,45,54,62]]
	]
	var chords: Array = [DUSK,ASH,RIVER,GLASS,FROST,VEIL,DUSK,ASH] + paths[v]
	var levels := [0.044,0.051,0.065,0.057,0.072,0.08,0.053,0.039,
		0.062,0.08,0.096,0.105,0.122,0.091,0.063,0.046]
	for j in chords.size():
		var t := j*4.0
		var c: Array = chords[j]
		var level: float = levels[j]
		_desks(t,4,c,level,1.38 if j<12 else 0.67)
		if j in [2,3,4,5] or (j>=8 and j<15 and v>0):
			for k in (6 if v==2 else 3):
				var note := int(c[[0,1,2,1,3,2][k]]) + (0 if k==4 else 12)
				_n(t+k*0.667,HARP,note,2.8,level*(1.4-0.12*k))
		if j>=8 and j<14:
			_n(t,HORN,int(c[0])+12,4.12,level,1.27)
			if v==0:
				_n(t,SKIN,33,2.8,0.176)
				_n(t+0.67,SKIN,38,1.5,0.078)
	_penny(0.4,1.88,BOWS,[57,55,48,50,53,52,50],0.122)
	_penny(16,1.02,HARP,[70,69,62,64,67,64,61],0.154)
	_escapement(24,0.667,[48,18,6][v],0.078)
	_n(26.1,BELL,[57,69,81][v],4.6,0.122)
	var reply: Array = [[63,62,57,58,56,55,51],[70,69,65,67,69,65,62],[72,74,77,76,74,71,67]][v]
	_penny(32,1.94,VIOLINS,reply,0.132)
	_n(48,BELL,[51,70,78][v],5,0.156)
	var last: Array = [[45,43,36,38,41,39,38],[57,55,48,50,53,52,50],[69,71,78,76,74,71,74]][v]
	_penny(48.18,1.77,[HORN,BOWS,VIOLINS][v],last,0.135)
	# Something moves under the water, even beneath the major third.
	_n(58.6,ABYSS,26,5.4,[0.235,0.145,0.083][v])
	_n(60.25,HARP,[51,64,66][v],3.7,0.158)
	_n(61,BELL,[50,62,74][v],3,0.081)
