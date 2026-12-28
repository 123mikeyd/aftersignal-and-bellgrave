extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('after'):print('FAIL no afterstory');quit(1);return
 w.fresh()
 assert(not w.after())
 w.ending=3
 w.stats=[9,9,7]
 assert(w.after())
 var c=w.hollow
 assert(not c.pass_link(w,Vector2i(2,3)))
 for i in 12:
  var goal=c.flat(i)
  for tick in 12500:
   if w.dead:break
   var target=w.closest(32)
   var v=target.at-w.at if target!=null else goal-w.at
   if i in w.echoes and goal.distance_to(w.at)<0.8:break
   var a='drink' if w.hp<120 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd==0 and target!=null and v.length()<4 else ('heavy' if target!=null and v.length()<3.25 else '')))
   w.tick(1.0/60,v.normalized() if target==null or v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,false)
  print([i,w.hp,w.at,w.kills,c.current])
  if w.dead or i not in w.echoes:quit(1);return
  if i%3==2:c.verdict(w,i%2)
  else:c.remember(w)
 assert(w.judgments.size()==4 and c.outcome==1)
 var copy=load('res://war.gd').new()
 copy.restore(w.pack())
 assert(copy.under and copy.hollow.outcome==1 and copy.echoes.size()==12)
 print('PASS afterstory 12 rooms, 4 judgments and restored ending')
 quit()
