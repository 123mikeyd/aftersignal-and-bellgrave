extends RefCounted

const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const NAMES = ["Lark", "Nen", "Oda"]
const NUM = ["I", "II", "III", "IV"]
const GOLD = Color("e7bf75")
const IVORY = Color("fff0cc")
const INK = Color("30221d")
const RED = Color("822d26")
const RULE = Color("966830")
const BLUE = Color("172734")
const LEAF = Color("8bd4b0")
const BLADE = Color("ffa18a")

func _line(c: Control, a: Vector2, b: Vector2, color: Color, width := 2.0):
	c.draw_line(a, b, color, width, true)

func _text(c: Control, x: float, y: float, width: float, value: String, size: int, color: Color, font: Font = TITLE, align := HORIZONTAL_ALIGNMENT_LEFT):
	while size > 17 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	c.draw_string(font, Vector2(x,y), value, align, width, size, color)

func _prose(c: Control, x: float, top: float, width: float, height: float, value: String, size: int, color: Color):
	while size > 18 and BODY.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, width, size).y > height:
		size -= 1
	c.draw_multiline_string(BODY, Vector2(x,top+BODY.get_ascent(size)), value, HORIZONTAL_ALIGNMENT_LEFT, width, size, floori(height / BODY.get_height(size)), color)

func _star(c: Control, p: Vector2, radius: float, color: Color):
	for i in 8:
		var d := Vector2.RIGHT.rotated(i*PI/4)
		var tip := p + d * radius * (1.0 if i%2 == 0 else 0.66)
		var side := d.orthogonal()*radius*0.16
		c.draw_colored_polygon(PackedVector2Array([p-side,tip,p+side]), color)

func _sprig(c: Control, p: Vector2, d: Vector2, color: Color):
	var n := d.orthogonal()
	_line(c,p,p+32*d,color,1.5)
	for i in 5:
		var a := p + d*(4+i*5)
		var v := d*9 + n*(9 if i%2 == 0 else -9)
		var b := v.orthogonal()*0.22
		c.draw_colored_polygon(PackedVector2Array([a,a+v*0.5+b,a+v,a+v*0.6-b]),color)

func _mark(c: Control, p: Vector2, pact: int):
	if pact == 0:
		_sprig(c,p+Vector2(-10,14),Vector2(0.6,-0.8),LEAF)
	elif pact == 1:
		var d := Vector2(0.6,-0.8)
		var h := d.orthogonal()*10
		_line(c,p-17*d,p+12*d,BLADE,4)
		_line(c,p-7*d-h,p-7*d+h,BLADE,3)
		c.draw_colored_polygon(PackedVector2Array([p+9*d-h*0.38,p+19*d,p+9*d+h*0.38]),BLADE)

func _binding(c: Control):
	c.draw_rect(Rect2(90,157,1750,825), Color("080707"))
	c.draw_rect(Rect2(80,140,1760,824), Color("552522"))
	for i in 5:
		c.draw_rect(Rect2(94+i*3,153,1732-i*6,797-i*2),[RULE,GOLD,INK,GOLD,RULE][i])
	c.draw_rect(Rect2(110,150,800,787),BLUE)
	c.draw_rect(Rect2(910,150,900,787),Color("f0d8a6"))
	# Vellum fibres and shadow in the sewn gutter.
	var rng := RandomNumberGenerator.new()
	rng.seed = 491
	for i in 620:
		var p := Vector2(rng.randf_range(920,1786), rng.randf_range(153,934))
		c.draw_rect(Rect2(p, Vector2(rng.randf_range(1,22),1)), Color(INK,0.055))
	for i in 32:
		var shade := Color(INK,0.42*pow(1.0-i/32.0,3))
		c.draw_rect(Rect2(910+i*2,150,2,787),shade)
		c.draw_rect(Rect2(1808-i*2,150,2,787),Color(shade,shade.a*0.55))
		c.draw_rect(Rect2(908-i*2,150,2,787),Color(Color.BLACK,shade.a))
	for page in [Rect2(132,174,749,738),Rect2(942,174,844,738)]:
		var hue := GOLD if page.position.x < 900 else RULE
		c.draw_rect(page,hue,false,2)
		c.draw_rect(page.grow(-7),hue,false,1)
		for dx in [-1,1]:
			for dy in [-1,1]:
				var a: Vector2 = page.get_center()-Vector2(dx,dy)*(page.size/2-Vector2(7,7))
				_star(c,a,17,hue)
				for axis in [Vector2(dx,0),Vector2(0,dy)]:
					_sprig(c,a+axis*15,axis,hue)
					_sprig(c,a+axis*87,-axis,hue)
	for i in 9:
		var a := Vector2(899,212+i*82)
		_line(c,a,a+Vector2(21,-5),INK,6)
		_line(c,a,a+Vector2(21,-5),GOLD,2)

func _path(c: Control, g, id: int, done: int):
	_text(c,186,252,440,NAMES[id]+"'s Path",46,IVORY)
	_text(c,610,248,214,"%d / 4 COMPLETE" % done,21,GOLD,TITLE,HORIZONTAL_ALIGNMENT_RIGHT)
	_line(c,Vector2(185,275),Vector2(824,275),GOLD)
	_line(c,Vector2(220,320),Vector2(220,755),Color("786745"))
	for chapter in 4:
		var index := chapter*3+id
		var entry: Dictionary = g.Choir.ARC[index]
		var y := 320+chapter*145
		var point := Vector2(220,y)
		var past := chapter < done
		var current := chapter == done
		var color := GOLD if current else (IVORY if past else Color("a9b4b7"))
		if current:
			c.draw_rect(Rect2(260,y-13,577,91),Color("28404b"))
			c.draw_arc(point,32,0,TAU,48,GOLD,2,true)
		if past and chapter < 3:
			_line(c,point,point+Vector2(0,145),GOLD,3)
		c.draw_circle(point,25,BLUE)
		c.draw_arc(point,25,0,TAU,48,color,2,true)
		_text(c,193,y+8,54,NUM[chapter],23,color,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
		_text(c,279,y+(19 if current else 9),544,str(entry.title) if past or current else "Unwritten",26,color)
		if past:
			var pact: int = g.w.pacts[index]
			_mark(c,Vector2(292,y+39),pact)
			if pact in [0,1]:
				var hue := LEAF if pact == 0 else BLADE
				_text(c,321,y+46,508,entry.choice[pact+1],24,hue,BODY)
				_prose(c,279,y+54,556,54,_branch(entry.result,pact),23,IVORY)
				# Settlement pays only after the witness has heard the decision.
				_text(c,279,y+122,556,"Mercy   /   +350 ash   +2 charms" if pact == 0 else "Ruthless   /   +580 ash",21,hue,BODY)
		elif current:
			var status := "Tracked" if g.w.active_thread == id else ("Paused" if g.w.steps[id] > 0 else "Available")
			_text(c,279,y+52,530,status,25,IVORY,BODY)
		else:
			_text(c,279,y+50,530,"Complete chapter %s to reveal" % NUM[chapter-1],23,color,BODY)

func _branch(value, pact: int) -> String:
	if value is Array or value is PackedStringArray:
		return str(value[pact].back()) if pact >= 0 and pact < value.size() else ""
	return str(value)

func _folio(c: Control, g, id: int, done: int):
	var chapter := mini(done,3)
	var index := chapter*3+id
	var entry: Dictionary = g.Choir.ARC[index]
	var step: int = g.w.quest_step if g.w.active_thread == id else g.w.steps[id]
	var closed := done == 4
	var seal := Vector2(1364,247)
	for i in 32:
		var d := Vector2.RIGHT.rotated(i*TAU/32)
		_line(c,seal+d*31,seal+d*(47 if i%2 == 0 else 38),RULE,1.5)
	c.draw_circle(seal,29,RED)
	c.draw_arc(seal,25,0,TAU,48,GOLD,2,true)
	_star(c,seal,21,GOLD)
	_text(c,1004,326,720,"CHAPTER  %s    /    %s" % [NUM[chapter],NAMES[id].to_upper()],22,RED,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
	_text(c,1004,388,720,str(entry.title),45,INK,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
	_line(c,Vector2(1005,412),Vector2(1723,412),RULE)
	if closed:
		var coda: Array = g.Choir.CODA[id][0 if g.w.mercies(id)>=3 else 1]
		_text(c,1006,474,716,"Afterward",31,RED,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
		_prose(c,1006,501,716,320,"\n".join(coda),28,INK)
		_text(c,1006,863,716,"Path complete",25,RED,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var sites = g.w.quest_sites(id)
	var label: String = ["MEET", "INVESTIGATE", "RETURN"][step]
	var objective := str(sites[1]) if step == 1 else "%s at %s" % [NAMES[id],sites[0]]
	var note := "Seek out %s in %s. The next account begins when you speak there." % [NAMES[id],sites[0]]
	if step == 1:
		note = "  ".join(entry.start.slice(-2))
	elif step == 2:
		note = "  ".join(entry.found.slice(-2))
		var pact: int = g.w.pacts[index]
		if pact in [0,1]:
			_text(c,1006,595,716,"Your choice:  "+entry.choice[pact+1],27,RED,BODY)
	_prose(c,1006,430,716,132 if step == 2 else 171,note,29,INK)
	c.draw_rect(Rect2(997,620,734,104),RED)
	c.draw_rect(Rect2(1003,626,722,92),GOLD,false,1)
	_text(c,1020,657,688,label,20,GOLD,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
	_text(c,1020,699,688,objective,32,IVORY,TITLE,HORIZONTAL_ALIGNMENT_CENTER)
	# Mirror Frontier.story_target for previews without changing the tracked path.
	var target: Vector3 = g.w.shrine_for(index) if step == 1 else g.w.site(g.w.town_for(id))+Vector3(-4.9,0,4.9)
	var delta: Vector3 = target-g.w.at
	var angle := atan2(delta.x,-delta.z)
	var heading: String = ["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(angle*4/PI),8)]
	var near := delta.length() < 3.7
	var rose := Vector2(1070,806)
	c.draw_arc(rose,42,0,TAU,64,RULE,2,true)
	_star(c,rose,39,Color(RULE,0.45))
	if not near:
		var tip := Vector2.UP.rotated(angle)
		var wing := tip.orthogonal()*10
		c.draw_colored_polygon(PackedVector2Array([rose-wing,rose+tip*39,rose+wing,rose-tip*12]),RED)
	c.draw_circle(rose,5,INK)
	_text(c,1145,792,580,"At destination" if near else "%s   /   %d m" % [heading,roundi(delta.length())],32,RED)
	var hint: String = "Press E to speak with "+NAMES[id]+"."
	if step == 1:
		hint = "Press E at the altar to witness the memory." if index in g.w.recovered else "Approach the altar and defeat its guardian."
	if g.w.active_thread != id:
		hint = "Track this path first. "+hint
	elif not near:
		hint = "Follow the blue compass mark. "+hint
	_prose(c,1145,804,580,78,hint,26,INK)

func paint(c: Control, g):
	var scale_factor := minf(c.size.x/1920.0,c.size.y/1080.0)
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color("0a0d13f5"))
	c.draw_set_transform((c.size-Vector2(1920,1080)*scale_factor)/2,0,Vector2.ONE*scale_factor)
	var id: int = g.story_selection
	var done: int = g.w.threads[id]
	_text(c,98,98,560,"Quest Journal",54,IVORY)
	for i in 3:
		var x := 730+i*371
		var hue := GOLD if id == i else IVORY
		if id == i:
			c.draw_rect(Rect2(x,41,342,84),RED)
			c.draw_rect(Rect2(x+5,46,332,74),GOLD,false,1)
		if g.w.active_thread == i:
			_star(c,Vector2(x+38,83),18,GOLD)
		_text(c,x+68,95,156,NAMES[i],34,hue)
		_text(c,x+232,93,99,"%d / 4" % g.w.threads[i],24,hue,BODY)
	_binding(c)
	_path(c,g,id,done)
	_folio(c,g,id,done)
	_text(c,110,1030,520,"A / D   or   Left / Right     Change path",26,IVORY,BODY)
	var action := "Follow path" if g.w.active_thread == id else ("Resume path" if g.w.steps[id] > 0 else "Track path")
	_text(c,635,1030,650,"Enter / E     "+action if done < 4 else "Path complete",26,GOLD,BODY,HORIZONTAL_ALIGNMENT_CENTER)
	_text(c,1290,1030,520,"Esc     Return",26,IVORY,BODY,HORIZONTAL_ALIGNMENT_RIGHT)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
