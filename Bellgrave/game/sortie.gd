extends RefCounted
var id=0
var stage=0
var won=false
var health=100.0
var failed=false
var convoy=Vector3(0,0,33)
var active=[]
var points=[]
var waves=0
var clock=0.0
var countdown=0.0
var escort_speed=0.0
var storm=5.0
var lead=0
var survivors=3
var defense=0
var wrecks=[]
const TOTAL=[4,3,5,3,3,4,6,3]
const USE=["Rush the carts","Free the prisoners","Give Lark a flask","Break the pike line","Ignite the powder","Load the wagon","",""]
# Company vow recalled by each sortie. Missing records grant neither branch.
const VOW=[1,2,5,3,0,4,-1,-1]
const TIPS=[
 ["You left grain. Mill hands push the carts faster.","Packed grain: heal 15 HP at each stop."],
 ["The ferry family lends ropes. Open cells from 6 m.","The priest's mule beat the watch. One less guard per cell."],
 ["Lark's trainees restore 30 ward health between waves.","Daylight march: gain 40 fury per wave."],
 ["You paid their wives. One pikeman stands down per pass.","Stolen silver bought scouts. Captains have 25% less HP."],
 ["The knife you saved cuts one sling per volley.","Pell's drill: half a second more to dodge stones."],
 ["The abbey nurses heal 20 HP at each cache.","Winter stores: gain 50 fury per cache."]
]
var vow=-1
var stragglers=0
var sheltered=false
var testimony=false
var guide=false
var mapped=false
var spent=false
func _cost():
 if id==0:return 20 if vow==0 else 35
 if id==1:return 20 if guide else 45
 return 30
func _field_tip():
 if spent:
  if countdown>0:return ("Carts rushing under cover" if id==0 else "Bed under cover")+"  %.1f s"%countdown
  return ["Rush spent. Stay within 9 m of the carts.","","Lark has dressed the wounds. Guard the bed.","Line broken. Finish the captain and escort."][id]
 match id:
  0:return "Ctrl+E by cart: %d stamina for 4 s of safe travel without you."%_cost()
  1:return ("Guide drains cells. " if guide else "Bound guide. ")+"E if clear; Ctrl+E at guarded cell: flood guards for %d stamina."%_cost()
  2:return ("Dry cloaks. " if sheltered else "Beds full. ")+"Ctrl+E at Lark's bed after damage: 1 flask for +%d ward and 5 s cover."%(35 if sheltered else 20)
  3:return ("Archer's map: Ctrl+E within 6 m as captain advances or winds up" if mapped else "Ctrl+E within 3 m as captain winds up")+": 30 stamina stuns rank."
 return ""
func consequence()->String:
 if id<4 and not won and not failed:
  return (TIPS[id][vow]+"  " if vow in [0,1] else "")+_field_tip()
 if id==6:
  if stragglers>0:
   if sheltered:return "Deserters mend bells: +%d repair per wave."%(5*stragglers)
   if stage<stragglers:return "No shields left. A flanker comes from behind."
  return "Second circuit: watch both approaches."
 if id==7:
  if stage==2:return "Kit spoke. Start the duel at full fury." if testimony else "Kit wears the helm. Save your fury for Rusk."
  if sheltered and stragglers>0:return "Deserters draw off a guard from each rank."
  return "Break both ranks to face Rusk alone."
 if vow in [0,1]:return TIPS[id][vow]
 return ["Stay within 9 m to keep the carts moving.","Drive guards 5 m away before opening cells.","Keep attackers away from Lark's bed.","Clear each captain and his escort.","Each broken sling cuts one stone from the volley.","Each cache restores one flask."][id]
func _init(w):
 id=w.decisions.size()
 var index=VOW[id]
 if index>=0 and index<w.service.size():vow=int(w.service[index])
 stragglers=clampi(w.deserters,0,3)
 guide=id==1 and w.decisions[0]==0
 mapped=id==3 and w.decisions[2]==0
 sheltered=id>=2 and w.decisions[1]==0
 testimony=id==7 and w.decisions[6]==0
 w.at=Vector3(0,0,36 if id not in [2,6] else 5)
 w.ally=w.at+Vector3.RIGHT
 match id:
  0:points=[Vector3(0,0,21),Vector3.ZERO,Vector3(0,0,-21),Vector3(0,0,-37)]
  1,3,4:points=[Vector3(-22,0,0),Vector3(0,0,-23),Vector3(23,0,0)]
  2:points=[Vector3.ZERO]
  5:points=[Vector3(22,0,0),Vector3(0,0,-23),Vector3(-22,0,0),Vector3(0,0,23)]
  6:points=[Vector3(-6,0,0),Vector3(0,0,-6),Vector3(6,0,0)]
  7:points=[Vector3.ZERO]
 mobilize(w)
func defend():return id in [0,2,6]
func interactable():return id in [1,4,5]
func objective():
 if id==6:return points[stage%3]
 return points[mini(stage,points.size()-1)]
func priority(w):
 if id==0 and convoy.distance_to(w.at)>7:return convoy
 var e=w.closest(80)
 if e!=null and (not interactable() or e.at.distance_to(w.at)<14):return e.at
 return objective()
func soldier(w,k,spot,officer=false):
 w.spawn(k,w.bounded(spot,true))
 var e=w.foes.back()
 e["unit"]=4 if k>=3 else (3 if officer else k)
 e.hp=(1950 if k>=3 else ((250 if officer else [94,78,83][k])*(1.0+0.09*id)))*(1.0+w.cycle*0.32)
 if id==3 and officer and vow==1:e.hp*=0.75
 e.cap=e.hp
 e.hate=true
 e.timer=0.65
 active.append(e)
func mobilize(w):
 spent=false
 countdown=0.0
 active.clear()
 waves+=1
 var goal=objective()
 if id==2 and vow==1:w.fury=minf(100,w.fury+40)
 if id==7 and stage==2:
  if testimony:w.fury=100
  w.arena=true
  soldier(w,6,Vector3(0,0,-13))
  w.focus=active[0]
  w.event("roar",goal)
  return
 var number=[3,4,3,4,4,3,4,5][id]+int(id in [2,6] and stage>=3)
 if (id==1 and vow==1) or (id==3 and vow==0) or (id==7 and sheltered and stragglers>0):number-=1
 for j in number:
  var angle=(j-(number-1)*0.5)*0.64
  var spot=goal+Vector3.FORWARD.rotated(Vector3.UP,angle)*6
  if id in [2,6]:spot=Vector3.FORWARD.rotated(Vector3.UP,(stage%4)*PI/2+angle*0.33)*23
  if id==6 and j==number-1 and (stage>=3 or (stage<stragglers and not sheltered)):spot=-spot
  if id==7:spot=Vector3.FORWARD.rotated(Vector3.UP,angle)*21
  if id==0:spot=goal+Vector3.RIGHT*(1 if stage%2==0 else -1)*(j*2+3)
  var officer=j==0 and (id in [3,4,7] or (id==6 and stage%2==1))
  soldier(w,0 if officer else (stage+j+id)%3,spot,officer)
 w.event("bell",goal)
func can_use(w):
 if won or failed or w.dead:return false
 var reach=6.0 if id==1 and vow==0 else 3.8
 if interactable() and w.at.distance_to(objective())<reach and w.closest(5)==null:return true
 # Guard is deliberate consent to spend resources; ordinary E stays free.
 if id>3 or spent or not w.blocking:return false
 if id==2:return health<100 and w.flasks>0 and w.at.distance_to(objective())<reach
 if w.stamina<_cost():return false
 match id:
  0:return w.at.distance_to(convoy)<reach and convoy.distance_to(objective())>0.1
  1:return w.at.distance_to(objective())<reach
  3:
   var captain=active[0]
   return captain.hp>0 and (captain.pose=="wind" or (mapped and captain.pose=="run")) and captain.at.distance_to(w.at)<(6 if mapped else 3)
 return false
func use(w):
 if not can_use(w):return
 if id<4 and (id!=1 or w.closest(5)!=null):
  spent=true
  if id==2:
   w.flasks-=1
   health=minf(100,health+(35 if sheltered else 20))
   countdown=5.0
   w.event("open",objective())
   return
  w.spend(_cost())
  if id==0:
   countdown=4.0
   w.event("bell",convoy)
   return
  # The sluice buys an escape, not kills: guards can pursue after recovery.
  for e in active:
   if e.hp>0:w.switch(e,"hurt",4.0 if id==1 else 2.5)
  w.event("parry",w.at+Vector3.UP,w.face)
  if id==3:return
 wrecks.append(stage)
 w.event("rupture" if id==4 else "open",objective())
 if id==5:
  w.flasks=mini(w.potions(),w.flasks+1)
  if vow==0:w.hp=minf(w.maxhp(),w.hp+20)
  elif vow==1:w.fury=minf(100,w.fury+50)
 finish_stage(w)
func finish_stage(w):
 if id==0 and vow==1:w.hp=minf(w.maxhp(),w.hp+15)
 stage+=1
 if stage>=TOTAL[id]:
  won=true
  w.shots.clear()
  w.marks.clear()
  w.arena=false
  w.event("triumph",objective())
  return
 # A forced cell costs the respite normally earned by opening it safely.
 if id!=1 or not spent:w.stamina=w.maxsp()
 if id==2:health=minf(100,health+(30 if vow==0 else 17))
 if id==6:health=minf(100,health+17+(5*stragglers if sheltered else 0))
 mobilize(w)
func advance(w,dt):
 if won or w.dead:return
 clock+=dt
 storm-=dt
 var cover=minf(dt,countdown)
 countdown-=cover
 var living=0
 var protect=convoy if id==0 else objective()
 for e in active:
  if e.hp<=0:continue
  living+=1
  if defend() and e.at.distance_to(protect)<3.75:
   health-=(dt-cover)*(1.45 if w.aid else 2.8)
 if health<=0:
  failed=true
  w.die()
  return
 if id==0:
  escort_speed=0
  if cover>0 or w.at.distance_to(convoy)<9.5:
   escort_speed=5.5 if cover>0 else (3.35 if vow==0 else 2.58)
   convoy=convoy.move_toward(objective(),escort_speed*(cover if cover>0 else dt))
  if convoy.distance_to(objective())>0.1:return
 if id==4 and storm<=0:
  storm=4.0+stage
  for i in range(stage,points.size()-int(vow==0)):
   var target=w.bounded(w.at+Vector3.RIGHT.rotated(Vector3.UP,i*2.2)*float(i-stage)*2.85,true)
   w.marks.append({"at":target,"life":(1.85 if vow==1 else 1.35)+0.18*i,"radius":2.8,"owner":active[0]})
 if living==0 and not interactable():finish_stage(w)
func target_for(e,player):
 if not defend() or e.at.distance_to(player)<7:return player
 if e.at.distance_to(objective())<1.9:return player
 return convoy if id==0 else objective()