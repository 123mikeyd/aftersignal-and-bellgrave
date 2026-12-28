extends SceneTree
func _initialize():
 var w=load("res://war.gd").new()
 if not w.has_method("roam"):print("FAIL no open world");quit(1);return
 w.fresh()
 w.roam(12)
 for i in 16:
  assert(w.contract(i)==1)
  assert(w.claim(w.destination(i))==i)
  assert(w.contract(i)==3)
 assert(w.finished()==16)
 var copy=load("res://war.gd").new()
 copy.restore(w.pack())
 assert(copy.finished()==16 and copy.over)
 w.stats=[7,7,7]
 for b in 4:
  w.roam(12)
  w.engage(b,Vector3.ZERO)
  for i in 16000:
   if w.dead or not w.arena:break
   var target=w.closest(1000)
   var v=target.at-w.at
   var a="drink" if w.hp<w.maxhp()*0.52 and w.flasks else ("roll" if w.danger() else ("cast" if w.fury==100 and v.length()<6 else ("heavy" if v.length()<3.2 else "")))
   w.tick(1.0/60,v.normalized() if v.length()>2.7 else Vector3.ZERO,v.normalized(),a,false,false)
  print([b,w.hp,w.conquered])
  assert(b in w.conquered and not w.dead)
 assert(not w.cleared.has(true))
 print("PASS 16 quests, saved state, four boss patterns")
 quit()
