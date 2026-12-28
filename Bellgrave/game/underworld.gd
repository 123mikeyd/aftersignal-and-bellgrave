extends RefCounted
var rooms=[]
var links=[]
var center=Vector3.ZERO
var current=0
var encounter=-1
var outcome=-1
var active=[]
var hazard=3.2
var step=0
var activated=false
var puzzle=[0,2,1]
var pulses=0
var warning=""
func _init(w):
 for i in 12:
  var row=int(i/3)
  var col=i%3 if row%2==0 else 2-i%3
  rooms.append(Vector3((col-1)*56,-8*row-2*col,-row*56))
  if i>0:links.append(Vector2i(i-1,i))
 links.append_array([Vector2i(0,5),Vector2i(1,4),Vector2i(3,8),Vector2i(4,7),Vector2i(6,11),Vector2i(7,10)])
 current=w.mirror_fire
 center=rooms[current]
 if w.judgments.size()==4:outcome=resolve(w)
func resolve(w):
 var kindness=w.judgments.count(0)
 return 0 if kindness<2 else (1 if kindness==2 else 2)
func flat(i):return Vector3(rooms[i].x,0,rooms[i].z)
func nearest(p):
 var row=clampi(roundi(-p.z/56),0,3)
 var col=clampi(1+roundi(p.x/56),0,2)
 return row*3+(col if row%2==0 else 2-col)
func pass_link(w,edge):
 if edge.y!=edge.x+1:return edge.y in w.opened
 if edge.x%3==2:return w.judgments.size()>int(edge.x/3)
 return edge.x in w.opened
func bound(w,p,enemy):
 var n=nearest(p)
 if encounter>=0:n=current
 var org=flat(n)
 var d=p-org
 var best=d.clamp(Vector3(-12,0,-12),Vector3(12,0,12))
 if encounter>=0:return org+best
 for edge in links:
  if n!=edge.x and n!=edge.y:continue
  if not pass_link(w,edge):continue
  var f=(flat(edge.x+edge.y-n)-org)/56.0
  var a=d.dot(f)
  if a<0:continue
  var move=f*minf(29,a)+(d-f*a).limit_length(2.45)
  if move.distance_squared_to(d)<best.distance_squared_to(d):best=move
 return org+best
func height(p):
 var i=nearest(p)
 var v=p-flat(i)
 for e in links:
  if e.x!=i and e.y!=i:continue
  var j=e.x+e.y-i
  var along=v.dot((flat(j)-flat(i))/56.0)
  if along>13:return lerpf(rooms[i].y,rooms[j].y,(along-13)/30)
 return rooms[i].y
func remember(w):
 if not current in w.echoes or current in w.opened:return
 w.opened.append(current)
 w.hp=w.maxhp()
 w.flasks=w.potions()
 w.mirror_fire=current
 w.coins+=220
func verdict(w,i):
 if current%3!=2 or w.judgments.size()!=int(current/3) or not current in w.echoes:return
 w.judgments.append(i)
 remember(w)
 if w.judgments.size()==4:outcome=resolve(w)
func tick(w,dt):
 var n=nearest(w.at)
 if encounter<0 and w.at.distance_to(flat(n))<11.4:
  current=n
  center=rooms[n]
  if current in w.echoes:return
  encounter=n
  active.clear()
  var tier=int(n/3)
  if n%3==2:
   w.arena=true
   w.spawn([3,4,6,5][tier],flat(n))
   var boss=w.foes.back()
   boss.hp=(1680+420*tier)*(1+0.29*w.cycle)
   boss.cap=boss.hp
   boss["reflection"]=tier
   w.focus=boss
   active.append(boss)
   w.event('judgment',flat(n))
  else:
   for j in 4+tier:
    w.spawn((n+j)%3,flat(n)+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/(4+tier))*6.6)
    var e=w.foes.back()
    e.hate=true
    e.hp*=1.9+tier*0.26
    e.cap=e.hp
    e.timer=j*0.24
    active.append(e)
   w.event('bell',flat(n))
 if encounter<0:return
 var live=null
 for e in active:
  if e.hp>0:live=e;break
 if live==null:
  encounter=-1
  w.echoes.append(current)
  w.shots.clear()
  w.marks.clear()
  w.arena=false
  warning=""
  w.event('released',flat(n))
  return
 hazard-=dt
 if hazard<=0:
  var tier=int(current/3)
  pulses+=1
  hazard=4.4-0.45*tier
  warning=["Twins   /   Leave the crossing","Theatre   /   Dodge the strings","Glass   /   Watch your reflection","Crown   /   Move away from the throne"][tier]
  var spots=[w.at]
  match tier:
   0:spots.append_array([flat(n)+Vector3.LEFT*5,flat(n)+Vector3.RIGHT*5])
   1:
    for j in range(-2,3):spots.append(flat(n)+Vector3(j*4,0,(pulses%3-1)*5))
   2:spots.append_array([flat(n)*2-w.at,w.at+w.face*4])
   3:
    for j in 7:spots.append(flat(n)+Vector3.RIGHT.rotated(Vector3.UP,0.89*j+pulses)*6.5)
  var delay=1.15
  for p in spots:
   w.marks.append({"at":p,"life":delay,"radius":2.35,"owner":live})
   delay+=0.1
 if hazard<1.6:warning=""
