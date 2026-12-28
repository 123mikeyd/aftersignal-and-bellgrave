extends SceneTree
func _initialize():call_deferred("test")
func test():
 var m=load("res://main.tscn").instantiate()
 m.testing=true
 root.add_child(m)
 m.press(KEY_ENTER)
 m.press(KEY_ENTER)
 m.press(KEY_ESCAPE)
 assert(m.mode=="play" and m.w.past and m.w.home)
 for i in 3:
  m.w.at=m.find_prop(12+i)+Vector3.BACK
  m.press(KEY_E)
  await process_frame
  assert(m.mode=="friend")
  for line in 3:m.press(KEY_ENTER)
  assert(m.mode=="promise")
  m.press(KEY_1)
  assert(m.w.token==i and m.mode=="play")
 m.restore_game()
 assert(m.w.home and m.w.met.size()==3)
 m.w.service=[1,0,1,0,1,0]
 m.w.at=m.find_prop(15)
 m.press(KEY_E)
 assert(m.mode=='triumph')
 m.press(KEY_ESCAPE)
 for line in 7:
  await process_frame
  assert(m.mode=="night")
  m.playhead=9*line
 m.press(KEY_ESCAPE)
 assert(m.w.crossing and not m.w.home)
 m.press(KEY_ESCAPE)
 m.press(KEY_ESCAPE)
 m.w.travel(0,0)
 m.build()
 assert(m.companion!=null)
 var w=m.w
 for frame in 18000:
  if w.dead or w.cleared[0]:break
  var target=w.closest(1000)
  var v=target.at-w.at
  var a="drink" if w.hp<60 and w.flasks else ("roll" if w.danger() else ("rage" if w.fury>=100 and v.length()<6 else ("heavy" if v.length()<3.2 else "")))
  w.tick(1.0/60,w.steer(w.at,target.at) if v.length()>2.65 or not w.clear_path(w.at,target.at,0.0) else Vector3.ZERO,v.normalized(),a,false,false)
  m.consume()
  if m.mode=="duel":m.press(KEY_ESCAPE)
  if frame%70==0:await process_frame
 print([w.at,w.kills,w.hp,w.kept])
 assert(2 in w.kept)
 w.at=m.find_prop(11)
 m.interact()
 assert(w.home and not w.past)
 w.at=m.find_prop(14)
 m.interact()
 assert(2 in w.paid)
 m.press(KEY_ESCAPE)
 m.press(KEY_1)
 m.press(KEY_TAB)
 m.press(KEY_1)
 assert(w.token==0)
 w.at=m.find_prop(11)
 m.interact()
 assert(not w.home and m.companion.kind==0)
 print("PASS playable prologue, 3 pledges, night, ghost ally, boss, payment, companion exchange")
 m.shutdown()