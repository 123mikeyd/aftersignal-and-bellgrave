extends SceneTree
func _initialize():
 if not FileAccess.file_exists("res://war.gd"):
  print("FAIL no campaign")
  quit(1)
  return
 var w=load("res://war.gd").new()
 w.fresh()
 w.coins=120
 w.die()
 assert(w.coins==0 and w.lost==120)
 w.respawn()
 assert(w.recover() and w.coins==120)
 assert(w.upgrade(0) and w.maxhp()>100)
 for zone in 3:
  w.travel(zone,0)
  for frame in 36000:
   if w.dead: break
   if w.cleared[zone]: break
   var target=w.closest(1000)
   if target==null: break
   var v=target.at-w.at
   var a=""
   if w.hp<w.maxhp()*0.54 and w.flasks>0:a="drink"
   elif w.fury>=100 and v.length()<5:a="cast"
   elif w.danger():a="roll"
   elif v.length()<3.2:a="heavy"
   w.tick(1.0/60,v.normalized() if v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,false)
  print([zone,w.hp,w.coins,w.kills,w.time,w.cleared])
  if w.dead or not w.cleared[zone]:quit(1);return
  while w.upgrade(1):pass
 var copy=load("res://war.gd").new()
 copy.restore(w.pack())
 assert(copy.cleared==w.cleared and copy.stats==w.stats)
 print("PASS restore + campaign")
 var guard=load("res://war.gd").new()
 guard.fresh()
 guard.inv=0
 guard.at=Vector3(0,0,-7)
 guard.tick(0.016,Vector3.ZERO,Vector3.FORWARD,"",true,false)
 guard.hurt(guard.foes[0],25,Vector3.FORWARD)
 assert(guard.hp==100 and guard.fury>=30 and guard.foes[0].pose=="hurt")
 guard.tick(0.1,Vector3.ZERO,Vector3.FORWARD,"",false,false)
 guard.at=Vector3(0,0,-77)
 for i in 60:guard.tick(0.016,Vector3.FORWARD,Vector3.FORWARD,"",false,false)
 assert(guard.arena and guard.at.z< -78)
 guard.at=Vector3(0,0,-83)
 guard.tick(0.016,Vector3.ZERO,Vector3.FORWARD,"",false,false)
 assert(guard.foes.back().hate)
 print("PASS guard + arena")
 quit()
