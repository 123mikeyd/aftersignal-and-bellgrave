extends RefCounted

const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const GOLD = Color("edbd78")
const IVORY = Color("f6e8cd")
const DIM = Color("c3b49f")
const RULE = Color("765336")
const INK = Color("332118")
const RED = Color("842f20")
const NAMES = ["Cinder", "Hoarfrost", "Marrow", "Storm"]
const EFFECT = ["Burn foes for 3 seconds.", "Slow enemies on hit.", "Steal life with each hit.", "Stagger foes and chain lightning."]
const HUES = [Color("ff9454"), Color("9fdef4"), Color("f27c78"), Color("c6aeff")]
const GOODS = ["Iron", "Bone", "Glass", "Salt", "Ash"]
const ROMAN = ["I", "II", "III", "IV", "V"]

func _text(c:Control, s:String, x:int, y:int, size:int, color:Color, width:int, heading:=false, align:=HORIZONTAL_ALIGNMENT_LEFT):
	var font:Font = TITLE if heading else BODY
	while size > 15 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x > width:
		size -= 1
	c.draw_string(font,Vector2(x,y),s,align,width,size,color)

func _mid(c:Control, s:String, x:int, y:int, size:int, color:Color, width:int, heading:=false):
	_text(c,s,x-width/2,y,size,color,width,heading,HORIZONTAL_ALIGNMENT_CENTER)

func _line(c:Control, x:float, y:float, end:float, color:Color):
	c.draw_line(Vector2(x,y),Vector2(end,y),color,1.5,true)

func _poly(c:Control, p:Vector2, coords:Array, color:Color):
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(p+Vector2(coords[i],coords[i+1]))
	c.draw_colored_polygon(points,color)

func _gem(c:Control, p:Vector2, r:int, color:Color):
	_poly(c,p,[0,-r,r,0,0,r,-r,0],color)
	_poly(c,p,[0,-r,0,r,-r,0],color.darkened(0.38))

func _sigil(c:Control, p:Vector2, i:int, color:Color):
	c.draw_circle(p,24,color,false,1.3,true)
	match i:
		0: _poly(c,p,[-2,-18,12,3,9,12,0,17,5,6,-1,-2,-5,8,0,17,-11,11,-13,2,-7,-8,-7,1,0,-9],color)
		1:
			for j in 6:
				var d := Vector2.UP.rotated(j*TAU/6)
				c.draw_line(p,p+d*18,color,2,true)
				for k in [-1,1]:
					c.draw_line(p+d*9,p+d*13+d.orthogonal()*5*k,color,2,true)
		2:
			_poly(c,p,[0,-18,11,3,10,11,0,17,-10,11,-11,3],color)
			_gem(c,p+Vector2(0,6),5,INK)
		3: _poly(c,p,[10,-19,-13,3,0,3,-10,19,14,-3,1,-3],color)
		4: _poly(c,p,[-16,-5,5,-16,11,-6,4,-3,13,13,8,16,-1,0,-11,5],color)
		5:
			for d in [-1,1]:
				_poly(c,p,[d,-9,15*d,-13,15*d,9,d,13],color)
		6: c.draw_polyline(PackedVector2Array([p+Vector2(1,-11),p+Vector2(-11,0),p+Vector2(1,11),p+Vector2(-11,0),p+Vector2(14,0)]),color,2,true)

func _back(c:Control):
	c.draw_rect(Rect2(Vector2.ZERO,c.size.max(Vector2(1920,1080))),Color("0c0d10"))
	for inset in [34,40]:
		c.draw_rect(Rect2(inset,inset,1920-2*inset,1080-2*inset),RULE,false,1)
	for x in [38,1882]:
		for y in [38,1042]: _gem(c,Vector2(x,y),13,GOLD)

func _hearth(c:Control):
	var p := Vector2(1400,354)
	for i in range(40,0,-1):
		c.draw_circle(p,7*i,Color("0c0d10").lerp(Color("ad3914"),pow(1-i/41.0,2)))
	for r in [200,208,236]: c.draw_arc(p,r,PI,TAU,100,RULE,1.5,true)
	for j in 41:
		var v := Vector2.LEFT.rotated(PI*j/40)
		c.draw_line(p+v*210,p+v*(234 if j%5==0 else 219),GOLD,1,true)
	var t := Time.get_ticks_msec()*0.001
	for j in 68:
		var h := fposmod(j*73.0+t*(25+j%33),183.0)
		var q := p+Vector2(sin(j*31.0)*145+sin(j+t)*11,-h)
		c.draw_line(q,q+Vector2(1,3+j%5),Color(1,0.55,0.16,1-h/183),1.8,true)
	# Faceted steel, a binding band and a white-hot billet.
	_poly(c,p,[-243,0,194,0,194,49,123,56,83,96,111,133,153,144,161,169,-115,169,-105,145,-64,128,-48,89,-84,57,-148,48,-202,26],Color("201b1c"))
	_poly(c,p,[-243,0,194,0,194,15,-209,15],Color("a65c3a"))
	_poly(c,p,[-209,15,-77,15,-84,56,-146,46],Color("573736"))
	_poly(c,p,[194,15,194,49,123,56,83,96,111,133,72,115,66,78,114,41],Color("453030"))
	_poly(c,p,[-105,145,153,144,161,153,-110,153],RULE)
	_gem(c,p+Vector2(13,76),30,RULE)
	_gem(c,p+Vector2(13,76),25,INK)
	_gem(c,p+Vector2(13,76),12,GOLD)
	for j in 25:
		var a := p+Vector2(-126+j*13,-10)
		c.draw_line(a,a+Vector2(14,0),Color("fff1a7").lerp(Color("711912"),pow(j/24.0,1.8)),18)
	_line(c,1157,354,1594,GOLD)

func _cost(rank:int):
	return [3+2*rank,2+rank,80*(rank+1)]

func _toast(c:Control,g):
	if g.life>0: _mid(c,str(g.toast),960,1007,31,GOLD,1040)

func paint(c:Control,g):
	var w = g.w
	var rank:int = w.temper[w.weapon]
	var stone:int = w.inlays[w.weapon]
	var stock := [w.stock[0],w.stock[1],w.stock[2],w.stock[3],w.get("coins")]
	var rows = g.choices()
	_back(c)
	_hearth(c)
	_text(c,"B E L L G R A V E     /     A R T I S A N",94,104,21,GOLD,820,true)
	_text(c,"The Black Forge",90,185,66,IVORY,850,true)
	_line(c,90,225,930,RULE)
	for i in 7:
		var y := 295+75*i
		var active:bool = i==g.menu
		var hue:Color = HUES[i-1] if i in [1,2,3,4] else GOLD
		if active:
			c.draw_rect(Rect2(90,y-45,840,70),Color("49291d"))
			c.draw_rect(Rect2(90,y-45,840,70),GOLD,false,1.5)
			_gem(c,Vector2(90,y-10),10,GOLD)
		else: _line(c,100,y+25,920,Color("392e27"))
		_sigil(c,Vector2(140,y-10),[4,0,1,2,3,5,6][i],hue)
		_text(c,str(rows[i]),192,y,31,IVORY if active else DIM,355,true)
		var note := ""
		if i==0: note = "Maximum rank" if rank==5 else "Rank %d  to  %d"%[rank,rank+1]
		elif i<=4: note = ("Set   /   " if stone==i-1 else "")+EFFECT[i-1]
		elif i==5: note = "Recipes and inlays"
		_text(c,note,550,y-2,25,hue,352,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_mid(c,g.BLADES[w.weapon],1400,594,44,IVORY,750,true)
	_mid(c,"Temper   %d / 5      ·      Inlay   %s"%[rank,NAMES[stone] if stone>=0 else "None"],1400,646,32,GOLD,740)
	for j in 5: _gem(c,Vector2(1312+j*44,688),12,GOLD if j<rank else Color("473a31"))
	_line(c,1020,738,1780,RULE)
	var sel:int = g.menu
	var detail := "Choose a treatment"
	var price := ""
	if sel==0:
		detail = "Fully tempered" if rank==5 else "Next temper   /   "+ROMAN[rank]
		if rank<5: price = "%d Iron     ·     %d Bone     ·     %d Ash"%_cost(rank)
	elif sel<=4:
		detail = "Already set" if stone==sel-1 else ("Replace "+NAMES[stone] if stone>=0 else "Set an inlay")
		price = "3 Glass     ·     2 Salt"
	else: detail = "Open the smith’s manuscript" if sel==5 else "Leave the forge"
	_mid(c,detail,1400,810,31,GOLD,720,true)
	_mid(c,price,1400,878,40,IVORY,720)
	for j in 5:
		var need := 0
		if sel==0 and rank<5 and j in [0,1,4]: need = _cost(rank)[2 if j==4 else j]
		if sel in [1,2,3,4] and j in [2,3]: need = 5-j
		var tint := Color("ff917c") if stock[j]!=null and stock[j]<need else IVORY
		_mid(c,GOODS[j],174+j*168,853,22,GOLD,160,true)
		_mid(c,str(stock[j]) if stock[j]!=null else "—",174+j*168,898,39,tint,160)
	_line(c,90,949,1830,RULE)
	_text(c,"Up / Down   Choose",95,1007,27,DIM,300)
	_text(c,"Enter   Accept      Esc   Back",1480,1007,27,DIM,340,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_toast(c,g)

func book(c:Control,g):
	_back(c)
	var rank:int = g.w.temper[g.w.weapon]
	var stone:int = g.w.inlays[g.w.weapon]
	c.draw_rect(Rect2(80,75,1760,867),Color("44221a"))
	for side in [0,1]:
		var x:int = 110+850*side
		for j in 100:
			var u := j/99.0 if side else 1-j/99.0
			var paper := Color("e5cc9e").darkened(0.38*exp(-u*26)+0.13*pow(u,6))
			c.draw_rect(Rect2(x+j*8.5,98,9,820),paper)
		c.draw_rect(Rect2(x+31,129,788,757),RULE,false,2)
		for y in [129,886]:
			for dx in [31,819]: _gem(c,Vector2(x+dx,y),13,RED)
		_mid(c,["I    /    THE ANVIL","II    /    THE SOCKET"][side],x+425,189,22,RED,650,true)
		_mid(c,["Five Tempers","Four Inlays"][side],x+425,258,52,INK,710,true)
		_line(c,x+80,289,x+770,RULE)
	_mid(c,"Each weapon keeps its own rank. Pay once per step.",535,346,30,INK,710)
	for j in 4: _mid(c,["Rank","Iron","Bone","Ash"][j],265+j*180,422,23,RED,155,true)
	for i in 5:
		var y := 484+i*62
		if rank==i: c.draw_rect(Rect2(188,y-40,692,55),Color("c9a170"))
		_line(c,188,y+16,880,RULE)
		_gem(c,Vector2(207,y-10),9,RED if rank>i else RULE)
		_mid(c,ROMAN[i],265,y,29,INK,120,true)
		for j in 3: _mid(c,str(_cost(i)[j]),445+j*180,y,34,INK,150)
	_mid(c,"%s    /    Rank %d of 5"%[g.BLADES[g.w.weapon],rank],535,828,31,RED,695,true)
	_mid(c,"3 Glass    ·    2 Salt    /    One inlay per weapon",1385,346,30,INK,710)
	for i in 4:
		var y := 420+i*96
		var pos := Vector2(1108,y+3)
		c.draw_circle(pos,38,INK)
		c.draw_circle(pos,33,HUES[i],false,1.5,true)
		_sigil(c,pos,i,HUES[i])
		_text(c,NAMES[i],1180,y,28,RED,420,true)
		if i==stone: _text(c,"SET",1615,y,20,RED,95,true)
		_text(c,EFFECT[i],1180,y+34,29,INK,540)
	_line(c,1040,765,1730,RULE)
	_mid(c,"A new inlay replaces the old one.",1385,828,30,RED,710)
	_text(c,"Esc   Back",100,1007,28,DIM,260)
	_toast(c,g)
