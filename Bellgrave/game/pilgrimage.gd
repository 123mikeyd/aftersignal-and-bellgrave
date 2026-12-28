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
 if m.mode=='duel':m.press(KEY_ESCAPE)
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
 m.press(KEY_ENTER)
 m.press(KEY_ESCAPE)
 w=m.w
 if not walk(14):return
 m.press(KEY_ESCAPE);m.press(KEY_1)
 if not walk(15):return
 m.press(KEY_ESCAPE)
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
  if m.mode=='enlist':m.press(KEY_2)
 if not check(w.redeemed() and m.mode=='choice','true ending requirements'):return
 m.press(KEY_4);m.press(KEY_ESCAPE)
 if not check(m.mode=='credits' and w.ending==3,'credits'):return
 print('PASS continuous new game to ending C / 5 bosses / no position or progression overrides / ',w.kills,' kills ',w.time,' simulated seconds')
 m.shutdown()