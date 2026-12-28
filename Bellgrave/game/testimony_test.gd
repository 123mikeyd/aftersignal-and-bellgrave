extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.fresh()
 g.abbey_road()
 assert(g.mode=='writ' and g.runtime==58)
 g.press(KEY_ESCAPE)
 g.press(KEY_ESCAPE)
 for i in 4:
  var w=g.w
  w.fort.current=i*6+5
  w.at=w.fort.points[w.fort.current]+Vector3.BACK*7
  w.foes.clear()
  w.spawn(i+3,w.fort.points[w.fort.current])
  w.foes.back().fort_kind=i+6
  w.arena=true
  w.sight()
  assert(28+i in w.hunts)
  w.events.clear()
  w.event('fort_lord',w.at)
  g.consume()
  w.events.clear()
  assert(g.mode=='creditor' and g.variant_id==i)
  g.playhead=14
  await process_frame
  await g.snap('creditor'+str(i))
  g.press(KEY_ESCAPE)
  assert(g.mode=='play' and g.movie==null)
 for i in 3:
  g.w.deeds=[[1,1,1,1],[1,0,1,0],[0,0,0,0]][i]
  g.w.event('fort_end',g.w.at)
  g.consume()
  g.w.events.clear()
  assert(g.mode=='settlement' and g.variant_id==i)
  assert(not g.actors.back().is_visible_in_tree(),'Debt lord blocks final close-up')
  g.playhead=35
  await process_frame
  await g.snap('settlement'+str(i))
  if i<2:g.film_stop();g.change('play')
 g.restore_game()
 assert(g.mode=='settlement' and g.w.fort.current==23)
 g.press(KEY_ESCAPE)
 assert(g.w.zone==1 and not g.w.fort_active and g.w.keep.passed)
 print('PASS fortress films, four sightings, three endings, reload and Abbey')
 g.shutdown()
