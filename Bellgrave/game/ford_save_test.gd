extends SceneTree
func _initialize():
 var W=load('res://war.gd')
 for i in 8:
  var w=W.new()
  w.fresh()
  w.past=true
  w.ford=i
  w.rebellion=true
  w.charms=int(i>=2)
  w.respawn()
  var c=W.new()
  c.restore(w.pack())
  assert(c.raid.stage==i and c.foes.size()==[1,0,1,0,3,0,2,0][i])
  c.die()
  c.respawn()
  assert(c.raid.stage==i and c.charms==int(i>=2))
  if i==1:
   c.at=c.raid.goal
   c.raid.use(c)
   c.raid.use(c)
   assert(c.charms==1 and c.ford==2)
 print('PASS eight checkpoints, death retry, no duplicate nail')
 quit()
