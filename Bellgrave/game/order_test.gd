extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('profess'):print('FAIL missing orders');quit(1);return
 w.fresh()
 w.duel(1)
 w.coins=245
 w.die()
 w.duel(0)
 assert(not w.recover())
 w.duel(1)
 assert(w.recover() and w.coins==245 and not w.recover())
 for kind in 6:
  w.profess(kind)
  w.stats=[6,6,5]
  w.duel(kind)
  for j in 3:
   w.stamina=w.maxsp()
   w.fury=100
   w.at=Vector3(0,0,5)
   w.foes[0].at=Vector3.ZERO
   w.foes[0].timer=2
   var before=w.foes[0].hp
   for t in 70:w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,'sign'+str(j),false,false)
   if j==1:assert(w.ward>0)
   else:assert(w.foes[0].hp<before)
  for j in 12000:
   if w.dead or not w.arena:break
   var v=w.foes[0].at-w.at
   var a='drink' if w.hp<90 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and v.length()<4 else ('heavy' if v.length()<3.2 else '')))
   w.tick(1.0/60,v.normalized() if v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,false)
  print([kind,w.hp,w.foes[0].hp,w.points])
  if w.dead or w.arena:quit(1);return
  w.bind_order(kind%2)
  assert(w.invest(kind))
 var clone=load('res://war.gd').new()
 clone.restore(w.pack())
 assert(clone.insignia.size()==6 and clone.skills==w.skills)
 assert(clone.reset_skills())
 assert(clone.skills.count(0)==6)
 print('PASS all 18 spells, 6 duels, ranks, refund, save')
 quit()
