extends RefCounted
const TASKS=['Sound the warning horn','Drive the ram','Open the hull','Seize the payroll','Evacuate the families','Lower the prince’s banner']
const ROUTES=[[[0,22],[-22,0],[0,-23]],[[0,22],[0,0],[0,-22],[0,-37]],[[22,0],[-23,0],[0,-23]],[[0,0],[-22,0],[22,0],[0,-23]],[[0,0],[22,0],[0,-22],[-22,0]],[[0,23],[0,0],[0,-22]]]
# Front rank, runners and bowmen face the previous objective.
const FILES=[
 [[1,1],[0,1,2],[1,0,1,2]],
 [[0,0],[0,0,2],[1,1,2],[0,0,2,2]],
 [[0,2,2],[1,2,2],[0,1,2,2]],
 [[0,1],[0,0,2],[1,1,2,0],[3]],
 [[1,0],[0,1,2],[1,1,0],[0,0,2]],
 [[0,0,2,2],[1,1,0,2],[6]]
]
var stage=0
var id=0
var won=false
var goal=Vector3.ZERO
var captain=Vector3(2,0,30)
var aim=Vector3.FORWARD
var swing=0.0
var intended=null
var pace=0.0
var delay=0.0
var barrage=4.0
var guard=100.0
var dispatched=false
var fled=0
var approach=Vector3.BACK
var progress=0.0
var relief=false
var warned=false
var bought=false
var saved=0
var bow_turn=0

func _init(w):
 id=w.march_id
 w.at=Vector3.BACK*33
 w.ally=w.at+Vector3.RIGHT
 deploy(w)

func deploy(w):
 var a=ROUTES[id][stage]
 var origin=w.at if stage==0 else goal
 goal=Vector3(a[0],0,a[1])
 approach=goal.direction_to(origin)
 progress=0.0
 relief=false
 dispatched=false
 barrage=4.5
 guard=100.0
 w.arena=id in [3,5] and stage==ROUTES[id].size()-1
 var ranks=FILES[id][stage].duplicate()
 if id==0 and stage>0 and warned:ranks.pop_back()
 # Carrying the boy home costs the change of watch at the mint.
 if id==3 and stage==0 and w.service[2]==0:ranks.append(2)
 if id==3 and stage==2 and bought:ranks.resize(2)
 for i in ranks.size():
  var side=(-1 if i%2==0 else 1)*(1.8 if i<2 else 3.7)
  var depth=-6 if ranks[i]==2 else (3 if i<2 else -2)
  _spawn(w,ranks[i],goal+approach*depth+approach.cross(Vector3.UP)*side)

func _spawn(w,k,pos):
 w.spawn(k,w.bounded(pos.limit_length(39),true))
 var e=w.foes.back()
 e.hp=(620 if id==5 else 410) if w.arena else e.hp*(0.8+id*0.04)
 e.cap=e.hp
 e.hate=id==0 or id==4 or dispatched
 if w.arena:w.focus=e

func _paired(w):
 return w.at.distance_to(captain)<4.6 and w.clear_path(w.at,captain,0.05)

func can_use(w):
 if won or w.dead or w.at.distance_to(goal)>=3.5:return false
 match id:
  0:return stage==0 or w.closest(100)==null
  1:return progress>=2.5 and _paired(w)
  2:return true
  3:if stage==1:return true
  4:return progress>=8
 return w.closest(100)==null

# Broken lines yield no kill loot. Preserve the view's actor indices.
func _scatter(w):
 for e in w.foes:
  if e.hp>0:
   e.hp=0
   w.switch(e,'dead',0.5)
 w.shots.clear()
 w.marks.clear()

func use(w):
 if not can_use(w):return
 var heal=12+3*w.service.count(0)
 if id==0 and stage==0:
  warned=w.closest(100)!=null
  if warned:heal=0
 if id==2:
  if guard>0:
   saved+=1
   heal+=8
  else:fled+=1
 if id==3 and stage==1:
  bought=w.closest(100)!=null
  if bought:heal=0
  else:w.coins+=100
 if id==4 and guard>0:heal+=6
 _scatter(w)
 stage+=1
 w.event('rest',goal)
 w.hp=minf(w.maxhp(),w.hp+heal)
 if stage==ROUTES[id].size():
  won=true
  w.event('march_won',goal)
 else:deploy(w)

func target_for(e,player):
 if id==4 and player.distance_to(e.at)>5:return goal
 if id==0 and e.k==1 and player.distance_to(e.at)>8:
  var flank=approach.cross(Vector3.UP)
  return player+flank*(4 if (e.home-goal).dot(flank)>0 else -4)
 return player

func tip(w)->String:
 if won:return 'The company is through.'
 if w.dead:return 'Regroup and try the march again.'
 var clear=w.closest(100)==null
 match id:
  0:
   if stage==0:return 'ISTRA   /   Ambush! Get to the cart and press E to sound the horn!'
   return 'Knives on both flanks. Clear the orchard.' if not clear else 'Signal the next watch.'
  1:
   if not _paired(w):return 'Close ranks with Istra. Alone you draw a volley.'
   return 'Stand together at the ram • Guard to push faster • %.1f s' % maxf(0,2.5-progress)
  2:
   if guard<=0:return 'The knocks stopped. Open the hull to recover them.'
   return 'Open the hull under fire • Air %d%% • Saved %d' % [ceili(guard),saved]
  3:
   if stage==0:return 'Fresh watch! Break through to the mint.' if w.service[2]==0 else 'You beat the watch. Take the mint.'
   if stage==1:return 'Pay off both posts now, or clear this one for 100 coins.' if not clear else 'Collect 100 coins from the pay desk.'
   if stage==2:return 'Half the watch stood down.' if bought else 'The full watch guards the vault.'
   return 'Defeat Venn and recover the chest.'
  4:return 'Hold the steps • %.1f s left • At zero morale a family flees.' % maxf(0,8-progress)
  5:
   if stage<2:return 'Break the honour guard with Istra. She must stop at the duel.'
   if clear:return 'Lower the banner. The road is yours.'
   if w.focus.pose=='wind' and w.focus.move=='rush':return 'He bows! Wait for the hand switch, then dodge.'
   return 'Single combat • Watch his sword hand on the rush.'
 return ''

func _defend(w,dt):
 var nearby=w.at.distance_to(goal)<6
 if nearby:progress=minf(8,progress+dt)
 if progress>=3 and not relief:
  relief=true
  _spawn(w,1,goal-approach*10)
  if stage>=2:_spawn(w,0,goal+approach*10)
 var pressure=0
 for e in w.foes:
  if e.hp>0 and e.at.distance_to(goal)<4.5:pressure+=1
 if pressure>0 and guard>0:
  guard=maxf(0,guard-dt*pressure*(3 if nearby else 10))
  if guard<=0:
   fled+=1
   w.event('hurt',goal)
   _spawn(w,1,goal-approach*8)

func _breach(w,dt,foe):
 var paired=_paired(w)
 if paired and w.at.distance_to(goal)<4.5:
  progress=minf(2.5,progress+dt*(2 if w.blocking else 1))
 else:progress=maxf(0,progress-dt*0.5)
 if foe==null or not dispatched:return
 barrage-=dt
 if barrage<=0:
  for x in [-3,0,3]:
   if x==0 and paired:continue
   w.marks.append({'at':w.at+Vector3.RIGHT*x,'life':1.45,'radius':1.8,'owner':foe})
  barrage=6

func advance(w,dt):
 if won or w.dead:return
 swing=maxf(0,swing-dt)
 if intended!=null and swing<=0.35:
  var victim=intended
  intended=null
  if victim.hp>0 and victim.at.distance_to(captain)<3.1 and w.clear_path(captain,victim.at,0.1) and aim.dot(captain.direction_to(victim.at))>0:
   w.strike(victim,12+3*w.service.count(1),0.3,false)
 delay-=dt
 var foe=w.closest(100)
 if not dispatched and w.at.distance_to(goal)<19:
  dispatched=true
  for e in w.foes:
   if e.hp>0:e.hate=true
 if id==1:_breach(w,dt,foe)
 if id==2 and dispatched and foe!=null:
  guard=maxf(0,guard-dt*(3 if _paired(w) else 5))
 if id==4 and dispatched:_defend(w,dt)
 if id==5 and stage==2:
  pace=0
  aim=captain.direction_to(goal)
  # False start: track the dodge again once per bow.
  if foe!=null and foe.pose=='wind' and foe.move=='rush' and foe.p>=0.45 and bow_turn!=foe.turn:
   bow_turn=foe.turn
   foe.face=foe.at.direction_to(w.at)
   w.switch(foe,'wind',0.58)
   w.event('parry',foe.at+Vector3.UP,foe.face)
  return
 var target=w.at+Vector3.RIGHT*1.65
 if foe!=null:
  if foe.at.distance_to(w.at)<10 and id!=1:target=foe.at
  if foe.at.distance_to(captain)<2.7 and delay<=0 and w.clear_path(captain,foe.at,0.1):
   aim=(foe.at-captain).normalized()
   swing=0.65
   delay=1.95
   intended=foe
 if id==4 and dispatched:target=goal
 if id==1 and w.at.distance_to(goal)<5:target=w.at.lerp(goal,0.5)+Vector3.RIGHT*0.8
 pace=0
 if target.distance_to(captain)>1.7 and swing<=0:
  aim=w.steer(captain,target)
  pace=6.7
  captain=w.bounded(captain+aim*pace*dt,true)
