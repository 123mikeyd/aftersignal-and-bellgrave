extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 g.w.fresh()
 g.w.cleared[0]=true
 for i in 4:
  g.w.decisions=[]
  for j in i:g.w.decisions.append(0)
  g.begin_revolt()
  g.press(KEY_ESCAPE)
  for j in 8:await process_frame
  await g.snap('counsel'+str(i))
 for v in 6:
  g.speaker_id=int(v/2)
  g.w.pacts.fill(v%2)
  g.dialogue('witness','',[''])
  assert(g.variant_id==v and g.runtime==42)
  g.playhead=15
  await process_frame
  await g.snap('coda'+str(v))
  g.playhead=41.99
  for j in 8:await process_frame
  assert(g.movie==null and g.mode=='play')
 print('PASS six companion outcomes and four tactical HUDs')
 g.shutdown()
