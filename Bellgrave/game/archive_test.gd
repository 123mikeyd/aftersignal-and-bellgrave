extends SceneTree
func _initialize():call_deferred('run')
func pad(btn):
 var e=InputEventJoypadButton.new()
 e.device=0
 e.pressed=true
 e.button_index=btn
 Input.parse_input_event(e)
 await process_frame
 await process_frame
 e=e.duplicate()
 e.pressed=false
 Input.parse_input_event(e)
 await process_frame
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 await pad(JOY_BUTTON_A)
 assert(g.mode=='origins')
 await pad(JOY_BUTTON_A)
 await pad(JOY_BUTTON_B)
 assert(g.mode=='play')
 g.press(KEY_U)
 for i in 9:
  assert(g.mode=='records' and g.record_page==i)
  await g.snap('record'+str(i))
  await pad(JOY_BUTTON_DPAD_RIGHT)
 await pad(JOY_BUTTON_B)
 g.press(KEY_H)
 await pad(JOY_BUTTON_DPAD_LEFT)
 assert(g.guide_page==g.booklet.BOOK.size()-1)
 for i in range(g.guide_page,8,-1):await pad(JOY_BUTTON_DPAD_LEFT)
 assert(g.guide_page==8 and g.booklet.BOOK[8][0]=='Gamepad')
 await g.snap('controller')
 await pad(JOY_BUTTON_B)
 assert(g.mode=='play')
 var w=g.w
 w.past=false
 for i in 16:
  w.descend(i)
  g.build()
  assert(g.hidden_loot.size()==3)
  if i==0:
   g.press(KEY_TAB)
   await g.snap('rescaled')
   g.press(KEY_ESCAPE)
  for slot in 3:
   w.at=g.hidden_loot[slot].position
   assert(g.vault_hint()=='Open the hidden cache')
   g.press(KEY_E)
   assert(not g.hidden_loot.has(slot))
  if i%4==0:await g.snap('vaultset'+str(i))
  await process_frame
 assert(w.caches.size()==48)
 g.restore_game()
 assert(g.w.caches.size()==48 and g.hidden_loot.is_empty())
 print('PASS controller input, nine records, 48 cache interactions with reload')
 g.shutdown()
