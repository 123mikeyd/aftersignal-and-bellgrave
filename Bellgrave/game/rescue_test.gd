extends SceneTree
func _initialize():
 for end in 3:
  var w=load('res://war.gd').new()
  w.fresh()
  if not w.has_method('answer'):print('FAIL no decisions');quit(1);return
  w.crossing=true
  w.road={'bosses':[5,11,17,23]}
  w.coins=1000
  for i in 6:
   w.road.pending=i
   assert(w.answer(i%2))
   assert(not w.answer(i%2))
  var before=w.weapon_power()
  var cash=w.coins
  assert(w.resolve_exit(end))
  assert(not w.resolve_exit(end))
  if end==2:assert(w.weapon_power()<before)
  if end==1:assert(w.coins<cash)
  w.travel(0,0)
  var b=load('res://war.gd').new()
  b.restore(w.pack())
  assert(b.road.ransom==end and b.road.answers.size()==6)
  b.cleared[0]=true
  assert(is_equal_approx(before,b.weapon_power()))
 print('PASS 6 decisions, 3 costs, no repeats, restored edge')
 quit()
