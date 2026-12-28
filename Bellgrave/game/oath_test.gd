extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('track'):print('FAIL missing oath path');quit(1);return
 w.fresh()
 assert(not w.track(0))
 w.decisions=[0,0,0,1,1,0,1,1]
 for idx in 12:
  var companion=idx%3
  assert(w.track(companion))
  assert(w.chapter()==idx)
  w.start_hunt()
  w.roam(w.town_for(companion))
  w.at=w.shrine_for(idx)+Vector3.BACK*10
  w.stats=[9,7,4]
  w.hunt_fight()
  for frame in 15000:
   var target=w.closest(100)
   if target==null:break
   var v=target.at-w.at
   var a='drink' if w.hp<120 and w.flasks else ('roll' if w.danger() else ('art' if w.tech_cd<=0 and v.length()<5 else ('heavy' if v.length()<3.2 else '')))
   w.tick(1.0/60,v.normalized() if v.length()>2.6 else Vector3.ZERO,v.normalized(),a,false,false)
  assert(w.recovered.has(idx) and w.conquered.is_empty() and not w.dead)
  w.record_decision(idx%2)
  var newer=load('res://war.gd').new()
  newer.restore(w.pack())
  w=newer
  assert(w.quest_step==2)
  w.settle()
 assert(w.threads==[4,4,4])
 print('PASS 12 story fights, decisions and restore')
 for i in 8:
  w.travel(0,0)
  w.weapon=i
  w.foes.clear()
  w.spawn(0,w.at+Vector3.FORWARD*2.2)
  w.foes[0].timer=20.0
  for j in 105:w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,'art',false,false)
  assert(w.foes[0].hp<w.foes[0].cap and w.tech_cd>0)
 print('PASS eight weapon arts')
 quit()
