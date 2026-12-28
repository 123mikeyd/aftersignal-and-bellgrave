extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.begin_exile()
 g.change('play')
 g.build()
 var w=g.w
 g.press(KEY_E)
 assert(g.mode=='camp' and g.choices().size()==8)
 g.press(KEY_6)
 assert(g.choices().size()==2)
 g.press(KEY_1)
 assert(w.crossing and g.mode=='play')
 g.press(KEY_TAB)
 await g.snap('districtmap')
 g.press(KEY_ESCAPE)
 for m in w.exile.markers():
  if m[1]==4:
   var code=m[0]-1000
   var road=w.exile.points[code%100]-w.exile.points[int(code/100)]
   assert(absf(road.normalized().dot(g.ruins.props[m[0]].basis.z))>0.99)
 for i in [0,6,12,18,23]:
  w.at=w.exile.center(i)+Vector3.BACK*7
  w.exile.current=i
  g.sync(0.016)
  await g.snap('capital'+str(i))
 g.restore_game()
 assert(g.w.crossing and g.w.road.camp==0)
 print('PASS capital gate axes, safe fire travel, atlas and resume')
 g.shutdown()
