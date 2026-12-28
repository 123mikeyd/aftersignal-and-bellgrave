extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 if not g.has_method('rehearse'):print('FAIL missing rehearsal');g.shutdown();return
 g.press(KEY_F2)
 assert(g.mode=='folios')
 await g.snap('folios')
 g.press(KEY_DOWN)
 g.press(KEY_ENTER)
 assert(g.mode=='title' and g.slot_id==1)
 g.new_game()
 g.press(KEY_ESCAPE)
 g.w.hunts=range(32)
 g.w.coins=813
 g.save_game()
 var before=g.w.pack()
 var original=g.w
 g.press(KEY_I)
 assert(g.mode=='bestiary')
 for i in 32:
  g.beast_index=i
  if i%5==0:await g.snap('book'+str(i))
  g.press(KEY_ENTER)
  assert(g.practice==i and g.w!=original)
  for j in 4:await process_frame
  if i%5==0:await g.snap('practice'+str(i))
  g.w.strike(g.w.foes.back(),9999,4)
  g.consume()
  g.press(KEY_E)
  g.press(KEY_ESCAPE)
  assert(g.mode=='bestiary' and g.w==original and g.w.pack()==before)
 g.press(KEY_ESCAPE)
 g.restore_game()
 assert(g.w.coins==813 and g.w.hunts.size()==32)
 print('PASS slots, rehearsal isolation, 32 opponents, reload')
 g.shutdown()
