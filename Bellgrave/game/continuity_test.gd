extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.service=[0,1,0,1,0,1]
 g.w.pacts.fill(1)
 var failed=[]
 for i in 12:
  var id=i%3
  g.w.active_thread=id
  g.w.threads[id]=int(i/3)
  g.w.quest_step=0
  g.testimony()
  var expected=g.Choir.recall(g.w,id,i)
  if expected.is_empty() or expected[0] not in g.lines:failed.append(i)
 if failed.size():print('FAIL missing callbacks ',failed);quit(1);return
 print('PASS 12 live testimony callbacks')
 g.shutdown()
