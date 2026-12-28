extends RefCounted

const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const INK = Color("0d0b10")
const IVORY = Color("fff0d6")
const GOLD = Color("e6bc79")
const BRASS = Color("81623f")
const DIM = Color("cbbcae")
const TINT = [Color("efaf6d"), Color("ff7775"), Color("92d9fa"), Color("bacc79"), Color("9caeff"), Color("d8aaee")]
const EFFECT = ["+12 health", "+8.5% attack damage", "+10 stamina", "+6 or 35 ash per kill", "−11% spell cooldown", "+17% spell damage, +0.5s ward"]

func paint(c: Control, g):
	if g.mode not in ["origins", "talents"]:
		return
	var origin: bool = g.mode == "origins"
	var width := 790.0 if origin else 1280.0
	var scale := minf(c.size.x / 1280.0, c.size.y / 720.0)
	var extent := Vector2(c.size.x * 0.62 if origin else c.size.x, c.size.y)
	c.draw_rect(Rect2(Vector2.ZERO, extent), INK)
	c.draw_set_transform((extent - Vector2(width, 720) * scale) / 2, 0, Vector2.ONE * scale)
	var order: int = g.order_selection if origin else g.w.order_id
	var accent: Color = TINT[order]
	var center := Vector2(535, 210) if origin else Vector2(640, 275)
	for i in range(16, 0, -1):
		c.draw_circle(center, 15 * i, Color(accent, 0.009))
	for margin in [13, 18]:
		c.draw_rect(Rect2(margin, margin, width - margin * 2, 720 - margin * 2), Color(BRASS, 0.68), false, 1)
	for x in [18, width - 18]:
		for y in [18, 702]:
			var corner := Vector2(x, y)
			var dx := Vector2.RIGHT * signf(width / 2 - x)
			var dy := Vector2.DOWN * signf(360 - y)
			for d in [18, 26, 42]:
				c.draw_line(corner + dx * d, corner + dy * d, BRASS, 1, true)
			_gem(c, corner, 6, GOLD)
	_rule(c, 43, 101, width - 86)
	_rule(c, 43, 646, width - 86)
	if origin:
		_origins(c, g.Book, order, accent)
	else:
		_talents(c, g, order, accent)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _text(c: Control, s: String, x: float, y: float, width: float, fs: int, color: Color, font: Font = TITLE):
	while fs > 12 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	c.draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, width, fs, color)

func _gem(c: Control, p: Vector2, r: float, color: Color):
	c.draw_colored_polygon(PackedVector2Array([p + Vector2.UP*r, p + Vector2.RIGHT*r, p + Vector2.DOWN*r, p + Vector2.LEFT*r]), color)

func _rule(c: Control, x: float, y: float, width: float):
	c.draw_line(Vector2(x,y), Vector2(x+width,y), BRASS)
	for k in [0.0, 0.5, 1.0]:
		_gem(c, Vector2(x + width*k,y), 4, GOLD)

# Heraldic devices drawn in a unit disc: shield, drop, rime, flask, bolt, bell.
func _seal(c: Control, p: Vector2, r: float, id: int, col: Color):
	c.draw_circle(p, r, INK, true, -1, true)
	for f in [1.0, 0.86]:
		c.draw_arc(p, r*f, 0, TAU, 72, Color(col, 0.76), 1.2, true)
	for i in (48 if r > 35 else 4):
		var v := Vector2.from_angle(i*TAU/(48 if r > 35 else 4))
		c.draw_line(p + v*r*0.89, p + v*r*(1.18 if i%6 == 0 and r > 35 else 1.0), col, 1, true)
		if r > 35 and i%6 == 0:
			_gem(c, p + v*r*1.15, 3, GOLD)
	var paths := []
	match id:
		0: paths = [[0,-7,6,-5,5,2,0,7,-5,2,-6,-5,0,-7],[0,-7,0,5],[-5,-2,5,-2]]
		1: paths = [[0,-8,5,0,5,3,3,6,0,7,-3,6,-5,3,-5,0,0,-8],[-2,1,-2,3,0,4]]
		2:
			for i in 6:
				var ray := Vector2.from_angle(i*TAU/6 + PI/2)*r
				c.draw_line(p, p+ray*0.74, col, r*0.075, true)
				for side in [-1,1]:
					c.draw_line(p+ray*0.35, p+ray.rotated(side*0.38)*0.61, col, r*0.06, true)
		3: paths = [[-3,-7,3,-7],[2,-7,2,-2,6,5,5,6,-5,6,-6,5,-2,-2,-2,-7],[-4,2,4,2]]
		4: paths = [[3,-8,-5,1,0,1,-3,8,6,-2,1,-2,3,-8]]
		5: paths = [[0,-7,0,-5,-4,-3,-5,2,-7,4,7,4,5,2,4,-3,0,-5],[-2,6,0,7,2,6]]
	for path in paths:
		var points := PackedVector2Array()
		for j in range(0, path.size(), 2):
			points.append(p + Vector2(path[j], path[j+1])*r*0.09)
		c.draw_polyline(points, col, maxf(1.5, r*0.055), true)
	if r > 35:
		for side in [-1, 1]:
			for i in (8 if r > 70 else 4):
				var a := p + Vector2(side*(r+20+11*i), 0)
				var b := a + Vector2(side*24, -26+2*i)
				c.draw_polyline(PackedVector2Array([a+Vector2(0,16-i*2), b, a+Vector2(side*9,0)]), Color(col,0.65), 1.3, true)

func _origins(c: Control, book, order: int, accent: Color):
	_text(c, "Choose your order", 40, 76, 710, 36, IVORY)
	for i in 6:
		var y := 145 + 56*i
		var chosen := i == order
		var box := Rect2(42, y-26, 258, 52)
		if chosen:
			c.draw_rect(box, Color(accent, 0.13))
			c.draw_rect(box, accent, false, 1)
			_gem(c, Vector2(300,y), 6, accent)
		_seal(c, Vector2(70,y), 19, i, TINT[i])
		_text(c, book.NAMES[i], 96, y+7, 195, 19, IVORY if chosen else DIM)
	_seal(c, Vector2(535,210), 72, order, accent)
	_text(c, book.NAMES[order], 326, 335, 418, 29, accent)
	c.draw_multiline_string(BODY, Vector2(326,370), book.LORE[order], HORIZONTAL_ALIGNMENT_CENTER, 418, 21, -1, DIM)
	_spells(c, book.SPELLS[order], 790, accent)
	_text(c, "Arrows   Select          Enter   Confirm          Esc   Cancel", 42, 682, 706, 17, GOLD)

func _spells(c: Control, spells, width: float, accent: Color):
	_rule(c, 43, 469, width-86)
	var step := (width-74)/3
	for i in 3:
		var x := 37 + i*step
		var key := Vector2(x + step/2, 492)
		_gem(c, key, 18, accent)
		_gem(c, key, 16, INK)
		_text(c, str(i+1), key.x-14, 498, 28, 18, IVORY, BODY)
		_text(c, spells[i][0], x+6, 536, step-12, 21, accent)
		c.draw_multiline_string(BODY, Vector2(x+10,564), spells[i][1], HORIZONTAL_ALIGNMENT_CENTER, step-20, 20, -1, DIM)

func _talents(c: Control, g, order: int, accent: Color):
	var w = g.w
	var slot: int = g.talent_selection
	var spent := 0
	for rank in w.skills:
		spent += rank
	_text(c, "%d  Ash" % w.coins, 50, 72, 250, 23, GOLD)
	_text(c, g.Book.NAMES[order] + "   /   Talents", 300, 74, 680, 33, IVORY)
	_text(c, "%d  Unspent" % w.points, 980, 72, 250, 23, GOLD)
	var center := Vector2(640,270)
	for i in 6:
		var left := i < 3
		var y := 163 + 105*(i%3)
		var x := 50 if left else 846
		var node := Vector2(458 if left else 822, y)
		var selected := i == slot
		var rank: int = w.skills[i]
		var line := accent if selected else (GOLD if rank > 0 else BRASS)
		var elbow := Vector2(536 if left else 744, y)
		c.draw_polyline(PackedVector2Array([center, elbow, node]), line, 1.5, true)
		_gem(c, elbow, 4, line)
		var rect := Rect2(x,y-43,384,86)
		c.draw_rect(rect, Color(accent, 0.13) if selected else Color("18151b"))
		c.draw_rect(rect, line, false, 2 if selected else 1)
		_gem(c, node, 22, line)
		_gem(c, node, 20, INK)
		_text(c, "%d/3" % rank, node.x-16, y+5, 32, 16, IVORY, BODY)
		var talent = g.Book.TALENTS[order][i]
		_text(c, talent[0], x+9, y-14, 366, 21, accent if selected else IVORY)
		_text(c, talent[1], x+9, y+10, 366, 18, DIM, BODY)
		for j in 3:
			var pip := Vector2(x+172+j*20, y+28)
			_gem(c, pip, 6, GOLD if j < rank else BRASS)
			if j >= rank:
				_gem(c, pip, 4, INK)
	_seal(c, center, 65, order, accent)
	_text(c, "Per rank", 490, 125, 300, 15, GOLD)
	_text(c, EFFECT[slot], 493, 150, 294, 21, IVORY, BODY)
	var status := "Spend 1 point"
	if slot == 5 and spent < 5:
		status = "Locked: invest %d more" % (5-spent)
	elif w.skills[slot] == 3:
		status = "Rank complete"
	elif w.points == 0:
		status = "No points left"
	_text(c, status, 490, 401, 300, 18, accent)
	_text(c, "Capstone requires 5 ranks invested" if spent < 5 else "Capstone unlocked", 200, 449, 880, 17, GOLD)
	_spells(c, g.Book.SPELLS[order], 1280, accent)
	_text(c, "Arrows   Select             Enter   Confirm             R   Respec  ·  150 Ash             Esc   Cancel", 42, 682, 1196, 18, GOLD)
