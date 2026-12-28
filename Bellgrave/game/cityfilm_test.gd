extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.change('play')
 var w=g.w
 w.begin_exile()
 g.build()
 g.dialogue('awakening','',[''])
 g.playhead=39
 await g.snap('rising')
 g.press(KEY_ESCAPE)
 g.press(KEY_ESCAPE)
 for i in 4:
  w.exile.current=i*6+5
  var p=w.exile.points[w.exile.current]
  w.at=p+Vector3.BACK*9
  w.foes.clear()
  w.spawn(i+3,p)
  w.foes.back().ex_kind=i
  w.arena=true
  w.events.clear()
  w.event('exile_king',p)
  g.consume()
  assert(g.mode=='cityking' and g.variant_id==i)
  g.playhead=12
  await g.snap('king'+str(i))
  g.press(KEY_ESCAPE)
  assert(g.mode=='play')
 w.foes.clear()
 w.arena=false
 w.road.bosses=[5,11,17,23]
 w.road.leaving=true
 g.save_game()
 var file=g.save_path
 var data=FileAccess.get_file_as_bytes(file)
 for i in 3:
  var f=FileAccess.open(file,FileAccess.WRITE)
  f.store_buffer(data)
  f.close()
  g.restore_game()
  assert(g.mode=='ransom')
  if i==0:await g.snap('price')
  g.press(KEY_1+i)
  assert(g.mode=='dawn')
  g.restore_game()
  assert(g.mode=='dawn' and g.variant_id==i)
  g.playhead=32
  await g.snap('dawn'+str(i))
  g.playhead=g.runtime-0.001
  for n in 5:await process_frame
  assert(not g.w.crossing and g.mode=='read')
 print('PASS eight capital scenes, choice saves, three ending restores and auto handoff')
 g.shutdown()
