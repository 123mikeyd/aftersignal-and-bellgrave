extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.fresh()
 g.abbey_road()
 g.press(KEY_ESCAPE)
 g.press(KEY_ESCAPE)
 g.press(KEY_TAB)
 assert(g.mode=='fortmap')
 await g.snap('fortmap')
 g.press(KEY_ESCAPE)
 g.press(KEY_E)
 print('fire mode ',g.mode,' ',g.choices())
 assert(g.mode=='camp' and g.choices().size()==8)
 g.press(KEY_6)
 assert(g.choices()==[g.FortBook.NAMES[0],'Back'])
 g.press(KEY_1)
 assert(g.w.fort_active and g.mode=='play')
 for i in [0,6,12,18,23]:
  var p=g.w.fort.points[i]
  g.w.fort.current=i
  g.w.at=Vector3(p.x,0,p.z+5)
  g.sync(0.016)
  assert(abs(g.avatar.position.y-g.w.fort.heights[i])<0.1)
  await g.snap('fort'+str(i))
 g.w.debt=3
 g.save_game()
 g.restore_game()
 assert(g.mode=='debt' and 23 in g.w.keep.defeated)
 g.press(KEY_1)
 g.restore_game()
 assert(g.w.deeds[3]==0 and g.w.debt==-1 and g.w.keep.defeated.count(23)==1)
 print('PASS fortress map, local fire travel, elevations, judgment reload')
 g.shutdown()
