extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 w.fresh()
 if not w.has_method('begin_exile'):print('FAIL no crossing');quit(1);return
 w.begin_exile()
 assert(w.crossing and not w.home and w.exile.points.size()==24)
 w.coins=81
 w.die()
 var restored=load('res://war.gd').new()
 restored.restore(w.pack())
 assert(restored.crossing and restored.recover() and restored.coins==81)
 restored.travel(0,0)
 assert(not restored.crossing and restored.cleared.count(true)==0)
 print('PASS crossing, death, restoration and campaign separation')
 quit()
