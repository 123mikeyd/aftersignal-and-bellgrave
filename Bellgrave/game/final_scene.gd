extends SceneTree
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 g.testing=true
 root.add_child(g)
 var w=g.w
 w.travel(2,0)
 w.seals=[0,1,0,1,0]
 w.road.ransom=2
 w.decisions=[0,1,0,1,0,0,1,0]
 w.at=Vector3(0,0,-90)
 w.arena=true
 w.focus=w.foes.back()
 g.change('play')
 g.build()
 var e=w.foes.back()
 for phase in range(1,4):
  assert(w.bell_stage()==phase)
  for i in 24:await process_frame
  assert(g.battle_playing and g.stage_seen==phase)
  await g.snap('phase'+str(phase))
  w.events.clear()
  w.strike(e,9999,3)
  g.consume()
  if phase==1:
   assert(g.mode=='laststand')
   for t in [2,14,25,38]:
    g.playhead=t
    await g.snap('stand'+str(t))
   g.playhead=41.999
   for j in 6:await process_frame
   assert(g.mode=='play' and g.battle_playing)
 assert(w.cleared[2])
 for j in 3:await process_frame
 assert(not g.battle_playing)
 print('PASS 3 visual phases, midfight, natural timeout, music return, victory')
 g.shutdown()
