extends SceneTree
func _initialize():
 var w=load("res://war.gd").new()
 w.fresh()
 if w.cleared.size()!=5:print("FAIL missing branches");quit(1);return
 w.stats=[4,4,3]
 for z in [4,3]:
  w.travel(z,0)
  for i in 18000:
   if w.dead or w.cleared[z]:break
   var target=w.closest(1000)
   var v=target.at-w.at
   var a="drink" if w.hp<75 and w.flasks else ("roll" if w.danger() else ("cast" if w.fury==100 and v.length()<6 else ("heavy" if v.length()<3.2 else "")))
   w.tick(1.0/60,v.normalized() if v.length()>2.7 else Vector3.ZERO,v.normalized(),a,false,false)
  print([z,w.kills,w.hp,w.time,w.cleared])
  assert(w.cleared[z])
 w.books=[0,1,2,3,4,5]
 w.verdict=1
 w.pell=true
 w.weapon=2
 var clone=load("res://war.gd").new()
 clone.restore(w.pack())
 assert(clone.redeemed() and clone.weapon==2)
 print("PASS branch progression")
 w.travel(0,0)
 w.inv=0
 w.at=Vector3(0,0,-30)
 w.foes.clear()
 w.spawn(0,Vector3(0,0,-32))
 w.tick(0.016,Vector3.ZERO,Vector3.FORWARD,"",true,false)
 w.hurt(w.foes[0],30,Vector3.FORWARD)
 assert(w.hp==w.maxhp())
 w.inv=0
 w.guarded=0
 w.hurt(w.foes[0],30,Vector3.FORWARD)
 assert(w.hp==w.maxhp() and w.stamina==w.maxsp()-30)
 w.inv=0
 w.hurt(w.foes[0],30,Vector3.BACK)
 assert(w.hp<w.maxhp())
 w.travel(0,0)
 w.at=Vector3(0,0,-77)
 for e in w.foes:
  if e.k<3:e.at=Vector3(0,0,-76)
 for i in 50:w.tick(1.0/60,Vector3.FORWARD,Vector3.FORWARD,"",false,true)
 assert(w.arena)
 for e in w.foes:
  if e.k<3:assert(e.at.z> -78)
 print("PASS directional guard and arena gate")
 quit()