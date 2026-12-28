extends RefCounted
const SAVE=["zone","camp","coins","lost","grave","lost_zone","stats","cleared","books","chests","talks","camps","time","kills","deaths","cycle","style","ending","aid","flame","oath","verdict","pell","weapon","armor","axe","seen","reward","token","met","kept","home","past","paid","sacrificed","over","posted","visited","quests","conquered","tracker","cleansed","charms","rune","waypoint","vault","keys","slain","relics","relic","maps","decisions","rebellion","rout"]
const VOW_SAVE=["threads","pacts","active_thread","quest_step","recovered","steps","north","snow_camp","won_wards","laws","wheels","stories","sleds","stock","temper","inlays","harvest","met_smith","winter_seen"]
const LAST_SAVE=["under","echoes","opened","judgments","mirror_fire","after_seen","dismissed","order_id","points","skills","trial","insignia","prayers","pending_oath"]
var order_id=0
var points=2
var skills=[0,0,0,0,0,0]
var trial=-1
var insignia=[]
var prayers=[-1,-1,-1,-1,-1,-1]
var pending_oath=false
var cooldowns=[0.0,0.0,0.0]
var ward=0.0
var magic_queue=[]
var trial_clock=0.0
func profess(i):
 order_id=clampi(i,0,5)
 hp=maxhp()
 stamina=maxsp()
func invest(slot):
 if points<=0 or skills[slot]>=3:return false
 if slot==5 and skills.reduce(func(a,b):return a+b)<5:return false
 points-=1
 skills[slot]+=1
 if slot==0:hp=minf(hp+12,maxhp())
 return true
func reset_skills():
 if coins<150 or skills.count(0)==6:return false
 coins-=150
 for i in 6:points+=skills[i];skills[i]=0
 hp=minf(maxhp(),hp)
 stamina=minf(maxsp(),stamina)
 return true
func duel(i):
 trial=i
 pending_oath=false
 north=false
 over=false
 home=false
 vault=-1
 rebellion=false
 respawn()
func bind_order(choice):
 if not pending_oath or trial<0:return
 reclaim_closed_mission()
 if trial not in insignia:
  insignia.append(trial)
  prayers[trial]=choice
  points+=2
  if choice==0:charms+=4
  else:coins+=420
 trial=-1
 pending_oath=false
 roam(posted)
func cast_sign(slot):
 var price=[23,32,44][slot]
 if cooldowns[slot]>0 or stamina<price or (slot==2 and fury<55):return
 var e=focus if focus!=null else closest(21)
 if slot==0 and (e==null or e.hp<=0 or (e.k>=3 and not arena) or e.at.distance_to(at)>21 or not clear_path(at,e.at,0)):return
 if slot==0:face=(e.at-at).normalized()
 act('prayer',[0.55,0.42,0.82][slot])
 spend(price)
 cooldowns[slot]=[3.2,16.0,18.0][slot]*(1.0-skills[4]*0.11)
 var pos=e.at if slot==0 else at
 events.append(['sign',at,pos,slot])
 if slot==2:fury-=55;inv=0.88
 if slot==1:
  ward=5.0+skills[5]*0.5
  if order_id==3:hp=minf(maxhp(),hp+21)
  if order_id==1:stamina=maxsp()
  if order_id==5:fury=minf(100,fury+22)
 else:magic_queue.append([0.32 if slot==0 else 0.18,slot,e,at])
func spells(dt):
 ward=maxf(0,ward-dt)
 for i in 3:cooldowns[i]=maxf(0,cooldowns[i]-dt)
 for spell in magic_queue.duplicate():
  spell[0]-=dt
  if spell[0]>0:continue
  magic_queue.erase(spell)
  for e in foes:
   if e.hp<=0 or (e.k>=3 and not arena):continue
   var nova=spell[1]==2
   if not nova and e!=spell[2]:continue
   if nova and spell[3].distance_to(e.at)>8.0:continue
   if not clear_path(spell[3],e.at,0):continue
   var damage=(116 if nova else 53)*(1+skills[5]*0.17+stats[1]*0.08)
   if order_id==1:damage*=1.3 if hp<maxhp()*0.6 else 1.08
   if order_id==2:e.ice=3.2
   if order_id==3:e.burning=4.0;e.next_burn=0.2
   if order_id==4:infuse(e,3)
   if order_id==5:hp=minf(maxhp(),hp+(12 if nova else 5))
   strike(e,damage,4 if order_id==0 else (2 if nova else 1),false)
func rite_tick(dt):
 if pending_oath or not arena:return
 trial_clock-=dt
 if trial_clock>0:return
 trial_clock=4.2 if foes.back().phase else 6.5
 var pattern=[]
 match trial:
  0:pattern=[at,at+Vector3.LEFT*4,at+Vector3.RIGHT*4]
  1:pattern=[at,at+face*3,at+face*6]
  2:
   for i in range(-3,4):pattern.append(at+Vector3.RIGHT*3*i)
  3:pattern=[at,at+Vector3.BACK*3,at+Vector3.LEFT*3]
  4:
   for i in 7:pattern.append(at+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/7)*4)
  5:pattern=[at,-at,Vector3.ZERO]
 for i in pattern.size():marks.append({'at':pattern[i],'radius':2.3,'owner':foes.back(),'life':0.94+0.12*i})
var under=false
var hollow
var echoes=[]
var opened=[]
var judgments=[]
var mirror_fire=0
var after_seen=[]
var dismissed=false
func after():
 if ending<=0:return false
 north=false
 over=false
 home=false
 vault=-1
 rebellion=false
 under=true
 respawn()
 return true
var stock=[0,0,0,0]
var temper=[0,0,0,0,0,0,0,0]
var inlays=[-1,-1,-1,-1,-1,-1,-1,-1]
var harvest={}
var met_smith=false
var winter_seen=[]
const MATERIALS=["Iron","Bone","Glass","Salt"]
const INLAYS=["Cinder","Hoarfrost","Marrow","Storm"]
func craft(i):
 var r=temper[weapon]
 if i==0:
  if r>=5 or stock[0]<3+2*r or stock[1]<2+r or coins<80*(r+1):return false
  coins-=80*(r+1)
  stock[0]-=3+2*r
  stock[1]-=2+r
  temper[weapon]+=1
  return true
 if i<1 or i>4 or inlays[weapon]==i-1 or stock[2]<3 or stock[3]<2:return false
 stock[2]-=3
 stock[3]-=2
 inlays[weapon]=i-1
 return true
func infuse(e,kind):
 if kind<0:return
 event('rune'+str(kind),e.at+Vector3.UP,face)
 match kind:
  0:
   if e.get('burning',0)<=0:e.next_burn=0.5
   e.burning=maxf(3.0,e.get('burning',0))
  1:e.ice=2.1
  2:hp=minf(maxhp(),hp+4.5)
  3:
   e.poise+=1
   for other in foes:
    if other==e or other.hp<=0 or other.at.distance_to(e.at)>6.5 or not clear_path(e.at,other.at,0.0):continue
    events.append(['arc',e.at+Vector3.UP,other.at+Vector3.UP])
    strike(other,21,1,false)
    break
var north=false
var city
var snow_camp=0
var won_wards=[]
var laws=[]
var wheels=[]
var stories=[]
var sleds=[0]
func sail():
 north=true
 over=false
 home=false
 rebellion=false
 vault=-1
 respawn()
func swear(choice):
 if laws.size()>=4 or not laws.size()*8+7 in won_wards:return
 laws.append(choice)
 if choice==0:charms+=4
 else:coins+=800
func camp_city(i):
 if not north or not i in won_wards:return
 snow_camp=i
 if i not in sleds:sleds.append(i)
 hp=maxhp()
 flasks=potions()
 stamina=maxsp()
const PILGRIMS=["Lark","Nen","Oda"]
const TECH=["Grave rift","Red wheel","Gilt needle","Hoarfrost","The breach","Censer","Harvest","Toll of stone"]
const DESTS=["Window Hill","The Old Standard","Rookery","Glass Hollow","First Grave","Spindlewood","Pell’s Cairn","Pit of Nails","Cloth Field","Saint’s Wake","Weathercross","The Silent Orchard"]
var threads=[0,0,0]
var pacts=[-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]
var active_thread=-1
var quest_step=0
var steps=[0,0,0]
var recovered=[]
var hunting=false
var tech_cd=0.0
var art_id=0
func town_for(i):return [12,8,17,5,19,3,11,23,1,16,9,13][mini(3,threads[i])*3+i]
func shrine_for(idx):
 var cell=[5,10,2,8,3,13,7,12,0,11,6,14][idx]
 return Vector3((cell%4)*200-300,0,int(cell/4)*200-300)
func quest_sites(i):return [preload("res://dominion.gd").SITES[town_for(i)][0],DESTS[mini(3,threads[i])*3+i]]
func chapter():return -1 if active_thread<0 else threads[active_thread]*3+active_thread
func track(i):
 if decisions.size()<8 or threads[i]>=4 or arena:return false
 active_thread=i
 quest_step=steps[i]
 waypoint=town_for(i)
 return true
func start_hunt():
 if active_thread<0 or quest_step!=0:return
 quest_step=1
 steps[active_thread]=1
func hunt_fight():
 var idx=chapter()
 if idx<0 or idx in recovered or quest_step!=1:return
 var center=shrine_for(idx)
 engage(idx%4,center)
 hunting=true
 var e=foes.back()
 e.at=center+Vector3.FORWARD*3.8
 e.home=e.at
 e.cap=(835+threads[active_thread]*295)*(1.0+cycle*0.33)
 e.hp=e.cap
func record_decision(choice):
 if not chapter() in recovered or quest_step!=1:return
 pacts[chapter()]=choice
 quest_step=2
 steps[active_thread]=2
 waypoint=town_for(active_thread)
func settle():
 if active_thread<0 or quest_step!=2:return
 coins+=350 if pacts[chapter()]==0 else 580
 charms+=2 if pacts[chapter()]==0 else 0
 threads[active_thread]+=1
 steps[active_thread]=0
 active_thread=-1
 quest_step=0
 waypoint=-1
func mercies(i):
 var count=0
 for j in 4:
  if pacts[j*3+i]==0:count+=1
 return count
func art_hit():
 event("technique",at,face)
 for e in foes:
  if e.hp<=0 or not clear_path(at,e.at,0.0):continue
  var v=e.at-at
  var reach=[8.0,5.0,15.0,4.5,9.0,6.0,5.0,8.0][art_id]
  if v.length()>reach:continue
  if art_id in [0,2,4] and (face.dot(v)<0 or abs(face.cross(v).y)>1.65):continue
  if art_id==3 and face.dot(v)<-0.5:continue
  var force=[3,2,2,4,4,3,3,4][art_id]
  strike(e,[145,111,124,95,123,126,106,158][art_id]*(1+stats[1]*0.084+flame*0.1),force)
  if art_id==6:hp=minf(maxhp(),hp+7)
  if art_id==3 and e.hp>0:switch(e,"hurt",1.7)
  if art_id==1:stamina=minf(maxsp(),stamina+8)
var decisions=[]
var march_id=-1
var ford=-1
var procession=false
var service=[]
var deserters=0
func march_out():
 if service.size()>=6:return
 march_id=service.size()
 rebellion=true
 home=false
 respawn()
func decide_march(answer):
 if march_id<0 or raid==null or not raid.won or march_id!=service.size():return
 reclaim_closed_mission()
 service.append(answer)
 deserters+=raid.fled
 march_id=-1
 rebellion=false
 enter_home()
var rebellion=false
var rout=0
var raid
func compassion():return decisions.count(0)
func enlist():
 if decisions.size()>=8 or not cleared[0]:return false
 rebellion=true
 vault=-1
 over=false
 home=false
 respawn()
 return true
func resolve(choice):
 if not rebellion or raid==null or not raid.won:return
 reclaim_closed_mission()
 decisions.append(choice)
 coins+=240 if choice==0 else 400
 if choice==0:charms+=2
 if decisions.size()==8:rout=0 if compassion()<3 else (1 if compassion()<6 else 2)
 rebellion=false
 travel(0,1)
var vault=-1
var maze
var keys=[]
var slain=[]
var relics=[]
var maps={}
var relic=-1
var caches=[]
func open_cache(slot):
 if vault<0 or vault>=16 or slot<0 or slot>=3:return false
 var key=vault*3+slot
 if key in caches:return false
 caches.append(key)
 match slot:
  0:stock[0]+=6;stock[1]+=4
  1:stock[2]+=3;stock[3]+=2
  2:coins+=210;flasks=mini(potions(),flasks+1)
 return true
func descend(i):
 over=false
 home=false
 vault=i
 posted=TOWNS[i]
 respawn()
func collect_relic():
 if vault<0 or vault not in slain or vault in relics:return
 relic=vault
 relics.append(vault)
 weapon=3+vault%5
 coins+=325
func weapon_power():return (0.85 if road.get('ransom',-1)==2 and not cleared[0] else 1.0)*[1.0,1.28,0.96,0.89,1.13,1.44,1.08,1.63][weapon]*(1.0+0.08*temper[weapon])*(1.0+(0.04+0.025*int(relic/4) if relic>=0 and relic%4==0 else 0.0))
func weapon_delay():return [1.0,1.16,0.84,0.69,1.02,1.26,0.88,1.34][weapon]*(0.92-0.02*int(relic/4) if relic>=0 and relic%4==1 else 1.0)
const COLUMNS=[Vector3(-7,0,-22),Vector3(7,0,-22),Vector3(-7,0,-55),Vector3(7,0,-55)]
const STYLES=["Headsman","Duelist","Penitent"]
const GIFTS=["Iron marrow   /   18% less harm","Leech seal   /   Heal on kills","Glass thorn   /   25% more damage"]
const TOWNS=[1,3,5,7,8,9,11,12,13,15,16,17,18,19,21,23]
const LAIRS=[0,4,20,24]
const GATES=[2,6,10,14,22]
const TITANS=["Rimehart, Last of Winter","The Crow Wyrm","Father Bloat","Molt, the Furnace Mother"]
const RUNES=["Winter’s breath","Wyrm blood","Incense of mercy","Molten will"]
var over=false
var posted=12
var visited=[12]
var quests=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var conquered=[]
var tracker=-1
var waypoint=2
var cleansed=[]
var charms=0
var rune=-1
var mounted=false
var wild_id=-1
var origin=Vector3.ZERO
var gallop=0.0
var rune_cd=0.0
func site(i):return Vector3((i%5-2)*200,0,(int(i/5)-2)*200)
func destination(i):return TOWNS[(i+5)%16]
func finished():return quests.count(3)
func contract(i):
 if quests[i]==0:quests[i]=1
 elif quests[i]==2:
  quests[i]=3
  coins+=280
  charms+=1
 if quests[i]==1:tracker=i;waypoint=destination(i)
 elif tracker==i:tracker=-1;waypoint=-1
 return quests[i]
func claim(s):
 for i in 16:
  if quests[i]==1 and destination(i)==s:
   quests[i]=2
   tracker=i
   waypoint=TOWNS[i]
   return i
 return -1
func roam(i):
 north=false
 vault=-1
 home=false
 over=true
 posted=i
 if not i in visited:visited.append(i)
 respawn()
func engage(b,center):
 wild_id=b
 origin=center
 mounted=false
 arena=true
 spawn([3,4,7,5][b],center)
 var e=foes.back()
 e.hp=[1260,1590,1430,2020][b]*(1.0+cycle*0.3)
 e.cap=e.hp
 focus=e
func overbound(pos,enemy):
 pos.x=clampf(pos.x,-496,496)
 pos.z=clampf(pos.z,-496,496)
 if arena and not enemy:pos=origin+(pos-origin).limit_length(19.6)
 for c in obstacles:
  var center=Vector3(c.x,0,c.z)
  var v=pos-center
  if v.length_squared()<(c.y+0.5)*(c.y+0.5):pos=center+v.normalized()*(c.y+0.5)
 return pos
var token=-1
var met=[]
var kept=[]
var paid=[]
var home=false
var past=false
var sacrificed=false
var rage=0.0
var ally=Vector3.ZERO
var ally_clock=0.0
var ally_active=false
var ally_enemy=null
var obstacles=[]
var zone=0
func pledge(i):
 token=i
 if i not in met:met.append(i)
func enter_home():
 vault=-1
 over=false
 home=true
 respawn()
func escort(dt):
 ally_clock-=dt
 if fort_active or drowned or crossing or token<0 or home or dead or march_id>=0:return
 var victim=closest(10)
 if victim!=null and (victim.k>=3)!=arena:victim=null
 ally_enemy=victim
 var dest=at+face.rotated(Vector3.UP,1.95)*2
 if victim!=null:
  dest=victim.at+(at-victim.at).normalized().rotated(Vector3.UP,0.91)*1.64
  if token==2:dest=at+face.rotated(Vector3.UP,-2)*2
 if ally.distance_to(at)>16:ally=at+Vector3.RIGHT
 var v=steer(ally,dest)
 if ally.distance_to(dest)>0.25:ally=bounded(ally+v*dt*6.2)
 if victim!=null and ally_clock<=0 and ally.distance_to(victim.at)<(12 if token==2 else 2.65) and clear_path(ally,victim.at,0.08):
  ally_clock=3.5
  event("echo",ally+Vector3.UP,(victim.at-ally).normalized())
  strike(victim,[19,14,16][token],0.25,false)
  if token==1:hp=minf(maxhp(),hp+3)
  if token==0:stamina=minf(maxsp(),stamina+10)
func configure(data):
 obstacles=data.duplicate()
 for p0 in COLUMNS:obstacles.append(Vector3(p0.x,1.6,p0.z))
func clear_path(start,finish,margin=0.46):
 if fort_active:return fort.line(start,finish)
 if drowned:return tide.line(start,finish)
 if crossing:return exile.line(start,finish)
 if vault>=0:return maze.line(start,finish)
 if home or (not over and start.z< -61 and finish.z< -61):return true
 for c in obstacles:
  var pos=Vector3(c.x,0,c.z)
  if Geometry3D.get_closest_point_to_segment(pos,start,finish).distance_to(pos)<c.y+margin-0.001:return false
 return true
func steer(start,finish):
 if fort_active:return fort.steer(start,finish)
 if drowned:return tide.steer(start,finish)
 if crossing:return exile.steer(start,finish)
 if vault>=0:return maze.route(start,finish)
 var direction=(finish-start).normalized()
 if home or clear_path(start,finish):return direction
 var best=INF
 var waypoint=finish
 for c in obstacles:
  var center=Vector3(c.x,0,c.z)
  var delta=center-start
  var rad=c.y+0.46
  if delta.dot(direction)<0 or delta.length()>best:continue
  if Geometry3D.get_closest_point_to_segment(center,start,finish).distance_to(center)>rad:continue
  best=delta.length()
  var side=direction.rotated(Vector3.UP,PI/2)
  if delta.dot(side)>0:side=-side
  if not rebellion and abs((center+side*(rad+0.45)).x)>15.12:side=-side
  waypoint=center+side*(rad+0.65)
  if (waypoint-start).dot(delta)>0 and best<rad+0.42:
   var tangent=delta.normalized().rotated(Vector3.UP,PI/2)
   if tangent.dot(waypoint-start)<0:tangent=-tangent
   waypoint=start+tangent-delta.normalized()*0.22
 return (waypoint-start).normalized()
var camp=0
var coins=0
var lost=0
var grave=Vector3.ZERO
var lost_zone=-1
var stats=[0,0,0]
var cleared=[false,false,false,false,false]
var verdict=0
var pell=false
var weapon=0
var armor=0
var axe=false
var seen=[]
var reward=false
var marks=[]
func redeemed():return books.size()==6 and verdict==1 and pell
func unlocked(i):
 if i<3:return i==0 or (i==1 and axe) or (i==2 and verdict>0)
 for j in relics:
  if 3+j%5==i:return true
 return false
func scenery():return [0,1,2,0,1][zone]
var books=[]
var chests=[]
var talks=[]
var camps=[]
var time=0.0
var kills=0
var deaths=0
var cycle=0
var style=0
var ending=0
var aid=false
var flame=0
var oath=-1
var at=Vector3.ZERO
var face=Vector3.FORWARD
var pose="idle"
var p=0.0
var length=0.0
var hp=100.0
var stamina=100.0
var fury=0.0
var flasks=4
var dead=false
var inv=0.0
var delay=0.0
var combo=0
var chain=0.0
var foes=[]
var shots=[]
var events=[]
var arena=false
var focus=null
var guarded=0.0
var blocking=false
var stop=0.0
var used=false
var sprinting=false
var road={}
var tides={}
var tide
var drowned=false
var fort_active=false
var keep={}
var fort
var debt=-1
var deeds=[-1,-1,-1,-1]
func pardon(choice):
 if not fort_active or debt not in range(4) or deeds[debt]!=-1 or choice not in [0,1]:return false
 deeds[debt]=choice
 debt=-1
 if choice==0:charms+=1;flasks=potions();hp=maxhp()
 else:coins+=240;stock[0]+=4;stock[1]+=3
 return true
func siege():
 travel(0,1)
 fort_active=true
 respawn()
var seals=[-1,-1,-1,-1,-1]
var sentence=-1
func toll(choice):
 if not drowned or sentence not in range(5) or choice not in [0,1] or seals[sentence]!=-1:return false
 seals[sentence]=choice
 sentence=-1
 if choice==0:charms+=2;hp=maxhp();flasks=potions()
 else:points+=1;coins+=350;fury=100
 return true
func submerge():
 travel(1,1)
 drowned=true
 respawn()
const RESCUES=[3,7,12,14,18,22]
func answer(choice):
 var i=road.get('pending',-1)
 if not crossing or i<0 or i>5 or choice not in [0,1]:return false
 if not road.has('answers'):road.answers={}
 if road.answers.has(i):return false
 road.answers[i]=choice
 road.erase('pending')
 if choice==0:charms+=1;hp=minf(maxhp(),hp+15)
 else:coins+=120;stock[0]+=2
 return true
func resolve_exit(result):
 if not crossing or road.has('ransom') or road.get('bosses',[]).size()!=4 or result not in [0,1,2]:return false
 road.ransom=result
 if result==0:coins+=450
 elif result==1:coins-=mini(350,coins)
 else:points+=2
 return true
var crossing=false
var exile
func begin_exile():
 past=false
 home=false
 crossing=true
 respawn()
var watch={}
var hunts=[]
var sparring=false
func sight():
 if sparring or not arena or foes.is_empty():return
 var e=foes.back()
 var id=-1
 if fort_active:
  if e.get('fort_kind',-1)>=6:id=28+e.fort_kind-6
 elif trial>=0:id=22+trial
 elif crossing and e.has('ex_kind'):id=5+e.ex_kind
 elif drowned and e.has('tide_kind'):id=9+e.tide_kind-6
 elif north and city.current%8==7:id=14+int(city.current/8)
 elif under and hollow.current%3==2:id=18+int(hollow.current/3)
 elif not over and not rebellion and not north and not under and not crossing and not drowned and vault<0 and not home:id=zone
 if id>=0 and id not in hunts:hunts.append(id);hunts.sort()
func elapsed():
 var total=0.0
 for v in watch.values():total+=v
 return total
func record_time(dt,state,film,paused):
 if paused or state in ['title','origins','settings','credits','pause'] or dt<=0:return
 var bucket='menus'
 if film:bucket='cinema'
 elif state=='play':
  if dead:bucket='recovery'
  elif arena or closest(12)!=null:bucket='combat'
  else:bucket='travel'
 elif state in ['read','talk','friend','testimony','orders','report','mercy','rescue','ransom','judgment','verdict','choice','law','decree','pact','reckoning','farewell','smith_voice']:bucket='story'
 watch[bucket]=watch.get(bucket,0.0)+dt
func pack():
 var d={"service":service,"march_id":march_id,"deserters":deserters}
 d['caches']=caches
 d['ford']=ford
 d['procession']=procession
 if rebellion and raid!=null and raid.won:
  d['won_stage']=raid.stage
  if march_id>=0:d['fled']=raid.fled
 d['crossing']=crossing
 d['road']=road
 d['tides']=tides
 d['drowned']=drowned
 d['fort_active']=fort_active
 d['keep']=keep
 d['debt']=debt
 d['deeds']=deeds
 d['seals']=seals
 d['sentence']=sentence
 d['watch']=watch
 d['hunts']=hunts
 for field in LAST_SAVE:d[field]=get(field)
 for field in VOW_SAVE:d[field]=get(field)
 for field in SAVE:d[field]=get(field)
 return d.duplicate(true)
func restore(d):
 hunts=d.get('hunts',[]).duplicate()
 tides=d.get('tides',{})
 drowned=d.get('drowned',false)
 fort_active=d.get('fort_active',false)
 keep=d.get('keep',{})
 debt=d.get('debt',-1)
 deeds=d.get('deeds',[-1,-1,-1,-1])
 seals=d.get('seals',[-1,-1,-1,-1,-1])
 sentence=d.get('sentence',-1)
 watch=d.get('watch',{'legacy':d.get('time',0.0)})
 crossing=d.get('crossing',false)
 road=d.get('road',{})
 caches=d.get('caches',[])
 march_id=d.get('march_id',-1)
 ford=clampi(d.get('ford',-1),-1,12)
 procession=d.get('procession',ford>=0)
 service=d.get('service',[])
 deserters=d.get('deserters',0)
 for field in LAST_SAVE:
  if d.has(field):set(field,d[field])
 for field in VOW_SAVE:
  if d.has(field):set(field,d[field])
 for field in SAVE:
  if d.has(field):set(field,d[field])
 while cleared.size()<5:cleared.append(false)
 for i in 32:
  if i in hunts:continue
  var known=false
  if i<5:known=cleared[i] or i in seen
  elif i<9:known=(i-5)*6+5 in road.get('bosses',[]) or (i-5)*6+5 in road.get('shown',[])
  elif i<14:known=(i-9)*6+5 in tides.get('bosses',[]) or (i-9)*6+5 in tides.get('shown',[])
  elif i<18:known=i-14<laws.size() or (i-14)*8+7 in winter_seen
  elif i<22:known=i-18<judgments.size() or (i-18)*3+2 in after_seen
  elif i<28:known=i-22 in insignia
  else:known=(i-28)*6+5 in keep.get('defeated',[]) or (i-28)*6+5 in keep.get('shown',[])
  if known:hunts.append(i)
 hunts.sort()
 respawn()
 if rebellion and raid!=null and d.get('won_stage') is int:
  raid.won=true
  raid.stage=d.won_stage
  if march_id>=0:raid.fled=d.get('fled',0)
  for enemy_data in foes:enemy_data.hp=0
func maxhp():return 100+stats[0]*18+charms*3+12*skills[0]
func maxsp():return 100+stats[2]*13+10*skills[2]
func potions():return 4+talks.size()+int(compassion()>=4)
func cost():return 100+35*(stats[0]+stats[1]+stats[2])
func upgrade(i):
 if coins<cost() or stats[i]>=15:return false
 coins-=cost()
 stats[i]+=1
 hp=maxhp()
 stamina=maxsp()
 return true
func fresh():travel(0,0)
func travel(z,c):
 var carry_grave=lost>0 and lost_zone==grave_region() and (fort_active or crossing or drowned)
 fort_active=false
 fort=null
 drowned=false
 tide=null
 crossing=false
 exile=null
 north=false
 rebellion=false
 vault=-1
 over=false
 home=false
 zone=z
 camp=c
 if not z*2+c in camps:camps.append(z*2+c)
 respawn()
 if carry_grave:
  lost_zone=grave_region()
  grave=at
func reclaim_closed_mission():
 if lost>0 and lost_zone==grave_region():
  coins+=lost
  lost=0
  lost_zone=-1
func respawn():
 reset_sword()
 cooldowns=[0.0,0.0,0.0]
 magic_queue.clear()
 ward=0
 hunting=false
 tech_cd=0
 raid=null
 mounted=false
 wild_id=-1
 gallop=0
 rage=0
 ally_enemy=null
 ally_clock=1
 at=Vector3(0,0,6 if camp==0 else -68)
 face=Vector3.FORWARD
 dead=false
 hp=maxhp()
 stamina=maxsp()
 fury=0
 flasks=potions()
 inv=1
 pose="idle"
 length=0
 p=0
 stop=0
 delay=0
 arena=false
 focus=null
 blocking=false
 foes.clear()
 marks.clear()
 shots.clear()
 events.clear()
 ally=at+Vector3.RIGHT*1.2
 if fort_active:
  obstacles.clear()
  fort=load('res://fortress.gd').new(self)
  ally=at+Vector3.RIGHT
  return
 if drowned:
  obstacles.clear()
  tide=load('res://tide.gd').new(self)
  var reefs=[]
  for i in 30:reefs.append(load('res://shoals.gd').solids(i))
  tide.install_cover(reefs)
  ally=at+Vector3.RIGHT
  return
 if crossing:
  obstacles.clear()
  exile=load('res://exile.gd').new(self)
  var layout=[]
  for sector in 24:layout.append(load('res://wreckage.gd').solids(sector))
  exile.install_cover(layout)
  ally=at+Vector3.RIGHT
  return
 if trial>=0:
  obstacles.clear()
  at=Vector3.BACK*10
  ally=at+Vector3.RIGHT
  trial_clock=3
  if not pending_oath:
   arena=true
   spawn([3,6,4,7,5,3][trial],Vector3.ZERO)
   focus=foes.back()
   focus.hp=(1200+trial*155)*(1+cycle*0.32)
   focus.cap=focus.hp
  return
 if under:
  obstacles.clear()
  hollow=preload("res://underworld.gd").new(self)
  at=hollow.flat(mirror_fire)+Vector3.BACK*8
  ally=at+Vector3.RIGHT
  return
 if north:
  obstacles.clear()
  city=preload("res://winter.gd").new()
  at=city.flat(snow_camp)+Vector3.BACK*12
  ally=at+Vector3.RIGHT
  city.current=snow_camp
  return
 if rebellion:
  obstacles.clear()
  if ford>=0:
   raid=preload('res://flight.gd').new(self) if ford>=8 else preload('res://breach.gd').new(self)
   return
  raid=preload('res://companystate.gd').new(self) if march_id>=0 else preload("res://sortie.gd").new(self)
  return
 if vault>=0:
  obstacles.clear()
  maze=preload("res://maze.gd").new(vault,vault in keys)
  if not maps.has(vault):maps[vault]={}
  maze.visited=maps[vault]
  at=Vector3.ZERO
  ally=Vector3.RIGHT
  for c in maze.encounters:spawn(posmod(c.x+c.y+vault,3),maze.pos(c))
  if vault not in slain:spawn([3,4,6,7][vault%4],maze.pos(maze.sanctum))
  return
 if over:
  obstacles.clear()
  at=site(posted)+Vector3.BACK*7
  ally=at+Vector3.RIGHT
  return
 if home:
  at=Vector3(0,0,8)
  return
 var layouts=[[[0,0,-9],[1,10,-19],[0,-10,-25],[0,-3,-32],[2,5,-42],[1,-6,-48],[0,11,-55],[1,2,-58]],[[1,2,-10],[2,-8,-20],[0,8,-26],[1,-4,-33],[2,10,-39],[0,-10,-45],[2,1,-52],[1,9,-56],[1,-10,-58]],[[0,-3,-9],[2,6,-16],[1,-10,-23],[1,10,-25],[0,1,-32],[2,-9,-40],[0,7,-46],[1,-2,-49],[1,10,-56],[2,-10,-58]]]
 layouts.append([[2,7,-10],[0,-4,-13],[0,11,-22],[1,-9,-25],[2,-1,-31],[1,6,-42],[0,-7,-40],[0,-10,-55],[2,11,-53]])
 layouts.append([[1,1,-10],[1,-9,-17],[2,10,-18],[0,-1,-29],[1,12,-34],[0,3,-42],[1,-11,-47],[2,10,-52],[0,-2,-56]])
 for a in layouts[zone]:spawn(a[0],Vector3(a[1],0,a[2]))
 if not cleared[zone]:spawn(zone+3,Vector3(0,0,-97))
 if zone==2 and not cleared[2]:
  var god=foes.back()
  god.crown=1
  god.cap=roundf(3500*(1+cycle*0.33))
  god.hp=god.cap
  god.toll=5.0
  god.alms=seals.count(0)+int(service.count(0)/2)
func bell_stage():
 if not arena or foes.is_empty():return 0
 return foes.back().get('crown',0)
func toll_circle(e,dt):
 e.toll-=dt
 if e.toll>0:return
 e.toll=[0,6.0,4.8,3.9][e.crown]
 var origin=at
 var spacing=3.5 if e.crown<3 else 2.9
 for j in range(-e.crown,e.crown+1):
  var offset=Vector3.RIGHT.rotated(Vector3.UP,PI*0.25*(e.turn%4))*j*spacing
  marks.append({'at':bounded(origin+offset,true),'owner':e,'life':1.16+0.14*abs(j),'radius':1.95})
 if e.alms>0:
  e.alms-=1
  hp=minf(maxhp(),hp+9)
  event('heal',at)
func spawn(k,pos):
 var life=[92,67,69,720,1060,1590,1340,880][k]*(1+cycle*0.33)*(1 if k>=3 else 1+[0,1,2,2,1][zone]*0.23)
 foes.append({"at":pos,"home":pos,"k":k,"hp":life,"cap":life,"face":Vector3.BACK,"pose":"idle","p":0.0,"timer":0.0,"len":1.0,"hate":false,"phase":false,"move":"cut","turn":0,"reach":0.0,"flash":0.0,"poise":0.0,"aim":pos})
func grave_region():
 if ford>=0:return -900
 if fort_active:return -800
 if drowned:return -700
 if crossing:return -600
 if march_id>=0:return -500-march_id
 if trial>=0:return -400-trial
 return -300 if under else -200 if north else -100-decisions.size() if rebellion else -10-vault if vault>=0 else (-2 if over else zone)
func die():
 if dead:return
 dead=true
 deaths+=1
 grave=at
 lost=coins
 lost_zone=grave_region()
 coins=0
 hp=0
 act("dead",1.2)
 event("death",at)
func recover():
 if lost>0 and lost_zone==grave_region() and grave.distance_to(at)<3:
  coins+=lost
  lost=0
  return true
 return false
func event(id,pos,d=Vector3.FORWARD):events.append([id,pos,d])
func closest(dist,exclude=null):
 var result=null
 for e in foes:
  if e.hp<=0 or e==exclude or (arena and e.k<3):continue
  var r=at.distance_to(e.at)
  if r<dist:
   result=e
   dist=r
 return result
func danger():
 for e in foes:
  if e.pose=="wind" and e.timer<0.25 and at.distance_to(e.at)<e.reach+1:return true
 for m in marks:
  if m.life<0.29 and m.at.distance_to(at)<m.radius:return true
 for s in shots:
  if s.at.distance_to(at)<2.8:return true
 return false
func bounded(pos,enemy=false):
 if fort_active:return fort.bound(pos)
 if sparring:return pos.limit_length(18.0)
 if drowned:return tide.bound(pos)
 if crossing:return exile.bound(pos)
 if trial>=0:return pos.limit_length(21.5)
 if under:return hollow.bound(self,pos,enemy)
 if north:return city.limit(self,pos,enemy)
 if vault>=0:return maze.clamp_point(pos,arena and not enemy)
 if ford>=0:
  if ford>=8:
   pos.z=clampf(pos.z,[-1,-12,-20,-37,-39][ford-8],40)
   pos.x=clampf(pos.x,-5,5)
   return overbound(pos,true)
  var stop_line=[20,18,-5,-26,-25,-30,-40,-40][ford]
  pos.z=clampf(pos.z,stop_line,40)
  pos.x=clampf(pos.x,-6,6)
  return overbound(pos,true)
 if rebellion:return overbound(pos.limit_length(41.5),true)
 if over:return overbound(pos,enemy)
 if home:
  if pos.length()<2.1:return pos.normalized()*2.1 if pos.length()>0 else Vector3.BACK*2.1
  return pos.limit_length(19.6)
 pos.x=clampf(pos.x,-15.25,15.25)
 pos.z=clampf(pos.z,-109,-78 if arena and not enemy else 9)
 for c in obstacles:
  var center=Vector3(c.x,0,c.z)
  var v=pos-center
  if v.length()<c.y+0.46:pos=center+(v.normalized() if v.length()>0 else Vector3.RIGHT)*(c.y+0.46)
 pos.x=clampf(pos.x,-15.25,15.25)
 return pos
const Sword=preload('res://sword_yard.gd')
var sword_route=''
var sword_beat=''
var sword_queue=''
var sword_grace=0.0
func reset_sword():
 sword_route='';sword_beat='';sword_queue='';sword_grace=0.0
func begin_sword(edge,aim):
 var route=sword_route+edge
 if not Sword.ROUTES.has(route):route=Sword.EXIT_ROUTE[sword_beat][int(edge=='H')] if Sword.EXIT_ROUTE.has(sword_beat) else edge
 var beat=Sword.ROUTES[route];var data=Sword.BEATS[beat]
 if stamina<data[2]:reset_sword();return
 sword_route=route;sword_beat=beat;sword_queue='';sword_grace=Sword.GRACE
 if aim.length()>0.1:face=aim.normalized()
 var kind='heavy' if beat in Sword.HEAVIES else 'light'
 act(kind,float(data[1])/60.0*[1.0,0.76,0.94][style]*weapon_delay());spend(data[2]);event(kind+'_s',at,face)
func act(s,d):
 if s not in ['light','heavy']:reset_sword()
 pose=s
 length=d
 p=0
 used=true
func spend(n):
 stamina=maxf(0,stamina-n)
 delay=0.56
func tick(dt,motion,aim,a,guard,run,edge=true):
 events.clear()
 used=false
 if dead:
  p=minf(1,p+dt/1.2)
  return
 if stop>0:
  stop-=dt
  return
 time+=dt
 spells(dt)
 if trial>=0:rite_tick(dt)
 if a.begins_with('sign'):mounted=false
 if rage>0:
  rage=maxf(0,rage-dt)
  hp=maxf(1,hp-dt*3.8)
  stamina=minf(maxsp(),stamina+dt*31)
 rune_cd-=dt
 tech_cd=maxf(0,tech_cd-dt)
 if mounted and a in ["roll","heavy","light","cast","rage","art"]:mounted=false
 if home and a!="roll":a=""
 if a=="rage" and fury>=100 and rage<=0:
  rage=7.5
  fury=0
  used=true
  event("frenzy",at,face)
 delay-=dt
 inv-=dt
 chain-=dt
 if focus!=null and (focus.hp<=0 or at.distance_to(focus.at)>28):focus=null
 if length>0 and p>=1:length=0
 if weapon!=0 and sword_route!='':reset_sword()
 var active=weapon==0 and sword_beat!='' and pose in ['light','heavy']
 if active and length>0 and edge and a in ['light','heavy'] and not home:
  if sword_queue=='':sword_queue='H' if a=='heavy' else 'L'
  used=true
 if active and sword_queue!='' and not home:
  var cross_type=(sword_beat in Sword.HEAVIES)!=(sword_queue=='H')
  if length==0 or (cross_type and p*Sword.BEATS[sword_beat][1]+0.0001>=Sword.LINK_TICK[sword_beat]):
   begin_sword(sword_queue,aim);a=''
 if length==0 and sword_route!='':
  sword_grace-=dt
  if sword_grace<=0 or guard or home:reset_sword()
 var free=length==0
 if free and aim.length()>0.1:face=aim.normalized()
 if guard and not blocking:guarded=0.21
 guarded-=dt
 blocking=free and guard and stamina>3
 if a=="roll" and stamina>=21 and (free or (pose in ["light","heavy"] and p>0.62)):
  if motion.length()>0:face=motion.normalized()
  act("roll",0.52)
  spend(21)
  inv=0.355
  event("roll",at,face)
 elif free:
  if weapon==0 and a in ["light","heavy"]:
   begin_sword("H" if a=="heavy" else "L",aim)
  elif a in ["light","heavy"] and stamina>=(16 if a=="light" else 29):
   combo=(combo+1)%3 if chain>0 else 0
   chain=1.15
   act(a,(0.48 if a=="light" else 0.91)*[1.0,0.76,0.94][style]*weapon_delay())
   spend(16 if a=="light" else 29)
   event(a+"_s",at,face)
  elif a.begins_with('sign'):cast_sign(int(a.right(1)))
  elif a=="art" and tech_cd<=0 and stamina>=36:
   art_id=weapon
   act("art",[1.1,0.95,0.76,0.64,0.83,1.1,0.96,1.37][art_id])
   tech_cd=[10,9,10,8,9,10,11,13][art_id]
   spend(36)
   inv=length*0.57
   event("heavy_s",at,face)
  elif a=="drink" and flasks>0 and hp<maxhp():act("drink",0.94)
  elif a=="cast" and fury>=100:
   act("cast",1.08)
   fury=0
   inv=1.2
 var speed=Vector3.ZERO
 sprinting=false
 if length>0:
  blocking=false
  var before=p
  p=minf(1,p+dt/length*(1.3 if rage>0 else 1.0))
  if pose=="roll":speed=face*(11.5-8*p)
  if pose=="art" and before<0.5 and p>=0.5:art_hit()
  if pose=="art" and art_id==4 and p>=0.5 and p<0.86:speed=face*19.0
  if pose in ["light","heavy"] and p<0.52:speed=face*2.4
  var dancer=weapon==0 and sword_beat!='' and pose in ['light','heavy']
  var beat=Sword.BEATS[sword_beat] if dancer else []
  var contact=float(beat[0])/beat[1] if dancer else .44
  if dancer:
   var step=(minf(p,contact)-minf(before,contact))/contact
   if sword_beat in ['return_cut','diagonal','turn','sweep']:step=p-before+.38*(sin(TAU*(p-.1))-sin(TAU*(before-.1)))/TAU
   speed=face*Sword.STRIDE[sword_beat]*step/dt
  if before<contact and p>=contact:
   if pose=="drink":
    flasks-=1
    hp=minf(maxhp(),hp+maxhp()*0.58)
    event("heal",at)
   elif pose in ["light","heavy","cast"]:
    event(pose,at,face)
    for e in foes:
     var delta=e.at-at
     var range_hit=[0.0,-0.17,0.27,-0.15,0.8,0.25,0.6,-0.12][weapon]+(3.05 if pose=="light" else 3.6)+(0.8 if e.k>=3 else 0.0)
     if dancer:range_hit=beat[4]+(.8 if e.k>=3 else 0.0)
     if e.hp<=0 or not clear_path(at,e.at,0.0):continue
     if pose=="cast" and delta.length()<6.5:
      strike(e,137+stats[1]*10,2)
     elif pose!="cast" and delta.length()<range_hit and (delta.normalized().dot(face)>(cos(deg_to_rad(beat[5])) if dancer else 0.04) or delta.length()<1.1):
      var dmg=(38 if pose=="light" else 81)*(1.0+stats[1]*0.115+flame*0.15)*[1.0,0.81,0.92][style]*weapon_power()
      if dancer:dmg*=float(beat[3])*(1.8 if pose=='light' else 1.6)/(38 if pose=='light' else 81)
      elif combo==2:dmg*=1.32
      if not e.hate or (delta.normalized().dot(e.face)>0.75 and e.k<3):dmg*=1.65
      strike(e,dmg*(1.45 if rage>0 else 1.0),1 if pose=="light" else 2)
      if dancer:
       stop=.008 if pose=='light' else .072
       if e.k<3 and e.hp>0:
        if sword_beat=='rise':e.air=maxf(.01,e.get('air',0));e.vy=7.8;switch(e,'hurt',.95)
        elif sword_beat=='slam':
         e.vy=-15.0 if e.get('air',0)>0 else 0.0;switch(e,'hurt',.88)
 else:
  sprinting=run and not blocking and motion.length()>0 and stamina>5
  if sprinting:spend(dt*11)
  speed=motion*(2.6 if blocking else (8.8 if sprinting else 5.55))
  pose="block" if blocking else ("run" if motion.length()>0 else "idle")
  p=fmod(time*(1.9 if sprinting else 1.32),1.0)
 if delay<=0:stamina=minf(maxsp(),stamina+dt*(14 if blocking else 36))
 if mounted:
  gallop=move_toward(gallop,(26.0 if run else 16.0) if motion.length()>0 else 0.0,dt*35)
  speed=motion*gallop
  stamina=maxsp()
 at=bounded(at+speed*dt)
 if fort_active:fort.tick(self,dt)
 elif drowned:tide.tick(self,dt)
 elif crossing:exile.tick(self,dt)
 elif under:hollow.tick(self,dt)
 elif north:city.tick(self,dt)
 elif rebellion:raid.advance(self,dt)
 elif vault>=0:
  maze.mark(at)
  if at.z< -109 and not arena and vault not in slain:
   arena=true
   event("roar",at)
 elif trial<0 and not over and not arena and not cleared[zone] and at.z< -79:
  arena=true
  event("roar",at)
 sight()
 escort(dt)
 for e in foes:
  if dead:break
  enemy(e,dt)
 for m in marks.duplicate():
  if dead:break
  m.life-=dt
  if m.life<=0:
   marks.erase(m)
   event("rupture",m.at)
   if at.distance_to(m.at)<m.radius:hurt(m.owner,25,(m.at-at).normalized())
 for s in shots.duplicate():
  s.at+=s.v*dt
  s.life-=dt
  if s.life<=0 or bounded(s.at,true).distance_to(s.at)>0.12:shots.erase(s)
  elif s.at.distance_to(at)<0.78:
   hurt(s.owner,17,-s.v.normalized())
   shots.erase(s)
func strike(e,dmg,force,enchant=true):
 if e.hp<=0:return
 if enchant:infuse(e,inlays[weapon])
 if decisions.size()>=4:dmg*=1.0+0.023*decisions.count(1)
 if rune==1 and hp<maxhp()*0.5:dmg*=1.35
 if rune==3 and force>=2:dmg*=1.18
 e.hp-=dmg*(1.25 if oath==2 else 1.0)*(1+0.085*skills[1]+0.03*prayers.count(1))
 if e.has('crown') and e.crown<3:
  var gate=e.cap*(0.49 if e.crown==1 else 0.21)
  if e.hp<=gate:
   e.hp=gate
   e.crown+=1
   e.toll=2.8
   e.turn=0
   marks.clear()
   shots.clear()
   if e.crown==2:
    e.phase=true
    event('laststand',e.at)
   else:event('roar',e.at)
 e.flash=0.13
 e.hate=true
 e.poise+=force
 fury=minf(100,fury+(17 if style==2 else 10)+(3+int(relic/4) if relic>=0 and relic%4==3 else 0))
 event("hit",e.at+Vector3.UP*(1.6 if e.k>=3 else 1),face)
 stop=0.05 if force>=2 else 0.028
 if e.hp<=0:
  kills+=1
  if kills%14==0 or e.k>=3:points+=1
  coins+=skills[3]*(35 if e.k>=3 else 6)
  stock[e.k%4]+=1 if e.k<3 else 4
  if kills%4==0:stock[3]+=1
  coins+=roundi([46,35,52,350,480,700,560,410][e.k]*(1+0.2*cycle))
  if oath==1 or rune==2:hp=minf(maxhp(),hp+(23 if rune==2 else 12))
  switch(e,"dead",1.25)
  event("kill",e.at+Vector3.UP,face)
  if e.k>=3:
   if not fort_active and not drowned and not crossing and march_id<0 and token>=0 and token not in kept:kept.append(token)
   if fort_active:
    var lord=e.fort_kind-6
    if deeds[lord]<0:debt=lord;event('fort_choice',at)
   elif drowned:
    var king=e.tide_kind-6
    if seals[king]<0:sentence=king;event('tide_choice',at)
   elif trial>=0:pending_oath=true;event('sanction',at)
   elif crossing or rebellion or north or under:pass
   elif vault>=0:slain.append(vault)
   elif hunting:
    recovered.append(chapter())
    hunting=false
   elif over:
    if wild_id not in conquered:conquered.append(wild_id)
    rune=wild_id
   else:cleared[zone]=true
   arena=false
   shots.clear()
   marks.clear()
   if not fort_active and not drowned and not crossing and trial<0 and not rebellion and not north and not under:event("victory",e.at)
 elif force>=4 or e.poise>=(8 if e.k>=3 else 2):
  e.poise=0
  switch(e,"hurt",1.25 if force>=4 else 0.53)
func hurt(e,amount,dir):
 if inv>0 or dead:return
 if ford>=0:amount*=0.55
 if ward>0:
  amount*=0.22 if order_id==0 else 0.44
  if order_id==2:e.ice=2.0
  if order_id==4 and e.hp>0:strike(e,15,0,false)
 if rune==0 and rune_cd<=0:
  rune_cd=28.0
  event("parry",at+Vector3.UP,face)
  return
 if blocking and face.dot(dir)>-0.15:
  if guarded>0:
   event("parry",at+Vector3.UP,face)
   inv=0.48
   fury=minf(100,fury+30)
   if e.at.distance_to(at)<6.5:strike(e,75+stats[1]*7,4)
   return
  if stamina>=amount:
   spend(amount)
   event("block",at+Vector3.UP,face)
   inv=0.29
   return
  spend(1000)
 hp-=amount*(1+0.22*cycle)*(0.65 if aid else 1.0)*(0.82 if oath==0 else 1.0)*[1.0,0.91,0.84][armor]*(0.9-0.03*int(relic/4) if relic>=0 and relic%4==2 else 1.0)
 inv=0.6
 fury=minf(100,fury+12)
 event("hurt",at+Vector3.UP,dir)
 magic_queue.clear()
 if hp<=0:die()
 else:act("hurt",0.36)
func switch(e,s,d):
 e.pose=s
 e.len=d
 e.timer=d
 e.p=0
func enemy(e,dt):
 if e.get('air',0)>0:
  e.vy-=14.0*dt;e.air=maxf(0,e.air+e.vy*dt)
  if e.air>0 and e.hp>0:e.p=.35;return
  if e.air==0:e.vy=0.
 if ford==0 and not raid.moved and raid.age<5:return
 if ford==4 and raid.age<e.get('release_at',0) and e.hp==e.cap:return
 if e.hp>0 and e.get('ice',0)>0:
  e.ice-=dt
  dt*=0.63
 if e.hp>0 and e.get('burning',0)>0:
  e.burning-=dt
  e.next_burn-=dt
  if e.next_burn<=0:
   e.next_burn+=0.5
   strike(e,6.0,0,false)
 e.timer-=dt
 e.p=clampf(1-e.timer/e.len,0,1)
 e.flash-=dt
 if e.hp<=0:return
 var boss=e.k>=3
 var delta=at-e.at
 var dist=delta.length()
 if vault>=0 and not boss and (dist>18 or (not e.hate and not maze.line(e.at,at))):return
 var dir=delta.normalized()
 if dist<(1.68 if boss else 0.94) and pose!="roll":at=bounded(e.at+dir*(1.68 if boss else 0.94))
 if (boss and not arena) or (not boss and arena):return
 if dist<([11,13,15,26,26,26,26,26][e.k]) or boss:e.hate=true
 if not e.hate:return
 if dist>24 and not boss and not rebellion:
  e.hate=false
  e.at=e.home
  e.hp=e.cap
  switch(e,"idle",0.3)
  return
 if e.has('crown'):toll_circle(e,dt)
 if boss and not e.has('crown') and not e.phase and e.hp<e.cap*0.5:
  e.phase=true
  event("roar",e.at)
 if e.pose=="wind":
  if e.p<0.5:e.face=dir
  if e.timer>0:return
  switch(e,"strike",0.45)
  if e.move=="burial":
   var count=6 if e.phase else 4
   for i in count:
    var spot=bounded(at+Vector3.RIGHT.rotated(Vector3.UP,float(i)*2.39)*i*1.45,true)
    marks.append({"at":spot,"life":0.88+0.16*i,"radius":2.65,"owner":e})
  elif e.move=="bolt":
   for angle in ([-0.34,-0.17,0,0.17,0.34] if boss else [0]):
    shots.append({"at":e.at,"v":e.face.rotated(Vector3.UP,angle)*11,"life":2.9,"owner":e})
   event("bolt",e.at+Vector3.UP,e.face)
  else:
   if not clear_path(e.at,at,0.0):return
   if e.move=="rush":e.at=bounded(e.at+e.face*minf(5,maxf(0,dist-1.25)),true)
   if e.move=="slam":event("slam",e.at,e.face)
   else:event("enemy",e.at,e.face)
   if dist<e.reach and (dir.dot(e.face)>0.22 or e.move=="slam"):hurt(e,[19,16,13,31,28,35,26,32][e.k],-dir)
  return
 if e.timer>0:return
 if e.pose=="strike":
  switch(e,"idle",0.10 if e.k==6 and e.turn%3!=0 else (0.35 if e.phase else 0.67))
  return
 e.face=dir
 var patterns=[["cut"],["rush"],["bolt"],["rush","cut","slam","cut"],["bolt","cut","bolt","slam"],["rush","slam","bolt","cut","burial"],["rush","cut","cut","slam","rush","bolt"],["burial","rush","slam","burial","bolt"]][e.k]
 if e.has('crown'):
  patterns=[[],['cut','rush','slam','bolt'],['burial','rush','bolt','cut','slam'],['rush','slam','rush','burial','bolt','cut']][e.crown]
 if boss and vault>=0:
  var cadence=[['cut','rush','cut','slam'],['bolt','rush','bolt','cut'],['rush','cut','cut','bolt'],['slam','cut','burial','rush']][vault%4].duplicate()
  var school=int(vault/4)
  cadence.insert(1,['cut','bolt','rush','burial'][school])
  if e.phase:cadence.insert(3,['rush','burial','slam','bolt'][school])
  patterns=cadence
 if boss and over:
  patterns=[["rush","burial","cut","rush","slam"],["bolt","rush","bolt","slam","burial"],["burial","slam","burial","bolt","cut"],["rush","rush","burial","slam","bolt","burial"]][wild_id]
 e.move=patterns[e.turn%patterns.size()]
 e.reach={"cut":3.9 if boss else 2.45,"rush":7.1 if boss else 4.2,"slam":6.0,"burial":22.0,"bolt":17.0}[e.move]
 if dist<e.reach-0.43 and clear_path(e.at,at,0.08):
  e.turn+=1
  switch(e,"wind",({"rush":0.83,"slam":1.15,"cut":0.7,"bolt":0.94,"burial":0.56}[e.move])*(0.76 if e.phase else 1.0))
 else:
  e.pose="run"
  e.p=fmod(time*1.34,1.0)
  var move=steer(e.at,raid.target_for(e,at) if rebellion else at)
  for other in foes:
   if other!=e and other.hp>0 and other.at.distance_to(e.at)<1.5:move+=(e.at-other.at).normalized()*0.74
  e.at=bounded(e.at+move.normalized()*dt*[2.8,5.2,2.1,3.6,3.1,4.0,5.7,3.8][e.k],true)