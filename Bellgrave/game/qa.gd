extends SceneTree
func _initialize():
 if not FileAccess.file_exists("res://main.gd"):
  print("FAIL no 3D campaign scene");quit(1);return
 call_deferred("go")
func go():
 var m=load("res://main.tscn").instantiate()
 m.testing=true
 root.add_child(m)
 await process_frame
 assert(m.mode=="title")
 m._input(mouse_at(591))
 assert(m.menu==1)
 m.press(KEY_ENTER)
 assert(m.mode=="settings")
 m.press(KEY_5)
 m.press(KEY_ESCAPE)
 m.new_game()
 assert(m.w.aid)
 m.w.aid=false
 m.press(KEY_ESCAPE)
 assert(m.w.home)
 m.w.at=m.find_prop(15)
 m.press(KEY_E)
 assert(m.mode=="night")
 m.press(KEY_ESCAPE)
 assert(not m.w.home)
 assert(m.mode=="play")
 m.press(KEY_ESCAPE)
 assert(m.mode=="pause")
 m.press(KEY_ESCAPE)
 for z in 3:
  assert(m.w.zone==z)
  var w=m.w
  for frame in 24000:
   if w.dead or w.cleared[z]:break
   var target=w.closest(1000)
   if target==null:break
   var v=target.at-w.at
   var action=""
   if w.hp<w.maxhp()*0.54 and w.flasks>0:action="drink"
   elif w.fury>=100 and v.length()<5:action="cast"
   elif w.danger():action="roll"
   elif v.length()<3.2:action="heavy"
   w.tick(1.0/60,w.steer(w.at,target.at) if v.length()>2.6 or not w.clear_path(w.at,target.at,0.0) else Vector3.ZERO,v.normalized(),action,false,false)
   m.consume()
   if m.mode=="duel":m.press(KEY_ESCAPE)
   if frame%120==0:await process_frame
  print("Zone ",z," kills ",w.kills," health ",w.hp)
  assert(w.cleared[z] and not w.dead)
  for i in 2:
   m.w.at=m.find_prop(1)
   m.interact()
   assert(m.mode=="read")
   m.press(KEY_ENTER)
  m.w.at=m.find_prop(2)
  m.interact()
  assert(z in m.w.chests)
  m.w.at=m.find_prop(3)
  m.interact()
  for i in 3:m.press(KEY_ENTER)
  assert(z in m.w.talks)
  m.w.at=m.find_prop(0)
  m.interact()
  assert(m.mode=="camp")
  for level in 15:
   if m.w.coins<m.w.cost():break
   m.press(KEY_3)
  m.press(KEY_ENTER if m.menu==0 else KEY_1)
  assert(m.mode=="play")
  m.w.at=m.find_prop(4)
  m.interact()
  if m.mode=="enlist":m.press(KEY_2)
 assert(m.mode=="choice" and m.w.books.size()==6)
 m.press(KEY_1)
 assert(m.w.ending==1)
 m.press(KEY_ESCAPE)
 m.restore_game()
 assert(m.mode=="credits" and m.w.ending==1)
 m.change("choice")
 m.press(KEY_2)
 assert(m.w.ending==2)
 m.press(KEY_ESCAPE)
 assert(m.mode=="credits")
 m.press(KEY_1)
 assert(m.w.cycle==1 and m.w.stats[1]>0)
 print("PASS dialogue, treasure, memories, rifts, both endings, save and NG+")
 m.shutdown()
func mouse_at(y):
 var e=InputEventMouseMotion.new()
 e.position=Vector2(230,y)
 return e