extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.flood()
 if g.mode!='pearldoor':print('FAIL no descent');g.shutdown();return
 g.playhead=31
 await g.snap('descent')
 g.press(KEY_ESCAPE)
 g.press(KEY_ESCAPE)
 for i in 5:
  var w=g.w
  w.tide.current=i*6+5
  var p=w.tide.points[w.tide.current]
  w.at=p+Vector3.BACK*10
  w.foes.clear()
  w.spawn(i+3,p)
  w.foes.back().tide_kind=i+6
  w.arena=true
  w.events.clear()
  w.event('tide_king',p)
  g.consume()
  assert(g.mode=='seaking' and g.variant_id==i)
  g.playhead=15
  await g.snap('seaking'+str(i))
  g.press(KEY_ESCAPE)
  assert(g.mode=='play')
 for i in 3:
  g.w.seals=[[1,1,1,1,1],[0,1,1,0,1],[0,0,0,0,0]][i]
  g.w.events.clear()
  g.w.event('tide_end',g.w.at)
  g.consume()
  assert(g.mode=='pearlend' and g.variant_id==i)
  g.restore_game()
  assert(g.mode=='pearlend' and g.variant_id==i)
  g.playhead=41
  await g.snap('pearlend'+str(i))
  g.playhead=g.runtime-0.001
  for j in 5:await process_frame
  assert(g.mode=='read' and g.w.zone==2 and not g.w.drowned)
  g.w.tides.clear()
  g.flood()
  g.press(KEY_ESCAPE)
  g.press(KEY_ESCAPE)
 print('PASS 9 Undertow scenes, save, resume, 3 full exits')
 g.shutdown()
