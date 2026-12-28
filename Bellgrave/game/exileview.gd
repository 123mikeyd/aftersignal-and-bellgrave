extends Node3D

const DISTRICTS = [preload("res://pest.gd"), preload("res://guilds.gd"),
 preload("res://pyres.gd"), preload("res://ivory.gd")]
const Avenues = preload("res://avenues.gd")
const Remnant = preload("res://remnants.gd")
const ExileActor = preload("res://exiles.gd")
const KEY = ["Fire", "Wounded", "Evidence", "Lever", "Locked gate", "Exit"]
const INK = [Color("ff914d"), Color("7bdfbb"), Color("f2cd75"),
 Color("83caff"), Color("db9ae9"), Color("daee76")]
var g
var w
var city
var enemies = []
var props = {}

func setup(game):
 g = game
 w = g.w
 city = w.exile
 var streets = Avenues.new()
 add_child(streets)
 streets.make(city.points, city.links)
 for i in DISTRICTS.size():
  var ward = DISTRICTS[i].new()
  add_child(ward)
  ward.make(city.points.slice(i * 6, i * 6 + 6))
 update_scene()

func update_scene():
 _sync_actors()
 var active = {}
 for marker in city.markers():
  var id = marker[0]
  # The register is still evidence in the rules; show its keeper in the street.
  var kind = 1 if id == 114 else marker[1]
  var prop = props.get(id)
  if prop != null and prop.kind != kind:
   prop.queue_free()
   prop = null
  if prop == null:
   prop = Remnant.new()
   prop.kind = kind
   if kind == 1 and 'identity' in prop:
    prop.identity = [103,107,112,114,118,122].find(id)
   if prop.kind==4:
    var code=id-1000
    prop.rotation.y=PI/2 if code%100-int(code/100)==1 else 0.0
   prop.position = marker[2]
   add_child(prop)
  else:
   prop.position = marker[2]
  active[id] = prop
 for id in props:
  if not active.has(id):props[id].queue_free()
 props = active

func _kind(e):
 return e.ex_kind + (6 if e.k >= 3 else 0)

func _sync_actors():
 # Foes are mutable dictionaries. Equal contents do not mean the same spawn.
 var changed = enemies.size() != w.foes.size() or g.actors.size() != enemies.size()
 if not changed:
  for i in enemies.size():
   if not is_same(enemies[i], w.foes[i]) or g.actors[i].kind != _kind(enemies[i]):
    changed = true
    break
 if not changed:return
 var next = []
 for e in w.foes:
  var actor = null
  for j in mini(enemies.size(), g.actors.size()):
   if is_same(enemies[j], e) and g.actors[j] != null and g.actors[j].kind == _kind(e):
    actor = g.actors[j]
    g.actors[j] = null
    break
  if actor == null:
   actor = ExileActor.new()
   actor.kind = _kind(e)
   add_child(actor)
  next.append(actor)
 for old in g.actors:
  if is_instance_valid(old):old.queue_free()
 g.actors.assign(next)
 enemies = w.foes.duplicate()

func panel(c, full):
 var mid = c.size.x * 0.5
 var title = "%02d   /   %s" % [city.current + 1, g.ExileBook.NAMES[city.current]]
 var hint = city.hint(w)
 if w.lost>0 and w.lost_zone==-600 and w.grave.distance_to(w.at)<3:hint='Recover ash'
 var objective = city.objective(w)
 var ward = WARDS[int(city.current / 6)]
 if full:
  c.rect(0,0,c.size.x,c.size.y,BLACK)
  c.txt("THE CAPITAL    /    "+ward,48,56,25,c.GOLD,true,-1)
  c.txt(title,mid,59,36,c.BONE,true)
  c.txt("%02d / 24    Cleared" % city.road.clear.size(),c.size.x-48,56,26,c.GOLD,false,1)
  c.txt(objective,mid,105,28,c.GOLD)
  var route = _map(c)
  c.txt("Tab    Close map",48,c.size.y-32,25,c.BONE,false,-1)
  c.txt(("E    "+hint if not hint.is_empty() else route),mid,c.size.y-32,26,c.GOLD)
  if _ash():c.txt("%d   Lost ash" % w.lost,c.size.x-48,c.size.y-32,25,ASH,false,1)
  return
 var fs = _fit(c.body,objective,27,848)
 var span = maxf(300,maxf(c.body.get_string_size(objective,0,-1,fs).x,c.roman.get_string_size(title,0,-1,31).x)*0.5+28)
 c.rect(mid-span,15,span*2,127,Color(BLACK,0.78))
 c.rule(mid-span,142,span*2)
 c.txt(ward+"     /     %02d OF 24 CLEAR" % city.road.clear.size(),mid,43,20,c.GOLD,true)
 c.txt(title,mid,81,31,c.BONE,true)
 c.txt(objective,mid,122,fs,c.GOLD)
 if not hint.is_empty():
  var prompt = "E    /    "+hint
  var half = c.body.get_string_size(prompt,0,-1,30).x*0.5+28
  c.rect(mid-half,c.size.y-221,half*2,61,Color(BLACK,0.9))
  c.rule(mid-half,c.size.y-221,half*2)
  c.txt(prompt,mid,c.size.y-180,30,c.GOLD)
 c.txt("Tab    City map"+("     /     %d lost ash" % w.lost if _ash() else ""),mid,c.size.y-40,24,c.BONE)

const BLACK = Color("18141a")
const ASH = Color("b5ebff")
const WARDS = ["SOUTH DITCHES","GUILD ROW","PYRE WARD","NORTH HEIGHTS"]
const PEN = Color("372325")
const VELLUM = Color("efd4a2")
const ROUTE_INK = Color("a5281d")
const WASH = [Color("995039"),Color("77603c"),Color("694958"),Color("3b6261")]

func _ash():
 return w.lost > 0 and w.lost_zone == -600

func _fit(font,text,fs,width):
 return mini(fs,floori(fs*width/maxf(1,font.get_string_size(text,0,-1,fs).x)))

func _project(at: Vector3, origin: Vector2, step: Vector2) -> Vector2:
 return origin + Vector2(at.x, at.z) * step / 90.0

func _map(c):
 var step = Vector2(290,192)
 var origin = (c.size-Vector2(1920,1080))*0.5 + Vector2(265,817)
 var centers = []
 for p in city.points:centers.append(_project(p, origin, step))
 _paper(c,origin)
 var start = city._near(w.at)
 var goal = city._goal() if city.fight < 0 else city.fight
 var path = [start]
 while path.back()!=goal:
  var hop = city._step(path.back(),goal)
  if hop in path:break
  path.append(hop)
 for link in city.links:
  var a = centers[link.x]
  var b = centers[link.y]
  var shut = city.blocked.has(link.x*100+link.y)
  c.draw_line(a,b,PEN,15,true)
  c.draw_line(a,b,Color("bc9776") if shut else Color("fff0c1"),11,true)
  c.draw_dashed_line(a,b,Color("866243"),2,6)
 for n in range(1,path.size()):
  var a = centers[path[n-1]]
  var b = centers[path[n]]
  var d = a.direction_to(b)
  var m = (a+b)*0.5
  c.draw_line(a,b,ROUTE_INK,7,true)
  _poly(c,[m+d*16,m-d*10+d.orthogonal()*13,m-d*10-d.orthogonal()*13],ROUTE_INK)
 var taken = []
 for i in centers.size():
  var p = centers[i]
  var here = i == city.current
  var label = g.ExileBook.NAMES[i]
  var fs = _fit(c.body,label,23,250)
  var width = c.body.get_string_size(label,0,-1,fs).x+24
  _landmark(c,p,i)
  var tag = Rect2(p.x-width/2,p.y+38,width,33)
  taken.append(tag)
  c.draw_rect(tag.grow(2),VELLUM)
  c.draw_rect(tag,ROUTE_INK if here else PEN)
  if i==goal:c.draw_rect(tag.grow(2),ROUTE_INK,false,3)
  c.txt(label,p.x,p.y+62,fs,c.BONE)
  if i in city.road.clear:_stamp(c,p+Vector2(-96,-44),9,taken)
 var player = _project(w.at, origin, step)
 _stamp(c,player,7,taken)
 if _ash():_stamp(c,_project(w.grave,origin,step),8,taken)
 for prop in props.values():_stamp(c,_project(prop.position,origin,step),prop.kind,taken)
 for e in w.foes:
  if e.hp > 0:_stamp(c,_project(e.at,origin,step),6,taken)
 var legend = KEY + ["Hostile", "You", "Lost ash", "Cleared"]
 for i in legend.size():
  var pt = Vector2(c.size.x/2-892+184*i,c.size.y-105)
  _symbol(c,pt,i)
  c.txt(legend[i],pt.x+24,pt.y+8,23,c.BONE,false,-1)
 if city.fight>=0:return "In combat    /    "+g.ExileBook.NAMES[goal]
 if start==goal:return "Objective nearby    /    "+g.ExileBook.NAMES[goal]
 if path.size()<2:return "Route blocked    /    "+g.ExileBook.NAMES[goal]
 return "Next street    /    "+g.ExileBook.NAMES[path[1]]

func _poly(c,pts,col):
 c.draw_colored_polygon(PackedVector2Array(pts),col)

# Keep a leader back to the surveyed position when two symbols share a street.
func _stamp(c,pos,k,taken):
 var p = pos
 for attempt in 33:
  var hit = false
  for box in taken:
   if box.grow(16).has_point(p):
    hit = true
    break
  if not hit:break
  p = pos + Vector2.LEFT.rotated(attempt*PI/4)*(33+int(attempt/8)*28)
 if p!=pos:c.draw_line(pos+pos.direction_to(p)*15,p,PEN,2,true)
 taken.append(Rect2(p-Vector2(15,15),Vector2(30,30)))
 _symbol(c,p,k)

func _symbol(c,p,k):
 var col = (INK+[c.RED,c.BONE,ASH,Color("83e9aa")])[k]
 c.draw_circle(p,15,BLACK,true,-1,true)
 c.draw_arc(p,14,0,TAU,24,col,1.6,true)
 c.draw_set_transform(p,-g.yaw if k==7 else 0.0)
 match k:
  0:
   _poly(c,[Vector2(-7,3),Vector2(-6,-5),Vector2(-3,-1),Vector2(1,-10),Vector2(7,2),Vector2(4,8),Vector2(-4,8)],col)
  1:
   c.rect(-3,-8,6,16,col)
   c.rect(-8,-3,16,6,col)
  2:
   c.rect(-6,-8,12,16,col)
   for y in [-4,0,4]:c.rect(-4,y,8,1.5,BLACK)
  3:
   c.rect(-8,5,16,3,col)
   c.draw_line(Vector2(-4,5),Vector2(4,-6),col,3,true)
   c.draw_circle(Vector2(4,-6),4,col)
  4:
   c.draw_arc(Vector2(0,-2),5,PI,TAU,12,col,2,true)
   c.rect(-7,-2,14,10,col)
   c.rect(-1,1,2,4,BLACK)
  5,7:
   _poly(c,[Vector2(0,-11),Vector2(8,8),Vector2(0,4),Vector2(-8,8)],col)
   if k==5:c.rect(-2,3,4,8,col)
  6:
   for s in [-1,1]:c.draw_line(Vector2(-6*s,-7),Vector2(6*s,7),col,4,true)
  8:
   for i in 4:c.draw_line(Vector2.UP.rotated(i*PI/4)*9,Vector2.DOWN.rotated(i*PI/4)*9,col,2,true)
  9:c.draw_polyline(PackedVector2Array([Vector2(-8,0),Vector2(-2,6),Vector2(8,-6)]),col,3,true)
 c.draw_set_transform(Vector2.ZERO)

func _paper(c,origin):
 c.draw_set_transform(origin-Vector2(265,817))
 c.rect(26,128,1868,796,c.GOLD)
 c.rect(29,131,1862,790,PEN)
 c.rect(34,136,1852,780,VELLUM)
 var rng = RandomNumberGenerator.new()
 rng.seed = 676
 for i in 4:
  var y = 817-192*i
  c.rect(34,y-102,1852,192,Color(WASH[i],0.17))
  c.rect(40,y-99,72,186,WASH[i])
  c.draw_set_transform(origin+Vector2(-180,-192*i-5),-PI/2)
  c.txt(WARDS[i],0,0,18,c.BONE,true)
  c.draw_set_transform(origin-Vector2(265,817))
  # Receding rooflines, church spires and chimney stacks behind each ward.
  for x in range(118,1870,14):
   var h = rng.randi_range(12,46)+sin(x*0.046+i)*12
   var tint = Color(WASH[i],0.28)
   c.rect(x,y-h,14,h+12,tint)
   _poly(c,[Vector2(x,y-h),Vector2(x+7,y-h-rng.randi_range(5,26)),Vector2(x+14,y-h)],tint)
   c.rect(x+4,y-h+5,3,6,tint)
 for i in 1550:
  var p = Vector2(rng.randf_range(120,1850),rng.randf_range(140,910))
  c.draw_line(p,p+Vector2(rng.randf_range(1,28),-2),Color(PEN,0.13),1,true)
 c.draw_set_transform(Vector2.ZERO)

# [horizontal offset, frontage, storey height, crown]. Crowns: gable,
# spire, battlement, cupola, pediment, stack. Rear structures first.
const SKYLINES = [
 [[-49,23,48,2],[51,22,35,2],[0,76,21,2]],
 [[-49,34,30,0],[47,38,28,0],[-4,62,43,0]],
 [[-34,52,37,0],[43,20,58,5],[14,40,28,0]],
 [[-56,25,44,0],[18,28,63,0],[-16,32,49,0],[51,35,31,0],[-37,38,22,0]],
 [[0,81,44,2],[-46,22,66,2],[46,22,66,2]],
 [[0,60,60,3],[-58,23,50,1],[58,23,50,1],[0,98,33,4]],
 [[40,60,30,0],[-19,30,60,0]],
 [[-41,36,40,0],[0,42,53,0],[41,36,40,0]],
 [[-46,20,69,5],[42,20,41,5],[0,70,38,4]],
 [[-41,20,60,5],[-13,18,75,5],[35,45,39,2]],
 [[-44,19,73,5],[0,17,57,5],[40,18,62,5],[-16,96,24,0]],
 [[0,46,51,3],[0,118,41,4]],
 [[-46,25,42,1],[33,41,30,0]],
 [[0,63,34,3],[-47,32,36,3],[47,32,36,3]],
 [[-42,40,40,0],[42,40,40,0],[0,52,60,4]],
 [[0,38,65,2],[-34,24,48,1],[34,24,48,1],[0,81,25,2]],
 [[0,41,51,1],[-46,36,22,0],[46,36,22,0]],
 [[0,58,54,3],[-44,21,65,1],[44,21,65,1],[0,57,38,0]],
 [[-50,28,44,3],[50,28,44,3]],
 [[0,94,43,3],[-57,21,46,3],[57,21,46,3],[0,82,34,4]],
 [[-54,21,22,0],[54,21,22,0]],
 [[-42,31,59,2],[40,24,41,2],[0,70,33,4]],
 [[0,46,63,2],[-59,24,56,1],[59,24,56,1],[0,96,35,2],[-34,21,49,1],[34,21,49,1]],
 [[-56,24,59,2],[56,24,59,2],[0,90,47,4]]]

func _house(c,x,width,h,roof,ink):
 var l = x-width/2.0
 var r = l+width
 var y = 22-h
 c.rect(l-2,y,width+4,h+2,PEN)
 c.rect(l,y+2,width,h-3,VELLUM)
 c.rect(x+width*0.18,y,width*0.32,h,ink)
 for j in range(0,h-4,5):c.draw_line(Vector2(r-8,y+j+4),Vector2(r,y+j),PEN,1,true)
 for a in range(int(l)+5,int(r)-3,10):
  for b in range(y+9,19,16):
   c.rect(a-2,b,4,8,PEN)
   c.draw_circle(Vector2(a,b),2,PEN)
 c.rect(l-4,y-3,width+8,6,PEN)
 c.rect(l-3,y,width+6,1,VELLUM)
 match roof:
  0,1,4:
   var t = y-[23,36,0,0,17][roof]
   _poly(c,[Vector2(l-5,y-2),Vector2(x,t),Vector2(r+5,y-2)],PEN)
   _poly(c,[Vector2(l,y-4),Vector2(x,t+4),Vector2(x+3,y-4)],ink)
   if roof==1:c.rect(x-1,t-9,2,12,PEN)
   if roof==4:
    for a in range(int(l)+3,int(r)-2,12):c.rect(a,y+5,4,h-5,VELLUM)
    c.draw_circle(Vector2(x,y-8),3,c.GOLD)
  2:
   for a in range(int(l)-3,int(r),9):c.rect(a,y-9,6,8,PEN)
  3:
   var rad = minf(width*0.5,25)
   c.draw_arc(Vector2(x,y-2),rad/2,PI,TAU,24,ink,rad,true)
   c.draw_arc(Vector2(x,y-2),rad,PI,TAU,24,PEN,2,true)
   for s in [-1,1]:c.draw_line(Vector2(x,y-rad),Vector2(x+s*rad*0.5,y-2),PEN,2,true)
   c.rect(x-1,y-rad-11,2,11,PEN)
   c.draw_circle(Vector2(x,y-rad-9),3,PEN)
  5:c.rect(l+2,y+4,width-5,h-4,ink)

func _landmark(c,p,i):
 var ink = WASH[int(i/6)]
 c.draw_set_transform(p)
 _poly(c,[Vector2(-111,20),Vector2(-47,5),Vector2(99,18),Vector2(61,33),Vector2(-81,30)],Color(PEN,0.47))
 for s in [-1,1]:
  for n in 3:
   var x = (79+n*13)*s
   var h = 14+(i*11+n*13+s*3)%16
   if i>=18 or i==12:
    _poly(c,[Vector2(x-6,21),Vector2(x,2-h),Vector2(x+6,21)],ink)
    c.rect(x-1,0,2,24,PEN)
   else:
    c.rect(x-6,23-h,12,h,PEN)
    _poly(c,[Vector2(x-8,23-h),Vector2(x,11-h),Vector2(x+8,23-h)],PEN)
    c.rect(x-3,26-h,3,5,VELLUM)
 for spec in SKYLINES[i]:_house(c,spec[0],spec[1],spec[2],spec[3],ink)
 match i:
  0,5,13:
   for j in 4:
    for n in 5:c.rect(-89+n*35+j*4,22+j*4,28-j*3,2,ROUTE_INK if i==0 else WASH[3])
   if i==0:
    for x in [-36,-26,24,34]:
     c.rect(x,-26,3,50,PEN)
     c.rect(x-7,-20,16,3,PEN)
   if i==13:
    for x in [-44,-23,0,23,44]:_mask(c,x,10,8)
  1,21:
   for x in [-29,-10,11,22]:
    var y = -21 if i==1 else -12
    _poly(c,[Vector2(x-10,y),Vector2(x-6,y-24),Vector2(x,y-15),Vector2(x+8,y-45),Vector2(x+10,y)],ROUTE_INK)
    _poly(c,[Vector2(x-4,y),Vector2(x+4,y-17),Vector2(x+6,y)],c.GOLD)
   if i==21:
    for s in [-1,1]:_poly(c,[Vector2(0,0),Vector2(s*23,-8),Vector2(s*23,13),Vector2(0,21)],VELLUM)
  2,7,16:
   c.rect(-58,-23,116,4,PEN)
   for x in [-55,52]:c.rect(x,-28,4,52,PEN)
   for x in [-40,-20,0,20,40]:
    var edge = 14 if i==7 else -3
    _poly(c,[Vector2(x-10,-19),Vector2(x+9,-19),Vector2(x+7,edge),Vector2(x,edge+6),Vector2(x-7,edge)],ink if x%40==0 else c.GOLD)
   if i==16:_mask(c,0,-28,16)
  3:
   for x in [-59,-16,31]:
    c.draw_line(Vector2(x,-18),Vector2(x+24,20),PEN,3,true)
    c.draw_line(Vector2(x+24,-18),Vector2(x,20),PEN,3,true)
  4,15,22:
   c.draw_circle(Vector2(0,0),17,PEN)
   c.rect(-17,0,34,24,PEN)
   for x in range(-12,13,6):c.rect(x,-8,2,30,VELLUM)
   if i==15:
    c.rect(-3,-72,6,40,PEN)
    c.rect(-14,-63,28,5,PEN)
   if i==22:
    for x in [-59,59]:_poly(c,[Vector2(x,-77),Vector2(x+21,-71),Vector2(x,-66)],ROUTE_INK)
  6:
   for n in 4:
    c.draw_set_transform(p+Vector2(-19,-36),n*PI/2+0.53)
    c.rect(-2,-46,4,47,PEN)
    c.rect(1,-46,10,30,PEN)
    c.rect(3,-44,6,26,VELLUM)
   c.draw_set_transform(p)
  8:
   for j in 3:
    for n in 4-j:
     var x = -62+n*23+j*11
     c.rect(x,10-j*13,23,13,PEN)
     c.rect(x+1,11-j*13,20,10,VELLUM)
  9:
   c.rect(-44,-45,99,5,PEN)
   for x in [6,20]:
    for j in 8:c.draw_arc(Vector2(x,-38+j*7),5,0,TAU,12,PEN,2,true)
  10:
   for j in 5:
    for n in 10-j*2:c.draw_circle(Vector2(-61+n*12+j*12,21-j*6),7,PEN)
  11,19:
   c.draw_circle(Vector2(0,-26),13,PEN)
   c.draw_arc(Vector2(0,-26),10,0,TAU,24,c.GOLD,2,true)
   if i==11:c.rect(-2,-32,4,12,c.GOLD)
   else:_mask(c,0,-27,8)
  12:
   for x in range(-70,70,21):
    c.draw_circle(Vector2(x,-3),6,PEN)
    _poly(c,[Vector2(x,-3),Vector2(x-9,24),Vector2(x+9,24)],PEN)
   c.rect(-34,-22,66,16,PEN)
   c.rect(-32,-20,62,12,ink)
   c.rect(-3,-20,5,12,VELLUM)
  14:
   c.rect(-14,-36,28,29,VELLUM)
   c.rect(-4,-34,8,25,ROUTE_INK)
   c.rect(-12,-26,24,8,ROUTE_INK)
  17:
   for radius in [14,9,4]:c.draw_arc(Vector2(0,-14),radius,0,TAU,24,PEN,3,true)
   c.rect(-1,-79,2,16,PEN)
   c.rect(-7,-75,14,2,PEN)
  18,20:
   for s in [-1,1]:
    c.rect(36*s-3,-4,6,28,PEN)
    if i==18:c.draw_arc(Vector2(s*9,-9),15,0,TAU,24,ROUTE_INK,4,true)
   c.draw_arc(Vector2(0,-4),36,PI,TAU,30,ink,8,true)
   if i==20:
    for j in 12:
     var rose = Vector2(0,-4)+Vector2.LEFT.rotated(j*PI/11)*36
     c.draw_circle(rose,6,ROUTE_INK)
     c.draw_circle(rose,2,c.GOLD)
  23:
   for x in [-24,0,24]:_mask(c,x,-9,12)
 c.draw_set_transform(Vector2.ZERO)

func _mask(c,x,y,r):
 c.draw_circle(Vector2(x,y),r+2,PEN)
 c.draw_circle(Vector2(x,y),r,VELLUM)
 c.rect(x-r*0.55,y,r*1.1,r*1.3,VELLUM)
 for s in [-1,1]:c.draw_circle(Vector2(x+s*r*0.42,y),r*0.3,PEN)
