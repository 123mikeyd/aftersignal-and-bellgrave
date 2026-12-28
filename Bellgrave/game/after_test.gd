extends SceneTree
var m
var w
func _initialize():call_deferred('go')
func go():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 w=m.w
 w.stats=[9,9,7]
 w.ending=3
 m.change('credits')
 m.press(KEY_3)
 assert(w.under and m.mode=='read')
 m.press(KEY_ESCAPE)
 for i in 12:
  var goal=w.hollow.flat(i)
  for tick in 12500:
   if w.dead:break
   var target=w.closest(32)
   var v=target.at-w.at if target!=null else goal-w.at
   if i in w.echoes and goal.distance_to(w.at)<0.8:break
   var a='drink' if w.hp<120 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd==0 and target!=null and v.length()<4 else ('heavy' if target!=null and v.length()<3.25 else '')))
   w.tick(1.0/60,v.normalized() if target==null or v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,false)
   m.consume()
   if m.movie!=null:
    for j in 12:
     m.playhead=2+4*j
     await process_frame
    m.press(KEY_ESCAPE)
   if m.mode=='read':m.press(KEY_ESCAPE)
   if tick%90==0:await process_frame
  if w.dead or i not in w.echoes:print('FAIL ',i,' ',w.at);quit(1);return
  for frame in 60:
   w.tick(1.0/60,Vector3.LEFT,Vector3.LEFT,'',false,false)
   m.consume()
   if w.at.distance_to(goal+Vector3.LEFT*4)<0.5:break
  m.press(KEY_E)
  await process_frame
  if i%3==2:
   assert(m.mode=='decree')
   m.press(KEY_1 if i%2 else KEY_2)
   assert(m.mode=='reckoning')
  else:assert(m.mode=='read')
  m.press(KEY_ESCAPE)
  if i==5:
   m.restore_game()
   w=m.w
   m.press(KEY_TAB)
   await process_frame
   assert(m.mode=='keepmap')
   m.press(KEY_ESCAPE)
  if i<11:
   for frame in 180:
    var v=goal-w.at
    if v.length()<0.35:break
    w.tick(1.0/60,v.normalized(),v.normalized(),'',false,false)
    m.consume()
  print(i,' ',w.echoes.size(),' ',w.opened.size(),' ',w.judgments)
 assert(m.mode=='lastfilm')
 for j in 15:
  m.playhead=1+4.5*j
  await process_frame
 m.press(KEY_ESCAPE)
 assert(m.mode=='farewell')
 m.press(KEY_ESCAPE)
 assert(m.mode=='credits' and w.dismissed)
 print('PASS credits, 12 rooms, 4 bosses, map, mid-act restore, mirror and final films')
 m.shutdown()
