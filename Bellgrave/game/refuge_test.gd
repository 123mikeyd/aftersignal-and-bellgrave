extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.fresh()
 g.w.past=false
 g.w.enter_home()
 g.change('play')
 g.build()
 if not g.scene.find_child('House of Ash',true,false):print('FAIL missing refuge');quit(1);return
 for t in 12:await process_frame
 await g.snap('refuge')
 g.w.at=g.find_prop(12)
 g.press(KEY_E)
 assert(g.mode=='friend')
 g.press(KEY_ESCAPE)
 g.press(KEY_1)
 g.w.at=g.find_prop(11)
 g.press(KEY_E)
 assert(not g.w.home and g.w.token==0)
 print('PASS optional refuge, Pell and road return')
 g.shutdown()
