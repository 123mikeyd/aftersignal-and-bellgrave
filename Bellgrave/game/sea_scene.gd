extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.fresh()
 g.flood()
 g.press(KEY_ESCAPE)
 g.press(KEY_ESCAPE)
 g.press(KEY_TAB)
 assert(g.mode=='tidemap')
 await g.snap('seachart')
 g.press(KEY_ESCAPE)
 g.press(KEY_E)
 assert(g.mode=='camp' and g.choices().size()==8)
 g.press(KEY_6)
 assert(g.choices().size()==2)
 g.press(KEY_1)
 assert(g.w.drowned and g.mode=='play')
 for i in [0,6,12,18,24,29]:
  g.w.tide.current=i
  g.w.at=g.w.tide.points[i]+Vector3.BACK*7
  for water in [-0.4,2.0]:
   g.w.tide.water=water
   g.sync(0.016)
   await g.snap('sea'+str(i)+('low' if water<0 else 'high'))
 g.w.sentence=4
 g.save_game()
 g.restore_game()
 assert(g.mode=='toll')
 g.press(KEY_1)
 g.restore_game()
 assert(g.w.seals[4]==0 and g.w.sentence==-1 and 29 in g.w.tides.bosses)
 print('PASS submerged fire, chart, high/low water, fifth toll reload')
 g.shutdown()
