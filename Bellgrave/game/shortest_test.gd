extends 'res://rebel_test.gd'
# As in whole.gd, drive the real scene and simulation. Stop at the first credits.
# Run in an isolated clone: testing redirects even shutdown to test_run.sav.
var frames := 0
var running := true
var last_frame := 0
var last_time := 0.0

func split(label):
 print('SPLIT %s active=%.3f tick_seconds=%.3f total=%.3f kills=%d hp=%d' % [label,w.time-last_time,(frames-last_frame)/60.0,w.time,w.kills,w.hp])
 last_frame=frames
 last_time=w.time

func step(move,aim,a):
 if failed:return
 if not check(m.mode=='play' and not w.dead,'tick outside play'):return
 frames+=1
 # Hold sprint while travelling, reserving stamina for combat.
 if w.stamina<32:running=false
 elif w.stamina>=w.maxsp()-1:running=true
 w.tick(1.0/60,move,aim,a,false,running and a=='' and w.closest(8)==null)
 m.consume()
 if m.mode in ['duel','laststand']:m.press(KEY_ESCAPE)
 if m.mode=='judgment':m.press(KEY_1);m.press(KEY_ESCAPE)

func combat(dest,foe):
 var dist=w.at.distance_to(dest)
 var action=''
 if w.hp<w.maxhp()*0.52 and w.flasks:action='drink'
 elif w.danger():action='roll'
 elif foe!=null and dist<4 and w.tech_cd<=0:action='art'
 elif foe!=null and dist<6 and w.fury==100:action='cast'
 elif foe!=null and dist<3.22:action='heavy'
 var moving=foe==null or dist>2.5 or not w.clear_path(w.at,dest,0)
 step(w.steer(w.at,dest) if moving else Vector3.ZERO,w.at.direction_to(dest),action)

func company():
 for mission in 6:
  if not walk(15):return false
  if not check(m.mode=='march' and w.march_id==mission,'company opening'):return false
  m.press(KEY_ESCAPE)
  if not check(m.mode=='orders','company orders'):return false
  m.press(KEY_ESCAPE)
  for t in 36000:
   if w.dead or failed or w.raid.won:break
   if w.raid.can_use(w):m.press(KEY_E)
   if w.raid.won:break
   var foe=w.closest(100)
   combat(foe.at if foe!=null else w.raid.goal,foe)
   if t%120==0:await process_frame
  if not check(m.mode=='verdict' and w.raid.won,'company verdict '+str(mission)):return false
  m.press(KEY_1 if mission%2==0 else KEY_2)
  if not check(w.home and w.service.size()==mission+1 and m.mode=='read','camp return'):return false
  m.press(KEY_ESCAPE)
  split('Company '+str(mission+1))
 if not walk(15):return false
 if not check(m.mode=='triumph','triumph'):return false
 m.press(KEY_ESCAPE)
 if not check(m.mode=='night','betrayal'):return false
 m.press(KEY_ESCAPE)
 return check(w.crossing,'capital entry')

func destination(area):
 if area.fight>=0:return area.guide(w)
 if w.crossing:
  # The locks require all district tasks, but not the fires or caches.
  for i in area.ROUTE:
   if area._done(i):continue
   var here=area._near(w.at)
   var target=area.points[area._step(here,i)]
   if here==i and i in w.road.clear and i in area.TASKS:target=area._task(i)
   return area._waypoint(w.at,target)
  return area._waypoint(w.at,area.points[23]+Vector3.FORWARD*19)
 if w.fort_active:
  # Follow the player objective, not the explorer tour of prison cells.
  var item=area._goal(false)
  var target=area.points[item[0]] if item[1]<0 else area._site(item[0],item[1])
  return area._waypoint(w.at,target)
 # Only diver 14 is a lock. Avoid optional crew, bells and salvage.
 for row in area.BOSSES.size():
  var lord=area.BOSSES[row]
  if lord in w.tides.bosses:continue
  for i in area.LOCKS[row]:
   if i in w.tides.wheels or i in w.tides.divers:continue
   var target=area.points[i]
   if i in w.tides.clear:target+=area.CREW[i] if i in area.CREW else area.WHEELS[i]
   return area._way(w.at,target)
  return area._way(w.at,area.points[lord])
 return area._way(w.at,area._exit())

func region(area,label):
 var visited=[]
 for t in 420000:
  if m.mode in ['awakening','orders','cityking','dawn','writ','creditor','settlement','seaking','pearlend','pearldoor']:m.press(KEY_ESCAPE)
  if m.mode=='rescue':m.press(KEY_1)
  if m.mode=='ransom':m.press(KEY_1);continue
  if m.mode in ['debt','toll','camp']:m.press(KEY_1)
  if m.mode=='read':m.press(KEY_ESCAPE)
  if w.dead or failed:break
  if not (w.crossing or w.fort_active or w.drowned):
   print(label,' visited ',visited)
   split(label)
   return true
  if area.current not in visited:visited.append(area.current)
  var goal=destination(area)
  var foe=w.closest(32)
  if foe!=null and area.line(w.at,foe.at):goal=foe.at
  if foe==null and goal.distance_to(w.at)<2 and t%12==0:
   m.press(KEY_E)
   continue
  combat(goal,foe)
  if t%120==0:await process_frame
 print('STALL ',label,' ',visited,' ',area.objective(w),' ',destination(area),' ',area.hint(w))
 return check(false,label)

func journey():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 w=m.w
 if not check(m.slots.testing and m.mode=='title','QA slots'):return
 m.press(KEY_ENTER)
 if not check(m.mode=='origins','new game'):return
 m.press(KEY_ENTER)
 m.press(KEY_ESCAPE)
 w=m.w
 if not check(w.time==0 and w.service.is_empty() and not w.ending,'fresh start'):return
 if not await company():return
 split('Betrayal')
 if not await region(w.exile,'Capital'):return
 for z in 3:
  if not check(w.zone==z,'road '+str(z)):return
  # Spend earned ash at the starting fire, no extra encounters.
  if w.stats[2]<15:
   if not walk(0):return
   if not check(m.mode=='camp','road fire'):return
   for purchase in 18:
    if w.coins<w.cost() or w.stats[1]>=15:break
    m.press(KEY_2 if w.stats[0]<3 else KEY_3)
   for temper in 5:
    if w.flame>=5 or w.coins<180+w.flame*120:break
    m.press(KEY_5)
   for endurance in 15:
    if w.coins<w.cost() or w.stats[2]>=15:break
    m.press(KEY_4)
   m.press(KEY_1)
   print('Road stats ',w.stats,' blade ',w.flame,' ash ',w.coins)
  for t in 16000:
   if w.dead or failed or w.cleared[z]:break
   var foe=w.closest(1000)
   if foe==null:break
   combat(foe.at,foe)
   if t%90==0:await process_frame
  if not check(not w.dead and w.cleared[z],'boss '+str(z)):return
  if not walk(4):return
  split(['Crossing','Abbey','Halwen'][z])
  if z==0:
   if not check(m.mode=='enlist','rebellion offer'):return
   m.press(KEY_2)
   if not check(w.fort_active,'fortress entry'):return
   if not await region(w.fort,'Fortress'):return
  elif z==1:
   if not check(w.drowned,'sea entry'):return
   if not await region(w.tide,'Undertow'):return
 if not check(m.mode=='choice','crown choice'):return
 m.press(KEY_1)
 m.press(KEY_ESCAPE)
 print('Rescue answers ',w.road.get('answers',{}),' freed ',w.keep.freed,' divers ',w.tides.divers,' deeds ',w.deeds,' seals ',w.seals)
 if not check(m.mode=='credits' and w.ending==1 and not w.under,'normal credits'):return
 if not check(w.keep.passed and w.tides.escaped and -1 not in w.deeds and -1 not in w.seals,'mandatory judgments'):return
 if not check(w.decisions.is_empty() and not w.cleared[3] and not w.cleared[4] and w.keep.freed.is_empty() and w.tides.divers==[14],'optional route'):return
 print('PASS shortest normal credits A: %.3f active seconds, %d ticks (%.3fs including hit-stop), %d kills' % [w.time,frames,frames/60.0,w.kills])
 m.shutdown()
