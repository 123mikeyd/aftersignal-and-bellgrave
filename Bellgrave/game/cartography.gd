extends RefCounted

const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const REGIONS = ["The Field of Arrears", "Drowned Abbey of the Briar", "Bell Bridge at World's End", "Palace of Teeth", "Salt Below"]
const LABELS = ["Gate fire", "Memory", "Chest", "Lark", "Passage", "Lost ash", "Palace of Teeth", "Return gate", "Prisoner", "Salt Below", "Axe"]
const INK = Color("39251d")
const RED = Color("912f22")
const PAPER = Color("f2d9a4")
const VERDIGRIS = Color("245654")
const WASH = Color("65432277")
var _paper: ImageTexture
var _rng := RandomNumberGenerator.new()

# North is to the right: the long road fits a landscape folio.
func _point(v: Vector3) -> Vector2:
	return Vector2(483 - v.z * 10, 535 + v.x * 13)

func _text(c: Control, p: Vector2, s: String, size: int, tone := INK, caps := false, halo := false):
	var f: Font = TITLE if caps else BODY
	p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2
	if halo:
		c.draw_string_outline(f,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,PAPER)
	c.draw_string(f,p.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tone)

func _stroke(c: Control, p: Vector2, xy: Array, color := INK, width := 1.6, fill := Color.TRANSPARENT):
	var pts := PackedVector2Array()
	for i in range(0,xy.size(),2):
		pts.append(p + Vector2(xy[i],xy[i+1]))
	if fill.a > 0:
		c.draw_colored_polygon(pts,fill)
		pts.append(pts[0])
	c.draw_polyline(pts,color,width,true)

func _vellum(c: Control):
	if not _paper:
		var noise := FastNoiseLite.new()
		noise.seed = 827
		noise.frequency = 0.009
		var im := Image.create(896,480,false,Image.FORMAT_RGB8)
		var grain := RandomNumberGenerator.new()
		grain.seed = 172
		for y in 480:
			for x in 896:
				var edge := mini(mini(x,895-x),mini(y,479-y))
				var patina := 0.15 + 0.24*noise.get_noise_2d(x,y) + grain.randf_range(-0.055,0.055)
				patina += 0.46*exp(-edge/17.0) + 0.12*exp(-absf(x-448)/6.0)
				im.set_pixel(x,y,Color("f7e3b2").lerp(Color("81441f"),patina))
		_paper = ImageTexture.create_from_image(im)
	var page := Rect2(64,60,1792,960)
	c.draw_rect(page.grow(8),INK)
	c.draw_texture_rect(_paper,page,false)
	for margin in [13,18,26]:
		c.draw_rect(page.grow(-margin),INK,false,3 if margin==18 else 1)
	for x in [90,1830]:
		for y in [86,994]:
			var p := Vector2(x,y)
			c.draw_circle(p,15,INK)
			_stroke(c,p,[0,-13,6,0,0,13,-6,0],PAPER,1,RED)
	for y in [222,837,844]:
		c.draw_line(Vector2(123,y),Vector2(1797,y),INK,1.5)

func _compass(c: Control, p: Vector2):
	for r in [46,51,62]:
		c.draw_circle(p,r,INK,false,1.4,true)
	for i in 48:
		var d := Vector2.from_angle(TAU*i/48)
		c.draw_line(p+d*52,p+d*(62 if i%3==0 else 57),INK,1.3,true)
	for i in 8:
		var d := Vector2.from_angle(TAU*i/8)
		var tip := p + d*(73 if i%2==0 else 42)
		for side in [-1,1]:
			var q: Vector2 = p + d*15 + d.orthogonal()*side*10
			c.draw_colored_polygon([p,tip,q],PAPER if side==1 else (RED if i==0 else INK))
			c.draw_polyline([p,tip,q,p],INK,1.3,true)
		if i%2==0:
			_text(c,p+d*91+Vector2(0,8),["N","E","S","W"][i>>1],25,RED if i==0 else INK,true)
	c.draw_circle(p,9,INK)
	c.draw_circle(p,6,PAPER)

func _ridge(c: Control, p: Vector2, h: float, salt: bool):
	var a := h * (0.33 if salt else 0.87)
	_stroke(c,p,[-a,0,-a*.45,-h*.47,-a*.32,-h*.5,0,-h,a*.26,-h*.63,a*.35,-h*.66,a,0],WASH,1.7,Color("e0c18d"))
	_stroke(c,p,[0,-h,-a*.11,-h*.59,a*.06,-h*.36,-a*.07,-h*.09],WASH)
	for j in range(2,10):
		var k := j*.1
		_stroke(c,p,[a*k*.19,h*(k-1),a*k*.65,h*(k-1)+h*.16],WASH,1.1)

func _tower(c: Control, p: Vector2, h: float, steep: bool):
	_stroke(c,p,[-13,0,-12,-h,12,-h,14,0],INK,1.6,Color("d8b880"))
	for i in range(0,int(h)-3,5):
		_stroke(c,p,[4,-i,12,-i-3],WASH,1.3)
	var t := p-Vector2(0,h)
	if steep:
		_stroke(c,t,[-16,0,0,-44,16,0],INK,1.5,RED)
		_stroke(c,t,[0,-44,6,-3],PAPER,1)
	else:
		_stroke(c,t,[-15,0,-15,-10,-9,-10,-9,-5,-3,-5,-3,-10,3,-10,3,-5,9,-5,9,-10,15,-10,15,0],INK,1.5,PAPER)
	_stroke(c,t,[-5,8,-5,18],INK,4)
	_stroke(c,p,[-18,0,21,0],INK)

func _landscape(c: Control, zone: int):
	_rng.seed = 370 + zone
	var tint: Color = [Color("8f823b"),Color("467c72"),Color("78637a"),Color("a34e39"),Color("407987")][zone]
	for i in 38:
		_ridge(c,Vector2(390+31*i,324+_rng.randf_range(-13,13)),_rng.randf_range(26,83),zone in [3,4])
	# The outer banks, south approach and circular court.
	for side in [-1,1]:
		var bank := PackedVector2Array()
		for i in 121:
			var q := Vector2(389+i*10,535+side*(205+5*sin(i*.31)+_rng.randf_range(-4,4)))
			bank.append(q)
			c.draw_line(q,q+Vector2(6,side*_rng.randf_range(5,19)),WASH,1,true)
		c.draw_polyline(bank,INK,2,true)
		c.draw_polyline(bank,Color(tint,.19),13,true)
	for i in 95:
		var q := Vector2(_rng.randf_range(408,1565),535+[-1,1][i%2]*_rng.randf_range(57,188))
		if zone in [1,4]:
			_stroke(c,q,[-18,0,-7,-2,1,0,11,-3,21,-2],Color(tint,.54),1.3)
		else:
			_stroke(c,q,[-4,-5,0,0,1,-8,2,-1,7,-5],Color(tint,.45),1.2)
	for row in 2:
		for i in 47:
			var q := Vector2(276+i*29,781+row*24+_rng.randf_range(-7,7))
			var h := _rng.randf_range(20,48)
			if zone in [3,4]:
				_ridge(c,q,h,true)
			elif zone==2:
				_stroke(c,q,[-12,0,-12,-16,0,-24,12,-16,12,0],WASH,2)
			else:
				_stroke(c,q,[0,6,0,-h],INK,1.4)
				for j in 4:
					var b := h*(j+1)*.083
					_stroke(c,q,[-b,-h+b*3,0,-h+b*3-12,b,-h+b*3],Color("544b30"),1.2,tint.lerp(PAPER,.25))
	var court := _point(Vector3(0,0,-94))
	for r in [148,139,113]:
		c.draw_circle(court,r,Color(tint,.56),false,3 if r==139 else 1.5,true)
	for i in 40:
		var d := Vector2.from_angle(i*TAU/40)
		c.draw_line(court+d*139,court+d*148,INK,1.2,true)
	for side in [-1,1]:
		var road := PackedVector2Array()
		for i in 100:
			road.append(Vector2(389+10*i,535+side*30+sin(.16*i)*9+_rng.randf_range(-2,2)))
		c.draw_polyline(road,WASH,1.8,true)
	c.draw_dashed_line(Vector2(390,535),court,Color(RED,.62),2,9)
	for x in [-7,7]:
		for z in [-22,-55]:
			var p := _point(Vector3(x,0,z))
			c.draw_rect(Rect2(p-Vector2(8,8),Vector2(16,16)),WASH)
			c.draw_circle(p,5,INK,false,1.4,true)
	# A miniature keep, abbey, bridge, spired palace or salt cavern.
	var seat := court+Vector2(0,-23)
	if zone==4:
		for i in 7:
			_ridge(c,seat+Vector2(i*17-51,0),_rng.randf_range(54,103),true)
		c.draw_arc(seat,25,PI,TAU,28,INK,12,true)
	else:
		for i in range(-2,3):
			_tower(c,seat+Vector2(i*24,0),38+(2-abs(i))*17 if zone!=2 else (65 if abs(i)==2 else 16),zone==3 or (zone==1 and i%2==0))
		if zone==0:
			_stroke(c,seat,[0,-82,0,-120,35,-110,0,-102],RED,2)

func _symbol(c: Control, p: Vector2, kind: int, known: bool):
	var ink := RED if known else INK
	c.draw_circle(p,20,PAPER)
	c.draw_circle(p,19,ink,false,2,true)
	match kind:
		0: _stroke(c,p,[-10,6,-8,-5,-4,-1,-1,-14,9,0,9,6,4,11,-5,11],ink,2,RED if known else PAPER)
		1:
			_stroke(c,p,[-12,-8,0,-5,12,-8,12,7,0,10,-12,7],ink,2)
			_stroke(c,p,[-12,7,-12,-8,0,-5,0,10],ink,2)
		2:
			_stroke(c,p,[-11,8,-11,-5,-7,-9,7,-9,11,-5,11,8],ink,2,Color("c69345"))
			_stroke(c,p,[-11,-1,11,-1,0,-1,0,5],ink,3)
		3: _stroke(c,p,[-11,0,11,0,0,0,0,-11,0,11],RED,6)
		5: _stroke(c,p,[-9,-5,9,-5,0,-5,0,-13,0,12],ink,4)
		8:
			for x in [-8,0,8]: _stroke(c,p,[x,-10,x,10],ink,3)
			_stroke(c,p,[-12,0,12,0],ink,2)
		10: _stroke(c,p,[-8,12,6,-11,13,-3,8,4,0,-3],ink,3)
		_: _stroke(c,p,[-10,11,-10,-3,0,-13,10,-3,10,11,5,11,5,0,0,-5,-5,0,-5,11],ink,1.6,ink)

func _marks(c: Control,g):
	var w = g.w
	var player := _point(w.at)
	var occupied := [Rect2(player-Vector2(20,20),Vector2(40,40))]
	var marks := []
	for n in g.props:
		var k: int = n.kind
		if k<0 or k>=LABELS.size() or (w.zone>=3 and k in [1,2,3]): continue
		if k==5: continue # Lost ash is authoritative in the save, even before a prop rebuild.
		var p := _point(n.position)
		var vigil: bool = n.position.z<0
		var known: bool = k!=0 or (w.zone*2+int(vigil)) in w.camps
		marks.append([p,k,"Vigil fire" if k==0 and vigil else LABELS[k],known])
		occupied.append(Rect2(p-Vector2(21,21),Vector2(42,42)))
	if w.lost>0 and w.lost_zone==w.zone:
		var p := _point(w.grave)
		marks.push_front([p,5,LABELS[5],true])
		occupied.append(Rect2(p-Vector2(21,21),Vector2(42,42)))
	for m in marks:
		var p: Vector2 = m[0]
		_symbol(c,p,m[1],m[3])
		var width := BODY.get_string_size(m[2],HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+12
		var side := 1 if p.y>=535 else -1
		if absf(p.y-535)>140: side = -side
		for dist in [39,-39,72,-72,105,-105]:
			var q := p+Vector2(0,dist*side)
			var box := Rect2(q-Vector2(width/2,15),Vector2(width,30))
			if q.y<315 or q.y>790 or occupied.any(func(r): return r.intersects(box)): continue
			_text(c,q+Vector2(0,8),m[2],25,INK,false,true)
			occupied.append(box)
			break
	c.draw_circle(player,16,VERDIGRIS)
	c.draw_circle(player,16,Color.WHITE,false,2,true)
	_stroke(c,player,[0,-11,7,0,0,11,-7,0],Color.WHITE,1,Color.WHITE)

func draw(c: Control,g):
	var w = g.w
	var z: int = w.zone
	var scale_factor := minf(c.size.x/1920,c.size.y/1080)
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("100b0ae8"))
	c.draw_set_transform(c.size/2-Vector2(960,540)*scale_factor,0,Vector2.ONE*scale_factor)
	_vellum(c)
	_text(c,Vector2(960,137),"B E L L G R A V E     /     F I E L D   A T L A S",21,RED,true)
	_text(c,Vector2(960,194),REGIONS[z],49,INK,true)
	_text(c,Vector2(247,175),"Folio   "+["I","II","III","IV","V"][z],29,RED,true)
	_text(c,Vector2(1660,175),"Cleared" if w.cleared[z] else "Contested",27,RED,true)
	_landscape(c,z)
	_compass(c,Vector2(239,358))
	_text(c,Vector2(1697,546),"Court",26,RED,true)
	_text(c,Vector2(245,546),"Gate",26,RED,true)
	_marks(c,g)
	c.draw_circle(Vector2(170,897),14,VERDIGRIS)
	_stroke(c,Vector2(170,897),[0,-9,6,0,0,9,-6,0],Color.WHITE,1,Color.WHITE)
	_text(c,Vector2(230,906),"You",28)
	_symbol(c,Vector2(393,897),0,true)
	_text(c,Vector2(477,906),"Visited",27)
	_symbol(c,Vector2(657,897),0,false)
	_text(c,Vector2(742,906),"Unlit",27)
	_symbol(c,Vector2(909,897),5,true)
	_text(c,Vector2(1000,906),"Lost ash",27)
	if z<3:
		var found := int(z*2 in w.books)+int(z*2+1 in w.books)
		_text(c,Vector2(1280,906),"Memories   %d / 2"%found,27,RED)
	else:
		_text(c,Vector2(1280,906),"Side passage",27,RED)
	_text(c,Vector2(1633,906),"Esc  or  Tab    /    Close",24,INK,true)
	c.draw_line(Vector2(123,943),Vector2(1797,943),WASH,1)
	c.draw_set_transform(Vector2.ZERO)
