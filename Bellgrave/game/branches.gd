extends SceneTree
func _initialize():call_deferred("run")
func run():
 var m=load("res://main.tscn").instantiate()
 m.testing=true
 root.add_child(m)
 m.press(KEY_2)
 assert(not m.can_save())
 m.new_game()
 m.sync(0.016)
 assert(m.actors.is_empty() and m.party.size()==3)
 m.press(KEY_ESCAPE)
 assert(m.can_save())
 m.w.at=m.find_prop(15)
 m.interact()
 m.press(KEY_ESCAPE)
 var w=m.w
 w.stats=[4,4,3]
 for z in [4,3]:
  var origin=0 if z==4 else 1
  w.travel(origin,0)
  m.build()
  w.at=m.find_prop(9 if z==4 else 6)
  m.interact()
  assert(w.zone==z)
  m.press(KEY_TAB)
  await process_frame
  assert(m.mode=="map")
  m.press(KEY_TAB)
  for frame in 24000:
   if w.dead or w.cleared[z]:break
   var target=w.closest(1000)
   var v=target.at-w.at
   var a="drink" if w.hp<75 and w.flasks else ("roll" if w.danger() else ("cast" if w.fury==100 and v.length()<6 else ("heavy" if v.length()<3.2 else "")))
   w.tick(1.0/60,w.steer(w.at,target.at) if v.length()>2.7 or not w.clear_path(w.at,target.at,0.0) else Vector3.ZERO,v.normalized(),a,false,false)
   m.consume()
   if m.mode=="duel":
    await process_frame
    m.press(KEY_ESCAPE)
   if frame%90==0:await process_frame
  assert(w.cleared[z])
  if z==4:
   for k in [8,10]:
    w.at=m.find_prop(k)
    m.interact()
    m.press(KEY_ESCAPE)
   assert(w.axe and w.pell and w.weapon==1)
  else:
   assert(m.mode=="judgment")
   m.press(KEY_1)
   await process_frame
   m.press(KEY_ESCAPE)
   assert(w.verdict==1 and w.weapon==2)
  w.at=m.find_prop(7)
  m.interact()
  assert(w.zone==origin)
  print("PASS portal, boss, reward, return ",z)
 w.books=[0,1,2,3,4,5]
 m.change("choice")
 m.press(KEY_4)
 assert(w.ending==3)
 m.press(KEY_ESCAPE)
 m.restore_game()
 assert(m.mode=="credits" and m.w.redeemed() and m.w.ending==3)
 print("PASS crown ending saved")
 m.shutdown()