extends SceneTree
func _initialize():call_deferred('run')
func run():
 var m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 var w=m.w
 w.roam(12)
 w.coins=500
 m.build()
 m.change('play')
 for i in range(28,32):
  w.at=m.frontier.vein(i)
  m.frontier.stream()
  m.press(KEY_E)
  assert(w.stock[i-28]==5)
  m.press(KEY_E)
  assert(w.stock[i-28]==5)
 w.at=Vector3(-7,0,0)
 m.frontier.stream()
 m.press(KEY_E)
 assert(w.coins==450 and w.stock[0]==7)
 w.at=Vector3(7,0,0)
 m.press(KEY_E)
 assert(m.mode=='smith_voice')
 await process_frame
 m.press(KEY_ESCAPE)
 await process_frame
 assert(m.mode=='artisan')
 m.press(KEY_1)
 assert(w.temper[0]==1)
 m.press(KEY_ESCAPE)
 m.press(KEY_5)
 await process_frame
 assert(w.inlays[0]==3)
 m.press(KEY_6)
 await process_frame
 assert(m.mode=='craftbook')
 m.press(KEY_ESCAPE)
 m.press(KEY_ESCAPE)
 assert(m.mode=='play')
 m.restore_game()
 w=m.w
 assert(w.inlays[0]==3 and w.harvest.size()==4 and w.temper[0]==1)
 print('PASS mine, trade, forge, inlay, persistence and manual')
 w.sail()
 m.build()
 m.dialogue('voyage','',[''])
 for i in 14:
  m.playhead=i*4.45+0.8
  await process_frame
  assert(m.camera.global_transform.is_finite())
 m.press(KEY_ESCAPE)
 m.press(KEY_ESCAPE)
 for b in 4:
  w.sail()
  m.build()
  w.at=w.city.flat(b*8+7)+Vector3.BACK*14
  w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,'',false,false)
  m.consume()
  assert(m.mode=='winterking')
  for i in 10:
   m.playhead=m.runtime*(i+0.4)/10
   await process_frame
   assert(m.camera.global_transform.is_finite())
  m.press(KEY_ESCAPE)
  assert(m.mode=='play')
 for law in [[1,1,1,1],[1,1,0,0],[0,0,0,0]]:
  w.laws=law
  m.dialogue('winterend','',[''])
  for i in 11:
   m.playhead=m.runtime*(i+0.5)/11
   await process_frame
   assert(m.camera.global_transform.is_finite())
  m.press(KEY_ESCAPE)
  m.press(KEY_ESCAPE)
 print('PASS 8 winter films and camera cleanup')
 m.shutdown()
