extends RefCounted
# The retreat at Red Ford. Persist only completed beats, never live combat.
var id=2
var stage=0
var won=false
var goal=Vector3.ZERO
var age=0.0
var elapsed=0.0
var swing=0.0
var delay=0.0
var arrow=0.0
var target
var archer_hit=false
var moved=false
var rolled=false
var sprint=false
var locked=false
var swapped=false
var guarded=false
var parried=false
var first
const PELL=Vector3(1,0,21)
const AID=Vector3(1,0,-25)
const CAP=Vector3(0,0,-35)
const GOALS=[Vector3(0,0,26),PELL,Vector3(0,0,1),Vector3(0,0,-11),Vector3(0,0,-18),AID,CAP,CAP]
const START=[36,26,20,0,-6,-19,-25,-30]
func _init(w):
 stage=w.ford
 w.at=Vector3.BACK*START[stage]
 w.ally=w.at+Vector3.RIGHT
 elapsed=0 if stage==0 else 10
 deploy(w)
func deploy(w):
 goal=GOALS[stage]
 age=0
 delay=0.0
 arrow=0.0
 target=null
 match stage:
  0:infantry(w,goal,92)
  2:infantry(w,goal,126)
  4:
   w.stamina=w.maxsp()
   for x in [-3,0,3]:
    infantry(w,goal+Vector3(x,0,2 if x==0 else 0),74)
    w.foes.back().release_at=2.2 if x==0 else (4.6 if x<0 else 6.8)
  6:
   infantry(w,CAP+Vector3(-2,0,2),130)
   infantry(w,CAP+Vector3(2,0,2),130)
func infantry(w,p,life):
 w.spawn(0,p)
 var e=w.foes.back()
 e.hp=life
 e.cap=life
func next(w):
 stage+=1
 w.ford=stage
 w.focus=null
 deploy(w)
 w.event('checkpoint_ford',w.at)
func target_for(_e,p):return p
func can_use(w):return stage in [1,5,7] and not w.dead and w.at.distance_to(goal)<3.6
func use(w):
 if not can_use(w):return
 if stage==7:
  w.event('retreat',w.at)
  return
 if stage==1:w.charms+=1
 w.hp=w.maxhp()
 w.stamina=w.maxsp()
 w.flasks=w.potions()
 w.event('heal',w.at)
 next(w)
func advance(w,dt):
 if w.dead:return
 elapsed+=dt
 age+=dt
 moved=moved or w.at.distance_to(Vector3.BACK*36)>0.5
 if stage==0 and not moved and age<5:return
 if stage==2:
  rolled=rolled or w.pose=='roll'
  sprint=sprint or w.sprinting
 if stage==3 and w.at.distance_to(goal)<7:next(w);return
 if stage==7 and can_use(w):use(w);return
 if stage==4:
  if w.focus!=null:
   if first==null:first=w.focus
   locked=true
   if not is_same(first,w.focus):swapped=true
  guarded=guarded or w.blocking
  for event in w.events:
   if event[0]=='parry':parried=true
 if stage not in [0,2,4,6]:return
 var enemy=w.closest(100)
 if enemy==null:
  next(w)
  return
 if stage==4 and age>=2.8 and delay<=0:
  delay=5.0
  archer_hit=true
  target=enemy
  arrow=0.36
  w.event('bolt',Vector3(-5,3,-9),Vector3.FORWARD)
 if stage==4:delay-=dt
 if arrow>0:
  arrow-=dt
  if arrow<=0 and target.hp>1:w.strike(target,minf(44,(target.hp-1)*0.5),2,false)
 if stage==6:
  delay-=dt
  swing=maxf(0,swing-dt)
  if delay<=0:
   for e in w.foes:
    if e.hp>0 and e.at.distance_to(CAP)<3.6:
     swing=0.62
     delay=1.55
     target=e
     break
  if swing>0 and swing<=0.32 and target!=null:
   if target.hp>0 and target.at.distance_to(CAP)<3.9:w.strike(target,22,1,false)
   target=null
func consequence():return ''
