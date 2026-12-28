extends SceneTree
func _initialize():call_deferred('run')
func run():
 var m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 m.new_game()
 m.press(KEY_ESCAPE)
 assert(m.mode=='play' and m.w.home and m.w.token==-1)
 await m.snap('first_camp')
 for state in [-1,2]:
  if state>=0:
   m.new_game()
   m.press(KEY_ESCAPE)
   m.w.pledge(state)
   m.save_game()
   m.restore_game()
  var event=InputEventKey.new()
  event.keycode=KEY_ENTER
  event.physical_keycode=KEY_ENTER
  event.pressed=true
  Input.parse_input_event(event)
  Input.flush_buffered_events()
  await physics_frame
  event.pressed=false
  Input.parse_input_event(event)
  Input.flush_buffered_events()
  if m.mode!='march':print('FAIL camp departure ',m.mode);quit(1);return
  m.press(KEY_ESCAPE)
  m.press(KEY_ESCAPE)
  assert(m.mode=='play' and m.w.march_id==0 and not m.w.home)
 print('PASS direct departure, no pledge and restored pledge')
 m.shutdown()
