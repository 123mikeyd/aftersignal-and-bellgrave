extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 w.fresh()
 if not w.has_method('open_cache'):print('FAIL missing cache');quit(1);return
 assert(not w.open_cache(0))
 for i in 16:
  w.vault=i
  for j in 3:
   assert(w.open_cache(j))
   var snap=w.pack()
   assert(not w.open_cache(j) and snap==w.pack())
 var b=load('res://war.gd').new()
 b.restore(w.pack())
 assert(b.caches.size()==48 and not b.open_cache(2))
 print('PASS 48 caches, no duplicate loot, restore')
 quit()
