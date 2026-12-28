extends RefCounted

# Five terraces of the drowned crown. The abbey's sea wall is at the south.
# Only permanent changes live in tides. A death resets the swell and the watch.
const BOOK=preload('res://tidebook.gd')
const NAMES=BOOK.NAMES
const BOSSES=[5,11,17,23,29]
const LORDS=BOOK.LORDS
const FIRES=[0,4,10,16,22,28]
const CREW={1:Vector3(12,0,15),8:Vector3(-17,0,10),14:Vector3(-11,0,-17),19:Vector3(14,0,-12),25:Vector3(-13,0,15)}
const SALVAGE={3:Vector3(-26,0,23),7:Vector3(24,0,-25),12:Vector3(-24,0,-25),21:Vector3(23,0,26),26:Vector3(-26,0,24)}
const WHEELS={2:Vector3(-9,0,-14),6:Vector3(12,0,-16),9:Vector3(10,0,14),13:Vector3(-14,0,9),15:Vector3(15,0,-13),18:Vector3(11,0,17),20:Vector3(-12,0,-15),24:Vector3(-17,0,9),26:Vector3(16,0,-14),27:Vector3(11,0,16)}
const LOCKS=[[2],[6,9],[13,14,15],[18,20],[24,26,27]]
const ACTIONS={2:"Lower the harbour chain",6:"Fill the salt baths",9:"Quench the furnace",13:"Prime the tidal wheel",15:"Light the beacon",18:"Flood the cloister",20:"Drop the counterweight",24:"Admit the sea",26:"Drain the court",27:"Break the pearl lock"}
const WARN=["Chain trawl • slip past its end","Leeches • leave your wake","Powder ring • hug the admiral","Organ pipes • cross between chords","The pearl sinks • find the air bell"]
# Each digit is a local company, not a war class. Slash = relief from behind.
const WATCH=["","01","2/10","30","","", "40/1","31","2/05","13/2","","", "51/03","44","30/1","25/04","","", "13/51","02/3","54/10","22/5","","", "45/30","31/02","55/2","41/53/0","",""]
const CLASS_FOR=[0,1,2,1,0,2]
var points:Array[Vector3]=[]
var links:Array[Vector2i]=[]
var current:int=0
var water:float=-0.4
var breath:float=100.0
var fight:int=-1
var ended:=false
var blocked:Dictionary={}
var neighbors:Array=[]
var tides:Dictionary
var wave:=0
var clock:=0.0
var surge:=0.0
var ebb:=0.0
var air_time:=0.0
var drowning:=0.0
var pulse:=0.0
var volley:=0
var warning:=0.0
var wake:Array[Vector3]=[]
var message:=""
var notice:=0.0
var reefs:Array=[]
var routes:Dictionary={}
var relief:=0.0
var flood_call:=0.0
var undertow:=0.0
var bell_cd:=0.0

func _init(w):
 tides=w.tides
 for key in ['seen','clear','fires','bosses','wheels','divers','secrets','found']:
  if not tides.has(key):tides[key]=[]
 if not tides.has('camp') or int(tides.camp) not in FIRES:tides.camp=0
 # A parry or burn can finish a lord after this module's tick. The judgment
 # screen may then save before _battle can persist the open causeways.
 if 'seals' in w:
  for k in BOSSES.size():
   if w.seals[k]<0 and w.sentence!=k:continue
   var lord:int=BOSSES[k]
   if lord not in tides.bosses:tides.bosses.append(lord)
   if lord not in tides.clear:tides.clear.append(lord)
 for i in 30:
  reefs.append([])
  points.append(Vector3(i%6*110,0,-int(i/6)*110))
  neighbors.append([])
  if i%6<5:links.append(Vector2i(i,i+1))
  if i<24 and i%6 in [0,2,4]:links.append(Vector2i(i,i+6))
 current=int(tides.camp)
 w.at=_fire(current)+Vector3.BACK*2
 w.ally=w.at+Vector3.RIGHT
 w.arena=false
 _refresh()

func _need(i:int,j:int)->int:
 var row:=int(i/6)
 if j-i==6:
  if BOSSES[row] not in tides.bosses:return BOSSES[row]
  if i%6==2 and SALVAGE.keys()[row] not in tides.secrets:return -SALVAGE.keys()[row]
 elif j in BOSSES:
  for k in LOCKS[row]:
   if k not in tides.wheels and k not in tides.divers:return k
 return 0

func _refresh():
 blocked.clear()
 for n in neighbors:n.clear()
 for edge in links:
  var need:=_need(edge.x,edge.y)
  if need:blocked[edge.x*100+edge.y]=need
  else:
   neighbors[edge.x].append(edge.y)
   neighbors[edge.y].append(edge.x)

func _cell(p:Vector3)->int:
 return clampi(roundi(p.x/110),0,5)+6*clampi(roundi(-p.z/110),0,4)

# Project onto the nearest room or half causeway. A closed sluice cuts both
# halves short, so even a roll cannot slip from one side of the gate to the other.
func _shore(pos:Vector3)->Vector3:
 var i:=fight if fight in BOSSES else _cell(pos)
 var d:=pos-points[i]
 var q:=Vector3(clampf(d.x,-33,33),0,clampf(d.z,-33,33))
 if d==q or fight in BOSSES:return points[i]+q
 var x_axis:=absf(d.x)>absf(d.z)
 var j:=i+(signi(roundi(d.x)) if x_axis else -6*signi(roundi(d.z)))
 var code:=mini(i,j)*100+maxi(i,j)
 if j not in neighbors[i] and not blocked.has(code):return points[i]+q
 var extent:=52.0 if blocked.has(code) else 55.0
 var path:=Vector3(clampf(d.x,-extent,extent),0,clampf(d.z,-5,5)) if x_axis else Vector3(clampf(d.x,-5,5),0,clampf(d.z,-extent,extent))
 return points[i]+(path if d.distance_squared_to(path)<d.distance_squared_to(q) else q)

# Convert local footprints once. Actors need shoulder room; sight does not.
func install_cover(data:Array):
 routes.clear()
 for i in points.size():
  reefs[i].clear()
  if i>=data.size() or not data[i] is Array:continue
  for c in data[i]:
   if c is Vector3 and c.is_finite() and c.y>0:
    reefs[i].append([points[i]+Vector3(c.x,0,c.z),c.y])

func _open(i:int,a:Vector3,b:Vector3,pad:float)->bool:
 var v:=b-a
 var length2:=maxf(v.length_squared(),0.000001)
 for rock in reefs[i]:
  var delta:Vector3=rock[0]-a
  var radius:float=rock[1]+pad
  if (delta-v*clampf(delta.dot(v)/length2,0,1)).length_squared()<radius*radius:return false
 return true

func bound(pos:Vector3)->Vector3:
 var p:=_shore(pos)
 var i:=_cell(p)
 for pass_id in 6:
  var moved:=false
  for rock in reefs[i]:
   var d:Vector3=p-rock[0]
   var r:float=rock[1]+0.46
   if d.length_squared()>=r*r:continue
   var dir:=Vector3.RIGHT if d.is_zero_approx() else d.normalized()
   p=_shore(rock[0]+dir*(r+0.002))
   moved=true
  if not moved:break
 return p

func _inside(i:int,p:Vector3)->bool:
 var d:=p-points[i]
 return maxf(absf(d.x),absf(d.z))<=33.0

func line(a:Vector3,b:Vector3)->bool:
 return _ray(a,b,0.0)

func _ray(a:Vector3,b:Vector3,pad:float)->bool:
 var i:=_cell(a)
 if not _open(i,a,b,pad):return false
 if _inside(i,a) and _inside(i,b):return true
 # A straight line can only traverse aligned bridges. Check both mouths
 # analytically: sampling alone lets shallow rays cut through a corner.
 var j:=_cell(b)
 var along_x:=absf(b.x-a.x)>=absf(b.z-a.z)
 if i==j:along_x=maxf(absf(a.x-points[i].x),absf(b.x-points[i].x))>33
 if (int(i/6)!=int(j/6) if along_x else i%6!=j%6):return false
 if a.distance_squared_to(bound(a))>0.001 or b.distance_squared_to(bound(b))>0.001:return false
 var u:=a.x if along_x else -a.z
 var v:=b.x if along_x else -b.z
 if absf(u-v)<0.001:return true
 for k in range(mini(i,j),maxi(i,j)+1,1 if along_x else 6):
  if k!=i and not _open(k,a,b,pad):return false
  var c:=points[k].x if along_x else -points[k].z
  for t in [c-33,c+33,c+55]:
   var f:float=(t-u)/(v-u)
   if f<=0 or f>=1:continue
   var p:=a.lerp(b,f)
   if absf(p.z-points[k].z if along_x else p.x-points[k].x)>5.001:return false
   if t==c+55 and bound(p).distance_to(p)>0.01:return false
 return true

func _next(i:int,j:int)->int:
 if i==j:return i
 var queue:=[i]
 var first:={i:i}
 for n in queue:
  for k in neighbors[n]:
   if first.has(k):continue
   first[k]=k if n==i else first[n]
   if k==j:return first[k]
   queue.append(k)
 return i

# Cache a visibility graph per court. Adjacent ring chords clear the hull;
# reconnect just the two moving endpoints on subsequent blocked paths.
func _detour(i:int,a:Vector3,b:Vector3)->Vector3:
 if not routes.has(i):
  var graph:=AStar3D.new()
  for rock in reefs[i]:
   for j in 12:
    var p:Vector3=rock[0]+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/12)*(rock[1]+0.65)/cos(PI/12)
    if not _inside(i,p) or not _open(i,p,p,0.46):continue
    var id:=graph.get_point_count()+2
    graph.add_point(id,p)
    for other in range(2,id):
     if _open(i,p,graph.get_point_position(other),0.46):graph.connect_points(id,other)
  routes[i]=graph
 var g:AStar3D=routes[i]
 g.add_point(0,a)
 g.add_point(1,b)
 for id in range(2,g.get_point_count()):
  var p:=g.get_point_position(id)
  if _open(i,a,p,0.459):g.connect_points(0,id)
  if _open(i,b,p,0.459):g.connect_points(1,id)
 var path:=g.get_point_path(0,1)
 g.remove_point(0)
 g.remove_point(1)
 return path[1] if path.size()>1 else b

func _way(a:Vector3,b:Vector3)->Vector3:
 b=bound(b)
 if _ray(a,b,0.459):return b
 var i:=_cell(a)
 var n:=_next(i,_cell(b))
 if n!=i and _ray(a,points[n],0.459):return points[n]
 if not _inside(i,a):return points[i]
 if _inside(i,b):return _detour(i,a,b)
 var mouth:=points[i].move_toward(points[n],33)
 return mouth if _ray(a,mouth,0.459) else _detour(i,a,mouth)

func steer(a:Vector3,b:Vector3)->Vector3:
 return a.direction_to(_way(a,b))

func _fire(i:int)->Vector3:return points[i]+Vector3(-6,0,6)
func _bell(i:int)->Vector3:return points[i]+Vector3(0,0,8 if i%2 else -8)
func _exit()->Vector3:return points[29]+Vector3.FORWARD*22

func markers()->Array:
 var result=[]
 for i in FIRES:result.append([i,0,_fire(i)])
 for i in 30:
  if i not in FIRES:result.append([100+i,1,_bell(i)])
 for i in CREW:
  if i not in tides.divers:result.append([200+i,2,points[i]+CREW[i]])
 for i in WHEELS:
  if i not in tides.wheels:result.append([300+i,3,points[i]+WHEELS[i]])
 for code in blocked:result.append([1000+code,4,points[int(code/100)].lerp(points[code%100],0.5)])
 if tides.bosses.size()==5:result.append([500,5,_exit()])
 for i in tides.found:
  if i not in tides.secrets:result.append([600+i,6,points[i]+SALVAGE[i]])
 return result

func _nearby(w)->Array:
 if w.dead or ended:return []
 for m in markers():
  if fight>=0 and m[1]!=1:continue
  if w.at.distance_to(m[2])<(6.5 if m[1]==4 else 3.6):return m
 return []

# Paired mechanisms need pressure on the upstream wheel before the downstream
# one can move. The counterweight and intake only catch on a flood tide.
func _problem(i:int)->String:
 var prev:int={9:6,15:13,20:18,26:24,27:26}.get(i,-1)
 if prev>=0 and prev not in tides.wheels:return "First: "+ACTIONS[prev]+" • "+NAMES[prev]
 if i==15 and 14 not in tides.divers:return "Free the arsenal diver first"
 if i in [20,24] and water<1.45:return "Wait for high water at the wheel"
 if i in [9,26] and water>0.65:return "Wait for the ebb at the wheel"
 return ""

func hint(w)->String:
 var m:=_nearby(w)
 if m.is_empty():return ""
 var i:int=m[0]%100
 match m[1]:
  0:return "Rest and bind this fire"
  1:
   if fight>=0 and bell_cd<=0 and (water>=1.55 or flood_call>0 or undertow>0):return "Ring for air • turn the flood"
   return "Draw air • shelter for 10 seconds"
  2:return "Cut the diver's line"
  3:
   var reason:=_problem(i)
   return reason if reason!="" else ACTIONS[i]
  4:
   var need:int=blocked[m[0]-1000]
   return ("Hidden release • " if need<0 else "Sealed • ")+NAMES[absi(need)]
  5:return "Ascend to the mainland"
  6:return "Recover the lead pilgrim"
 return ""

func _say(text:String):
 message=text
 notice=4.0

func use(w)->bool:
 var m:=_nearby(w)
 if m.is_empty():return false
 var i:int=m[0]%100
 match m[1]:
  0:
   tides.camp=i
   if i not in tides.fires:tides.fires.append(i)
   w.hp=w.maxhp()
   w.flasks=w.potions()
   w.stamina=w.maxsp()
   breath=100
   _say("Fire bound • "+NAMES[i])
  1:
   breath=100
   air_time=10
   if fight>=0 and bell_cd<=0 and (water>=1.55 or flood_call>0 or undertow>0):
    bell_cd=18
    flood_call=0
    undertow=0
    surge=0
    ebb=maxf(ebb,6)
    for e in w.foes:
     if e.hp>0 and e.tide_kind in [3,5]:w.switch(e,'hurt',1.4)
    _say("Backwash • the singers fall silent")
  2:
   tides.divers.append(i)
   w.flasks=mini(w.potions(),w.flasks+1)
   _say("A diver lives • longer air lines in every court")
  3:
   var why:=_problem(i)
   if why!="":
    _say(why)
    return false
   tides.wheels.append(i)
   surge=12 if i in [6,18,24] else 0
   ebb=0 if surge>0 else 19
   _say("The sluices fill. Seek a bell." if surge>0 else "The sea withdraws for nineteen seconds.")
  4:return false
  5:
   ended=true
   tides.escaped=true
   w.event('tide_end',w.at)
   return true
  6:
   tides.secrets.append(i)
   w.coins+=110
   w.stock[3]+=2
   _say("A pilot's passage opens after the lord falls." if i!=26 else "The pearl's shell grows thinner.")
 _refresh()
 w.event('heal',w.at)
 return true

func _sea(w,dt:float):
 clock+=dt
 bell_cd-=dt
 undertow-=dt
 surge-=dt
 ebb-=dt
 air_time-=dt
 var level:=clampf(0.8-1.55*cos(clock*TAU/38.0),-0.4,2.0)
 if surge>0:level=2.0
 elif ebb>0:level=-0.4
 elif undertow>0:level=2.0
 elif current in [7,12,19,25] and _inside(current,w.at):level=maxf(level,1.85)
 water=move_toward(water,level,dt*0.95)
 var shelter:=_fire(current) if current in FIRES else _bell(current)
 var safe:bool=air_time>0 or w.at.distance_to(shelter)<4.5+0.6*tides.divers.size()
 var drain:float=8.6-0.55*tides.divers.size()-0.3*tides.secrets.size()
 breath=clampf(breath+dt*(-drain if water>=1.55 and not safe else 24.0),0,100)
 if breath>0:
  drowning=0
  return
 drowning-=dt
 if drowning<=0:
  drowning=1.0
  w.hp-=6
  w.event('hurt',w.at+Vector3.UP)
  if w.hp<=0:w.die()

func _disperse(w):
 w.foes.clear()
 w.magic_queue.clear()
 w.shots.clear()
 w.marks.clear()
 w.focus=null
 flood_call=0
 undertow=0

func _deploy(w):
 if wave==0:_disperse(w)
 var center:=points[fight]
 var bearing:Vector3=center.direction_to(w.at)
 if bearing.is_zero_approx():bearing=Vector3.BACK
 if fight in BOSSES:
  var index:=BOSSES.find(fight)
  w.spawn(3+index,bound(center-bearing*5))
  var king=w.foes.back()
  king.tide_kind=6+index
  king.cap=roundf([740,860,990,1110,1310][index]*(1+0.33*w.cycle))
  if index==4:king.cap-=35*tides.secrets.size()
  king.hp=king.cap
  w.arena=true
  w.event('tide_king',w.at)
  return
 var ranks:String=WATCH[fight].split('/')[wave]
 for n in ranks.length():
  var k:=int(ranks[n])
  var flank:=bearing.rotated(Vector3.UP,(n-0.5*(ranks.length()-1))*1.25)
  var pos:Vector3=center+flank*13
  if wave>0:
   # Alternate the arriving flank without spawning on top of the player.
   var angle:=0.85 if (fight+wave)%2 else -0.85
   pos=w.at-flank.rotated(Vector3.UP,angle)*11
  elif k==3:pos=w.at-bearing*19
  if pos.distance_to(w.at)<6:pos=w.at-bearing*10
  w.spawn(CLASS_FOR[k],bound(pos))
  var e=w.foes.back()
  e.tide_kind=k
  e.rank=wave
  e.status=''
  e.special=2.8+n*1.2
  e.last_pose='idle'
  e.hate=true
  e.timer=n*0.48+(0.8 if wave>0 else 0.0)
  if k==4:
   e.cap*=1.55
   e.hp=e.cap
  if k==5:e.turn=1
 wave+=1
 relief=9.5+1.5*(fight%3) if wave==1 else 8.0

# The six companies share three base weapons, but not their openings.
# All timers and reactions belong to the individual, including survivors
# from a previous rank. A single communal flood can be in progress.
func _watch(w,dt:float):
 var chanting:=false
 for e in w.foes:
  if e.hp<=0:continue
  e.special-=dt
  var entered:bool=e.pose!=e.last_pose
  e.last_pose=e.pose
  var dist:float=e.at.distance_to(w.at)
  match e.tide_kind:
   0: # A shield bearer loses nerve when its own partner falls.
    if e.status=='':
     for other in w.foes:
      if other.rank==e.rank and other.hp<=0:
       e.status='Shaken'
       w.switch(e,'hurt',1.1)
       _say('Shield shaken • strike now')
       break
   1: # The runner commits to the charge, even if the target rolls.
    if entered and e.pose=='strike' and (w.pose=='roll' or dist>e.reach):
     e.status='Overextended'
     w.switch(e,'hurt',1.2)
     w.stamina=minf(w.maxsp(),w.stamina+14)
     _say('Rush evaded • stamina returned')
   2:
    if e.pose=='wind' and not line(e.at,w.at):
     e.status='Blinded'
     w.switch(e,'hurt',1.45)
     _say('Shot broken • close in')
   3: # A wake is fixed to the old position, never to the dodge.
    if e.special<=0 and dist<16 and e.pose!='hurt' and line(e.at,w.at):
     e.special=8
     e.status='Wake'
     _mark(w,e,w.at,1.85,1.65)
     _say('Black wake • move off the ring')
    if e.pose=='hurt':
     for m in w.marks.duplicate():
      if is_same(m.owner,e):w.marks.erase(m)
   4: # Floodwater weighs down plate; light blows can now stagger it.
    if water>=1.55:
     e.status='Waterlogged'
     e.poise=maxf(e.poise,1)
     e.ice=maxf(e.get('ice',0),0.12)
    elif e.status=='Waterlogged':
     e.status=''
     e.poise=0
   5:
    if e.status=='Calling' and (e.pose=='hurt' or not line(e.at,w.at) or flood_call<=0):
     e.status=''
     e.special=7
    if e.special<=0 and e.pose!='hurt' and dist<22 and line(e.at,w.at) and flood_call<=0 and undertow<=0 and ebb<=0:
     e.status='Calling'
     flood_call=2.2
     w.switch(e,'idle',2.3)
    if e.status=='Calling':chanting=true
  if e.status in ['Overextended','Blinded'] and e.pose!='hurt':e.status=''
  if e.status=='Wake' and e.special<6.35:e.status=''
 if flood_call>0:
  if not chanting:
   flood_call=0
   _say('Flood stopped • the line holds')
  else:
   flood_call-=dt
   if flood_call<=0:undertow=7

func _mark(w,king,p:Vector3,r:float,wait:float):
 if not _inside(fight,p):return
 w.marks.append({'owner':king,'at':p,'radius':r,'life':wait})
 warning=maxf(warning,wait)

func _royal(w,king,dt:float):
 pulse-=dt
 if wake.is_empty() or wake.back().distance_to(w.at)>2.5:
  wake.append(w.at)
  if wake.size()>5:wake.pop_front()
 if pulse>0:return
 var p:Vector3=w.at
 var axis:Vector3=king.at.direction_to(p)
 if axis.is_zero_approx():axis=Vector3.RIGHT
 var side:=axis.cross(Vector3.UP)
 var index:=BOSSES.find(fight)
 volley+=1
 pulse=[6.8,7.2,8.0,7.6,8.4][index]-(1.6 if king.phase else 0.0)
 match index:
  0: # A hooked chain sweeps from one flank to the other.
   for j in range(-3,4):
    _mark(w,king,p+side*j*2.7+axis*absf(j)*0.9,1.8,1.5+j*0.17)
   if king.phase:surge=5
  1: # Charges remember the path taken rather than tracking a dodge.
   for j in wake.size():_mark(w,king,wake[j],2.1,1.1+0.28*j)
   if king.phase:_mark(w,king,p+w.face*4,2.7,1.95)
   wake.clear()
  2: # The admiral's powder kegs leave a safe eye at the casting position.
   for j in 10:
    var spoke:=axis.rotated(Vector3.UP,j*TAU/10)
    _mark(w,king,king.at+spoke*5.8,2.2,1.65)
    if king.phase:_mark(w,king,king.at+spoke*9,2.9,1.15)
   surge=6
  3: # The second row of pipes fires through the first one's gaps.
   for j in range(-2,3):
    _mark(w,king,p+side*j*4.8,1.8,1.2)
    _mark(w,king,p+side*(j+0.5)*4.8+axis*2,2.0,2.15)
    if king.phase:_mark(w,king,p+axis*j*3.2,1.75,3.05)
  4:
   surge=10 if king.phase else 6
   var refuge:=_bell(fight)
   for j in 7:
    var spot:=p+side.rotated(Vector3.UP,j*TAU/7)*j*1.35
    if spot.distance_to(refuge)>4:_mark(w,king,spot,2.4,1.25+j*0.21)
   if king.phase and tides.divers.size()>=3:
    air_time=4
    _say("The divers feed your line!")

func _battle(w,dt):
 var enemy=w.closest(100)
 if fight not in BOSSES:
  if not _inside(fight,w.at):
   _disperse(w)
   fight=-1
   return
  _watch(w,dt)
  relief-=dt
  if wave<WATCH[fight].split('/').size():
   if enemy==null or relief<=0:_deploy(w)
   return
  if enemy!=null:return
  flood_call=0
  undertow=0
  w.marks.clear()
  w.shots.clear()
 elif enemy!=null:
  _royal(w,enemy,dt)
  return
 if fight in BOSSES:
  tides.bosses.append(fight)
  w.arena=false
  surge=0
  ebb=16
  breath=100
  w.flasks=w.potions()
  _say(LORDS[BOSSES.find(fight)]+" sinks. The chains fall.")
 tides.clear.append(fight)
 fight=-1
 _refresh()

func tick(w,dt):
 if w.dead or ended:return
 notice-=dt
 warning-=dt
 var i:=_cell(w.at)
 if _inside(i,w.at):current=i
 _sea(w,dt)
 if w.dead:return
 if fight>=0:
  _battle(w,dt)
  return
 if not _inside(i,w.at):return
 if i not in tides.seen:
  tides.seen.append(i)
  w.event('tide_read',w.at)
 if SALVAGE.has(i) and i not in tides.found and w.at.distance_to(points[i]+SALVAGE[i])<7:
  tides.found.append(i)
  _say("A lead pilgrim glints in the silt.")
 if i in tides.clear or points[i].distance_to(w.at)>28:return
 if WATCH[i]=="" and i not in BOSSES:
  tides.clear.append(i)
  return
 fight=i
 wave=0
 volley=0
 pulse=3.6
 warning=0
 wake.clear()
 notice=0
 _deploy(w)

func _goal()->int:
 for row in 5:
  var lord:int=BOSSES[row]
  if lord in tides.bosses:continue
  for i in range(lord-5,lord):
   if i not in tides.clear:return i
   if i in CREW and i not in tides.divers:return i
   if i in WHEELS and i not in tides.wheels:return i
   if i in FIRES and i not in tides.fires:return i
  return lord
 return 29

func guide(w)->Vector3:
 if fight>=0:
  var foe=w.closest(100)
  return _way(w.at,foe.at if foe!=null else points[fight])
 var i:=_goal()
 var dest:=points[i]
 if i in tides.clear:
  if i in FIRES:dest=_fire(i)
  elif i in CREW:dest+=CREW[i]
  elif i in WHEELS:dest+=WHEELS[i]
  elif i==29:dest=_exit()
 return _way(w.at,dest)

func objective(w)->String:
 if breath<30:return "Air %d • reach the bell or surface!"%int(breath)
 if fight in BOSSES:
  var k:=BOSSES.find(fight)
  return WARN[k] if warning>0 else "Defeat "+LORDS[k]
 if fight>=0:
  if flood_call>0:return "Flood in %.1fs • stagger the singer or break sight"%flood_call
  if notice>0:return message
  var total:int=WATCH[fight].split('/').size()
  if wave<total and relief<4:return "Reinforcements in %.1fs • watch your flank"%relief
  if undertow>0:return "Flood • ring the air bell to turn the tide"
  var foe=w.closest(100)
  if foe!=null:
   if foe.status=='Waterlogged':return 'Heavy plate sinks • light hits stagger'
   if foe.tide_kind==2:return 'Break sight during the shot • then rush in'
   if foe.tide_kind==1:return 'Roll through the rush • recover stamina'
  return "%s • Repel the drowned %d/%d"%[NAMES[fight],wave,total]
 if notice>0:return message
 var i:=_goal()
 var task:String="Cross the causeway"
 if i in WHEELS:task=ACTIONS[i] if _problem(i)=="" else _problem(i)
 elif i in CREW:task="Free the diver"
 elif i in FIRES:task="Bind the fire"
 elif i in BOSSES:task="Face "+LORDS[BOSSES.find(i)]
 if tides.bosses.size()==5:task="Ascend to the mainland"
 var v:Vector3=guide(w)-w.at
 var heading:String=("E" if v.x>0 else "W") if absf(v.x)>absf(v.z) else ("N" if v.z<0 else "S")
 var clue:=""
 if current in SALVAGE and current not in tides.secrets:
  var s:Vector3=SALVAGE[current]
  clue=" • Search the "+("N" if s.z<0 else "S")+("E" if s.x>0 else "W")+" corner"
 return "%s • %s • %s %dm%s"%[NAMES[i],task,heading,roundi(v.length()),clue]
