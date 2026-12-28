extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('craft'):print('FAIL no forge');quit(1);return
 w.fresh()
 assert(not w.craft(0))
 w.stock=[400,400,400,400]
 w.coins=30000
 for i in 8:
  w.weapon=i
  var start=w.weapon_power()
  for j in 5:assert(w.craft(0))
  assert(w.weapon_power()>start and not w.craft(0))
 for i in 4:
  assert(w.craft(1+i))
  assert(not w.craft(1+i))
  w.foes.clear()
  w.spawn(0,Vector3.FORWARD*2)
  w.spawn(1,Vector3.FORWARD*4)
  var enemy=w.foes.front()
  w.hp=55
  w.strike(enemy,12,1)
  match i:
   0:
    var before=enemy.hp
    for tick in 62:w.enemy(enemy,0.0167)
    assert(enemy.hp<before)
   1:assert(enemy.ice>0)
   2:assert(w.hp>55)
   3:assert(w.foes.back().hp<w.foes.back().cap)
 var other=load('res://war.gd').new()
 other.restore(w.pack())
 assert(other.stock==w.stock and other.temper==w.temper and other.inlays==w.inlays)
 print('PASS 40 ranks + 4 magic reactions + crafting persistence')
 quit()
