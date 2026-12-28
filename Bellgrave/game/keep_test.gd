extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('siege'):print('FAIL keep not linked');quit(1);return
 w.fresh()
 w.siege()
 assert(w.fort_active and w.fort.rooms.size()==24)
 w.coins=555
 w.die()
 var c=load('res://war.gd').new()
 c.restore(w.pack())
 assert(c.fort_active and c.recover() and c.coins==555)
 for i in 4:
  c.debt=i
  assert(c.pardon(i%2) and not c.pardon(0))
 c.travel(1,0)
 assert(not c.fort_active and c.deeds==[0,1,0,1])
 print('PASS fortress recovery, choices, return')
 quit()
