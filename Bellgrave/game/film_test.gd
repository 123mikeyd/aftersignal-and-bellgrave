extends SceneTree
func _initialize():call_deferred("run")
func input(k):
 var e=InputEventKey.new()
 e.keycode=k
 e.pressed=true
 Input.parse_input_event(e)
 await process_frame
 await process_frame
 e.pressed=false
 Input.parse_input_event(e)
 await process_frame
func run():
 var m=load("res://main.tscn").instantiate()
 m.testing=true
 root.add_child(m)
 if not m.has_method("film_end"):
  print("FAIL no film controller");quit(1);return
 await input(KEY_ENTER)
 assert(m.mode=="origins")
 await input(KEY_ENTER)
 assert(m.mode=="intro" and m.movie!=null)
 await input(KEY_SPACE)
 assert(m.suspended)
 await input(KEY_SPACE)
 m.playhead=m.runtime-0.01
 for i in 12:await process_frame
 assert(m.mode=="play" and m.camera.fov==65)
 m.w.service=[0,1,0,1,0,1]
 m.w.at=m.find_prop(15)
 await input(KEY_E)
 assert(m.mode=='triumph')
 await input(KEY_ESCAPE)
 assert(m.mode=="night")
 await input(KEY_ESCAPE)
 assert(m.mode=='awakening')
 await input(KEY_ESCAPE)
 assert(m.w.crossing and m.mode=='read')
 await input(KEY_ESCAPE)
 assert(m.mode=="play" and not m.w.home)
 for z in 5:
  m.w.travel(z,0)
  m.build()
  m.w.at=Vector3(0,0,-81)
  m.dialogue("duel","",[""])
  for j in 7:
   m.playhead=m.runtime*(j+0.3)/7
   await process_frame
   assert(m.camera.global_transform.is_finite())
  await input(KEY_ESCAPE)
  assert(m.mode=="play" and m.movie==null)
 m.w.travel(2,0)
 m.build()
 m.w.at=Vector3(0,0,-102)
 for end in [1,2,3]:
  m.w.ending=end
  m.dialogue("end","",[""])
  for j in 12:
   m.playhead=m.runtime*(j+0.5)/12
   await process_frame
   assert(m.camera.transform.is_finite())
  await input(KEY_ESCAPE)
  assert(m.mode=="credits")
 print("PASS real InputEvent path, pause, skip, auto exit, 5 arrivals, 3 finales")
 m.shutdown()
