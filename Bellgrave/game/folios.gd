extends RefCounted

const INK := Color("090d14")
const GOLD := Color("efc782")
const BONE := Color("ffefd0")
const SILVER := Color("bacbcd")
const BRASS := Color("927650")
const ROMAN := ["I", "II", "III"]
var _serif := SystemFont.new()

func _init() -> void:
	_serif.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "Liberation Serif"])

func _text(c: Control, x: float, y: float, w: float, s: String, size: int, color: Color, left := false, display := false) -> void:
	var font: Font = _serif if display else ThemeDB.fallback_font
	var align := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	while size > 18 and font.get_string_size(s, align, -1, size).x > w:
		size -= 1
	c.draw_string(font, Vector2(x,y), s, align, w, size, color)

func _gem(c: Control, p: Vector2, w: float, h: float, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-h),p+Vector2(w,0),p+Vector2(0,h),p-Vector2(w,0)]),color)

func _ring(c: Control, p: Vector2, r: float, col: Color, width := 1.0) -> void:
	c.draw_arc(p,r,0,TAU,80,col,width,true)

func _rose(c: Control, p: Vector2, r: float, col: Color) -> void:
	_ring(c,p,r,col,2)
	_ring(c,p,r*0.93,col)
	for n in 12:
		var axis := Vector2.from_angle(n*TAU/12)
		var q := p+axis*r*0.55
		var side := axis.orthogonal()*r*0.13
		c.draw_colored_polygon(PackedVector2Array([p+axis*r*0.19,q+side,p+axis*r*0.88,q-side]),col)
		_ring(c,p+axis*r*0.76,r*0.15,col)
	_ring(c,p,r*0.2,col)
	_gem(c,p,r*0.08,r*0.16,col)

func _chapel(c: Control) -> void:
	c.draw_rect(Rect2(0,0,1920,1080),INK)
	_rose(c,Vector2(960,132),225,Color("1e2b34"))
	for x in [142,1778]:
		var lead := Color("33414a")
		for w in [90,99,115]:
			var arch := PackedVector2Array()
			for i in range(-30,31):
				var t := i/30.0
				arch.append(Vector2(x+w*t,254-w*sqrt(4.0-pow(absf(t)+1,2))))
			arch.insert(0,Vector2(x-w,1030))
			arch.append(Vector2(x+w,1030))
			c.draw_polyline(arch,lead,2,true)
		_rose(c,Vector2(x,204),58,Color("47585b"))
		for offset in [-44,44]:
			var mid: int = x+offset
			c.draw_arc(Vector2(mid,315),42,PI,TAU,36,lead,2,true)
			for dx in [-42,42]:
				c.draw_line(Vector2(mid+dx,315),Vector2(mid+dx,1028),lead,2)
			for k in 6:
				var p := Vector2(mid,365+k*119)
				_gem(c,p,39,58,Color("1d303e"))
				_gem(c,p,35,53,Color("111d28"))
				_gem(c,p,4,11,BRASS)
	for d in [24,31]:
		c.draw_rect(Rect2(d,d,1920-2*d,1080-2*d),Color("594c3a"),false,1)
	for x in [31,1889]:
		for y in [31,1049]:
			_gem(c,Vector2(x,y),10,18,GOLD)

# Each seal is a separate heraldic device over a pair of engraved wings.
func _seal(c: Control, p: Vector2, index: int, metal: Color, lit: bool) -> void:
	for sign_x in [-1,1]:
		for j in 7:
			var tip := p+Vector2(sign_x*(132-9*j),-48+16*j)
			var root := p+Vector2(sign_x*42,-9+7*j)
			var elbow := tip+Vector2(-sign_x*22,15)
			c.draw_colored_polygon(PackedVector2Array([root,tip,elbow,root+Vector2(0,6)]),metal.darkened(0.1+j*0.08))
			c.draw_line(root,tip,metal,1,true)
	c.draw_circle(p,65,INK)
	c.draw_circle(p,52,Color("792c30") if lit else Color("263846"))
	for r in [52,58,65]:
		_ring(c,p,r,metal,2 if r==58 else 1)
	for j in 32:
		var axis := Vector2.from_angle(j*TAU/32)
		c.draw_line(p+axis*42,p+axis*50,metal,1,true)
	if index == 0:
		_gem(c,p+Vector2(0,-8),7,34,metal)
		c.draw_line(p+Vector2(0,-33),p+Vector2(0,11),INK,1)
		c.draw_line(p+Vector2(0,10),p+Vector2(0,34),metal,5)
		_gem(c,p+Vector2(0,12),25,5,metal)
		_gem(c,p+Vector2(0,34),6,7,metal)
	elif index == 1:
		c.draw_arc(p+Vector2(0,-11),21,0,PI,32,metal,6,true)
		c.draw_line(p+Vector2(-25,-14),p+Vector2(25,-14),metal,4)
		c.draw_line(p+Vector2(0,10),p+Vector2(0,29),metal,5)
		_gem(c,p+Vector2(0,29),20,4,metal)
		_gem(c,p+Vector2(0,-28),5,9,metal)
	else:
		c.draw_circle(p,30,metal)
		c.draw_circle(p+Vector2(10,-8),26,Color("792c30") if lit else Color("263846"))
		_gem(c,p+Vector2(11,-8),6,18,metal)
		_gem(c,p+Vector2(11,-8),15,4,metal)

func _stone(c: Control, y: int, w: int, h: int, color: Color) -> void:
	var a := 960-w
	var b := 960+w
	var t := y-h
	var u := y+h
	c.draw_colored_polygon(PackedVector2Array([Vector2(a,t+26),Vector2(a+26,t),Vector2(b-26,t),Vector2(b,t+26),Vector2(b,u-26),Vector2(b-26,u),Vector2(a+26,u),Vector2(a,u-26)]),color)

func _slab(c: Control, y: int, i: int, d: Dictionary, selected: bool) -> void:
	var edge := GOLD if selected else Color("736853")
	var metal := GOLD if selected else Color("b3a183")
	_stone(c,y+6,654,90,Color("040609"))
	_stone(c,y,654,90,edge)
	_stone(c,y+2,651,86,Color("634333") if selected else Color("343c43"))
	_stone(c,y,643,79,INK)
	_stone(c,y,640,76,edge)
	_stone(c,y,639,75,Color("421e24") if selected else Color("18212a"))
	for x in [337,1583]:
		for dy in [-54,54]:
			_gem(c,Vector2(x,y+dy),6,10,edge)
			_gem(c,Vector2(x,y+dy),2,5,INK)
	if selected:
		for x in [270,1650]:
			_gem(c,Vector2(x,y),23,43,GOLD)
			_gem(c,Vector2(x,y),20,37,INK)
			_gem(c,Vector2(x,y),12,26,GOLD)
	_seal(c,Vector2(485,y),i,metal,selected)
	for x in [636,1140]:
		c.draw_line(Vector2(x,y-49),Vector2(x,y+49),edge,1)
		for dy in [-49,49]:
			_gem(c,Vector2(x,y+dy),4,8,edge)
	var label := "FOLIO  " + str(ROMAN[i])
	if i == 0:
		label += "    /    LEGACY"
	if d.get("recovered",false):
		label += "    /    RECOVERED"
	_text(c,674,y-36,438,label,18,metal,true)
	if d.get("exists",false):
		_text(c,674,y+12,438,str(d.name),38,BONE,true,true)
		_text(c,674,y+49,438,str(d.region),23,SILVER,true)
		var sec := maxi(0,int(d.time))
		var clock := "%02d:%02d:%02d" % [floori(sec/3600.0),floori(sec/60.0)%60,sec%60]
		var values := [clock,str(d.kills),str(d.cycle)]
		for k in 3:
			var x: int = [1152,1330,1455][k]
			var width: int = [178,125,110][k]
			_text(c,x,y-13,width,["PLAY TIME","SLAIN","CYCLE"][k],17,metal)
			_text(c,x,y+29,width,values[k],31,BONE,false,true)
	else:
		_text(c,674,y+12,438,"Uninscribed",38,BONE,true,true)
		_text(c,674,y+49,438,"Empty save slot",22,SILVER,true)
		_rose(c,Vector2(1360,y),50,edge)
		for side in [-1,1]:
			_gem(c,Vector2(1360+side*121,y),55,2,edge)

func paint(c: Control, g) -> void:
	_chapel(c)
	_text(c,0,89,1920,"B E L L G R A V E",21,GOLD)
	_text(c,0,175,1920,"Choose a Folio",78,BONE,false,true)
	for y in [216,905]:
		for side in [-1,1]:
			_gem(c,Vector2(960+side*305,y),282,1.5,BRASS)
		_gem(c,Vector2(960,y),9,14,GOLD)
	for i in 3:
		_slab(c,355+205*i,i,g.slot_list[i],g.slot_index==i)
	_text(c,0,959,1920,"Selecting a folio makes it active and returns you to the title screen.",26,SILVER,false,true)
	_text(c,0,1010,1920,"UP / DOWN     Move          •          ENTER     Select          •          ESC     Cancel",21,GOLD)
