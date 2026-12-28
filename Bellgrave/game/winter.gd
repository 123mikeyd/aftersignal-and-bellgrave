extends RefCounted
var points=[]
var links=[]
var lanes=[]
var current=-1
var encounter=-1
var center=Vector3.ZERO
var stage=0
var end_index=0
var first_index=0
var cold=0.0
var warning=0.0
var toll=0.0
var lookup={}
var junctions={}
var travel=[]
var order=0
func _init():
 for i in 32:
  var group=int(i/8)
  var slot=i%8
  var x=group*200-350+(100 if slot>=4 else 0)
  var z=150-mini(slot,7-slot)*100
  var y=group*30+[0,6,12,18,27,25,21,17][slot]
  var p=Vector3(x,y,z)
  points.append(p)
  junctions[i]=[]
  lookup[Vector2i(x,z)]=i
 for i in 31:link(i,i+1)
 for group in 4:
  for k in 3:link(group*8+k,group*8+7-k)
func link(i,j):
 var idx=links.size()
 links.append(Vector2i(i,j))
 junctions[i].append(idx)
 junctions[j].append(idx)
 lanes.append([points[i],points[j],int(i/8)])
func flat(i):return Vector3(points[i].x,0,points[i].z)
func nearest(p):
 var x=clampi(roundi((p.x+350)/100.0),0,7)*100-350
 var z=clampi(roundi((p.z+150)/100.0),0,3)*100-150
 return lookup[Vector2i(x,z)]
func elevation(p):
 var i=nearest(p)
 var d=p-flat(i)
 if d.length_squared()<=676:return points[i].y
 for idx in junctions[i]:
  var e=links[idx]
  var j=e.y if i==e.x else e.x
  var v=(flat(j)-flat(i))/100.0
  var progress=v.dot(d)
  if progress>26:return lerpf(points[i].y,points[j].y,clampf((progress-26)/48,0,1))
 return points[i].y
func unlocked(w,e):
 if e.y!=e.x+1:return e.y in w.wheels
 if e.y%8==0:return w.laws.size()>=int(e.y/8)
 return e.x in w.won_wards
func limit(w,p,enemy):
 if encounter>=0 and (enemy or w.arena):return center+(p-center).limit_length(19.7)
 var i=nearest(p)
 var pos=flat(i)
 var d=p-pos
 var best=pos+d.limit_length(19.4)
 var score=best.distance_squared_to(p)
 for idx in junctions[i]:
  var edge=links[idx]
  var j=edge.x+edge.y-i
  var forward=(flat(j)-pos)/100.0
  var along=d.dot(forward)
  if along<0:continue
  var border=51.0 if unlocked(w,edge) else 24.0
  var lateral=d-forward*along
  var cand=pos+forward*minf(border,along)+lateral.limit_length(4.48)
  if p.distance_squared_to(cand)<score:
   score=p.distance_squared_to(cand)
   best=cand
 return best
var tip=""
var leader=null
var volley=null
var reserves=0
func omen()->String:
 return tip if encounter>=0 else ""

func recruit(w,kind,spot,delay,scale_hp=1.0):
 w.spawn(kind%3,spot)
 var foe=w.foes.back()
 foe["winter_kind"]=kind
 foe.hp=foe.cap*(1.22+0.12*int(encounter/8)+0.09*stage)*scale_hp
 foe.cap=foe.hp
 foe.hate=true
 foe.timer=delay
 end_index=w.foes.size()
 return foe

func duel(w):
 var side=Vector3.RIGHT.rotated(Vector3.UP,encounter+order*2.4+stage)
 if side.dot(w.at-center)>0:side=-side
 leader=recruit(w,3,center+side*6,0.65,1.65+order*0.2)
 order+=1
 reserves-=1
 tip=duel_tip()
 w.event('bell',leader.at)

func duel_tip():
 return "Duel %d • back away from the slam"%order if (order+stage+encounter)%2==0 else "Duel %d • sidestep the lunge"%order

func spawn_wave(w):
 var i=encounter
 var group=int(i/8)
 first_index=w.foes.size()
 leader=null
 volley=null
 tip=""
 order=0
 reserves=0
 toll=1.65
 w.marks.clear()
 w.shots.clear()
 if i%8==7:
  w.arena=true
  w.spawn([3,6,4,5][group],center)
  var boss=w.foes.back()
  boss["winter_kind"]=group
  boss.hp=(1550+group*440)*(1.0+w.cycle*0.35)
  boss.cap=boss.hp
  w.focus=boss
  w.event('roar',center)
 elif group==3:
  reserves=2+int(i%8 in [3,4,6] and stage==0)
  duel(w)
 else:
  var slot=i%8
  var count=3+int(slot>=3)
  var formation=[]
  match group:
   0:
    formation=[2,0,1,4] if (slot+stage)%2==0 else [2,4,0,0]
    tip="Red crossbow • stagger to stop the mark"
   1:
    if (slot+stage)%2==0:
     formation=[3,1,0,4]
     toll=5.5
     tip="Blue captain • stagger before the horn"
    else:
     formation=[1,3,4,0]
     tip="Avalanche • cross the falling line"
   2:
    formation=[5,3,0,1] if (slot+stage)%2==0 else [3,1,5,3]
    tip="Organ • bait three beats, then attack"
  for n in count:
   var spot=center+Vector3.RIGHT.rotated(Vector3.UP,n*TAU/count+stage+slot*0.8)*7.5
   var foe=recruit(w,formation[n],spot,0.38+n*0.3)
   if n==0:leader=foe
 end_index=w.foes.size()

func mark(w,owner,spot,life,radius):
 var ring={"at":spot,"life":life,"radius":radius,"owner":owner}
 w.marks.append(ring)
 return ring

func tactics(w,dt,survivor):
 if encounter%8==7:return
 var group=int(encounter/8)
 var near=w.at.distance_to(center)<=22
 toll-=dt
 match group:
  0:
   # Replace the normal bolt with one interruptible, fixed ground shot.
   if volley!=null:
    if leader.hp<=0 or leader.pose!="wind" or not near:
     w.marks.erase(volley)
     volley=null
     if leader.pose=="wind":w.switch(leader,"idle",0.8)
    elif volley.life<=dt:
     w.switch(leader,"strike",0.65)
     w.event('bolt',leader.at+Vector3.UP,leader.face)
     volley=null
   elif near and leader.pose=="wind" and leader.hp>0:
    w.switch(leader,"wind",1.55)
    volley=mark(w,leader,w.at,1.35,2.35)
   if leader.hp<=0:tip=""
  1:
   if leader.winter_kind==3:
    if order!=0:return
    if leader.hp<=0 or leader.pose=="hurt":
     order=1
     tip=""
    elif near and toll<=0:
     order=1
     tip=""
     w.event('roar',leader.at)
     var flank=(center-w.at).normalized() if w.at!=center else Vector3.RIGHT
     recruit(w,1,center+flank*6,1.15)
    else:tip="Stagger blue captain • horn in %ds"%maxi(0,ceili(toll))
   elif near and toll<=0:
    var axis=Vector3.RIGHT.rotated(Vector3.UP,(order+stage+int(encounter/2))*PI/2)
    for j in 3:mark(w,survivor,w.at+axis*(j-1)*4.6,1.25+0.35*j,2.75)
    w.event('bell',w.at)
    order+=1
    toll=5.8
  2:
   if near and toll<=0:
    # Each beat samples anew; the last catches a retreat or a charge.
    var target=w.at
    if order==2:
     var inward=(center-w.at).normalized()
     target+=inward*(1.6 if (encounter+stage)%2==0 else -1.6)
    mark(w,survivor,target,1.2,2.55)
    w.event('bell',target)
    order=(order+1)%3
    toll=4.6 if order==0 else 0.9
   tip="Organ rests • attack" if order==0 and toll<3.4 and toll>1.7 else "Organ • keep moving for three beats"
  3:
   # Alternate long commitments and standard close cuts. War resolves both.
   var slam=(order+stage+encounter)%2==0
   var reach=4.8 if slam else 7.2
   if leader.pose in ["idle","run"] and leader.timer<=dt and leader.turn%2==0 and leader.at.distance_to(w.at)<reach-0.2:
    leader.move="slam" if slam else "rush"
    leader.reach=reach
    leader.face=(w.at-leader.at).normalized()
    leader.turn+=1
    w.switch(leader,"wind",1.35 if slam else 1.15)
   if leader.pose in ["strike","hurt"]:tip="Opening • strike back"
   elif (leader.move=="cut" if leader.pose=="wind" else leader.turn%2==1):tip="Close cut • parry or back away"
   else:tip=duel_tip()

func tick(w,dt):
 var i=nearest(w.at)
 var dist=w.at.distance_to(flat(i))
 if dist<23 and i!=current:
  current=i
  w.event('district',flat(i))
 if encounter<0 and dist<=17 and i not in w.won_wards:
  encounter=i
  center=flat(i)
  stage=0
  spawn_wave(w)
 if encounter<0:return
 if encounter%8!=7 and w.at.distance_to(center)>22:
  for n in range(first_index,end_index):
   var foe=w.foes[n]
   if foe.hp>0:foe.at=foe.at.move_toward(center,dt*5)
 var survivor=null
 for n in range(first_index,end_index):
  if w.foes[n].hp>0:
   survivor=w.foes[n]
   break
 if survivor!=null:
  tactics(w,dt,survivor)
  return
 if reserves>0:
  duel(w)
  return
 if stage==0 and encounter%8 in [2,5,6]:
  stage=1
  spawn_wave(w)
  w.event('bell',center)
  return
 w.won_wards.append(encounter)
 w.coins+=85+encounter*4
 if encounter%8==7 or encounter%8==3:w.snow_camp=encounter
 w.marks.clear()
 w.shots.clear()
 w.arena=false
 w.event('district_clear',center)
 encounter=-1
func guide(w):
 if current<0:return 0
 if current not in w.won_wards:return current
 if current%8==7 and w.laws.size()==int(current/8):return current
 for i in 32:
  if i not in w.won_wards:return i
 return 31
