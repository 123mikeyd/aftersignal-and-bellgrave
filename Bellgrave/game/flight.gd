extends RefCounted
var id=0
var won=false
var stage
var goal
var captain
var age=0.0
var elapsed=0.0
var carried=0.0
var cut=false
var called=false
const GOALS=[Vector3(0,0,19),Vector3(-1,0,4),Vector3(0,0,-11),Vector3(0,0,-22),Vector3(0,0,-35)]
const RESUME=[37,18,4,-12,-22]
func _init(w):
 stage=w.ford
 w.at=Vector3.BACK*RESUME[stage-8]
 captain=w.at+Vector3(1.7,0,-3)
 carried=1 if stage>=10 else 0
 cut=stage>=12
 deploy(w)
func deploy(w):
 goal=GOALS[stage-8]
 age=0
 w.focus=null
 if stage in [9,10,11]:
  for sign0 in [-1,1]:
   w.spawn(0,goal+Vector3(2*sign0,0,3 if stage!=11 else 0))
   var e=w.foes.back()
   e.cap=78 if stage!=11 else 110
   e.hp=e.cap
   e.hate=true
func target_for(_e,p):return p
func can_use(_w):return false
func use(_w):pass
func consequence():return ''
func advance(w,dt):
 if w.dead:return
 age+=dt
 elapsed+=dt
 var dest=Vector3(1.8,0,maxf(goal.z-1,w.at.z-6))
 captain=captain.move_toward(dest,dt*7.2)
 if stage==9 and w.at.distance_to(goal)<13:carried=minf(1,carried+dt/3.4)
 if stage==11 and age>1.9 and not cut:
  cut=true
  w.event('slam',goal)
  for e in w.foes:
   if e.hp>0:w.switch(e,'hurt',2.2)
 if stage==11 and not cut:return
 if stage==9 and carried<1:return
 if w.closest(100)!=null or w.at.distance_to(goal)>3.7:return
 if stage==12:
  if not called:
   called=true
   w.event('home_ford',w.at)
  return
 stage+=1
 w.ford=stage
 deploy(w)
 w.event('checkpoint_ford',w.at)
