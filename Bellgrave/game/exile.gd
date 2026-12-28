extends RefCounted

# The night the watch turned. All durable state belongs to the traveller.
const NAMES = preload("res://exilebook.gd").NAMES
const LORDS = preload("res://exilebook.gd").BOSSES
const BOSSES = [5,11,17,23]
# War's four weapon kits (k=3..6) retain their own windups and counters.
const STYLES = ["Sluice breaker","Mint gunner","Censer priest","Mirror duelist"]
const WARNINGS = ["Flood surge • cross the wave","Molten coin • leave the hammer line","Ash choir • hold the hollow centre","Mirror blades • slip between the arms"]
var warning_time:=0.0
const FIRES = [0,4,6,10,14,18,16,22]
# kind, x, z, task, result. The watch sealed the gates before the attack.
const TASKS = {
 2:[2,16,8,"Find the cart traces","Someone has rubbed the leather soft with tallow. The strap fits."],
 3:[1,8,-18,"Help Kit's mother up","The baker takes the cart handles. You have a hand free for the sword."],
 4:[3,11,-15,"Turn the prison sluice","The water drops a finger's width. Someone on the other side is holding the gate."],
 6:[2,-14,10,"Take the flour book","The miller keeps the first page for debts. The rest is yours."],
 7:[1,11,-15,"Wash the weaver's eyes","Doss puts her mark on the back. A cross with a little tail."],
 8:[2,-17,-8,"Check the cut names","The stone says Doss died at dawn. You scratch a line through it."],
 9:[3,12,12,"Work the smith's hoist","The chain goes taut. A man under the arch starts to sing again."],
 12:[1,-12,15,"Carry the breathing woman","You turn the cloth back just far enough for her to drink."],
 14:[2,12,13,"Check Lark's register","The last stitch runs off the page. She took her needle with her."],
 15:[3,-9,-16,"Release the cell bolts","The doors swing inwards. Hands reach out for the book."],
 18:[1,16,-11,"Ease off the groom's ring","The bride pockets the ring. You leave her the rest of the soap."],
 21:[3,18,5,"Pull the printing press","Kit hangs the first sheet up to dry. Not a single name on it."],
 22:[1,-14,-14,"Help the wounded groom hitch up","The stable boy knots the reins one-handed. The cart moves again."]}
const HUNTS = {1:"Run down the bread thieves",9:"Drive out the chain guard",13:"Hunt the press gang",19:"Silence the gallery bowmen",20:"Break the garden cordon"}
# Hunt and rescue orders are recommendations; every connected branch is playable out of order.
const ROUTE = [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23]
# A slash separates relief patrols. 0 sword, 1 runner, 2 crossbow.
const ROSTER = ["","11/0","20/10","010","01/2","01","10","21/10","02/11","22/010","01/20","12/00",
 "12/20","101/02","01/1","20/110","00/21","20/10","11/02","01/12/0","200/11/20","210/01","10/21/00","01/02/11"]
const CACHE = {1:Vector3(-18,0,-18),8:Vector3(19,0,16),13:Vector3(-20,0,14),20:Vector3(17,0,-20)}
const CLUE = {1:"Loose flagstones northwest",8:"Hollow coins southeast",13:"A dry sack southwest",20:"Boot tracks northeast"}
# The edge code is 100 * smaller end + larger end. Empty requirements are ordinary streets.
# Positive numbers require the local task/clear; negative numbers require a hidden cache.
const LOCKS = {
 203:[2],405:[1,3,4],6:[5],107:[5,7],208:[5,-1],309:[5,9],410:[5],511:[11],
 809:[6,7],1011:[6,7,8,9,10],612:[11],814:[11,-8],1016:[11],1117:[17],
 1415:[12,14],1617:[12,13,14,15,16],1218:[17],1319:[17],1420:[17,-13],1521:[17,21],1622:[17],
 1920:[18],2122:[21],2223:[5,11,17,18,19,20,21,22],1723:[5,11,17,18,19,20,21,22,-20]}
var points:Array[Vector3] = []
var links:Array[Vector2i] = []
var current:int = 0
var road:Dictionary
var neighbors:Array = []
var blocked:Dictionary = {}
var fight := -1
var wave := 0
var danger_clock := 0.0
var volley := 0
var message := ""
var message_time := 0.0
var ended := false
var cover:Array = []
var grids:Dictionary = {}

# Keep the radius in y, but translate each footprint to world space just once.
func install_cover(data:Array):
 cover.clear()
 grids.clear()
 for i in points.size():
  var row:Array[Vector3]=[]
  if i<data.size():
   for o:Vector3 in data[i]:
    if o.is_finite() and o.y>0:row.append(points[i]+o)
  cover.append(row)

func _outside(i:int,p:Vector3)->Vector3:
 if cover.is_empty():return p
 for attempt in 5:
  var moved:=false
  for o:Vector3 in cover[i]:
   var center_at:=Vector3(o.x,0,o.z)
   var delta:=p-center_at
   if delta.length_squared()>=o.y*o.y:continue
   var normal:=delta.normalized() if delta.length_squared()>0.000001 else center_at.direction_to(points[i])
   if normal==Vector3.ZERO:normal=Vector3.RIGHT
   p=center_at+normal*(o.y+0.002)
   moved=true
  if not moved:return p
  p=points[i]+(p-points[i]).limit_length(30)
 return p

func _visible(i:int,a:Vector3,b:Vector3)->bool:
 if cover.is_empty():return true
 for o:Vector3 in cover[i]:
  var c:=Vector3(o.x,0,o.z)
  var near_point:=Geometry3D.get_closest_point_to_segment(c,a,b) if a!=b else a
  if near_point.distance_squared_to(c)<o.y*o.y-0.0001:return false
 return true

func center(i:int)->Vector3:
 return Vector3((i%6)*90,0,-int(i/6)*90)

func _init(w):
 road=w.road
 for key in ["seen","clear","tasks","secrets","bosses","fires"]:
  if not road.has(key):road[key]=[]
 if not road.has("camp"):road.camp=0
 for i in 24:
  points.append(center(i))
  neighbors.append([])
  if i%6<5:links.append(Vector2i(i,i+1))
  if i<18 and i not in [7,9]:links.append(Vector2i(i,i+6))
 current=int(road.camp) if int(road.camp) in FIRES else 0
 w.at=_fire(current)+Vector3.BACK*2
 w.ally=w.at+Vector3.RIGHT
 w.arena=false
 _refresh()

func _done(i:int)->bool:
 if i<0:return -i in road.secrets
 if i in BOSSES:return i in road.bosses
 if TASKS.has(i):return i in road.tasks
 return i in road.clear

func _refresh():
 blocked.clear()
 for row in neighbors:row.clear()
 for pair in links:
  var code:int=pair.x*100+pair.y
  for need in LOCKS.get(code,[]):
   if not _done(need):
    blocked[code]=need
    break
  if not blocked.has(code):
   neighbors[pair.x].append(pair.y)
   neighbors[pair.y].append(pair.x)

func _near(p:Vector3)->int:
 return clampi(roundi(p.x/90),0,5)+6*clampi(roundi(-p.z/90),0,3)

# Nearest plaza and its half-streets form one Voronoi cell. Leave a solid
# eight-metre gap at closed portcullises, wider than a rush or roll step.
func bound(pos:Vector3)->Vector3:
 pos.y=0
 if fight>=0:return _outside(fight,points[fight]+(pos-points[fight]).limit_length(30))
 var i:=_near(pos)
 var d:=pos-points[i]
 if d.length_squared()<=900:return _outside(i,pos)
 var best:=d.limit_length(30)
 var error:=best.distance_squared_to(d)
 for j in [i-1,i+1,i-6,i+6]:
  if j<0 or j>=24 or abs(i-j)==1 and int(i/6)!=int(j/6):continue
  var code:=mini(i,j)*100+maxi(i,j)
  if j not in neighbors[i] and not blocked.has(code):continue
  var axis:Vector3=(points[j]-points[i])/90.0
  var side:=axis.cross(Vector3.UP)
  var q:=axis*clampf(d.dot(axis),0,41 if blocked.has(code) else 45)+side*clampf(d.dot(side),-5,5)
  if q.distance_squared_to(d)<error:
   best=q
   error=q.distance_squared_to(d)
 return _outside(i,points[i]+best)

func line(a,b)->bool:
 var start:=Vector3(a.x,0,a.z)
 var finish:=Vector3(b.x,0,b.z)
 var district:=_near(start)
 var c:=points[district]
 if not _visible(district,start,finish):return false
 if c.distance_squared_to(start)<=900.01 and c.distance_squared_to(finish)<=900.01 and (fight<0 or c==points[fight]):return true
 var end_cell:=_near(finish)
 if end_cell!=district and not _visible(end_cell,start,finish):return false
 var n:=maxi(1,ceili(start.distance_to(finish)))
 for i in n+1:
  var p:=start.lerp(finish,float(i)/n)
  if bound(p).distance_squared_to(p)>0.00001:return false
 return true

# Build only the plazas that need detours. The grid never crosses a street
# boundary: unlocked streets are chosen separately by the district graph.
func _grid(i:int)->AStarGrid2D:
 if grids.has(i):return grids[i]
 var grid:=AStarGrid2D.new()
 grid.region=Rect2i(-30,-30,61,61)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for x in range(-30,31):
  for z in range(-30,31):
   var cell:=Vector2i(x,z)
   var p:=points[i]+Vector3(x,0,z)
   if cell.length_squared()>900:
    grid.set_point_solid(cell)
    continue
   # Keep grid chords off the circular boundary even with rounded endpoints.
   for o:Vector3 in cover[i]:
    if p.distance_to(Vector3(o.x,0,o.z))<o.y+0.4:
     grid.set_point_solid(cell)
     break
 grids[i]=grid
 return grid

func _anchor(grid:AStarGrid2D,i:int,p:Vector3)->Vector2i:
 var d:=p-points[i]
 var cell:=Vector2i(roundi(d.x),roundi(d.z))
 if not grid.is_point_solid(cell):return cell
 var best:=INF
 var result:=cell
 for x in range(cell.x-2,cell.x+3):
  for z in range(cell.y-2,cell.y+3):
   var test:=Vector2i(x,z)
   if not grid.is_in_boundsv(test) or grid.is_point_solid(test):continue
   var error:=d.distance_squared_to(Vector3(x,0,z))
   if error<best:
    result=test
    best=error
 return result

func _waypoint(a:Vector3,b:Vector3)->Vector3:
 var i:=_near(a)
 var j:=_near(b)
 var c:=points[i]
 if i!=j:
  var next:=_step(i,j)
  if next==i:return c
  var axis:=c.direction_to(points[next])
  # Aim beyond the midpoint so rounding to the next district is decisive.
  var crossing:=c+axis*47
  if line(a,crossing):return crossing
  b=c+axis*27
 b=_outside(i,b)
 if line(a,b):return b
 if a.distance_squared_to(c)>900:
  return c+(a-c).limit_length(26)
 if b.distance_squared_to(c)>900:
  b=c+(b-c).limit_length(27)
  if line(a,b):return b
 if cover.is_empty() or cover[i].is_empty():return c
 var grid:=_grid(i)
 var path:=grid.get_id_path(_anchor(grid,i,a),_anchor(grid,i,b))
 for n in range(path.size()-1,-1,-1):
  var q:=c+Vector3(path[n].x,0,path[n].y)
  if _visible(i,a,q) and q.distance_squared_to(a)>0.01:return q
 return b

func steer(a:Vector3,b:Vector3)->Vector3:
 a.y=0
 b.y=0
 return a.direction_to(_waypoint(a,b))

func _fire(i:int)->Vector3:
 return _outside(i,points[i]+Vector3(-5,0,5))

func _task(i:int)->Vector3:
 return _outside(i,points[i]+Vector3(TASKS[i][1],0,TASKS[i][2]))

func markers()->Array:
 var result=[]
 for i in FIRES:result.append([i,0,_fire(i)])
 for i in TASKS:
  if not _done(i):result.append([100+i,TASKS[i][0],_task(i)])
 for i in CACHE:
  if i not in road.secrets and i in road.get('found',[]):result.append([200+i,2,points[i]+CACHE[i]])
 for code in blocked:result.append([1000+code,4,points[int(code/100)].lerp(points[code%100],0.5)])
 if _escaped():result.append([500,5,points[23]+Vector3.FORWARD*19])
 return result

func _escaped()->bool:
 for i in BOSSES:
  if i not in road.bosses:return false
 return true

func _nearby(w)->Array:
 for m in markers():
  if w.at.distance_to(m[2])< (6.6 if m[1]==4 else 3.5):return m
 return []

func hint(w)->String:
 if w.dead or ended or fight>=0:return ""
 var m:=_nearby(w)
 if m.is_empty():return ""
 match m[1]:
  0:return "Rest at the fire"
  4:
   var need:int=blocked[m[0]-1000]
   return "Barred • "+("Hidden catch: " if need<0 else "Finish: ")+NAMES[absi(need)]
  5:return "Lead the survivors out"
 if m[0]>=200:return "Lift the false stone"
 return TASKS[m[0]-100][3]

func _say(text:String):
 message=text
 message_time=5.5

func use(w):
 if w.dead or ended or fight>=0:return false
 var m:=_nearby(w)
 if m.is_empty() or m[1]==4:return false
 if m[1]==5:
  if not _escaped():return false
  ended=true
  w.event('exile_end',w.at)
  return true
 if m[1]==0:
  road.camp=m[0]
  if m[0] not in road.fires:road.fires.append(m[0])
  w.hp=w.maxhp()
  w.stamina=w.maxsp()
  w.flasks=w.potions()
  _say("Fire tended • "+NAMES[m[0]])
 else:
  var i:int=m[0]%100
  if i not in road.clear:return false
  if m[0]>=200:
   road.secrets.append(i)
   w.coins+=85
   w.stock[0]+=2
   _say("An iron catch under the stone. A back street opens.")
  else:
   road.tasks.append(i)
   _say(TASKS[i][4])
   if m[1]==1:
    w.hp=minf(w.maxhp(),w.hp+36)
    w.flasks=mini(w.potions(),w.flasks+1)
   if m[1]==2:w.coins+=35
  _refresh()
 w.event('heal',w.at)
 return true

func _deploy(w):
 var groups=ROSTER[fight].split('/')
 w.foes.clear()
 w.focus=null
 w.magic_queue.clear()
 w.shots.clear()
 w.marks.clear()
 var origin:=points[fight]
 var bearing:Vector3=(w.at-origin).normalized()
 if bearing.length()<0.1:bearing=Vector3.BACK
 if wave<groups.size():
  var ranks:String=groups[wave]
  for n in ranks.length():
   var k:=int(ranks[n])
   var angle:float=(n-0.5*(ranks.length()-1))*0.95+sin(fight*1.7+wave)*0.45
   var pos:=origin+bearing.rotated(Vector3.UP,angle)*(9+n*3 if wave==0 else -13-n*3)
   if pos.distance_to(w.at)<6:pos=origin-(pos-origin)
   w.spawn(k,bound(pos))
   var e=w.foes.back()
   e.ex_kind=fight%6
   e.hate=true
   e.timer=n*0.45
   if HUNTS.has(fight) and wave==groups.size()-1 and n==0:
    e.cap*=1.55
    e.hp=e.cap
  wave+=1
  return
 if fight in BOSSES and not w.arena and wave==groups.size():
  var index:=BOSSES.find(fight)
  w.spawn(3+index,bound(origin-bearing*9))
  var boss=w.foes.back()
  boss.ex_kind=index
  boss.ex_style=STYLES[index]
  boss.cap=roundf([540,720,875,1060][index]*(1+w.cycle*0.33))
  boss.hp=boss.cap
  w.arena=true
  wave+=1
  volley=0
  warning_time=0.0
  danger_clock=4.5
  w.event('exile_king',w.at)
  return
 if fight in BOSSES:
  road.bosses.append(fight)
  w.arena=false
  w.flasks=w.potions()
  _say(LORDS[BOSSES.find(fight)]+" falls. The watch gives ground.")
 road.clear.append(fight)
 fight=-1
 _refresh()

func _mark(w,owner,p:Vector3,radius:float,delay:float):
 # Don't pile displaced rings on top of one another at cover or arena edges.
 if bound(p).distance_squared_to(p)>0.01:return
 w.marks.append({'at':p,'owner':owner,'life':delay,'radius':radius})
 warning_time=maxf(warning_time,delay)

func _signature(w,owner,axis:Vector3,side:Vector3):
 var p:Vector3=w.at
 var index:=BOSSES.find(fight)
 var second:bool=owner.phase
 danger_clock=[7.6,8.4,9.0,7.2][index]-(1.4 if second else 0.0)
 match index:
  0: # The sluice opens across the Governor's charge, then draws back.
   for j in range(-2,3):
    _mark(w,owner,p+side*j*3.1,1.85,1.35)
    if second:_mark(w,owner,p+side*j*3.1-axis*3.6,1.85,2.15)
  1: # Mint presses fall in sequence, first at the victim, then outwards.
   var pull:=axis if volley%2 else side
   _mark(w,owner,p,2.6,1.45)
   for j in range(1,4 if second else 3):
    for sign_dir in [-1,1]:_mark(w,owner,p+pull*j*3.8*sign_dir,2.1,1.45+j*0.32)
  2: # The censer leaves a sanctuary even as the outer choir contracts.
   for j in 8:
    var spoke:=axis.rotated(Vector3.UP,TAU*j/8)
    _mark(w,owner,p+spoke*5.6,2.25,1.55)
    if second and j%2==0:_mark(w,owner,p+spoke*3.1,1.65,2.45)
  3: # Two mirrored cuts; the second set turns through the original gaps.
   _mark(w,owner,p,1.7,1.15)
   for j in 4:
    var arm:=axis.rotated(Vector3.UP,PI*0.5*j+PI*0.25*(volley%2))
    _mark(w,owner,p+arm*3.0,1.65,1.35)
    if second:_mark(w,owner,p+arm.rotated(Vector3.UP,PI*0.25)*4.5,1.8,2.2)

# War owns the telegraph, parry, roll and damage windows. Attach the hazard
# to a living attacker so ward reflection and timed counters remain valid.
func _hazards(w,dt):
 danger_clock-=dt
 if danger_clock>0:return
 var owner=w.closest(80)
 if owner==null:return
 var p:Vector3=w.at
 var axis:Vector3=(p-owner.at).normalized()
 if axis.length()<0.1:axis=Vector3.RIGHT
 var crosswise:=axis.cross(Vector3.UP)
 var pattern=[]
 var radius:=2.1
 volley+=1
 if w.arena and fight in BOSSES:
  _signature(w,owner,axis,crosswise)
  return
 var style:int={2:1,7:2,9:0,13:1,15:2,19:0,20:3,21:2,22:1}.get(fight,-1)
 danger_clock=5.8 if owner.phase else 8.0
 match style:
  0: # A sweep from the arrow slits, changing direction on each pass.
   for j in range(-2,3):pattern.append(p+crosswise*j*3*(1 if volley%2 else -1))
  1: # Falling crane load followed by debris along the line of pull.
   radius=2.8
   for j in 3:pattern.append(p+axis*j*3.3)
  2: # Lime pots bursting in a ring; stand fast or clear the perimeter.
   for j in 7:pattern.append(p+axis.rotated(Vector3.UP,TAU*j/7)*4.4)
   if owner.phase:pattern.append(p)
  3: # Scissor volley. Escape diagonally.
   pattern=[p,p+axis*3,p-axis*3,p+crosswise*3,p-crosswise*3]
   if owner.phase:pattern.append(p+w.face*6)
 for j in pattern.size():
  w.marks.append({'at':bound(pattern[j]),'owner':owner,'life':1.1+j*0.12,'radius':radius})

func tick(w,dt):
 if w.dead or ended:return
 message_time-=dt
 warning_time-=dt
 if fight>=0:
  if w.closest(80)==null:_deploy(w)
  if fight>=0:_hazards(w,dt)
  return
 var i:=_near(w.at)
 if points[i].distance_to(w.at)>29.8:return
 current=i
 if i not in road.seen:
  road.seen.append(i)
  w.event('exile_read',w.at)
 if CACHE.has(i) and w.at.distance_to(points[i]+CACHE[i])<7:
  if not road.has('found'):road.found=[]
  if i not in road.found:road.found.append(i)
 if i in road.clear:return
 if ROSTER[i].is_empty():
  road.clear.append(i)
  return
 fight=i
 wave=0
 volley=0
 danger_clock=4.0
 message_time=0
 _deploy(w)

func _goal()->int:
 for i in ROUTE:
  if not _done(i) or i in FIRES and i not in road.fires:return i
 return 23

func _step(start:int,goal:int)->int:
 if start==goal:return start
 var queue=[start]
 var via={start:start}
 while not queue.is_empty():
  var i:int=queue.pop_front()
  for j in neighbors[i]:
   if via.has(j):continue
   via[j]=i
   if j==goal:
    var next:int=j
    while via[next]!=start:next=via[next]
    return next
   queue.append(j)
 return start

func guide(w)->Vector3:
 if fight>=0:
  var e=w.closest(80)
  if e==null:return points[fight]
  if line(w.at,e.at):return e.at
  # Combat autopilots stop at melee range; don't mistake a corner for a foe.
  return w.at+steer(w.at,e.at)*5.0
 var here:=_near(w.at)
 var goal:=_goal()
 var dest:=points[_step(here,goal)]
 if here==goal:
  if goal in road.clear and TASKS.has(goal) and not _done(goal):dest=_task(goal)
  elif goal in FIRES and goal not in road.fires:dest=_fire(goal)
  elif _escaped():dest=points[23]+Vector3.FORWARD*19
 return _waypoint(w.at,dest)

func objective(w)->String:
 if fight>=0:
  if w.arena:
   var index:=BOSSES.find(fight)
   return WARNINGS[index] if warning_time>0 else "Defeat "+LORDS[index]+" • "+STYLES[index]
  return "%s • %s  %d/%d" % [NAMES[fight],HUNTS.get(fight,"Break the watch"),wave,ROSTER[fight].split('/').size()]
 if message_time>0:return message
 var goal:=_goal()
 var task:String=HUNTS.get(goal,"Secure the fire")
 if goal in BOSSES:task="Defeat "+LORDS[BOSSES.find(goal)]
 if TASKS.has(goal):task=TASKS[goal][3]
 if goal in FIRES and _done(goal):task="Tend the fire"
 if _escaped():task="Take the survivors through the north gate"
 var v:Vector3=guide(w)-w.at
 var heading:String=("E" if v.x>0 else "W") if absf(v.x)>absf(v.z) else ("N" if v.z<0 else "S")
 var extra:String=" • "+CLUE[current] if CLUE.has(current) and current not in road.secrets else ""
 return "%s • %s • %s %dm%s" % [NAMES[goal],task,heading,roundi(v.length()),extra]
