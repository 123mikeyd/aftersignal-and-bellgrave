extends SceneTree
var m
var w
var failed=false
func _initialize():call_deferred('journey')
func check(ok,desc):
 if not ok:
  failed=true
  print('FAIL ',desc,' mode ',m.mode,' pos ',w.at,' zone ',w.zone,' health ',w.hp)
  quit(1)
 return ok
func step(move,aim,a):
 w.tick(1.0/60,move,aim,a,false,false)
 m.consume()
 if m.mode in ['duel','laststand']:m.press(KEY_ESCAPE)
 if m.mode=='judgment':m.press(KEY_1);m.press(KEY_ESCAPE)
func fight():
 for i in 16000:
  if w.dead or w.cleared[w.zone]:break
  var target=w.closest(1000)
  if target==null:break
  var v=target.at-w.at
  var a='drink' if w.hp<w.maxhp()*0.52 and w.flasks else ('roll' if w.danger() else ('cast' if w.fury==100 and v.length()<6 else ('heavy' if v.length()<3.25 else '')))
  step(w.steer(w.at,target.at) if v.length()>2.68 or not w.clear_path(w.at,target.at,0) else Vector3.ZERO,v.normalized(),a)
  if i%90==0:await process_frame
 print('FIGHT ',w.zone,' ',w.kills,' kills ',w.hp,' HP ',w.at)
 return check(not w.dead and w.cleared[w.zone],'combat')
func walk(k):
 var goal=m.find_prop(k)
 if not check(goal!=Vector3.ZERO,'missing prop '+str(k)):return false
 var grid=AStarGrid2D.new()
 grid.region=Rect2i(-20,-109,41,130)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for x in range(-20,21):
  for z in range(-109,21):
   var loc=Vector3(x,0,z)
   if w.bounded(loc).distance_to(loc)>0.01 or (w.home and loc.length()<2.8) or (not w.home and not w.clear_path(loc,loc+Vector3.RIGHT*0.001,0.92)):grid.set_point_solid(Vector2i(x,z))
 var start=Vector2i(roundi(w.at.x),roundi(w.at.z))
 grid.set_point_solid(start,false)
 var path=grid.get_id_path(start,Vector2i(int(goal.x),int(goal.z)))
 for cell in path:
  var pos=Vector3(cell.x,0,cell.y)
  for i in 45:
   if pos.distance_to(w.at)<0.23 or goal.distance_to(w.at)<1.15:break
   var dir=(pos-w.at).normalized()
   step(dir,dir,'')
  if goal.distance_to(w.at)<1.15:break
 if not check(m.nearest_prop()!=null and m.nearest_prop().kind==k,'walk to '+str(k)):return false
 m.press(KEY_E)
 return true
func journey():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 m.press(KEY_ENTER)
 assert(m.mode=='origins')
 m.press(KEY_ENTER)
 m.press(KEY_ESCAPE)
 w=m.w
 if not walk(14):return
 m.press(KEY_ESCAPE);m.press(KEY_1)
 for mission in 6:
  if not walk(15):return
  if not check(m.mode=='march' and w.march_id==mission,'company opening'):return
  m.playhead=11
  await process_frame
  m.press(KEY_ESCAPE)
  if not check(m.mode=='orders','company briefing'):return
  m.press(KEY_ESCAPE)
  for t in 36000:
   if w.dead or w.raid.won:break
   if w.raid.can_use(w):
    m.press(KEY_E)
    if w.raid.won:break
   var foe=w.closest(100)
   var dest=w.raid.goal if foe==null else foe.at
   var offset=dest-w.at
   var attack='drink' if w.hp<48 and w.flasks else ('roll' if w.danger() else ('cast' if w.fury==100 and offset.length()<6 else ('heavy' if offset.length()<3.2 else '')))
   step(w.steer(w.at,dest) if offset.length()>2.4 or not w.clear_path(w.at,dest,0) else Vector3.ZERO,offset.normalized(),attack)
   if t%90==0:await process_frame
  print('COMPANY ',mission,' ',w.at,' ',w.raid.goal,' ',w.kills,' ',w.time)
  if not check(m.mode=='verdict' and w.raid.won,'company verdict'):return
  m.press(KEY_1 if mission%2==0 else KEY_2)
  if not check(w.home and w.service.size()==mission+1 and m.mode=='read','camp return'):return
  m.press(KEY_ESCAPE)
 if not walk(15):return
 if not check(m.mode=='triumph','triumph'):return
 m.playhead=51
 await process_frame
 m.press(KEY_ESCAPE)
 if not check(m.mode=='night','betrayal'):return
 m.press(KEY_ESCAPE)
 if not check(w.crossing,'exile entry'):return
 var visited=[]
 for frame in 300000:
  if m.mode in ['awakening','orders','cityking','dawn']:m.press(KEY_ESCAPE)
  if m.mode=='rescue':m.press(KEY_1)
  if m.mode=='ransom':m.press(KEY_2);continue
  if m.mode=='camp':m.press(KEY_1)
  if m.mode=='read':m.press(KEY_ESCAPE)
  if not w.crossing or w.dead:break
  if not w.exile.current in visited:
   visited.append(w.exile.current)
   print('DISTRICT ',w.exile.current,' ',w.hp,' ',w.at,' ',w.kills)
  var dest=w.exile.guide(w)
  var enemy=w.closest(28)
  if enemy!=null and w.exile.line(w.at,enemy.at):dest=enemy.at
  var d=dest-w.at
  if enemy==null and d.length()<2.1 and frame%15==0:
   m.press(KEY_E)
   continue
  var action='drink' if w.hp<52 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and enemy!=null and d.length()<4 else ('cast' if w.fury==100 and enemy!=null and d.length()<6 else ('heavy' if enemy!=null and d.length()<3.2 else ''))))
  step(w.steer(w.at,dest) if enemy==null or d.length()>2.48 else Vector3.ZERO,d.normalized(),action)
  if frame%120==0:await process_frame
 if w.crossing:print('STALL ',w.exile.objective(w),' ',w.exile.guide(w),' ',w.exile.hint(w))
 if not check(not w.crossing and not w.dead,'city crossing'):return
 print('PASS exile ',visited,' seconds total ',w.time)
 for z in [0,1,2]:
  if not check(w.zone==z,'crossing'):return
  if not walk(3):return
  m.press(KEY_ESCAPE)
  if not await fight():return
  for k in [1,1,2]:
   if not walk(k):return
   if m.mode=='read':m.press(KEY_ESCAPE)
  if z<2:
   if not walk(9 if z==0 else 6):return
   if not check(w.zone==(4 if z==0 else 3),'side gate'):return
   if not walk(0):return
   for i in 10:
    if w.coins<w.cost():break
    m.press(KEY_2 if i==0 else KEY_3)
   m.press(KEY_1)
   if not await fight():return
   if z==0:
    for k in [8,10]:
     if not walk(k):return
     m.press(KEY_ESCAPE)
   if not walk(7):return
   if not check(w.zone==z,'return'):return
   for i in 10000:
    var target=w.closest(200)
    if target==null or w.dead:break
    var v=target.at-w.at
    step(w.steer(w.at,target.at) if v.length()>2.63 else Vector3.ZERO,v.normalized(),'drink' if w.hp<65 and w.flasks else ('heavy' if v.length()<3.2 else ''))
    if i%90==0:await process_frame
   if not check(w.closest(200)==null and not w.dead,'return road'):return
  if not walk(4):return
  if z==1:
   if not check(w.drowned,'tide arrival'):return
   var seen_sea=[]
   for t in 420000:
    if m.mode in ['seaking','pearlend','pearldoor']:m.press(KEY_ESCAPE)
    if m.mode=='camp':m.press(KEY_1)
    if m.mode=='toll':m.press(KEY_1 if w.sentence%2==0 else KEY_2)
    if m.mode=='read':m.press(KEY_ESCAPE)
    if w.dead or not w.drowned:break
    if w.tide.current not in seen_sea:
     seen_sea.append(w.tide.current)
     print('SEA ',w.tide.current,' ',w.hp,' ',w.at,' ',w.kills)
    var goal=w.tide.guide(w)
    var foe=w.closest(32)
    if foe!=null and w.tide.line(w.at,foe.at):goal=foe.at
    var dist=goal.distance_to(w.at)
    if t%16==0 and dist<2 and foe==null:
     m.press(KEY_E)
     continue
    var a='drink' if w.hp<w.maxhp()*0.48 and w.flasks else ('roll' if w.danger() else ('art' if foe!=null and dist<4 and w.tech_cd<=0 else ('cast' if foe!=null and dist<6 and w.fury==100 else ('heavy' if foe!=null and dist<3.2 else ''))))
    step(w.steer(w.at,goal) if foe==null or dist>2.5 else Vector3.ZERO,w.at.direction_to(goal),a)
    if t%120==0:await process_frame
   if w.drowned:print('STALL ',w.tide.objective(w),' ',w.tide.hint(w),' ',w.tide.guide(w),' breath ',w.tide.breath)
   if not check(not w.drowned and w.zone==2 and w.seals.count(-1)==0,'five sea judgments'):return
   print('PASS tide ',seen_sea,' ',w.seals,' ',w.time)
  if m.mode=='enlist':
   for chapter in 8:
    m.press(KEY_1)
    if not check(m.mode=="orders" and w.raid.id==chapter,"mission start"):return
    m.press(KEY_ESCAPE)
    await process_frame
    var r=w.raid
    for n in 32000:
     if w.dead or r.won:break
     if r.can_use(w):m.press(KEY_E)
     if r.won:break
     var goal=r.priority(w)
     var target=w.closest(11)
     var aim=target.at if target!=null else goal
     var dist=w.at.distance_to(aim)
     var a=""
     if w.hp<w.maxhp()*0.52 and w.flasks:a="drink"
     elif w.fury>=100 and dist<6:a="cast"
     elif w.danger():a="roll"
     elif target!=null and dist<3.3 and w.clear_path(w.at,aim,0):a="heavy"
     var mv=w.steer(w.at,aim) if dist>(2.6 if target!=null else 0.5) or not w.clear_path(w.at,aim,0) else Vector3.ZERO
     step(mv,(aim-w.at).normalized(),a)
     if n%90==0:await process_frame
    print("SORTIE ",chapter," ",r.stage," ",r.health," ",w.at," ",r.priority(w)," ",w.hp," ",w.kills)
    if not check(r.won and m.mode=="verdict","mission victory"):return
    await process_frame
    m.press(KEY_1 if chapter%2==0 else KEY_2)
    m.press(KEY_ESCAPE)
    await process_frame
   if not check(w.compassion()==4 and w.decisions.size()==8,"oaths"):return
   if not walk(4):return
  if z==0:
   if not check(w.fort_active,'fortress arrival'):return
   var chambers=[]
   for t in 300000:
    if m.mode in ['writ','creditor','settlement']:m.press(KEY_ESCAPE)
    if m.mode=='debt':m.press(KEY_1 if w.debt%2==0 else KEY_2)
    if m.mode=='camp':m.press(KEY_1)
    if m.mode=='read':m.press(KEY_ESCAPE)
    if not w.fort_active or w.dead:break
    if w.fort.current not in chambers:
     chambers.append(w.fort.current)
     print('KEEP ',w.fort.current,' ',w.at,' ',w.hp,' ',w.kills)
    var goal=w.fort.guide(w)
    var foe=w.closest(32)
    if foe!=null and w.fort.line(w.at,foe.at):goal=foe.at
    var dist=goal.distance_to(w.at)
    if t%12==0 and dist<2 and foe==null:m.press(KEY_E);continue
    var a='drink' if w.hp<w.maxhp()*0.5 and w.flasks else ('roll' if w.danger() else ('art' if foe!=null and dist<4 and w.tech_cd<=0 else ('cast' if foe!=null and dist<6 and w.fury==100 else ('heavy' if foe!=null and dist<3.2 else ''))))
    step(w.steer(w.at,goal) if foe==null or dist>2.5 else Vector3.ZERO,w.at.direction_to(goal),a)
    if t%120==0:await process_frame
   if w.fort_active:print('STALL ',w.fort.objective(w),' ',w.fort.guide(w),' ',w.fort.hint(w))
   if not check(not w.fort_active and w.zone==1 and w.deeds.count(-1)==0,'fortress judgments'):return
   print('PASS fortress ',chambers,' ',w.deeds,' ',w.time)
 if not check(w.redeemed() and m.mode=='choice','true ending requirements'):return
 m.press(KEY_4);m.press(KEY_ESCAPE)
 if not check(m.mode=='credits' and w.ending==3,'credits'):return
 print('PASS continuous new game to ending C / 5 bosses + rebellion / no position or progression overrides / ',w.kills,' kills ',w.time,' simulated seconds')
 await finish_route()
func finish_route():
 m.shutdown()