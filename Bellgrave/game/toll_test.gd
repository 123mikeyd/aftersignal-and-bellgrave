extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('toll'):print('FAIL missing sea decisions');quit(1);return
 w.fresh()
 w.drowned=true
 for i in 5:
  w.sentence=i
  assert(w.toll(i%2))
  assert(not w.toll(0))
 assert(w.seals.count(0)==3 and w.seals.count(1)==2 and not w.cleared.has(true))
 w.travel(2,0)
 var copy=load('res://war.gd').new()
 copy.restore(w.pack())
 assert(copy.seals==w.seals and not copy.drowned)
 print('PASS five choices, no duplicate rewards, campaign separation')
 quit()
