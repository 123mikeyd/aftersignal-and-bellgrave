extends SceneTree
func _initialize():
 var w=load("res://war.gd").new()
 if not w.has_method("enlist"):print("FAIL missing rebellion");quit(1);return
 w.fresh()
 assert(not w.enlist())
 w.cleared[0]=true
 w.stats=[3,3,2]
 w.pledge(1)
 for id in 8:
  assert(w.enlist())
  var r=w.raid
  for i in 32000:
   if w.dead or r.won:break
   var goal=r.priority(w)
   if r.can_use(w):r.use(w)
   var target=w.closest(11)
   var aim=goal
   if target!=null:aim=target.at
   var dir=(aim-w.at).normalized()
   var attack=""
   var distance=w.at.distance_to(aim)
   if w.hp<w.maxhp()*0.5 and w.flasks:attack="drink"
   elif w.fury>=100 and distance<6:attack="cast"
   elif w.danger():attack="roll"
   elif target!=null and distance<3.1:attack="heavy"
   w.tick(1.0/60,w.steer(w.at,aim) if distance>(2.56 if target!=null else 0.5) else Vector3.ZERO,dir,attack,false,false)
  print([id,r.won,r.stage,w.hp,w.kills,w.time,r.health,w.at])
  if not r.won:quit(1);return
  w.resolve(id%2)
  while w.stats[1]<12 and w.upgrade(1):pass
  var copy=load("res://war.gd").new()
  copy.restore(w.pack())
  assert(copy.decisions==w.decisions)
 assert(w.decisions.size()==8 and w.compassion()==4 and not w.cleared[1])
 print("PASS eight objectives choices save restore")
 quit()
