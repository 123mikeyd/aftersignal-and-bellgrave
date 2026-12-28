extends SceneTree
func _initialize():call_deferred('go')
func go():
 var m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 m.press(KEY_ENTER)
 for j in 6:
  assert(m.mode=='origins' and m.order_selection==j)
  await process_frame
  m.press(KEY_RIGHT)
 m.press(KEY_ENTER)
 m.press(KEY_ESCAPE)
 m.press(KEY_Z)
 assert(m.mode=='talents')
 m.press(KEY_ENTER)
 assert(m.w.skills[0]==1)
 m.press(KEY_ESCAPE)
 m.press(KEY_H)
 for i in 8:
  assert(m.mode=='controls' and m.guide_page==i)
  await process_frame
  m.press(KEY_RIGHT)
 m.press(KEY_ESCAPE)
 var w=m.w
 w.stats=[6,6,5]
 w.past=false
 for i in 6:
  w.roam(m.Frontier.ALTARS[i])
  m.build()
  m.press(KEY_E)
  assert(w.trial==i and m.mode=='ritual')
  for t in 7:
   m.playhead=2+t*3
   await process_frame
  m.press(KEY_ESCAPE)
  for step in 12000:
   if w.dead or not w.arena:break
   var v=w.foes[0].at-w.at
   var a='drink' if w.hp<90 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and v.length()<4 else ('heavy' if v.length()<3.2 else '')))
   if step==0:a='sign0'
   w.tick(1.0/60,v.normalized() if v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,false)
   m.consume()
   if step%40==0:await process_frame
  print([i,w.hp,w.pending_oath,m.mode])
  assert(m.mode=='oath')
  if i==2:
   m.restore_game()
   w=m.w
   assert(m.mode=='oath')
  m.press(KEY_1)
  assert(w.over and w.trial==-1 and i in w.insignia)
  m.press(KEY_E)
  assert(w.order_id==i)
 print('PASS six order trials, oath restore, clothing, talents and codex')
 m.shutdown()
