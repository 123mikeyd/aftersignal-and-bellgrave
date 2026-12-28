extends SceneTree
var m
var w
func _initialize():call_deferred("go")
func step(dir,a=""):
 w.tick(1.0/60,dir,dir,a,false,true)
 m.consume()
 m.frontier.advance(1.0/60)
func ride(pos):
 w.mounted=true
 for i in 3600:
  if w.at.distance_to(pos)<0.47:break
  step((pos-w.at).normalized())
  if i%120==0:await process_frame
 if w.at.distance_to(pos)>1:print("STUCK ",pos,w.at)
 assert(w.at.distance_to(pos)<1 and not w.dead)
 m.frontier.stream()
func go():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 m.change("play")
 w=m.w
 w.at=m.find_prop(18)
 m.press(KEY_E)
 assert(w.over and m.frontier.current==12)
 await ride(Vector3(-3,0,0))
 m.press(KEY_E)
 assert(w.quests[7]==1)
 m.press(KEY_ESCAPE)
 var goal=w.site(w.destination(7))
 await ride(Vector3.ZERO)
 await ride(Vector3(0,0,goal.z))
 await ride(goal)
 await ride(goal+Vector3(4,0,-4))
 m.press(KEY_E)
 assert(w.quests[7]==2)
 m.press(KEY_ESCAPE)
 m.press(KEY_TAB)
 m.frontier.cursor=12
 m.press(KEY_F)
 assert(w.posted==12 and m.mode=="play")
 await ride(Vector3(-3,0,0))
 m.press(KEY_E)
 assert(w.quests[7]==3 and w.charms==1)
 m.press(KEY_ESCAPE)
 m.restore_game()
 w=m.w
 assert(w.over and w.charms==1)
 print('PASS ride, quest, remote relic, signpost, fast travel, reward, restore')
 await ride(Vector3(-5.5,0,-5.5))
 m.press(KEY_E)
 assert(w.vault==7 and m.mode=='read')
 m.press(KEY_ESCAPE)
 await process_frame
 m.press(KEY_TAB)
 await process_frame
 m.press(KEY_ESCAPE)
 m.press(KEY_E)
 assert(w.over and w.vault==-1)
 print('PASS vault entry, survey and return')
 await ride(Vector3.ZERO)
 await ride(Vector3(0,0,-400))
 m.press(KEY_E)
 assert(not w.over and w.zone==0)
 print('PASS gate back to first campaign')
 m.shutdown()
