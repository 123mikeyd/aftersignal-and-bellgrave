extends RefCounted

# The siege road winds clockwise round Caldrin's scales, then doubles back
# through the arrival court. Simulation uses XZ; only markers carry altitude.
const NAMES = preload("res://fortbook.gd").NAMES
const LORDS = preload("res://fortbook.gd").LORDS
const BOSSES = [5,11,17,23]
const FIRES = [0,1,6,9,12,15,18,20]
const KEYS = [3,8,15,21]
const RELICS = [1,7,12,0]
const TREASURES = ["Parade Penny", "Wax Thumb", "Flood Survey", "Pell's Empty Helm"]
const PRISONERS = [4,10,16,22]
const MERCY = ["The boy calls the watch away. Run up the dry trough toward Sennett.",
 "The sacristan jams the weight. Cross Hobbett's hammers just once.",
 "The binder strikes out the second watch and opens the seal toward the Librarian.",
 "The chorister packs the bell with wool. Stand still inside Caldrin's ring."]
const AID = ["Dry approach", "No return swing", "Gap toward the lord", "Silent centre"]
const SWITCHES = {7:"Lower the rookery stair",9:"Wind the cage chain",15:"Drop the book lift",20:"Unbar the armory road"}
const WATCH = [2,7,13,19]
const EVASION = {2:"Hug the walls or throw a stone from cover",7:"Skirt the centre to the NW winch • divert the watch",13:"Keep to the walls or hold guard to hide your face",19:"Use the walls or roll into the centre, then run"}
const RANKS = ["","01","110","20/10","02/11","", "","112","00/21","20/11","110/02","",
 "","022","11/20/01","201/00","12/10","", "01/20","012","21/10","02/110/21","210/01",""]
# x, z, breadth, depth. Three terraces, with intermediate reversing climbs
# around the oubliette and descending returns under the bell.
const PLAN = [
 [0,0,44,34],[-90,0,46,26],[-174,0,24,50],[-174,-78,38,28],[-246,-78,20,42],[-90,-78,44,46],
 [-90,-160,24,36],[-174,-160,50,24],[-174,-244,34,44],[-90,-244,36,32],[-90,-323,28,22],[0,-244,50,40],
 [92,-244,28,38],[172,-244,46,24],[172,-160,22,50],[92,-160,38,36],[246,-160,32,26],[92,-78,46,42],
 [172,-78,34,40],[172,0,42,26],[92,0,36,36],[92,78,26,44],[172,78,40,22],[0,-78,50,50]]
var heights:Array[float] = [0.,0.,0.,10.,10.,10., 10.,10.,0.,10.,10.,20., 20.,20.,10.,20.,10.,20., 10.,10.,10.,20.,20.,20.]
var rooms:Array[Rect2]=[]
var points:Array[Vector3]=[]
var links:Array[Vector2i]=[
 Vector2i(0,1),Vector2i(1,2),Vector2i(2,3),Vector2i(3,4),Vector2i(1,5),Vector2i(5,6),Vector2i(3,7),
 Vector2i(6,7),Vector2i(7,8),Vector2i(8,9),Vector2i(9,10),Vector2i(6,9),Vector2i(9,11),Vector2i(11,12),
 Vector2i(12,13),Vector2i(13,14),Vector2i(14,15),Vector2i(14,16),Vector2i(12,15),Vector2i(15,17),Vector2i(17,18),
 Vector2i(18,19),Vector2i(19,20),Vector2i(20,21),Vector2i(21,22),Vector2i(0,20),Vector2i(17,23),Vector2i(5,23)]
# Indexed by ordered room pair. Locks test durable actions, never mere visits.
const LOCKS = {105:["relics",1],506:["defeated",5],307:["switches",7],609:["switches",9],
 911:["relics",7],1112:["defeated",11],1215:["switches",15],1517:["relics",12],
 1718:["defeated",17],20:["switches",20],1723:["relics",0],523:["relics",0]}
var current:int=0
var keep:Dictionary
var fight:=-1
var ended:=false
var wave:=0
var clock:=0.0
var warning:=""
var notice:=""
var remaining:=0.0
var _ramps:Array[Rect2]=[]
var _cells:Array[Rect2]=[]
var _graph:=AStar2D.new()
var _doors:Array=[]
var _patrol:=-1
var _diversion:=0.0
var _veil:=0.0
var _turn:=0

func _init(w):
 keep=w.keep
 for key in ["seen","clear","fires","keys","switches","freed","relics","defeated"]:
  if not keep.has(key):keep[key]=[]
  # JSON saves return numeric ids as floats.
  for j in keep[key].size():keep[key][j]=int(keep[key][j])
 for r in PLAN:
  var size:=Vector2(r[2],r[3])
  rooms.append(Rect2(Vector2(r[0],r[1])-size/2,size))
  points.append(Vector3(r[0],0,r[1]))
 for e in links:
  var a:=rooms[e.x].get_center()
  var b:=rooms[e.y].get_center()
  var axis:=(b-a).normalized()
  var pad:=axis.orthogonal().abs()*4
  a+=axis*rooms[e.x].size/2
  b-=axis*rooms[e.y].size/2
  _ramps.append(Rect2(a.min(b)-pad,(a-b).abs()+2*pad))
 # War can save the verdict screen on the lethal frame, before our next tick.
 if "deeds" in w and "debt" in w:
  for j in 4:
   if (w.deeds[j]>=0 or w.debt==j) and BOSSES[j] not in keep.defeated:
    keep.defeated.append(BOSSES[j])
    if BOSSES[j] not in keep.clear:keep.clear.append(BOSSES[j])
 _refresh()
 current=int(keep.get("camp",0))
 if current not in FIRES or (current!=0 and current not in keep.fires):current=0
 keep.camp=current
 w.at=_site(current,0)+Vector3.BACK*1.5
 w.ally=w.at+Vector3.RIGHT
 w.arena=false

func _flat(p:Vector2)->Vector3:return Vector3(p.x,0,p.y)
func _xz(p:Vector3)->Vector2:return Vector2(p.x,p.z)
func _inside(r:Rect2,p:Vector2)->bool:return p==p.clamp(r.position,r.end)

func elevate(pos:Vector3)->float:
 var p:=_xz(pos)
 for i in rooms.size():
  if _inside(rooms[i],p):return heights[i]
 for i in links.size():
  var r:=_ramps[i]
  if not _inside(r,p):continue
  var e:=links[i]
  var axis:=rooms[e.x].get_center().direction_to(rooms[e.y].get_center())
  var t:=0.5+(p-r.get_center()).dot(axis)/r.size.dot(axis.abs())
  return lerpf(heights[e.x],heights[e.y],t)
 return heights[current]

func _cell(r:Rect2)->int:
 var id:=_cells.size()
 _cells.append(r)
 _graph.add_point(id,r.get_center())
 return id

func _ready_for_nave()->bool:
 for i in 4:
  if RELICS[i] not in keep.relics or i<3 and BOSSES[i] not in keep.defeated:return false
 return true

func _refresh():
 _graph.clear()
 _cells.clear()
 _doors.clear()
 for r in rooms:_cell(r)
 for i in links.size():
  var e:=links[i]
  var lock:Array=LOCKS.get(e.x*100+e.y,[])
  var r:=_ramps[i]
  if lock.is_empty() or (lock[1] in keep[lock[0]] and (e.y!=23 or _ready_for_nave())):
   var id:=_cell(r)
   _graph.connect_points(e.x,id)
   _graph.connect_points(e.y,id)
  else:
   var axis:=rooms[e.x].get_center().direction_to(rooms[e.y].get_center())
   var size:=r.size-axis.abs()*(r.size.dot(axis.abs())/2+3)
   var shift:=axis*(size.dot(axis.abs())/2+3)
   for side in [-1,1]:
    var half:=_cell(Rect2(r.get_center()+shift*side-size/2,size))
    _graph.connect_points(e.x if side<0 else e.y,half)
   _doors.append([1000+i,4,_flat(r.get_center()),0.0 if axis.x==0 else PI/2])

func _locate(p:Vector2)->int:
 for i in _cells.size():
  if _inside(_cells[i],p):return i
 return -1

func bound(pos:Vector3)->Vector3:
 var p:=_xz(pos)
 if fight in BOSSES:return _flat(p.clamp(rooms[fight].position,rooms[fight].end))
 var best:=p
 var error:=INF
 for r in _cells:
  var q:=p.clamp(r.position,r.end)
  if q==p:return _flat(p)
  var d:=p.distance_squared_to(q)
  if d<error:
   error=d
   best=q
 return _flat(best)

# Clip the sight segment against walkable slabs. Only a continuous union of
# intervals counts; even a sliver of wall at a ramp corner blocks arrows.
func line(a:Vector3,b:Vector3)->bool:
 var p:=_xz(a)
 var q:=_xz(b)
 if fight in BOSSES:return _inside(rooms[fight],p) and _inside(rooms[fight],q)
 var d:=q-p
 var far:=0.0
 var spans:Array[Vector2]=[]
 for r in _cells:
  if not r.intersects(Rect2(p,d).abs(),true):continue
  var lo:=0.0
  var hi:=1.0
  for k in 2:
   if d[k]==0:continue
   var u:=(r.position[k]-p[k])/d[k]
   var v:=(r.end[k]-p[k])/d[k]
   lo=maxf(lo,minf(u,v))
   hi=minf(hi,maxf(u,v))
  if hi<lo:continue
  if lo==0:far=maxf(far,hi)
  else:spans.append(Vector2(lo,hi))
  if far>=1:return true
 while far<1:
  var last:=far
  for span in spans:
   if span.x<=far+0.000001:far=maxf(far,span.y)
  if far==last:return false
 return true

func _waypoint(a:Vector3,b:Vector3)->Vector3:
 a.y=0
 b.y=0
 if line(a,b):return b
 var start:=_locate(_xz(a))
 var end:=_locate(_xz(b))
 if start<0 or end<0:return bound(a)
 var path:=_graph.get_point_path(start,end)
 if path.is_empty():return a
 for i in range(mini(path.size()-1,2),-1,-1):
  var q:=_flat(path[i])
  if line(a,q):return q
 return a

func steer(a:Vector3,b:Vector3)->Vector3:
 a.y=0
 return a.direction_to(_waypoint(a,b))

func _site(i:int,kind:int)->Vector3:
 var offset:Vector3=[Vector3(-6,0,6),Vector3(7,0,-8),Vector3(-6,0,-7),Vector3(-7,0,-6),Vector3.ZERO,Vector3(0,0,-19),Vector3(7,0,6)][kind]
 return points[i]+offset

func _available(i:int,kind:int)->bool:
 match kind:
  1:return i not in keep.keys
  2:return i not in keep.freed
  3:return i not in keep.switches
  6:return i not in keep.relics and KEYS[RELICS.find(i)] in keep.keys
  5:return _ready_for_nave() and 23 in keep.defeated
 return true

func markers()->Array:
 var result:=_doors.duplicate(true)
 for group in [[0,FIRES],[1,KEYS],[2,PRISONERS],[3,SWITCHES],[6,RELICS],[5,[23]]]:
  var kind:int=group[0]
  for i in group[1]:
   if _available(i,kind):result.append([100*kind+i,kind,_site(i,kind),0.0])
 for m in result:m[2].y=elevate(m[2])
 return result

func _nearby(w)->Array:
 if ended or w.dead or fight>=0:return []
 for m in markers():
  if _xz(w.at).distance_to(_xz(m[2]))<(6.0 if m[1]==4 else 3.4):return m
 return []

func _action(i:int,kind:int)->String:
 match kind:
  0:return "Rest by the coals"
  1:return "Take the ward key"
  2:return "Cut the prisoner's bonds • "+AID[PRISONERS.find(i)]
  3:return SWITCHES[i]
  5:return "Carry the four relics to the Abbey"
  6:return "Recover the "+TREASURES[RELICS.find(i)]
 return ""

func _can_lure(w)->bool:
 return not ended and not w.dead and fight<0 and current==2 and 2 not in keep.clear and 4 not in keep.freed and _diversion<=0 and _inside(rooms[2],_xz(w.at)) and absf(w.at.x-points[2].x)>=6

func hint(w)->String:
 if _can_lure(w):return "Throw a stone • draw the watch away for 6s"
 var m:=_nearby(w)
 if m.is_empty():return ""
 if m[1]==4:
  var e:=links[m[0]-1000]
  var need:Array=LOCKS[e.x*100+e.y]
  return "Barred • "+str({"relics":"Relic at ","defeated":"Defeat lord of ","switches":"Winch at "}[need[0]])+NAMES[need[1]]
 return _action(m[0]%100,m[1])

func _say(text:String):
 notice=text
 remaining=4.5

func use(w)->bool:
 if _can_lure(w):
  _diversion=6.0
  return true
 var m:=_nearby(w)
 if m.is_empty() or m[1]==4:return false
 var i:int=m[0]%100
 match m[1]:
  0:
   keep.camp=i
   if i not in keep.fires:keep.fires.append(i)
   w.hp=w.maxhp()
   w.stamina=w.maxsp()
   w.flasks=w.potions()
   _say("Fire tended • "+NAMES[i])
   w.event('fort_fire',w.at)
  1:
   keep.keys.append(i)
   _say("The lock turns back at "+NAMES[RELICS[KEYS.find(i)]])
  2:
   keep.freed.append(i)
   _say(MERCY[PRISONERS.find(i)])
   w.coins+=125
   w.flasks=w.potions()
  3:
   keep.switches.append(i)
   _say("Shortcut opened • "+SWITCHES[i])
  6:
   keep.relics.append(i)
   _say(TREASURES[RELICS.find(i)]+" • %d/4 relics"%keep.relics.size())
  5:
   ended=true
   keep.complete=true
   w.event('fort_end',w.at)
   return true
 _refresh()
 w.event('heal',w.at)
 return true

func _reset(w):
 w.foes.clear()
 w.focus=null
 w.shots.clear()
 w.magic_queue.clear()
 w.marks.clear()

func _deploy(w):
 _reset(w)
 var i:=fight
 var group:=BOSSES.find(i)
 var away:Vector3=w.at.direction_to(points[i])
 if away==Vector3.ZERO:away=Vector3.FORWARD
 if group>=0:
  w.spawn(3+group,points[i]+away*8)
  var lord=w.foes.back()
  lord.fort_kind=6+group
  lord.cap=roundf([610,760,925,1120][group]*(1+0.33*w.cycle))
  lord.hp=lord.cap
  w.arena=true
  w.event('fort_lord',w.at)
  return
 var ranks:String=RANKS[i].split('/')[wave]
 for j in ranks.length():
  var k:=int(ranks[j])
  var bearing:=away.rotated(Vector3.UP,(j-(ranks.length()-1)*0.5)*1.05)
  var p:=points[i]+bearing*(8 if k==2 else 5)
  w.spawn(k,p)
  var e=w.foes.back()
  e.fort_kind=(i+wave+j)%6
  e.hate=true
  e.timer=j*0.39
 wave+=1

func _finish(w):
 if fight not in keep.clear:keep.clear.append(fight)
 if fight in BOSSES:
  keep.defeated.append(fight)
  w.arena=false
  w.flasks=w.potions()
  _say("The seal breaks • "+NAMES[fight])
 fight=-1
 warning=""
 _refresh()

func _trap(w,owner):
 var wing:=int(fight/6)
 var boss:=fight in BOSSES
 var freed:bool=PRISONERS[wing] in keep.freed
 clock=6.4 if boss else 8.0
 if freed and not boss:return
 if not boss and fight not in [3,8,9,14,15,20,21]:return
 var p:Vector3=w.at
 var axis:Vector3=owner.at.direction_to(p)
 if axis==Vector3.ZERO:axis=Vector3.RIGHT
 var side:=axis.cross(Vector3.UP)
 var echo:bool=boss and not freed and (owner.phase or wing==1)
 var pattern:Array[Vector3]=[]
 _turn+=1
 match wing:
  0:
   warning="Boy's whistle • rush Sennett" if freed else "Scalding trough • step sideways"
   for j in range(0 if freed else -2,4):pattern.append(p+axis*3*j)
  1:
   warning="Cross the row, then sidestep the return" if echo else "Trip hammers • cross the falling row"
   for j in range(-3,4):pattern.append(p+side*3*j*(1 if _turn%2 else -1))
  2:
   warning="Broken seal • press toward the Librarian" if freed else "Wax seal • stay in the eye"
   for j in 8:
    var spoke:=side.rotated(Vector3.UP,TAU*j/8)
    if freed and spoke.dot(axis)<-0.6:continue
    pattern.append(p+spoke*4.6)
  3:
   warning="Muffled bell • hold the centre" if freed else "Bell stroke • slip between the spokes"
   if not freed:pattern.append(p)
   for j in 6:pattern.append(p+axis.rotated(Vector3.UP,TAU*j/6+_turn*0.4)*4.3)
 for j in pattern.size():
  var q:=pattern[j]
  if not line(p,q):continue
  w.marks.append({'owner':owner,'at':q,'life':1.15+0.11*j,'radius':2.0})
  if echo:
   var after:=p+(q-p).rotated(Vector3.UP,PI/2 if wing<2 else PI/6)*(1.0 if wing==1 else 0.72)
   if line(p,after):w.marks.append({'owner':owner,'at':after,'life':2.25+0.08*j,'radius':1.7})

func tick(w,dt):
 if w.dead or ended:return
 remaining-=dt
 _diversion=maxf(0,_diversion-dt)
 _veil=maxf(0,_veil-dt)
 if fight>=0:
  var enemy=w.closest(10000)
  if enemy==null:
   if fight not in BOSSES and wave<RANKS[fight].split('/').size() and not (16 in keep.freed and fight==15):_deploy(w)
   else:_finish(w)
  elif fight not in BOSSES and w.at.distance_to(points[fight])>39:
   _reset(w)
   fight=-1
  else:
   clock-=dt
   if clock<=0:_trap(w,enemy)
  return
 var i:=_locate(_xz(w.at))
 if i<0 or i>=24:return
 current=i
 if i not in keep.seen:
  keep.seen.append(i)
  w.event('fort_read',w.at)
 if i in keep.clear or i in keep.defeated:return
 if i in WATCH:
  # The perimeter is always safe. Crossing unseen never awards a combat clear.
  var d:Vector3=w.at-points[i]
  var lateral:float=d.x if rooms[i].size.y>rooms[i].size.x else d.z
  _patrol=-1
  if absf(lateral)>=6:
   _patrol=i
   return
  if i==19 and w.pose=="roll" and d.length()<9:_veil=3.0
  if d.length()>6.5:return
  if i==2 and (4 in keep.freed or _diversion>0):return
  if i==7 and 7 in keep.switches:return
  if i==13 and w.blocking:return
  if i==19 and _veil>0:return
 elif i not in BOSSES and RANKS[i].is_empty():
  keep.clear.append(i)
  return
 elif not _inside(rooms[i].grow(-1.2),_xz(w.at)):return
 fight=i
 _patrol=-1
 wave=0
 clock=3.6
 _turn=0
 remaining=0
 warning=""
 _deploy(w)

# Stops are recommendations, not a linear unlock list. The four cell blocks
# can be ignored. Every key sends the player back to a different earlier lock.
const TOUR = [[0,0],[1,0],[3,1],[4,2],[1,6],[5,-1],
 [6,0],[7,3],[8,1],[7,6],[9,3],[9,0],[10,2],[11,-1],
 [12,0],[16,2],[15,3],[15,1],[12,6],[15,0],[17,-1],
 [18,0],[20,3],[20,0],[21,1],[22,2],[0,6],[23,-1],[23,5]]
func _goal(tour:bool=true)->Array:
 for item in TOUR:
  var i:int=item[0]
  # Explorer bots take every detour. Don't send a player back to a skipped
  # camp or cell; point out the rescue at the fork and keep the main bearing.
  if not tour and item[1] in [0,2,3] and i!=20:continue
  if not tour and item[1]==0:continue
  match item[1]:
   -1:
    if i in keep.defeated:continue
   0:
    if i in keep.fires:continue
   2:
    if BOSSES[PRISONERS.find(i)] in keep.defeated:continue
    if not _available(i,2):continue
   _:
    if not _available(i,item[1]):continue
  return item
 return [23,5]

func guide(w)->Vector3:
 if fight>=0:
  var enemy=w.closest(10000)
  if enemy==null:return points[fight]
  if line(w.at,enemy.at):return enemy.at
  return w.at+steer(w.at,enemy.at)*5
 var item:=_goal()
 var target:=points[item[0]] if item[1]<0 else _site(item[0],item[1])
 return _waypoint(w.at,target)

func objective(w)->String:
 if fight>=0:
  if not w.marks.is_empty() and warning!="":return warning
  if fight in BOSSES:
   var wing:=BOSSES.find(fight)
   return "Defeat "+LORDS[wing]+(" • "+AID[wing] if PRISONERS[wing] in keep.freed else "")
  return "%s • Watch %d/%d"%[NAMES[fight],wave,RANKS[fight].split('/').size()]
 if remaining>0:return notice
 var item:=_goal(false)
 var target:=points[item[0]] if item[1]<0 else _site(item[0],item[1])
 var v:Vector3=_waypoint(w.at,target)-w.at
 var heading:=("W" if v.x<0 else "E") if absf(v.x)>absf(v.z) else ("N" if v.z<0 else "S")
 var label:="Challenge the lord" if item[1]<0 else _action(item[0],item[1])
 if current in WATCH and current not in keep.clear and _inside(rooms[current],_xz(w.at)):
  label=EVASION[current]
  if _patrol==current:label="Hidden • "+label
  if current==2 and _diversion>0:label="Watch distracted • %ds"%ceili(_diversion)
  if (current==2 and 4 in keep.freed) or (current==7 and 7 in keep.switches):label="Watch diverted • safe passage"
  if current==19 and _veil>0:label="Under the silk • run! %ds"%ceili(_veil)
 var extra:=""
 var cell:int={3:4,9:10,14:16,21:22}.get(current,-1)
 if cell>=0 and cell not in keep.freed:extra=" • Prisoner: "+NAMES[cell]
 if current in PRISONERS and current not in keep.freed:extra=" • Free the prisoner here"
 if current in SWITCHES and current not in keep.switches:extra=" • Winch here"
 return "%s • %s • %s %dm%s"%[NAMES[item[0]],label,heading,roundi(v.length()),extra]
