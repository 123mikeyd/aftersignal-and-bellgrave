extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 w.fresh()
 if not w.has_method('march_out'):quit(1);return
 for i in 6:
  w.march_out()
  assert(w.march_id==i)
  var copy=load('res://war.gd').new()
  copy.restore(w.pack())
  w=copy
  var r=w.raid
  for n in 36000:
   if w.dead or r.won:break
   if r.can_use(w):r.use(w)
   var target=w.closest(100)
   var goal=r.goal if target==null else target.at
   var v=goal-w.at
   var a='drink' if w.hp<48 and w.flasks else ('roll' if w.danger() else ('cast' if w.fury==100 and v.length()<6 else ('heavy' if v.length()<3.2 else '')))
   w.tick(1.0/60,w.steer(w.at,goal) if v.length()>2.4 else Vector3.ZERO,v.normalized(),a,false,false)
  print([i,r.won,r.stage,w.hp,w.at,r.goal,w.kills])
  if not r.won or w.dead:quit(1);return
  w.decide_march(i%2)
  assert(w.service.size()==i+1 and w.cleared.count(true)==0)
 print('PASS company campaigns')
 quit()
