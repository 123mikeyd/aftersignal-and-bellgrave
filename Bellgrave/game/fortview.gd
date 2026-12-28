extends Node3D

const BUILDERS = [preload("res://barracks.gd"), preload("res://gaol.gd"),
 preload("res://scriptorium.gd"), preload("res://ramparts.gd"), preload("res://gallery.gd")]
const Lock = preload("res://locks.gd")
const Ironman = preload("res://ironmen.gd")
const INK = Color("19171e")
const PAPER = Color("e7cca0")
const SEAL = Color("973929")
const KEY = ["Fire", "Key", "Prisoner", "Switch", "Locked door", "Exit", "Relic", "Hostile", "You"]
const TINT = [Color("ff924b"),Color("ffd679"),Color("84eabf"),Color("7ecaff"),
 Color("ffacbe"),Color("def28d"),Color("dbaafe"),Color("ff604e"),Color("fff8dd")]
var g
var w
var fort
var enemies = []
var props = {}

func setup(game):
 g = game
 w = g.w
 fort = w.fort
 for builder in BUILDERS:
  var section = builder.new()
  add_child(section)
  section.make(fort.rooms,fort.heights,fort.links)
 update_scene()

func update_scene():
 _sync_actors()
 var active = {}
 for marker in fort.markers():
  var id = marker[0]
  var prop = props.get(id)
  if prop != null and prop.kind != marker[1]:
   prop.queue_free()
   prop = null
  if prop == null:
   prop = Lock.new()
   prop.kind = marker[1]
  prop.position = marker[2]
  prop.rotation.y = marker[3]
  if not prop.get_parent():add_child(prop)
  active[id] = prop
 for id in props:
  if not active.has(id):props[id].queue_free()
 props = active

func _sync_actors():
 var changed = enemies.size() != w.foes.size() or enemies.size() != g.actors.size()
 if not changed:
  for i in enemies.size():
   if not is_same(enemies[i],w.foes[i]) or g.actors[i].kind != enemies[i].fort_kind:
    changed = true
    break
 if not changed:return
 # Equal dictionaries can be different soldiers. Consume each reference only once.
 var next = []
 for e in w.foes:
  var actor = null
  for j in mini(enemies.size(),g.actors.size()):
   if is_same(enemies[j],e) and g.actors[j] != null and g.actors[j].kind == e.fort_kind:
    actor = g.actors[j]
    g.actors[j] = null
    break
  if actor == null:
   actor = Ironman.new()
   actor.kind = e.fort_kind
   add_child(actor)
  next.append(actor)
 for old in g.actors:
  if is_instance_valid(old):old.queue_free()
 g.actors.assign(next)
 enemies = w.foes.duplicate()

func _fit(font,text,fs,width):
 return mini(fs,maxi(1,floori(fs*width/maxf(1,font.get_string_size(text,0,-1,fs).x))))

func panel(c,full):
 var mid = c.size.x*0.5
 var title = "%02d   /   %s" % [fort.current+1,g.FortBook.NAMES[fort.current]]
 var hint = fort.hint(w)
 var objective = fort.objective(w)
 var level = "Elevation   %+.1f m" % fort.elevate(w.at)
 var prompt = "E    /    "+hint if not hint.is_empty() else "E    /    Use"
 if full:
  c.rect(0,0,c.size.x,c.size.y,INK)
  c.txt("FORTRESS   /   SURVEY",44,58,24,c.GOLD,true,-1)
  c.txt(title,mid,60,_fit(c.roman,title,36,c.size.x-780),c.BONE,true)
  c.txt(level,c.size.x-44,58,26,c.GOLD,false,1)
  c.txt(objective,mid,106,_fit(c.body,objective,28,c.size.x-100),c.GOLD)
  _map(c)
  c.txt("Tab    Close map",44,c.size.y-32,25,c.BONE,false,-1)
  c.txt(prompt,mid,c.size.y-32,_fit(c.body,prompt,26,c.size.x-720),c.GOLD)
  return
 c.rect(mid-443,15,886,127,Color(INK,0.8))
 c.rule(mid-443,142,886)
 c.txt("FORTRESS     /     "+level,mid,43,20,c.GOLD,true)
 c.txt(title,mid,81,_fit(c.roman,title,31,846),c.BONE,true)
 c.txt(objective,mid,122,_fit(c.body,objective,27,846),c.GOLD)
 if not hint.is_empty():
  var fs = _fit(c.body,prompt,30,860)
  var half = c.body.get_string_size(prompt,0,-1,fs).x*0.5+28
  c.rect(mid-half,c.size.y-221,half*2,61,Color(INK,0.92))
  c.rule(mid-half,c.size.y-221,half*2)
  c.txt(prompt,mid,c.size.y-180,fs,c.GOLD)
 c.txt("E    Use       /       Tab    Fortress map",mid,c.size.y-40,24,c.BONE)

func _xz(p):return Vector2(p.x,p.z)

func _wash(y):
 var low = fort.heights.min()
 var high = fort.heights.max()
 return Color("334656").lerp(Color("b87138"),(y-low)/maxf(0.01,high-low))

func _map(c):
 var sheet = Rect2(40,136,c.size.x-512,c.size.y-290)
 c.draw_rect(sheet.grow(5),c.GOLD,false,2)
 c.draw_rect(sheet,PAPER)
 for x in range(52,int(sheet.end.x),36):c.draw_line(Vector2(x,136),Vector2(x,sheet.end.y),Color(INK,0.08))
 for y in range(148,int(sheet.end.y),36):c.draw_line(Vector2(40,y),Vector2(sheet.end.x,y),Color(INK,0.08))
 var bounds:Rect2 = fort.rooms[0]
 for room in fort.rooms:bounds = bounds.merge(room)
 var zoom = minf((sheet.size.x-110)/bounds.size.x,(sheet.size.y-110)/bounds.size.y)
 var origin = sheet.get_center()-bounds.get_center()*zoom
 var centers = []
 for p in fort.points:centers.append(origin+_xz(p)*zoom)
 for edge in fort.links:
  var a = centers[edge.x]
  var b = centers[edge.y]
  c.draw_line(a,b,INK,16,true)
  c.draw_line(a,b,Color("f9e8bc"),12,true)
  if fort.heights[edge.x] != fort.heights[edge.y]:
   var rise = a.direction_to(b)*signf(fort.heights[edge.y]-fort.heights[edge.x])
   for j in range(-2,3):
    var step = (a+b)*0.5+rise*j*5
    var side = rise.orthogonal()*(6-j)
    c.draw_line(step-side,step+side,SEAL,2,true)
   _poly(c,[(a+b)*0.5+rise*19,(a+b)*0.5+rise*11+rise.orthogonal()*6,(a+b)*0.5+rise*11-rise.orthogonal()*6],SEAL)
 var taken = []
 var order = range(centers.size())
 order.sort_custom(func(a,b):return fort.heights[a]<fort.heights[b])
 for i in order:
  var room = fort.rooms[i]
  var box = Rect2(origin+room.position*zoom,room.size*zoom)
  var p = centers[i]
  var dye = _wash(fort.heights[i])
  var depth = 4+minf(14,(fort.heights[i]-fort.heights.min())*0.8)
  c.draw_rect(Rect2(box.position+Vector2(3,depth),box.size),Color(INK,0.45))
  c.draw_rect(box,INK)
  c.draw_rect(box.grow(-3),dye)
  if box.size.x>22 and box.size.y>22:c.draw_rect(box.grow(-7),Color(PAPER,0.55),false,1)
  for corner in [box.position,box.end,Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y)]:
   c.draw_circle(corner,7,INK)
   c.draw_circle(corner,4,dye)
  if i==fort.current:c.draw_rect(box.grow(5),SEAL,false,4)
  c.draw_circle(p,18,SEAL if i==fort.current else INK)
  c.txt("%02d" % (i+1),p.x,p.y+7,20,c.BONE)
  taken.append(p)
 _stamp(c,origin+_xz(w.at)*zoom,8,taken,sheet)
 for prop in props.values():_stamp(c,origin+_xz(prop.position)*zoom,prop.kind,taken,sheet)
 for e in w.foes:
  if e.hp>0:_stamp(c,origin+_xz(e.at)*zoom,7,taken,sheet)
 _index(c,sheet)
 for i in KEY.size():
  var pt = Vector2(72+i*(c.size.x-70)/KEY.size(),c.size.y-99)
  _symbol(c,pt,i)
  c.txt(KEY[i],pt.x+23,pt.y+8,23,c.BONE,false,-1)

func _index(c,sheet):
 var left = sheet.end.x+38
 var right = c.size.x-42
 c.txt("ROOMS",left,158,22,c.GOLD,true,-1)
 c.txt("HEIGHT",right,158,19,c.GOLD,true,1)
 c.rule(left,175,right-left)
 var dy = minf(42,(sheet.size.y-115)/fort.rooms.size())
 var fs = mini(24,floori(dy*0.83))
 for i in fort.rooms.size():
  var y = 180+dy*(i+0.74)
  if i==fort.current:c.rect(left-8,y-dy*0.72,right-left+16,dy,SEAL)
  c.rect(left,y-fs*0.76,6,fs,_wash(fort.heights[i]))
  var label = "%02d   %s" % [i+1,g.FortBook.NAMES[i]]
  c.txt(label,left+14,y,_fit(c.body,label,fs,right-left-104),c.BONE,false,-1)
  c.txt("%+.1f m" % fort.heights[i],right,y,fs,c.GOLD,false,1)
 c.rule(left,sheet.end.y-62,right-left)
 c.txt("Stair arrows point uphill",left,sheet.end.y-33,22,c.BONE,false,-1)
 var camp = w.keep.camp
 if camp is int and camp>=0 and camp<fort.rooms.size():
  var text = "Camp    /    "+g.FortBook.NAMES[camp]
  c.txt(text,left,sheet.end.y-4,_fit(c.body,text,23,right-left),c.GOLD,false,-1)

# Keep clustered symbols legible without losing their actual location.
func _stamp(c,pos,k,taken,sheet):
 var p = pos
 for j in 49:
  var clear = sheet.grow(-16).has_point(p)
  for other in taken:
   if other.distance_squared_to(p)<1156:
    clear = false
    break
  if clear:break
  p = pos+Vector2.UP.rotated(j*PI/4)*(35+int(j/8)*31)
 if p!=pos:c.draw_line(pos+pos.direction_to(p)*16,p,INK,2,true)
 taken.append(p)
 _symbol(c,p,k)

func _poly(c,pts,col):c.draw_colored_polygon(PackedVector2Array(pts),col)

func _symbol(c,p,k):
 var col = TINT[k]
 c.draw_circle(p,16,INK)
 c.draw_arc(p,14,0,TAU,28,col,1.6,true)
 c.draw_set_transform(p,-g.yaw if k==8 else 0.0)
 match k:
  0:_poly(c,[Vector2(-7,3),Vector2(-6,-5),Vector2(-3,-1),Vector2(1,-10),Vector2(7,2),Vector2(4,8),Vector2(-4,8)],col)
  1:
   c.draw_arc(Vector2(-5,0),4,0,TAU,16,col,3,true)
   c.rect(-1,-1,11,3,col)
   c.rect(6,0,3,6,col)
  2:
   c.draw_circle(Vector2(0,-5),4,col)
   c.rect(-5,1,10,7,col)
   for x in [-9,7]:c.rect(x,-8,2,17,col)
  3:
   c.rect(-8,5,16,3,col)
   c.draw_line(Vector2(-4,5),Vector2(4,-6),col,3,true)
   c.draw_circle(Vector2(4,-6),4,col)
  4:
   c.draw_arc(Vector2(0,-2),5,PI,TAU,12,col,2,true)
   c.rect(-7,-2,14,10,col)
   c.rect(-1,1,2,4,INK)
  5:
   c.rect(-8,-8,3,16,col)
   c.rect(-5,-1,10,3,col)
   _poly(c,[Vector2(3,-6),Vector2(11,0),Vector2(3,6)],col)
  6:
   _poly(c,[Vector2.UP*11,Vector2.RIGHT*7,Vector2.DOWN*11,Vector2.LEFT*7],col)
   c.draw_circle(Vector2.ZERO,3,INK)
  7:
   for s in [-1,1]:c.draw_line(Vector2(-6*s,-7),Vector2(6*s,7),col,4,true)
  8:_poly(c,[Vector2(0,-11),Vector2(8,8),Vector2(0,4),Vector2(-8,8)],col)
 c.draw_set_transform(Vector2.ZERO)
