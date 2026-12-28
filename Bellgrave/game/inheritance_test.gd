extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('bell_stage'):print('FAIL no final battle');quit(1);return
 w.fresh()
 w.travel(2,0)
 var boss=w.foes.back()
 w.arena=true
 w.at=boss.at+Vector3.BACK*3
 assert(w.bell_stage()==1)
 w.strike(boss,99999,1)
 assert(boss.hp>0 and w.bell_stage()==2)
 w.enemy(boss,0.01)
 assert(w.events.filter(func(e):return e[0]=='laststand').size()==1)
 w.strike(boss,99999,1)
 assert(boss.hp>0 and w.bell_stage()==3)
 w.strike(boss,99999,1)
 assert(w.cleared[2])
 w.duel(4)
 assert(w.bell_stage()==0)
 print('PASS final thresholds, oversized hit, single interlude, trial isolation')
 quit()
