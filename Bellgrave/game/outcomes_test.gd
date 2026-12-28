extends 'res://rebel_test.gd'
# Rendered, batched 60 Hz simulation. Inherit only the movement/combat driver,
# not the rebellion itinerary. Run with isolated user data (test_run.sav).
var started:int
var draws:=0

func render_sample():
 await process_frame
 await RenderingServer.frame_post_draw
 draws+=1

func rest():
 for i in 20:
  if w.coins<w.cost():break
  m.press(KEY_2 if i%3==0 else KEY_3)
 m.press(KEY_1)

func company():
 if not walk(14):return false
 m.press(KEY_ESCAPE)
 m.press(KEY_1)
 for mission in 6:
  if not walk(15):return false
  if not check(m.mode=='march' and w.march_id==mission,'march'):return false
  await render_sample()
  m.press(KEY_ESCAPE)
  if not check(m.mode=='orders','orders'):return false
  m.press(KEY_ESCAPE)
  for t in 36000:
   if w.dead or w.raid.won:break
   if w.raid.can_use(w):m.press(KEY_E)
   if w.raid.won:break
   var foe=w.closest(100)
   var goal=w.raid.goal if foe==null else foe.at
   var d=goal-w.at
   var action=''
   if w.hp<48 and w.flasks:action='drink'
   elif w.danger():action='roll'
   elif w.fury==100 and d.length()<6:action='cast'
   elif d.length()<3.2:action='heavy'
   step(w.steer(w.at,goal) if d.length()>2.4 or not w.clear_path(w.at,goal,0) else Vector3.ZERO,d.normalized(),action)
   if t%90==0:await render_sample()
  if not check(m.mode=='verdict' and w.raid.won,'verdict'):return false
  m.press(KEY_2 if mission%2==0 else KEY_1)
  if not check(w.home and m.mode=='read' and w.service.size()==mission+1,'return'):return false
  m.press(KEY_ESCAPE)
  print('SERVICE ',w.service,' ',w.time)
 if not walk(15):return false
 if not check(m.mode=='triumph' and w.service==[1,0,1,0,1,0],'alternate vows'):return false
 await render_sample()
 m.press(KEY_ESCAPE)
 if not check(m.mode=='night','betrayal'):return false
 m.press(KEY_ESCAPE)
 return check(w.crossing,'capital entry')

func traverse(region):
 var seen=[]
 for t in 420000:
  if m.mode in ['awakening','orders','cityking','dawn','writ','creditor','settlement','seaking','pearlend','pearldoor']:m.press(KEY_ESCAPE)
  match m.mode:
   'rescue':m.press(KEY_2)
   'ransom':m.press(KEY_1);continue
   'camp':rest()
   'debt':m.press(KEY_2 if w.debt%2==0 else KEY_1)
   'toll':m.press(KEY_2 if w.sentence%2==0 else KEY_1)
  if m.mode=='read':m.press(KEY_ESCAPE)
  if w.dead:break
  if not (w.crossing or w.fort_active or w.drowned):
   print('EXIT ',region,' ',seen,' ',w.time)
   return true
  var area=w.exile if w.crossing else (w.fort if w.fort_active else w.tide)
  if area.current not in seen:
   seen.append(area.current)
   print(region,' ',area.current,' hp ',w.hp,' kills ',w.kills)
  var goal=area.guide(w)
  var foe=w.closest(28 if w.crossing else 32)
  if foe!=null and area.line(w.at,foe.at):goal=foe.at
  var d=goal-w.at
  if foe==null and d.length()<2 and t%12==0:
   m.press(KEY_E)
   continue
  var action=''
  if w.hp<w.maxhp()*0.5 and w.flasks:action='drink'
  elif w.danger():action='roll'
  elif foe!=null:
   if d.length()<4 and w.tech_cd<=0:action='art'
   elif d.length()<6 and w.fury==100:action='cast'
   elif d.length()<3.2:action='heavy'
  step(w.steer(w.at,goal) if foe==null or d.length()>2.5 else Vector3.ZERO,d.normalized(),action)
  if t%120==0:await render_sample()
 return check(false,region+' traversal')

func journey():
 if DisplayServer.get_name()=='headless':
  print('FAIL rendered driver required')
  quit(1)
  return
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 started=Time.get_ticks_msec()
 m.press(KEY_ENTER)
 if not check(m.mode=='origins','new game'):return
 m.press(KEY_ENTER)
 m.press(KEY_ESCAPE)
 w=m.w
 if not await company():return
 if not await traverse('capital'):return
 if not check(w.road.get('ransom',-1)==0 and w.road.answers.values().count(1)==6,'capital bargains'):return
 for zone in 3:
  if not check(w.zone==zone,'main road'):return
  if not walk(0):return
  rest()
  if not walk(3):return
  m.press(KEY_ESCAPE)
  if not await fight():return
  for kind in [1,1,2]:
   if not walk(kind):return
   if m.mode=='read':m.press(KEY_ESCAPE)
  if not walk(4):return
  if zone==0:
   if not check(m.mode=='enlist','rebellion offer'):return
   m.press(KEY_2)
   if not check(w.fort_active,'direct fortress'):return
   if not await traverse('fortress'):return
   if not check(w.deeds.count(-1)==0,'debts'):return
  elif zone==1:
   if not check(w.drowned,'undertow'):return
   if not await traverse('sea'):return
   if not check(w.seals==[1,0,1,0,1],'tolls'):return
 if not check(m.mode=='choice' and w.books.size()==6 and not w.redeemed(),'B available, C locked'):return
 if not check(w.decisions.is_empty() and not w.pell and w.verdict==0,'no rebellion or side gates'):return
 print('BRANCH ',w.road.answers,' ransom ',w.road.ransom,' deeds ',w.deeds,' seals ',w.seals,' books ',w.books)
 m.press(KEY_2)
 if not check(m.mode=='end' and w.ending==2,'release company'):return
 await render_sample()
 m.press(KEY_ESCAPE)
 await render_sample()
 if not check(m.mode=='credits' and w.ending==2,'B credits'):return
 print('PASS OUTCOMES B kills=',w.kills,' simulated_s=',w.time,' wall_ms=',Time.get_ticks_msec()-started,' rendered_samples=',draws)
 m.shutdown()
